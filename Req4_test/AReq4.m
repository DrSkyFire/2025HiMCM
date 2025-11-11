% ======================================================================
%   主脚本: AReq4_Final.m
%   (v2.1 - 修复了"拐点"分析逻辑和绘图)
% ======================================================================
clc; clear; close all;
rng('default'); 

fprintf('--- 1. [终极模型] 定义全局参数 ---\n');
V_hall_base = 2.0;   
EXCEL_FILE = 'E:\mat_proj\HiMCM\Req3_2.xlsx'; % 逸夫楼
GRID_SCALE = 1.0; 
MIN_IMPROVEMENT_THRESHOLD = 0.03;
T_max = 3600; 
P_SPREAD = 0.05; 
SMOKE_DIFFUSION = 0.9;

% --- 2. 启动并行池 ---
pool = gcp('nocreate');
if isempty(pool), parpool('local'); end
fprintf('并行池已在运行 (拥有 %d 个 workers)。\n', pool.NumWorkers);

% --- 3. 构建模型数据 ---
[env_map, fire_map, smoke_map, tasks_grid, exits_grid] = ...
    build_grid_from_excel(EXCEL_FILE, GRID_SCALE);

% --- 4. 准备 LPT (贪心) 算法 ---
numRooms = length(tasks_grid);
max_k = numRooms; 
allResults = zeros(max_k, 1);
allPartitions = cell(max_k, 1); 
task_cost_estimates = zeros(length(tasks_grid), 1);
for i = 1:length(tasks_grid)
    task_cost_estimates(i) = 100 + tasks_grid(i).base_sweep_time; 
end
[~, SortIdx] = sort(task_cost_estimates, 'descend');
SortedTasks = tasks_grid(SortIdx); 

fprintf('\n--- 5. 【阶段 1】开始【并行】运行 K-Loop 动态仿真 ---\n');

parfor k = 1:max_k
    % ( ... LPT 贪心分区 + 初始化 Agents ...)
    % ( ... 此处省略 ... )
    team_assignments_cell = cell(k, 1); 
    team_time_estimates = zeros(k, 1); 
    for i = 1:numRooms
        [~, min_team_idx] = min(team_time_estimates);
        team_assignments_cell{min_team_idx} = [team_assignments_cell{min_team_idx}; SortedTasks(i)];
        team_time_estimates(min_team_idx) = team_time_estimates(min_team_idx) + task_cost_estimates(i);
    end
    agents_k = [];
    start_pos = exits_grid(1).pos; 
    for i = 1:k
        agents_k(i).id = i;
        agents_k(i).pos = start_pos;
        agents_k(i).tasks = team_assignments_cell{i};
        agents_k(i).current_task_idx = 1;
        agents_k(i).state = 'IDLE'; 
        agents_k(i).sweep_timer = 0;
        agents_k(i).path = [];
    end

    % (运行仿真, 关闭可视化)
    [t_finish_k, ~] = run_dynamic_simulation(env_map, fire_map, smoke_map, ...
        agents_k, T_max, V_hall_base, P_SPREAD, SMOKE_DIFFUSION, exits_grid, false);
    
    allResults(k) = t_finish_k;
    fprintf('--- [K=%d] 仿真完成. 最终时间: %.2f s ---\n', k, t_finish_k);
end
% ======================================================================

fprintf('--- 6. K-Loop 动态仿真计算完成, 正在分析结果 ---\n');
for k = 1:max_k
    if isinf(allResults(k))
        fprintf('结果 K = %d: 总时间 = Inf (仿真超时或被困)\n', k);
    else
        fprintf('结果 K = %d: 总时间 = %.2f 秒\n', k, allResults(k));
    end
end

% ==================================================================
%   !!! 关键修复 2 & 3: 使用平滑曲线进行"拐点"分析 !!!
% ==================================================================
fprintf('\n--- 7. 自动 "拐点" (Optimal K) 分析 ---\n');

% 1. (修复) 平滑 LPT 算法产生的"抖动"数据
% (movmean 是 Base MATLAB 函数, 'k=3' 表示 3 点平滑)
allResults_smoothed = movmean(allResults, 5);

% 2. (修复) 找到【平滑后】的全局最优点
[global_min_time, k_global_min] = min(allResults_smoothed);
fprintf('   (平滑后的全局最优 K=%d, 时间=%.2f s)\n', k_global_min, global_min_time);

optimal_k = 1; % 至少为 1
last_time = allResults_smoothed(1);

% 3. (修复) 我们【只】搜索到"全局最优点"
for k = 2:k_global_min
    current_time = allResults_smoothed(k);
    
    improvement = (last_time - current_time) / last_time;
    fprintf('从 K=%d 增加到 K=%d: (平滑后)节省了 %.2f%% 的时间。\n', k-1, k, improvement * 100);
    
    if improvement < MIN_IMPROVEMENT_THRESHOLD
        optimal_k = k - 1;
        fprintf('   -> 收益低于阈值。推荐 K = %d\n', optimal_k);
        break; % (找到拐点)
    end
    last_time = current_time;
    
    % (如果循环到最后, 全局最优点就是最优 K)
    if k == k_global_min
        optimal_k = k_global_min;
        fprintf('   -> 收益始终显著。推荐 K = %d\n', optimal_k);
    end
end
% ==================================================================

fprintf('===================================================\n');
fprintf('  【动态验证】的最优 K 值: %d\n', optimal_k);
fprintf('  在 K=%d 时, 真实(未平滑)时间为: %.2f 秒\n', optimal_k, allResults(optimal_k));
fprintf('===================================================\n');

% ======================================================================
% --- 8. 【阶段 2】为最优 K 重新运行仿真以获取日志和动画 ---
% ======================================================================
fprintf('\n--- 8. 【阶段 2】正在为最优 K=%d 重新运行仿真... ---\n', optimal_k);

% ( ... LPT 贪心分区 + 初始化 Agents ... )
% ( ... 此处省略与 K-Loop 中相同的代码 ... )
k = optimal_k;
team_assignments_cell = cell(k, 1); 
team_time_estimates = zeros(k, 1); 
for i = 1:numRooms
    [~, min_team_idx] = min(team_time_estimates);
    team_assignments_cell{min_team_idx} = [team_assignments_cell{min_team_idx}; SortedTasks(i)];
    team_time_estimates(min_team_idx) = team_time_estimates(min_team_idx) + task_cost_estimates(i);
end
agents_k = [];
start_pos = exits_grid(1).pos; 
for i = 1:k
    agents_k(i).id = i;
    agents_k(i).pos = start_pos;
    agents_k(i).tasks = team_assignments_cell{i};
    agents_k(i).current_task_idx = 1;
    agents_k(i).state = 'IDLE'; 
    agents_k(i).sweep_timer = 0;
    agents_k(i).path = [];
end

% (运行【可视】的动态仿真)
[t_finish_optimal, log_optimal] = run_dynamic_simulation(env_map, fire_map, smoke_map, ...
    agents_k, T_max, V_hall_base, P_SPREAD, SMOKE_DIFFUSION, exits_grid, true); % (true = 开启可视化)

% --- 9. 输出最优 K 值的详细路径 ---
fprintf('\n--- 9. 正在为最优 K=%d 生成详细清扫路径 ---\n', optimal_k);
[path_summary] = extract_paths_from_log(log_optimal, t_finish_optimal); %

for k = 1:optimal_k
    fprintf('--- 团队 %d (总用时: %.2f s) ---\n', k, path_summary(k).total_time);
    if isempty(path_summary(k).events)
        fprintf('     (未激活或被困)\n');
    else
        for e = 1:length(path_summary(k).events)
            fprintf('   -> %s\n', path_summary(k).events{e});
        end
    end
end

% ==================================================================
%   !!! 关键修复 2: 修复"拐点"绘图 !!!
% ==================================================================
fprintf('\n--- 10. 正在生成"拐点"图表 ---\n');
figure; 
plot(1:max_k, allResults, '-ob', 'LineWidth', 2, 'DisplayName', '真实仿真时间');
hold on;
plot(1:max_k, allResults_smoothed, '-.g', 'LineWidth', 1, 'DisplayName', '平滑后趋势');
xline(optimal_k, '--r', {sprintf('推荐的最优 K = %d', optimal_k)}, ...
    'LineWidth', 2, 'LabelVerticalAlignment', 'bottom', 'HandleVisibility', 'off');

xlabel('K (响应者团队数量)');
ylabel('【动态仿真】总清扫时间 (秒)');
title(sprintf('K值 vs. 动态仿真 RSET ("拐点"分析)\n%s', EXCEL_FILE), 'Interpreter', 'none');
legend('show', 'Location', 'northeast'); 
grid on; set(gca, 'XTick', 1:max(1, max_k)); 
% ==================================================================

fprintf('模型运行完毕。\n');