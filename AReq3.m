% ======================================================================
%   主脚本: HiMCM 2025 Problem A - Requirement 3 求解
% ======================================================================
clc; clear; close all;
rng('default');

%% --- 1. 定义全局参数 ---
V_hall = 2.0;   % m/s
EXCEL_FILE = 'Req3_严重火情.xlsx'; % <-- 在此切换布局文件

%% --- 2. 启动并行池 ---
pool = gcp('nocreate');
if isempty(pool)
    fprintf('启动并行计算池 (parpool)...\n');
    parpool('Threads');
else
    fprintf('并行池已在运行 (拥有 %d 个 workers)。\n', pool.NumWorkers);
end

%% --- 3. 从 Excel 构建模型数据 ---
% (这要求 build_model_data.m 在您的路径上)
[nodes, moveCost, sweepCost, taskNodeIDs, exitNodeIDs] = ...
    build_model_data(EXCEL_FILE, V_hall);

%% --- 4. 迭代求解 K (最优响应者数量) ---
numRooms = length(taskNodeIDs);
max_k = numRooms; 
allResults = zeros(max_k, 1);
allBestChromosomes = cell(max_k, 1);
fprintf('\n--- 4. 开始串行求解 K (从 1 到 %d) ---\n', max_k);

for k = 1:max_k
    fprintf('--- 正在求解 K = %d ... ---\n', k);
    
    % GA 参数
    nvars = numRooms;
    lb = ones(1, nvars);
    ub = k * ones(1, nvars);
    IntCon = 1:nvars;
    
    % (这要求 fitness_function_K.m 在您的路径上)
    objFun = @(chromosome) fitness_function_K(chromosome, k, nodes, exitNodeIDs, moveCost, sweepCost, taskNodeIDs);
    
    % --- 关键优化: 恢复为 'UseParallel', true ---
    options = optimoptions('ga', ...
        'Display', 'off', ...
        'UseParallel', true, ... % <-- 使用内层并行
        'MaxGenerations', 50, ...
        'PopulationSize', 60);
    
    [allBestChromosomes{k}, allResults(k)] = ga(objFun, nvars, [], [], [], [], lb, ub, [], IntCon, options);
    fprintf('结果 K = %d: 总时间 = %.2f 秒\n', k, allResults(k));
end

% 打印详细结果
for k = 1:max_k
     fprintf('结果 K = %d: 总时间 = %.2f 秒\n', k, allResults(k));
end

%% --- 6. "拐点" (Optimal K) 分析 ---
fprintf('\n--- 6. 自动 "拐点" (Optimal K) 分析 ---\n');

% --- 在此设置您的阈值 ---
% 10% (0.10) 是一个合理的初始值
% 如果增加一个响应者带来的时间节省少于 10%, 我们就认为不划算
MIN_IMPROVEMENT_THRESHOLD = 0.10; 

optimal_k = 1; % 至少需要 1 个人
last_time = allResults(1);

for k = 2:max_k
    current_time = allResults(k);
    
    % (处理 K=5 (82s) > K=4 (81s) 这种局部最优解导致的时间"反弹")
    if current_time > last_time
        current_time = last_time; % 假设时间至少和上一个一样好
    end
    
    % 计算时间节省百分比
    improvement = (last_time - current_time) / last_time;
    
    fprintf('从 K=%d 增加到 K=%d: 节省了 %.2f%% 的时间。\n', k-1, k, improvement * 100);
    
    if improvement < MIN_IMPROVEMENT_THRESHOLD
        % 收益已低于阈值
        optimal_k = k - 1;
        fprintf('   -> 收益 (%.2f%%) 低于阈值 (%.0f%%)。\n', improvement*100, MIN_IMPROVEMENT_THRESHOLD*100);
        fprintf('   -> 推荐的最优 K 值为: %d\n', optimal_k);
        break; % 找到了拐点, 停止搜索
    end
    
    last_time = current_time;
    
    % 如果我们循环到最后都没有低于阈值 (例如 K=12 仍然有价值)
    if k == max_k
        optimal_k = max_k;
        fprintf('   -> 即使在 K=%d, 收益仍然显著。\n', max_k);
        fprintf('   -> 推荐的最优 K 值为: %d\n', optimal_k);
    end
end

fprintf('===================================================\n');
fprintf('  模型推荐的最优 K 值: %d\n', optimal_k);
fprintf('  在 K=%d 时, 最小时间为: %.2f 秒\n', optimal_k, allResults(optimal_k));
fprintf('===================================================\n');

%% --- 7.  输出最优 K 值的详细路径 ---
fprintf('\n--- 7. 正在为最优 K=%d 生成详细清扫路径 ---\n', optimal_k);

% 1. 检索 K 对应的最优分区
optimalChromosome = allBestChromosomes{optimal_k};

% 2. 循环 K 个响应者 (团队), 重新计算并打印他们的路径
for i = 1:optimal_k
    % 找到分配给响应者 i 的所有任务 *索引*
    % (这要求 taskNodeIDs, exitNodeIDs, moveCost, sweepCost 仍在工作区中)
    taskSet_indices = taskNodeIDs(optimalChromosome == i);
    
    if isempty(taskSet_indices)
        fprintf('响应者 (团队) %d: [无任务]\n', i);
        continue; % 该响应者没有被分配任务
    end
    
    % 3. 调用我们的 HYBRID 求解器, 这次保存路径
    % (这要求 solve_single_responder_tsp_HYBRID.m 在路径上)
    [time_i, path_i] = solve_single_responder_tsp_HYBRID(taskSet_indices, exitNodeIDs, moveCost, sweepCost);
    
    % 4. 将路径从节点索引 (e.g., 3) 转换为节点 "id" (e.g., 'D1_F1')
    % (这要求 nodes 结构体仍在工作区中)
    path_str = strings(1, length(path_i));
    for j = 1:length(path_i)
        path_str(j) = nodes(path_i(j)).id;
    end
    
    % 5. 打印结果
    fprintf('响应者 (团队) %d: (总时间: %.2f 秒)\n', i, time_i);
    fprintf('   -> 路径: %s\n', strjoin(path_str, ' -> '));
end

%% --- 8. 结果绘图 ---
figure;
hPlot = plot(1:max_k, allResults, '-ob', 'LineWidth', 2, 'DisplayName', '模型计算时间');
hold on;
% 在图上标记我们找到的最优 K
xline(optimal_k, '--r', {'推荐的最优 K 值', sprintf('K = %d', optimal_k)}, ...
    'LineWidth', 2, 'LabelVerticalAlignment', 'bottom', 'HandleVisibility', 'off');

xlabel('K (响应者数量)');
ylabel('总清扫时间 (秒)');
title(sprintf('响应者数量与清扫时间 "拐点"分析\n%s', EXCEL_FILE), 'Interpreter', 'none');
legend('show');
grid on;
set(gca, 'XTick', 1:max(1, max_k)); 

fprintf('模型运行完毕。\n');