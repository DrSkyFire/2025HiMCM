% --- calculate_path_cost_Req4.m ---
function [totalTime, isValid] = calculate_path_cost_Req4(path, nodes, moveCost, sweepCost)
    totalTime = 0;
    isValid = true;
    if isempty(path) || length(path) < 2
        return;
    end
    startNode = path(1);
    task_order = path(2:end-1);
    endNode = path(end);
    lastNode = startNode;

    %% --- 遍历所有任务节点 ---
    for k = 1:length(task_order)
        currentNode = task_order(k);
        % 累积移动时间
        t_move = moveCost(lastNode, currentNode);
        totalTime = totalTime + t_move;
        % 累积清扫时间
        t_sweep = sweepCost(currentNode);
        totalTime = totalTime + t_sweep;
        lastNode = currentNode;
    end
    % --- 到最终出口的移动时间 ---
    totalTime = totalTime + moveCost(lastNode, endNode);
end