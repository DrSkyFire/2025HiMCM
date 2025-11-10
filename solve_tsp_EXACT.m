% ======================================================================
%   内层求解器 1: 穷举法 (Exact Solver via Perms)
% ======================================================================
function [minTime, bestPath] = solve_tsp_EXACT(taskSet, exits, moveCost, sweepCost)
    
    minTime = inf;
    bestPath = [];
    
    if isempty(taskSet)
        minTime = 0; return;
    end
    
    % --- 成本计算辅助函数 (内嵌) ---
    function [cost, path] = get_cost(order, startN, endN)
        currentPath = [startN, order, endN];
        currentMoveCost = 0;
        for k = 1:(length(currentPath) - 1)
            currentMoveCost = currentMoveCost + moveCost(currentPath(k), currentPath(k+1));
        end
        % 计算一次总清扫成本
        totalSweep = sum(sweepCost(order));
        cost = currentMoveCost + totalSweep;
        path = currentPath;
    end
    % --- 辅助函数结束 ---

    perm = perms(taskSet);
    
    for i = 1:length(exits)
        for j = 1:length(exits)
            for k = 1:size(perm, 1)
                [currentCost, currentPath] = get_cost(perm(k, :), exits(i), exits(j));
                if currentCost < minTime
                    minTime = currentCost;
                    bestPath = currentPath;
                end
            end
        end
    end
end