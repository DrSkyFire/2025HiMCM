% --- calculate_path_cost_Req4_MC.m ---
% (最终修复版 v5.6 - 【彻底移除】t_pre  采样, 仅随机化 t_sweep)
function [totalTime, isValid] = calculate_path_cost_Req4_MC(path, nodes, moveCost, sweepCost, roomMap)
    
    totalTime = 0;
    isValid = true;
    
    if isempty(path) || length(path) < 2
        return;
    end
    
    startNode = path(1);
    task_order = path(2:end-1);
    endNode = path(end);
    lastNode = startNode;

    % --- 1. t_pre  (已移除) ---
    % (根据我们的最终逻辑, 响应者的 t_pre  在所有模拟中均为 0)

    % --- 2. 循环遍历所有任务节点 ---
    for k = 1:length(task_order)
        currentNode = task_order(k);
        
        % 2a. 累积移动时间 (确定性)
        t_move = moveCost(lastNode, currentNode);
        totalTime = totalTime + t_move;
        
        % 2b. ASET 约束检查 (移除) 
        
        % 2c. 累积【随机】清扫时间 (t_sweep)
        node = nodes(currentNode);
        room_type_str = node.room_type;
        if iscell(room_type_str), room_type_str = room_type_str{1}; end
        roomData = roomMap(room_type_str); 
        
        % ==================================================================
        %   !!! 关键的随机化点: t_sweep !!!
        % ==================================================================
        T_base = roomData.t_sweep_base;
        % (假设清扫时间服从 +/- 20% 的均匀分布)
        t_sweep_base_sample = T_base + (T_base * 0.4 * rand()) - (T_base * 0.2); 
        
        REDUNDANCY_MULTIPLIER = 1.5; 
        SMOKE_PENALTY_FACTOR = 1.0;
        FLOW_RATE_Fs = 1.3; 
        TEAM_SIZE_P = 2;
        
        t_pass = 0; % 拥堵成本
        if isfield(node, 'effective_width') && ~isinf(node.effective_width)
            F_c = FLOW_RATE_Fs * node.effective_width;
            t_pass = TEAM_SIZE_P / F_c; % [cite: 832-834]
        end
        
        T_redundant = t_sweep_base_sample * REDUNDANCY_MULTIPLIER;
        T_penalized = T_redundant * (1 + node.rho_od * SMOKE_PENALTY_FACTOR);
        
        t_sweep_random = T_penalized + t_pass;
        
        totalTime = totalTime + t_sweep_random;
        
        % 2d. ASET 约束检查 (移除) 
        
        lastNode = currentNode;
    end

    % --- 3. 添加到最终出口的移动时间 ---
    totalTime = totalTime + moveCost(lastNode, endNode);
end