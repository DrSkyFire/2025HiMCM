% --- calculate_move_cost_Req4.m ---
% (v5.0 - 修复"杂乱连接"问题)
function moveCost = calculate_move_cost_Req4(nodes, V_hall_base, idMap, connTable)
    
    numNodes = length(nodes);
    moveCost = ones(numNodes, numNodes) * inf; % 1. 初始化为 Inf
    for i = 1:numNodes, moveCost(i, i) = 0; end
    
    V_MIN = 0.3; % 国标 [cite: 970-1015, 1009-1015] 烟雾中最低速度

    % --- 2. 遍历【显式】连接表 ---
    for k = 1:height(connTable)
        row = connTable(k, :);
        if isempty(row.node_A_id) || (iscell(row.node_A_id) && isempty(row.node_A_id{1}))
            continue; 
        end
        
        id_A_str = row.node_A_id;
        id_B_str = row.node_B_id;
        if iscell(id_A_str), id_A_str = id_A_str{1}; end
        if iscell(id_B_str), id_B_str = id_B_str{1}; end
        
        id_A = idMap(id_A_str);
        id_B = idMap(id_B_str);
        
        nodeA = nodes(id_A);
        nodeB = nodes(id_B);
        
        cost_type_str = row.cost_type;
        if iscell(cost_type_str), cost_type_str = cost_type_str{1}; end
        
        cost = Inf;
        
        if strcmp(cost_type_str, 'fixed')
            % --- 2a. 固定成本 (例如楼梯) ---
            cost = row.cost_value;
            
        elseif strcmp(cost_type_str, 'manhattan')
            % --- 2b. 曼哈顿成本 (例如走廊) ---
            
            % (使用国标 [cite: 970-1015, 1009-1015] 烟雾公式)
            avg_rho_od = (nodeA.rho_od + nodeB.rho_od) / 2.0;
            v_penalized = 1.36 - 1.9 * avg_rho_od;
            v_penalized = max(V_MIN, v_penalized);
            v_penalized = min(V_hall_base, v_penalized);

            dist = abs(nodeA.x - nodeB.x) + abs(nodeA.y - nodeB.y);
            cost = dist / v_penalized; 
        end
        
        moveCost(id_A, id_B) = cost;
        moveCost(id_B, id_A) = cost;
    end
end