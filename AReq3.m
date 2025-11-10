% ======================================================================
%   主脚本: HiMCM 2025 Problem A - Requirement 3 求解
% ======================================================================
clc; clear; close all;
rng('default');

fprintf('--- 1. 定义全局参数 ---\n');
V_hall = 2.0;   % m/s
EXCEL_FILE = 'map_req3_2.xlsx'; % <-- 在此切换布局文件

% --- 2. 启动并行池 ---
pool = gcp('nocreate');
if isempty(pool)
    fprintf('启动并行计算池 (parpool)...\n');
    parpool('Threads');
else
    fprintf('并行池已在运行 (拥有 %d 个 workers)。\n', pool.NumWorkers);
end

% --- 3. [核心] 从 Excel 构建模型数据 ---
% (这要求 build_model_data.m 在您的路径上)
[nodes, moveCost, sweepCost, taskNodeIDs, exitNodeIDs] = ...
    build_model_data(EXCEL_FILE, V_hall);

% --- 4. 迭代求解 K (最优响应者数量) ---
numRooms = length(taskNodeIDs);
max_k = numRooms; 
allResults = zeros(max_k, 1);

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
    
    [~, minTotalTime] = ga(objFun, nvars, [], [], [], [], lb, ub, [], IntCon, options);
    
    allResults(k) = minTotalTime;
    fprintf('结果 K = %d: 总时间 = %.2f 秒\n', k, minTotalTime);
end

fprintf('--- 5. 串行循环计算完成, 正在分析结果 ---\n');

% --- 6. 结果绘图 (与之前相同) ---
figure;
plot(1:max_k, allResults, '-ob', 'LineWidth', 2);
xlabel('K (响应者数量)');
ylabel('总清扫时间 (秒)');
title(sprintf('响应者数量 vs. 清扫时间 ("拐点"分析)\n%s', EXCEL_FILE), 'Interpreter', 'none');
grid on;
set(gca, 'XTick', 1:max(1, max_k)); 

fprintf('模型运行完毕。\n');