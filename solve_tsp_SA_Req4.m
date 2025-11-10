% --- solve_tsp_SA_Req4.m ---
% (升级版 v5.1 - 修复了导致 perms(N!) 崩溃的致命错误)
function [minTime, bestPath] = solve_tsp_SA_Req4(taskSet, exits, moveCost, sweepCost, nodes, roomMap)
    
    if isempty(taskSet), minTime = 0; bestPath = []; return; end
    numTasks = length(taskSet);

    % (使用我们为"高精度"设置的参数)
    T_start = 50.0 * numTasks;
    T_min = 1e-3;       
    max_iter = round(50 + numTasks * 15);     
    alpha = min(0.995, 0.90 + numTasks * 0.005);
    
    current_state = taskSet(randperm(numTasks));
    
    % (为 SA 循环找到一个合理的初始能量和路径)
    [current_energy, current_path] = calculate_path_cost_Req4([exits(1), current_state, exits(1)], ...
        nodes, moveCost, sweepCost);
    
    best_energy = current_energy;
    best_path_tasks = current_state;
    best_path_full = current_path; % <-- 存储完整的路径
    
    T = T_start;
    
    while T > T_min
        for i = 1:max_iter
            new_state = current_state;
            if numTasks >= 2
                idx = randperm(numTasks, 2);
                new_state([idx(1) idx(2)]) = new_state([idx(2) idx(1)]);
            end
            
            % (为 SA 找到的最佳路径确定最佳 Exits)
            % (我们调用"仿真核心", 它会检查所有 4 种 Exit 组合)
            [new_energy, new_path] = calculate_path_cost_Req4_SA_Optimized(new_state, exits, nodes, moveCost, sweepCost, roomMap);

            delta_E = new_energy - current_energy;
            
            if (delta_E < 0 || exp(-delta_E / T) > rand()) && isfinite(new_energy)
                current_energy = new_energy;
                current_state = new_state;
                % (我们不需要在循环中存储路径, 只需要存储能量和状态)
            end
            
            if current_energy < best_energy
                best_energy = current_energy;
                best_path_tasks = current_state;
            end
        end
        T = T * alpha;
    end
    
    % ==================================================================
    %   !!! 关键 Bug 修复 !!!
    %   我们不再调用 solve_tsp_EXACT_Req4(best_path_tasks), 
    %   那会导致 perms(N!) 崩溃。
    %
    %   我们只为 SA 找到的【最终】最佳任务顺序 (best_path_tasks)
    %   调用【一次】成本函数, 该函数会检查所有 4 种 Exit 组合。
    % ==================================================================
    
    [minTime, bestPath] = calculate_path_cost_Req4_SA_Optimized(best_path_tasks, exits, nodes, moveCost, sweepCost, roomMap);

end


% --- SA 优化的成本函数 ---
% (SA 循环调用此函数, 它检查所有 4 种 Exit 组合)
function [minCost, bestFullPath] = calculate_path_cost_Req4_SA_Optimized(task_order, exits, nodes, moveCost, sweepCost, roomMap)
    
    minCost = inf;
    bestFullPath = [];
    
    % 遍历 2x2 = 4 种 Exits 组合
    for start_idx = 1:length(exits)
        for end_idx = 1:length(exits)
            
            currentPath = [exits(start_idx), task_order, exits(end_idx)];
            
            % (调用我们真正的"仿真核心")
            [currentCost, ~] = calculate_path_cost_Req4(currentPath, nodes, moveCost, sweepCost);
            
            if currentCost < minCost
                minCost = currentCost;
                bestFullPath = currentPath;
            end
        end
    end
end