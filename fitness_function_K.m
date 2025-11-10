%% --- 函数 2: K-Responder 适应度函数 ---
function fitness = fitness_function_K(chromosome, k_total, nodes, exitNodeIDs, moveCost, sweepCost, taskNodeIDs)
    
    responderTimes = zeros(k_total, 1);
    
    for i = 1:k_total
        % 找到分配给响应者 i 的所有任务 *索引*
        taskSet_indices = taskNodeIDs(chromosome == i);
        
        % 计算该响应者的最优时间
        [time_i, ~] = solve_single_responder_tsp_HYBRID(taskSet_indices, exitNodeIDs, moveCost, sweepCost);
        
        responderTimes(i) = time_i;
    end
    
    % 目标函数: 最小化最大完工时间
    fitness = max(responderTimes);
end