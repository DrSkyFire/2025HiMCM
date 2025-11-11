% --- calculate_sweep_cost_Req4.m ---
% (修复版 - 修复了 strcmp 相关的 Bug)
function sweepCost = calculate_sweep_cost_Req4(nodes, roomMap)
    
    numNodes = length(nodes);
    sweepCost = zeros(numNodes, 1);
    
    REDUNDANCY_MULTIPLIER = 1.5; 
    SMOKE_PENALTY_FACTOR = 1.0; 
    FLOW_RATE_Fs = 1.3; % 国标
    TEAM_SIZE_P = 2; % 2人团队

    for i = 1:numNodes
        node = nodes(i);
        t_pass = 0;
        t_sweep = 0;
        
        % A. 拥堵/排队时间 (t_pass)
        if isfield(node, 'effective_width') && ~isinf(node.effective_width)
            F_c = FLOW_RATE_Fs * node.effective_width;
            t_pass = TEAM_SIZE_P / F_c;
        end

        % B. 清扫时间 (t_sweep)
        if strcmp(node.type, 'room')
            room_type_str = node.room_type;
            if iscell(room_type_str), room_type_str = room_type_str{1}; end
            
            if ~isempty(room_type_str) && isKey(roomMap, room_type_str)
                 T_base = roomMap(room_type_str).t_sweep_base;
                 T_redundant = T_base * REDUNDANCY_MULTIPLIER;
                 T_penalized = T_redundant * (1 + node.rho_od * SMOKE_PENALTY_FACTOR);
                 t_sweep = T_penalized;
            end
        end
        
        sweepCost(i) = t_sweep + t_pass;
    end
end