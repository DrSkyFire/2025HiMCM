%%   内层 TSP 求解器 (SA-Based)
%   - 参数 T, alpha, max_iter 随 N (numTasks) 动态变化

function [minTime, bestPath] = solve_tsp_SA(taskSet, exits, moveCost, sweepCost)
    
    % --- 边角情况 ---
    if isempty(taskSet)
        minTime = 0; bestPath = []; return;
    end
    
    numTasks = length(taskSet);

    % --- 1. 动态调节 SA 参数 (Adaptive Parameters) ---
    
    % T_start: 初始温度。问题越复杂，能量波动越大，T_start 应越高。
    % 我们假设它与任务数量成正比。
    T_start = 30.0 * numTasks;
    T_min = 1e-3;
    
    % max_iter: 马尔可夫链长度 (内循环)。应随 N 增加。
    % N 越小，越快稳定；N 越大，需要越多迭代。
    max_iter = round(20 + numTasks * 15);
    
    % alpha: 冷却率。N 越小，冷却越快 (alpha 越低)；N 越大，冷却越慢 (alpha 越高)。
    % 我们设一个基础值 0.90，随 N 增加，最高不超过 0.995。
    alpha = min(0.995, 0.90 + numTasks * 0.005);
    
    % --- 2. 生成初始解 (随机排列任务) ---
    current_state = taskSet(randperm(numTasks));
    [current_energy, current_path] = calculate_path_cost(current_state, exits, moveCost, sweepCost);
    
    best_energy = current_energy;
    best_path = current_path;
    
    T = T_start;
    
    % --- 3. SA 主循环---
    while T > T_min
        for i = 1:max_iter
            % --- 生成新邻域解 ---
            new_state = current_state;
            if numTasks >= 2
                idx = randperm(numTasks, 2);
                new_state([idx(1) idx(2)]) = new_state([idx(2) idx(1)]);
            end
            
            % --- 计算新解的能量 (成本) ---
            [new_energy, new_path] = calculate_path_cost(new_state, exits, moveCost, sweepCost);
            
            % --- Metropolis 接受准则 ---
            delta_E = new_energy - current_energy;
            
            if delta_E < 0 
                current_energy = new_energy;
                current_state = new_state;
                current_path = new_path;
            elseif exp(-delta_E / T) > rand()
                current_energy = new_energy;
                current_state = new_state;
                current_path = new_path;
            end
            
            % --- 更新全局最优解 ---
            if current_energy < best_energy
                best_energy = best_energy;
                best_path = current_path;
            end
        end
        % 降温
        T = T * alpha;
    end
    
    minTime = best_energy;
    bestPath = best_path;
end