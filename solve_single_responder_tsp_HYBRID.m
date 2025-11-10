% ======================================================================
%   混合调度器 (Hybrid Solver)
% ======================================================================
function [minTime, bestPath] = solve_single_responder_tsp_HYBRID(taskSet, exits, moveCost, sweepCost)
    
    % --- 阈值定义 ---
    % N! 的计算量在 N=8 (4万) 时还行
    % N=9 (36万) 开始变慢。我们保守地设 N=8
    EXACT_SOLVER_LIMIT = 8; 
    
    numTasks = length(taskSet);
    
    if numTasks == 0
        minTime = 0;
        bestPath = [];
    elseif numTasks <= EXACT_SOLVER_LIMIT
        % --- 问题规模小，使用精确、快速的穷举法 ---
        % fprintf('使用: 精确求解器 (N=%d)\n', numTasks); % (调试用)
        [minTime, bestPath] = solve_tsp_EXACT(taskSet, exits, moveCost, sweepCost);
    else
        % --- 问题规模大，使用可扩展的自适应 SA ---
        % fprintf('使用: SA求解器 (N=%d)\n', numTasks); % (调试用)
        [minTime, bestPath] = solve_tsp_SA(taskSet, exits, moveCost, sweepCost);
    end
end