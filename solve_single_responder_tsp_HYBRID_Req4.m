% --- solve_single_responder_tsp_HYBRID_Req4.m ---
function [minTime, bestPath] = solve_single_responder_tsp_HYBRID_Req4(taskSet, exits, moveCost, sweepCost, nodes, roomMap)
    
    EXACT_SOLVER_LIMIT = 8;
    numTasks = length(taskSet);
    
    if numTasks == 0
        minTime = 0; bestPath = [];
    elseif numTasks <= EXACT_SOLVER_LIMIT
        [minTime, bestPath] = solve_tsp_EXACT_Req4(taskSet, exits, moveCost, sweepCost, nodes, roomMap);
    else
        [minTime, bestPath] = solve_tsp_SA_Req4(taskSet, exits, moveCost, sweepCost, nodes, roomMap);
    end
end