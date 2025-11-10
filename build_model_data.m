% --- build_model_data.m ---
% (升级版 v3 - 调用基于标准的成本函数)
function [nodes, moveCost, sweepCost, taskNodeIDs, exitNodeIDs] = build_model_data(excelFile, V_hall_base)
    
    fprintf('   (正在从 %s 读取模型数据...)\n', excelFile);
    
    % --- 1. 读取 Excel Sheets (与之前相同) ---
    try
        nodesTable = readtable(excelFile, 'Sheet', 'nodes');
        connTable = readtable(excelFile, 'Sheet', 'connections');
        roomTypeTable = readtable(excelFile, 'Sheet', 'room_types');
    catch ME
        error('读取 Excel 文件失败: %s', ME.message);
    end
    
    numNodes = height(nodesTable);
    nodes = table2struct(nodesTable);
    idMap = containers.Map({nodes.id}, 1:numNodes);
    roomMap = containers.Map(roomTypeTable.type_name, roomTypeTable.sweep_cost);

    % --- 2. [升级] 计算清扫成本 (SweepCost) ---
    % 调用新的、基于标准的清扫成本函数
    sweepCost = calculate_sweep_cost(nodes, roomMap);

    % --- 3. [升级] 初始化移动成本矩阵 (MoveCost) ---
    % 调用新的、基于标准的移动成本函数
    moveCost_base = calculate_move_cost(nodes, V_hall_base, idMap, connTable);
    
    % --- 4. 运行 Floyd-Warshall 算法 (与之前相同) ---
    % (这确保了 moveCost_base 包含所有最短路径, 包括楼梯)
    moveCost = moveCost_base;
    for k = 1:numNodes
        for i = 1:numNodes
            for j = 1:numNodes
                if moveCost(i, k) + moveCost(k, j) < moveCost(i, j)
                    moveCost(i, j) = moveCost(i, k) + moveCost(k, j);
                end
            end
        end
    end
    
    % --- 5. 提取任务和出口 ID (与之前相同) ---
    taskNodeIDs = find(strcmp({nodes.type}, 'room'));
    exitNodeIDs = find(strcmp({nodes.type}, 'exit'));
    
    fprintf('   (基于标准的模型数据构建完毕: %d 节点)\n', numNodes);
end