% ======================================================================
%   混合调度器 (Hybrid Solver)
% ======================================================================
function [minTime, bestPath] = solve_single_responder_tsp_HYBRID(taskSet, exits, moveCost, sweepCost)
    % --- 阈值定义 ---
    EXACT_SOLVER_LIMIT = 8; 
    numTasks = length(taskSet);
    if numTasks == 0
        minTime = 0;
        bestPath = [];
    elseif numTasks <= EXACT_SOLVER_LIMIT
        % --- 问题规模小，使用穷举 ---
        [minTime, bestPath] = solve_tsp_EXACT(taskSet, exits, moveCost, sweepCost);
    else
        % --- 问题规模大，自适应 SA ---
        [minTime, bestPath] = solve_tsp_SA(taskSet, exits, moveCost, sweepCost);
    end
end