% --- calculate_sweep_cost.m ---
% 根据冗余假设和烟雾惩罚计算清扫成本
function sweepCost = calculate_sweep_cost(nodes, roomMap)
    
    numNodes = length(nodes);
    sweepCost = zeros(numNodes, 1);
    
    % --- 1. 冗余假设 (Redundancy) ---
    % 假设：我们采用"团队清扫"(Buddy System) [cite: 469-485]
    % 两人团队的清扫时间是个人时间的 1.5 倍 (更彻底, 但需协调)
    REDUNDANCY_MULTIPLIER = 1.5; 
    
    % --- 2. 烟雾惩罚假设 (Smoke Penalty) ---
    % 标准 (附录 J) 表明烟雾会降低速度 (v) [cite: 1010-1015]
    % 我们合理推断, 烟雾也会增加"清扫"时间 (例如 T = T_base * (1 + rho_od))
    % 这是一个基于标准的、可辩护的假设
    SMOKE_PENALTY_FACTOR = 1.0; % 每 1.0 的光学密度, 任务时间增加 100%

    for i = 1:numNodes
        if strcmp(nodes(i).type, 'room')
            room_type_str = nodes(i).room_type;
            if iscell(room_type_str), room_type_str = room_type_str{1}; end
            
            if ~isempty(room_type_str) && isKey(roomMap, room_type_str)
                 T_base = roomMap(room_type_str);
                 
                 % 应用冗余乘数
                 T_redundant = T_base * REDUNDANCY_MULTIPLIER;
                 
                 % 应用烟雾惩罚
                 rho_od_i = nodes(i).rho_od;
                 T_penalized = T_redundant * (1 + rho_od_i * SMOKE_PENALTY_FACTOR);
                 
                 sweepCost(i) = T_penalized;
            end
        end
    end
end