%%   辅助函数: 成本计算器 (Energy Function)
%   - 计算给定任务顺序(task_order)的最小总成本
%   - 它会穷举 4 种 Exits 组合 (E1->E1, E1->E2, E2->E1, E2->E2)
function [minCost, bestFullPath] = calculate_path_cost(task_order, exits, moveCost, sweepCost)
    
    minCost = inf;
    bestFullPath = [];
    
    % 计算一次总清扫成本 (与路径无关)
    totalSweep = sum(sweepCost(task_order));
    
    % 遍历 2x2 = 4 种 Exits 组合
    for start_idx = 1:length(exits)
        for end_idx = 1:length(exits)
            
            startNode = exits(start_idx);
            endNode = exits(end_idx);
            
            % 构建完整路径: [Start, Task1, Task2, ..., End]
            currentPath = [startNode, task_order, endNode];
            
            % 计算总移动成本
            currentMoveCost = 0;
            for k = 1:(length(currentPath) - 1)
                nodeA = currentPath(k);
                nodeB = currentPath(k+1);
                currentMoveCost = currentMoveCost + moveCost(nodeA, nodeB);
            end
            
            % 总成本 = 移动 + 清扫
            totalCost = currentMoveCost + totalSweep;
            
            % 更新最优值
            if totalCost < minCost
                minCost = totalCost;
                bestFullPath = currentPath;
            end
        end
    end
end
