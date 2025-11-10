% --- calculate_path_cost_Req4.m ---
% (最终修复版 v5.3 - 移除【错误】的 ASET  约束)
function [totalTime, isValid] = calculate_path_cost_Req4(path, nodes, moveCost, sweepCost)
    
    totalTime = 0;
    isValid = true; % 假设路径总是有效的 (因为响应者 ASET 是无限的)
    
    if isempty(path) || length(path) < 2
        return;
    end
    
    startNode = path(1);
    task_order = path(2:end-1);
    endNode = path(end);
    lastNode = startNode;

    % --- 2. 循环遍历所有任务节点 ---
    for k = 1:length(task_order)
        currentNode = task_order(k);
        
        % 3. 累积移动时间
        t_move = moveCost(lastNode, currentNode);
        totalTime = totalTime + t_move;
        
        % 5. 累积清扫时间
        t_sweep = sweepCost(currentNode);
        totalTime = totalTime + t_sweep;
        
        lastNode = currentNode;
    end

    % --- 7. 添加到最终出口的移动时间 ---
    totalTime = totalTime + moveCost(lastNode, endNode);
end