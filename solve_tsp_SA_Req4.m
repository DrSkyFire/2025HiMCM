% --- solve_tsp_SA_Req4.m ---
function [minTime, bestPath] = solve_tsp_SA_Req4(taskSet, exits, moveCost, sweepCost, nodes, roomMap)
    
    if isempty(taskSet), minTime = 0; bestPath = []; return; end
    numTasks = length(taskSet);
    T_start = 50.0 * numTasks;
    T_min = 1e-3;       
    max_iter = round(50 + numTasks * 15);     
    alpha = min(0.995, 0.90 + numTasks * 0.005);
    
    current_state = taskSet(randperm(numTasks));
    [current_energy, current_path] = calculate_path_cost_Req4([exits(1), current_state, exits(1)], ...
        nodes, moveCost, sweepCost);
    
    best_energy = current_energy;
    best_path_tasks = current_state;
    best_path_full = current_path;
    
    T = T_start;
    
    while T > T_min
        for i = 1:max_iter
            new_state = current_state;
            if numTasks >= 2
                idx = randperm(numTasks, 2);
                new_state([idx(1) idx(2)]) = new_state([idx(2) idx(1)]);
            end
            [new_energy, new_path] = calculate_path_cost_Req4_SA_Optimized(new_state, exits, nodes, moveCost, sweepCost, roomMap);

            delta_E = new_energy - current_energy;
            
            if (delta_E < 0 || exp(-delta_E / T) > rand()) && isfinite(new_energy)
                current_energy = new_energy;
                current_state = new_state;
            end
            
            if current_energy < best_energy
                best_energy = current_energy;
                best_path_tasks = current_state;
            end
        end
        T = T * alpha;
    end
    [minTime, bestPath] = calculate_path_cost_Req4_SA_Optimized(best_path_tasks, exits, nodes, moveCost, sweepCost, roomMap);

end
% --- SA 优化的成本函数 ---
function [minCost, bestFullPath] = calculate_path_cost_Req4_SA_Optimized(task_order, exits, nodes, moveCost, sweepCost, roomMap)
    
    minCost = inf;
    bestFullPath = [];
    for start_idx = 1:length(exits)
        for end_idx = 1:length(exits)
            currentPath = [exits(start_idx), task_order, exits(end_idx)];
            [currentCost, ~] = calculate_path_cost_Req4(currentPath, nodes, moveCost, sweepCost);
            
            if currentCost < minCost
                minCost = currentCost;
                bestFullPath = currentPath;
            end
        end
    end
end