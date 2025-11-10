% ======================================================================
%   主脚本: MainScript_Req4.m
%   模型: LPT 贪心 + 高精度 HYBRID TSP (ASET + t_pre)
% ======================================================================
clc; clear; close all;
rng('default'); 

fprintf('--- 1. 定义全局参数 ---\n');
V_hall_base = 2.0;   % m/s
EXCEL_FILE = 'Req4.xlsx'; % <-- 切换测试场景
MIN_IMPROVEMENT_THRESHOLD = 0.10; 
N_SIM_MONTE_CARLO = 10000; % 蒙特卡洛仿真次数

% --- 2. 启动并行池 ---
pool = gcp('nocreate');
if isempty(pool), parpool('local'); end
fprintf('并行池已在运行 (拥有 %d 个 workers)。\n', pool.NumWorkers);

% --- 3. [核心] 从 Excel 构建模型数据 ---
[nodes, moveCost, sweepCost, taskNodeIDs, exitNodeIDs, roomMap] = ...
    build_model_data_Req4(EXCEL_FILE, V_hall_base);

% --- 4. 准备 LPT (贪心) 算法 ---
numRooms = length(taskNodeIDs);
max_k = numRooms; 
allResults = zeros(max_k, 1);
allPartitions = cell(max_k, 1); 

fprintf('\n--- 4. 正在计算任务的"成本估算" ---\n');
task_cost_estimates = zeros(numRooms, 1);
for i = 1:numRooms
    task_id = taskNodeIDs(i);
    cost_t_pre = nodes(task_id).t_pre_p95; % (读取节点特定 t_pre)
    cost_t_sweep = sweepCost(task_id); % (已包含烟雾/拥堵/冗余)
    task_cost_estimates(i) = cost_t_pre + cost_t_sweep;
end
[SortedCost, SortIdx] = sort(task_cost_estimates, 'descend');
SortedTaskNodeIDs = taskNodeIDs(SortIdx); 

fprintf('\n--- 5. 开始"贪心负载均衡"求解 (从 K=1 到 %d) ---\n', max_k);

parfor k = 1:max_k
    fprintf('--- 正在求解 K = %d ---\n', k);
    
    team_assignments_cell = cell(k, 1); 
    team_time_estimates = zeros(k, 1); 
    for i = 1:numRooms
        [~, min_team_idx] = min(team_time_estimates);
        current_task_id = SortedTaskNodeIDs(i);
        team_assignments_cell{min_team_idx} = [team_assignments_cell{min_team_idx}, current_task_id];
        team_time_estimates(min_team_idx) = team_time_estimates(min_team_idx) + SortedCost(i);
    end
    
    chromosome = zeros(1, numRooms);
    for team_idx = 1:k
        task_ids_for_team = team_assignments_cell{team_idx};
        [~, original_indices] = ismember(task_ids_for_team, taskNodeIDs);
        chromosome(original_indices) = team_idx;
    end
    allPartitions{k} = chromosome; 

    team_times = zeros(k, 1);
    for team_idx = 1:k
        taskSet_indices = team_assignments_cell{team_idx};
        
        [time_i, ~] = solve_single_responder_tsp_HYBRID_Req4(taskSet_indices, ...
            exitNodeIDs, moveCost, sweepCost, nodes, roomMap);
        
        team_times(team_idx) = time_i;
    end
    allResults(k) = max(team_times);
end

fprintf('--- 6. K-Loop 计算完成, 正在分析结果 ---\n');

% (打印 K=1 到 K=12 的所有结果)
for k = 1:max_k
    if isinf(allResults(k))
        fprintf('结果 K = %d: 总时间 = Inf (ASET 约束失败)\n', k);
    else
        fprintf('结果 K = %d: 总时间 = %.2f 秒\n', k, allResults(k));
    end
end

% --- 7. 自动 "拐点" (Optimal K) 分析 ---
fprintf('\n--- 7. 自动 "拐点" (Optimal K) 分析 ---\n');
optimal_k = 1; 
last_time = allResults(1);
for k = 2:max_k
    current_time = allResults(k);
    if isinf(current_time), current_time = last_time; end
    if current_time > last_time, current_time = last_time; end
    
    improvement = (last_time - current_time) / last_time;
    fprintf('从 K=%d 增加到 K=%d: 节省了 %.2f%% 的时间。\n', k-1, k, improvement * 100);
    
    if improvement < MIN_IMPROVEMENT_THRESHOLD
        optimal_k = k - 1;
        fprintf('   -> 收益低于阈值。推荐 K = %d\n', optimal_k);
        break;
    end
    last_time = current_time;
    if k == max_k, optimal_k = max_k; end
end

fprintf('===================================================\n');
fprintf('  模型推荐的最优 K 值: %d\n', optimal_k);
fprintf('  在 K=%d 时, 确定性时间为: %.2f 秒\n', optimal_k, allResults(optimal_k));
fprintf('===================================================\n');

% --- 8. 输出最优 K 值的详细路径 ---
fprintf('\n--- 8. 正在为最优 K=%d 生成详细清扫路径 ---\n', optimal_k);
optimalChromosome = allPartitions{optimal_k}; 
optimalPaths = cell(optimal_k, 1); 

for i = 1:optimal_k
    taskSet_indices = taskNodeIDs(optimalChromosome == i);
    if isempty(taskSet_indices)
        fprintf('响应者 (团队) %d: [无任务]\n', i);
        continue;
    end
    
    [time_i, path_i] = solve_single_responder_tsp_HYBRID_Req4(taskSet_indices, ...
        exitNodeIDs, moveCost, sweepCost, nodes, roomMap);
    
    optimalPaths{i} = path_i; 
    
    path_str = strings(1, length(path_i));
    for j = 1:length(path_i), path_str(j) = nodes(path_i(j)).id; end
    
    fprintf('响应者 (团队) %d: (总时间: %.2f 秒)\n', i, time_i);
    fprintf('   -> 路径: %s\n', strjoin(path_str, ' -> '));
end

% ======================================================================
% --- 9. 运行后验蒙特卡洛分析 ---
% ======================================================================
fprintf('\n--- 9. 正在为最优路径运行蒙特卡洛分析 (N=%d) ---\n', N_SIM_MONTE_CARLO);
all_team_times_stochastic = zeros(N_SIM_MONTE_CARLO, optimal_k);

for i = 1:optimal_k
    path_i = optimalPaths{i};
    if isempty(path_i)
        all_team_times_stochastic(:, i) = 0;
    else
        all_team_times_stochastic(:, i) = run_monte_carlo_Req4(path_i, N_SIM_MONTE_CARLO, ...
            nodes, moveCost, sweepCost, roomMap);
    end
end

% 计算每次模拟的 max(T)
final_stochastic_RSET = max(all_team_times_stochastic, [], 2);
failed_sims = sum(isinf(final_stochastic_RSET));
final_stochastic_RSET = final_stochastic_RSET(isfinite(final_stochastic_RSET));

fprintf('蒙特卡洛分析完成。\n');
fprintf('   -> 成功模拟次数: %d / %d\n', length(final_stochastic_RSET), N_SIM_MONTE_CARLO);
fprintf('   -> ASET 约束失败次数: %d (%.2f%%)\n', failed_sims, (failed_sims/N_SIM_MONTE_CARLO)*100);
fprintf('   -> 95%% 百分位时间 (RSET_95): %.2f 秒\n', prctile(final_stochastic_RSET, 95));

% ======================================================================
% --- 10. 最终绘图 ---
% ======================================================================
fprintf('\n--- 10. 正在生成图表 ---\n');
figure; % 拐点图
hPlot = plot(1:max_k, allResults, '-ob', 'LineWidth', 2, 'DisplayName', '模型计算时间 (t_pre_p95)');
hold on;
xline(optimal_k, '--r', {'推荐的最优 K 值', sprintf('K = %d', optimal_k)}, ...
    'LineWidth', 2, 'LabelVerticalAlignment', 'bottom', 'HandleVisibility', 'off');
xlabel('K (响应者团队数量)');
ylabel('总清扫时间 (秒)');
title(sprintf('K值 vs. 清扫时间 ("拐点"分析)\n%s', EXCEL_FILE), 'Interpreter', 'none');
legend('show'); grid on; set(gca, 'XTick', 1:max(1, max_k));

figure; % 蒙特卡洛直方图
histogram(final_stochastic_RSET);
title(sprintf('K=%d 时的 RSET 蒙特卡洛仿真 (N=%d)\n(基于国标 t_pre 分布 [cite: 692-693])', optimal_k, N_SIM_MONTE_CARLO));
xlabel('总清扫时间 (秒)');
ylabel('频数');
xline(prctile(final_stochastic_RSET, 95), '--r', sprintf('95%% 百分位: %.2f s', prctile(final_stochastic_RSET, 95)), 'LineWidth', 2);
grid on;

fprintf('模型运行完毕。\n');