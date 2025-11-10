% --- solve_tsp_EXACT_Req4.m ---
% (最终修复版 v5.4 - 修复 'endNode' 拼写错误, 移除 ASET  和 t_pre )
function [minTime, bestPath] = solve_tsp_EXACT_Req4(taskSet, exits, moveCost, sweepCost, nodes, roomMap)
    
    minTime = inf;
    bestPath = [];
    if isempty(taskSet), minTime = 0; return; end

    % --- 内部辅助函数: get_cost (已重构) ---
    % (*** 关键修复: 统一变量名为 startNode 和 endNode ***)
    function [cost, path] = get_cost(order, startNode, endNode, nodes, roomMap)
        
        currentPath = [startNode, order, endNode];
        currentTime = 0; 
        lastNode = startNode;

        % --- 1. t_pre  (已移除) ---
        % (根据我们的最新逻辑, 响应者 t_pre=0)

        % --- 2. 循环遍历所有任务节点 ---
        for k = 1:length(order)
            currentNode = order(k);
            
            % 3. 累积移动时间
            t_move = moveCost(lastNode, currentNode);
            currentTime = currentTime + t_move;
            
            % 4. ASET 约束检查 (已移除) 
            
            % 5. 累积清扫时间 (包含烟雾/冗余/拥堵)
            t_sweep = sweepCost(currentNode);
            currentTime = currentTime + t_sweep;
            
            % 6. ASET 约束检查 (已移除) 
            
            lastNode = currentNode;
        end

        % --- 3. 添加到最终出口的移动时间 ---
        % (*** 关键修复: 使用 endNode ***)
        currentTime = currentTime + moveCost(lastNode, endNode);
        cost = currentTime;
        path = currentPath;
    end
    % --- 辅助函数结束 ---

    perm = perms(taskSet);
    
    for i = 1:length(exits)
        for j = 1:length(exits)
            for k = 1:size(perm, 1)
                % (*** 关键修复: 传递 exits(i) 和 exits(j) ***)
                [currentCost, currentPath] = get_cost(perm(k, :), exits(i), exits(j), nodes, roomMap);
                
                if currentCost < minTime
                    minTime = currentCost;
                    bestPath = currentPath;
                end
            end
        end
    end
end