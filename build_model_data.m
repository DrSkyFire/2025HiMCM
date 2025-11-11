% --- build_model_data.m ---
function [nodes, moveCost, sweepCost, taskNodeIDs, exitNodeIDs] = build_model_data(excelFile, V_hall_base)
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
    sweepCost = calculate_sweep_cost(nodes, roomMap);
    moveCost_base = calculate_move_cost(nodes, V_hall_base, idMap, connTable);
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
    taskNodeIDs = find(strcmp({nodes.type}, 'room'));
    exitNodeIDs = find(strcmp({nodes.type}, 'exit'));
    fprintf('   (基于标准的模型数据构建完毕: %d 节点)\n', numNodes);
end