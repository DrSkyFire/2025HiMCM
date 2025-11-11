% --- solve_tsp_EXACT_Req4.m ---
function [minTime, bestPath] = solve_tsp_EXACT_Req4(taskSet, exits, moveCost, sweepCost, nodes, roomMap)
    
    minTime = inf;
    bestPath = [];
    if isempty(taskSet), minTime = 0; return; end

    function [cost, path] = get_cost(order, startNode, endNode, nodes, roomMap)
        
        currentPath = [startNode, order, endNode];
        currentTime = 0; 
        lastNode = startNode;

        for k = 1:length(order)
            currentNode = order(k);
            
            % 累积移动时间
            t_move = moveCost(lastNode, currentNode);
            currentTime = currentTime + t_move;
            % 5. 累积清扫时间
            t_sweep = sweepCost(currentNode);
            currentTime = currentTime + t_sweep; 
            lastNode = currentNode;
        end

        % --- 添加到最终出口的移动时间 ---
        currentTime = currentTime + moveCost(lastNode, endNode);
        cost = currentTime;
        path = currentPath;
    end
    % --- 辅助函数结束 ---

    perm = perms(taskSet);
    
    for i = 1:length(exits)
        for j = 1:length(exits)
            for k = 1:size(perm, 1)
                [currentCost, currentPath] = get_cost(perm(k, :), exits(i), exits(j), nodes, roomMap);
                
                if currentCost < minTime
                    minTime = currentCost;
                    bestPath = currentPath;
                end
            end
        end
    end
end