function [minCost, bestFullPath] = calculate_path_cost(task_order, exits, moveCost, sweepCost)
    minCost = inf;
    bestFullPath = [];
    totalSweep = sum(sweepCost(task_order));
    for start_idx = 1:length(exits)
        for end_idx = 1:length(exits)
            startNode = exits(start_idx);
            endNode = exits(end_idx);
            currentPath = [startNode, task_order, endNode];
            currentMoveCost = 0;
            for k = 1:(length(currentPath) - 1)
                nodeA = currentPath(k);
                nodeB = currentPath(k+1);
                currentMoveCost = currentMoveCost + moveCost(nodeA, nodeB);
            end
            totalCost = currentMoveCost + totalSweep;
            if totalCost < minCost
                minCost = totalCost;
                bestFullPath = currentPath;
            end
        end
    end
end
