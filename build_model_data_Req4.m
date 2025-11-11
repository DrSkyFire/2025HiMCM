% --- build_model_data_Req4.m ---
% (Req4 版本: 读取 ASET 和节点特定的 t_pre, 并调用 Req4 的成本计算器)
function [nodes, moveCost, sweepCost, taskNodeIDs, exitNodeIDs, roomMap, moveCost_base_for_drawing] = ...
    build_model_data_Req4(excelFile, V_hall_base)
    
    fprintf('   (正在从 %s 读取 [Req4] 模型数据...)\n', excelFile);
    
    % --- 1. 读取 Excel Sheets ---
    nodesTable = readtable(excelFile, 'Sheet', 'nodes');
    connTable = readtable(excelFile, 'Sheet', 'connections', 'ReadRowNames', false);
    roomTypeTable = readtable(excelFile, 'Sheet', 'room_types', 'ReadRowNames', false);
    
    numNodes = height(nodesTable);
    nodes = table2struct(nodesTable);
    idMap = containers.Map({nodes.id}, 1:numNodes);
    
    % --- 2. 创建 RoomType Map (仅含 t_sweep_base) ---
    roomMap = containers.Map('KeyType', 'char', 'ValueType', 'any');
    for i = 1:height(roomTypeTable)
        typeName = roomTypeTable.type_name{i};
        roomData = struct('t_sweep_base', roomTypeTable.t_sweep_base(i));
        roomMap(typeName) = roomData;
    end

    % --- 3. 计算清扫成本 (SweepCost) ---
    % (调用新的 Req4 版本)
    sweepCost = calculate_sweep_cost_Req4(nodes, roomMap);

    % --- 4. 计算移动成本 (MoveCost) ---
    % (调用新的 Req4 版本)
    moveCost_base = calculate_move_cost_Req4(nodes, V_hall_base, idMap, connTable);
    
    % --- 5. 运行 Floyd-Warshall (不变) ---
    moveCost = moveCost_base;
    moveCost_base_for_drawing = moveCost_base;
    for k = 1:numNodes
        for i = 1:numNodes
            for j = 1:numNodes
                if moveCost(i, k) + moveCost(k, j) < moveCost(i, j)
                    moveCost(i, j) = moveCost(i, k) + moveCost(k, j);
                end
            end
        end
    end
    
    % --- 6. 提取 ID (不变) ---
    taskNodeIDs = find(strcmp({nodes.type}, 'room'));
    exitNodeIDs = find(strcmp({nodes.type}, 'exit'));
    
    fprintf('   ([Req4] 模型数据构建完毕: %d 节点)\n', numNodes);
end