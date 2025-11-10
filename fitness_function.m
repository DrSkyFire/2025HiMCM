% ======================================================================
%   GA 适应度函数 (调用 HYBRID)
% ======================================================================
function fitness = fitness_function(chromosome, nodes, exits, moveCost, sweepCost)
    
    taskNodes = 3:8; % 任务节点
    taskSet1 = taskNodes(chromosome == 1);
    taskSet2 = taskNodes(chromosome == 2);
    
    % !!! 关键优化 !!!
    % 调用混合求解器
    [time_R1, ~] = solve_single_responder_tsp_HYBRID(taskSet1, exits, moveCost, sweepCost);
    [time_R2, ~] = solve_single_responder_tsp_HYBRID(taskSet2, exits, moveCost, sweepCost);
    
    fitness = max(time_R1, time_R2);
end