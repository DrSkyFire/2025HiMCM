% --- calculate_move_cost.m ---
% 根据 GB/T 31593.9-2015 附录 J 计算移动成本
function moveCost = calculate_move_cost(nodes, V_hall_base, idMap, connTable)
    
    numNodes = length(nodes);
    moveCost = ones(numNodes, numNodes) * inf;
    for i = 1:numNodes, moveCost(i, i) = 0; end
    
    % 根据标准附录 J, 图 J.1 和表 J.1
    % 烟气中的最低速度约为 0.3 m/s
    V_MIN = 0.3; 

    % --- 1. 计算"同层"成本 (Intra-Floor Costs) ---
    for i = 1:numNodes
        for j = (i+1):numNodes
            if nodes(i).floor == nodes(j).floor
                avg_rho_od = (nodes(i).rho_od + nodes(j).rho_od) / 2.0;
                v_penalized = 1.36 - 1.9 * avg_rho_od;
                
                % 确保速度不会低于 V_MIN 或超过 V_hall_base
                v_penalized = max(V_MIN, v_penalized);
                v_penalized = min(V_hall_base, v_penalized);
                dist = abs(nodes(i).x - nodes(j).x) + abs(nodes(i).y - nodes(j).y);
                time = dist / v_penalized; % 使用惩罚后的速度
                
                moveCost(i, j) = time;
                moveCost(j, i) = time;
            end
        end
    end
    
    % --- 2. 添加"特殊连接"成本 (楼梯等) ---
    for k = 1:height(connTable)
        row = connTable(k, :);
        if isempty(row.node_A_id) || (iscell(row.node_A_id) && isempty(row.node_A_id{1}))
            continue; 
        end
        id_A = idMap(row.node_A_id{1});
        id_B = idMap(row.node_B_id{1});
        
        if strcmp(row.cost_type{1}, 'fixed')
            cost = row.cost_value;
            avg_rho_od = (nodes(id_A).rho_od + nodes(id_B).rho_od) / 2.0;
            v_penalized = (0.8 / V_hall_base) * (1.36 - 1.9 * avg_rho_od);
            v_penalized = max(V_MIN, v_penalized);

            moveCost(id_A, id_B) = cost;
            moveCost(id_B, id_A) = cost;
        end
    end
end