% --- run_monte_carlo_Req4.m ---
function [time_samples] = run_monte_carlo_Req4(path, N_sim, nodes, moveCost, sweepCost, roomMap)
    
    time_samples = zeros(N_sim, 1);
    
    for n = 1:N_sim
        % (调用随机仿真核心)
        [time_i, ~] = calculate_path_cost_Req4_MC(path, nodes, moveCost, sweepCost, roomMap);
        time_samples(n) = time_i;
    end
end