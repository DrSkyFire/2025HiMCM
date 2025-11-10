clc; clear; close all;
%% --- 1. 定义模型参数 ---
V_hall = 2.0;   % m/s
T_room = 20;    % s
T_door = 2;     % s
totalSweepTime = T_door + T_room + T_door; % = 24s
T_stairs = 30;  % 爬楼梯的固定时间 (s)

%% --- 2. 定义节点坐标 (布局 1: 2层, 12房) ---
nodes = [];
idx = 1;

% --- 楼层 1 (与 Req 2 相同, 增加 .floor 字段) ---
nodes(idx) = struct('id', 'E1_F1', 'type', 'exit', 'x', 0,    'y', 1.5, 'floor', 1); idx=idx+1;
nodes(idx) = struct('id', 'E2_F1', 'type', 'exit', 'x', 15,   'y', 1.5, 'floor', 1); idx=idx+1;
nodes(idx) = struct('id', 'D1_F1', 'type', 'room', 'x', 2.5,  'y', 0,   'floor', 1); idx=idx+1;
nodes(idx) = struct('id', 'D2_F1', 'type', 'room', 'x', 7.5,  'y', 0,   'floor', 1); idx=idx+1;
nodes(idx) = struct('id', 'D3_F1', 'type', 'room', 'x', 12.5, 'y', 0,   'floor', 1); idx=idx+1;
nodes(idx) = struct('id', 'D4_F1', 'type', 'room', 'x', 2.5,  'y', 3,   'floor', 1); idx=idx+1;
nodes(idx) = struct('id', 'D5_F1', 'type', 'room', 'x', 7.5,  'y', 3,   'floor', 1); idx=idx+1;
nodes(idx) = struct('id', 'D6_F1', 'type', 'room', 'x', 12.5, 'y', 3,   'floor', 1); idx=idx+1;

% --- 楼梯节点 ---
nodes(idx) = struct('id', 'S_F1', 'type', 'stair', 'x', 7.5, 'y', 1.5, 'floor', 1); idx=idx+1; % 1楼楼梯口 (走廊中点)
nodes(idx) = struct('id', 'S_F2', 'type', 'stair', 'x', 7.5, 'y', 1.5, 'floor', 2); idx=idx+1; % 2楼楼梯口

% --- 楼层 2 (与楼层 1 镜像) ---
nodes(idx) = struct('id', 'E1_F2', 'type', 'exit', 'x', 0,    'y', 1.5, 'floor', 2); idx=idx+1;
nodes(idx) = struct('id', 'E2_F2', 'type', 'exit', 'x', 15,   'y', 1.5, 'floor', 2); idx=idx+1;
nodes(idx) = struct('id', 'D1_F2', 'type', 'room', 'x', 2.5,  'y', 0,   'floor', 2); idx=idx+1;
nodes(idx) = struct('id', 'D2_F2', 'type', 'room', 'x', 7.5,  'y', 0,   'floor', 2); idx=idx+1;
nodes(idx) = struct('id', 'D3_F2', 'type', 'room', 'x', 12.5, 'y', 0,   'floor', 2); idx=idx+1;
nodes(idx) = struct('id', 'D4_F2', 'type', 'room', 'x', 2.5,  'y', 3,   'floor', 2); idx=idx+1;
nodes(idx) = struct('id', 'D5_F2', 'type', 'room', 'x', 7.5,  'y', 3,   'floor', 2); idx=idx+1;
nodes(idx) = struct('id', 'D6_F2', 'type', 'room', 'x', 12.5, 'y', 3,   'floor', 2); idx=idx+1;

numNodes = length(nodes);

%% --- 3. 计算移动成本矩阵 (布局 1: 多楼层逻辑) ---
moveCost = zeros(numNodes, numNodes);

% 找到楼梯节点 ID
stair_F1_id = find(strcmp({nodes.id}, 'S_F1'));
stair_F2_id = find(strcmp({nodes.id}, 'S_F2'));

for i = 1:numNodes
    for j = (i+1):numNodes
        nodeA = nodes(i);
        nodeB = nodes(j);
        
        time = 0;
        
        if nodeA.floor == nodeB.floor
            % --- 1. 同楼层移动 (使用曼哈顿距离) ---
            distance = abs(nodeA.x - nodeB.x) + abs(nodeA.y - nodeB.y);
            time = distance / V_hall;
            
        else
            % --- 2. 跨楼层移动 (必须经过楼梯) ---
            % 找到 A 所在楼层的楼梯口
            temp = [stair_F2_id stair_F1_id];
            stairA_id = temp((nodeA.floor == 1)+1);
            % 找到 B 所在楼层的楼梯口
            stairB_id = temp((nodeB.floor == 1)+1);
            
            % 计算 A -> 楼梯A 的时间
            distA = abs(nodeA.x - nodes(stairA_id).x) + abs(nodeA.y - nodes(stairA_id).y);
            timeA = distA / V_hall;
            
            % 计算 B -> 楼梯B 的时间
            distB = abs(nodeB.x - nodes(stairB_id).x) + abs(nodeB.y - nodes(stairB_id).y);
            timeB = distB / V_hall;
            
            % 总时间 = A到楼梯 + 爬楼梯 + 楼梯到B
            time = timeA + T_stairs + timeB;
        end
        
        moveCost(i, j) = time;
        moveCost(j, i) = time;
    end
end
% 特殊处理：楼梯间本身的移动时间
moveCost(stair_F1_id, stair_F2_id) = T_stairs;
moveCost(stair_F2_id, stair_F1_id) = T_stairs;

%% --- 4. 计算清扫成本向量 ---
sweepCost = zeros(numNodes, 1);
for i = 1:numNodes
    if strcmp(nodes(i).type, 'room')
        sweepCost(i) = totalSweepTime;
    end
end

%%   适应度函数 (K-Responders)
function fitness = fitness_function_K(chromosome, k_total, nodes, exits, moveCost, sweepCost, taskNodes)
    
    % 初始化每个响应者的时间
    responderTimes = zeros(k_total, 1);
    
    % 遍历 k_total 个响应者
    for i = 1:k_total
        % 找到分配给响应者 i 的所有任务
        taskSet_i = taskNodes(chromosome == i);
        
        % 计算该响应者的最优时间 (使用我们的混合求解器)
        [time_i, ~] = solve_single_responder_tsp_HYBRID(taskSet_i, exits, moveCost, sweepCost);
        
        responderTimes(i) = time_i;
    end
    
    % 目标函数依然是: 最小化最大完工时间
    fitness = max(responderTimes);
end