clc; clear; close all;
%% --- 1. 定义模型参数 (Assumptions) ---
V_hall = 2.0;   % 走廊移动速度 (m/s)
T_room = 20;    % 房间清扫时间 (s)
T_door = 2;     % 进出房门时间 (s)
totalSweepTime = T_door + T_room + T_door; % = 24s
% --- 启动并行池 ---
% 检查是否已经有池在运行
pool = gcp('nocreate'); % Get Current Pool, 'nocreate'
if isempty(pool)
    fprintf('启动并行计算池 (parpool)...\n');
    parpool('local'); % 'local' 使用本地所有可用核心
else
    fprintf('并行池已在运行 (拥有 %d 个 workers)。\n', pool.NumWorkers);
end

%% --- 2. 定义节点坐标 (Node Definition) ---
% N1: E1, N2: E2
% N3: D1, N4: D2, N5: D3 (楼下)
% N6: D4, N7: D5, N8: D6 (楼上)
nodes(1) = struct('id', 'E1', 'type', 'exit', 'x', 0,    'y', 1.5);
nodes(2) = struct('id', 'E2', 'type', 'exit', 'x', 15,   'y', 1.5);
nodes(3) = struct('id', 'D1', 'type', 'room', 'x', 2.5,  'y', 0);
nodes(4) = struct('id', 'D2', 'type', 'room', 'x', 7.5,  'y', 0);
nodes(5) = struct('id', 'D3', 'type', 'room', 'x', 12.5, 'y', 0);
nodes(6) = struct('id', 'D4', 'type', 'room', 'x', 2.5,  'y', 3);
nodes(7) = struct('id', 'D5', 'type', 'room', 'x', 7.5,  'y', 3);
nodes(8) = struct('id', 'D6', 'type', 'room', 'x', 12.5, 'y', 3);

numNodes = length(nodes);

%% --- 3. 计算移动成本矩阵 (MoveCost Matrix) ---
moveCost = zeros(numNodes, numNodes);
for i = 1:numNodes
    for j = (i+1):numNodes
        p1 = [nodes(i).x, nodes(i).y];
        p2 = [nodes(j).x, nodes(j).y];
        % 曼哈顿距离
        distance = abs(p1(1) - p2(1)) + abs(p1(2) - p2(2));
        time = distance / V_hall;
        moveCost(i, j) = time;
        moveCost(j, i) = time;
    end
end

%% --- 4. 计算清扫成本向量 (SweepCost Vector) ---
sweepCost = zeros(numNodes, 1);
for i = 1:numNodes
    if strcmp(nodes(i).type, 'room')
        sweepCost(i) = totalSweepTime;
    end
end

fprintf('模型环境构建完毕。\n');
disp('MoveCost (移动时间矩阵):');
disp(moveCost);
disp('SweepCost (清扫时间向量):');
disp(sweepCost);

%% --- 5. 使用遗传算法 (GA) 求解最优分区 ---
fprintf('\n--- 正在使用 GA 求解最优分区 ---\n');

% 任务节点 ID
taskNodes = 3:8;
numTasks = length(taskNodes);
numResponders = 2;
exits = [1, 2];

% 封装适应度函数 (传入额外参数)
objFun = @(chromosome) fitness_function(chromosome, nodes, exits, moveCost, sweepCost);

% GA 参数
nvars = numTasks;             % 变量数 = 6个房间
lb = ones(1, nvars);          % 下界 (分配给 R1)
ub = numResponders * ones(1, nvars); % 上界 (分配给 R2)
IntCon = 1:nvars;             % 所有变量都是整数

% 运行 GA (需要 Global Optimization Toolbox)
% 为确保结果可复现，设置随机种子
rng('default'); 
options = optimoptions('ga', 'Display', 'iter', 'UseParallel', true); % 显示迭代过程
[bestChromosome, minTotalTime] = ga(objFun, nvars, [], [], [], [], lb, ub, [], IntCon, options);

% --- 9. 显示 GA 求解结果 (已修复) ---
fprintf('\n--- Requirement 2 (GA 优化解) ---\n');
fprintf('GA 报告的最短总时间: %.2f 秒\n', minTotalTime);

% 解析最优解
taskNodes = 3:8;
taskSet1_GA = taskNodes(bestChromosome == 1);
taskSet2_GA = taskNodes(bestChromosome == 2);

% --- 关键修复 ---
% 必须使用与 GA 内部完全相同的求解器来重新计算以确保一致性
[time1_GA, path1_GA] = solve_single_responder_tsp_HYBRID(taskSet1_GA, exits, moveCost, sweepCost);
[time2_GA, path2_GA] = solve_single_responder_tsp_HYBRID(taskSet2_GA, exits, moveCost, sweepCost);

fprintf('R1 任务 (节点): %s, 时间: %.2f 秒, 路径: %s\n', ...
    mat2str(taskSet1_GA), time1_GA, mat2str(path1_GA));
fprintf('R2 任务 (节点): %s, 时间: %s, 时间: %.2f 秒, 路径: %s\n', ...
    mat2str(taskSet2_GA), mat2str(time2_GA), mat2str(path2_GA));

% 验证
fprintf('验证后的总时间 (max(R1, R2)): %.2f 秒\n', max(time1_GA, time2_GA));