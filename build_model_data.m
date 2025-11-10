% ======================================================================
%   数据驱动的图构建器 (v2 - Excel 版)
%   读取单个 Excel 文件的 3 个 Sheet
% ======================================================================
function [nodes, moveCost, sweepCost, taskNodeIDs, exitNodeIDs] = build_model_data(excelFile, V_hall)
    
    fprintf('正在从 %s 读取模型数据...\n', excelFile);

    % --- 1. 读取 Excel Sheets ---
    try
        nodesTable = readtable(excelFile, 'Sheet', 'nodes');
        connTable = readtable(excelFile, 'Sheet', 'connections');
        roomTypeTable = readtable(excelFile, 'Sheet', 'room_types');
    catch ME
        error('读取 Excel 文件失败。请确保文件存在, 且包含 "nodes", "connections", "room_types" 三个 Sheet。\n错误信息: %s', ME.message);
    end
    
    numNodes = height(nodesTable);
    nodes = table2struct(nodesTable); % 转换为 struct 数组

    % --- 2. 计算清扫成本 (SweepCost) ---
    % 创建一个 (Key, Value) 映射, e.g., 'office' -> 24
    roomMap = containers.Map(roomTypeTable.type_name, roomTypeTable.sweep_cost);
    
    sweepCost = zeros(numNodes, 1);
    for i = 1:numNodes
        if strcmp(nodes(i).type, 'room')
            room_type_str = nodes(i).room_type;
            if iscell(room_type_str) % readtable 可能会读取为 cell
                room_type_str = room_type_str{1};
            end
            
            if isKey(roomMap, room_type_str)
                 sweepCost(i) = roomMap(room_type_str);
            else
                 fprintf('警告: 节点 %s 的房间类型 "%s" 在 room_types 中未定义, 清扫成本设为 0。\n', nodes(i).id, room_type_str);
            end
        end
    end
    
    % --- 3. 初始化移动成本矩阵 (MoveCost) ---
    moveCost = ones(numNodes, numNodes) * inf;
    for i = 1:numNodes, moveCost(i, i) = 0; end
    
    % --- 4. 计算"同层"成本 (Intra-Floor Costs) ---
    for i = 1:numNodes
        for j = (i+1):numNodes
            if nodes(i).floor == nodes(j).floor
                dist = abs(nodes(i).x - nodes(j).x) + abs(nodes(i).y - nodes(j).y);
                time = dist / V_hall;
                moveCost(i, j) = time;
                moveCost(j, i) = time;
            end
        end
    end
    
    % --- 5. 添加"特殊连接"成本 (楼梯等) ---
    idMap = containers.Map({nodes.id}, 1:numNodes);
    
    for k = 1:height(connTable)
        row = connTable(k, :);
        id_A = idMap(row.node_A_id{1});
        id_B = idMap(row.node_B_id{1});
        
        if strcmp(row.cost_type{1}, 'fixed')
            cost = row.cost_value;
            moveCost(id_A, id_B) = cost;
            moveCost(id_B, id_A) = cost;
        end
    end
    
    % --- 6. 运行 Floyd-Warshall 算法 (计算所有点对的最短路径) ---
    for k = 1:numNodes % k = 中间节点
        for i = 1:numNodes % i = 起点
            for j = 1:numNodes % j = 终点
                if moveCost(i, k) + moveCost(k, j) < moveCost(i, j)
                    moveCost(i, j) = moveCost(i, k) + moveCost(k, j);
                end
            end
        end
    end
    
    % --- 7. 提取任务和出口 ID ---
    taskNodeIDs = find(strcmp({nodes.type}, 'room'));
    exitNodeIDs = find(strcmp({nodes.type}, 'exit'));
    
    fprintf('模型数据构建完毕: %d 个节点, %d 个房间, %d 个出口。\n', numNodes, length(taskNodeIDs), length(exitNodeIDs));
end