% --- 启发式求解器 (自适应 SA) ---
function [minTime, bestPath] = solve_tsp_SA(taskSet, exits, moveCost, sweepCost)
    if isempty(taskSet), minTime = 0; bestPath = []; return; end
    numTasks = length(taskSet);

    % --- 1. 自适应参数 ---
    T_start = 30.0 * numTasks;
    T_min = 1e-3;
    max_iter = min(1500, round(25 + numTasks * 15));
    alpha = min(0.995, 0.90 + numTasks * 0.003);
    
    % --- 2. 初始解 ---
    current_state = taskSet(randperm(numTasks));
    [current_energy, current_path] = calculate_path_cost(current_state, exits, moveCost, sweepCost);
    best_energy = current_energy;
    best_path = current_path;
    T = T_start;
    
    % --- 3. SA 主循环 ---
    while T > T_min
        for i = 1:max_iter
            new_state = current_state;
            if numTasks >= 2
                idx = randperm(numTasks, 2);
                new_state([idx(1) idx(2)]) = new_state([idx(2) idx(1)]);
            end
            
            [new_energy, new_path] = calculate_path_cost(new_state, exits, moveCost, sweepCost);
            delta_E = new_energy - current_energy;
            
            if delta_E < 0 || exp(-delta_E / T) > rand()
                current_energy = new_energy;
                current_state = new_state;
                current_path = new_path;
            end
            
            if current_energy < best_energy
                best_energy = current_energy;
                best_path = current_path;
            end
        end
        T = T * alpha;
    end
    minTime = best_energy;
    bestPath = best_path;
end
