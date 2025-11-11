% --- update_agents_ABS.m ---
% (Req4 Agent-Based 状态机 v2 - 修复了硬编码的目标)
function [agents] = update_agents_ABS(agents, fire_map, smoke_map, env_map, V_hall_base, t, exits_grid)
    
    num_agents = length(agents);
    
    % --- 创建【当前 t 时刻】的移动成本图 ---
    % (国标 J.1) [cite: 970-1015, 1009-1015]
    v = max(0.1, 1.36 - 1.9 * smoke_map);
    move_cost_map = (1.0 ./ v);
    move_cost_map(env_map == 1) = Inf; % 墙 (1)
    
    for k = 1:num_agents
        agent = agents(k);
        
        switch agent.state
            case 'IDLE'
                % (状态 1: 空闲, 寻找新任务)
                % ==================================================================
                %   !!! 关键 Bug 修复 1: 使用 height(agent.tasks) !!!
                % ==================================================================
                if agent.current_task_idx <= size(agent.tasks, 1)
                    % (获取下一个任务的目标坐标)
                    target_task = agent.tasks(agent.current_task_idx);
                    
                    % fprintf('t=%d, 团队 %d: 开始前往任务 %s at [%d, %d, %d]\n', ...
                    %     t, k, target_task.id, target_task.pos(1), target_task.pos(2), target_task.pos(3));
                    
                    agent.state = 'MOVING';
                    agent.path = []; % (清空旧路径, 迫使 A* 重新计算)
                else
                    % (所有任务完成, 返回最近的出口)
                    agent.state = 'RETURNING';
                    agent.path = [];
                    % fprintf('t=%d, 团队 %d: 任务完成, 正在返回出口。\n', t, k);
                end
                
            case 'MOVING'
                % (状态 2: 移动, 关键的 A* 调用)
                if isempty(agent.path)
                    target_pos = agent.tasks(agent.current_task_idx).pos;
                    
                    % (调用 A* 求解器)
                    [path] = astar_grid(move_cost_map, agent.pos, target_pos);
                    
                    if isempty(path)
                        % fprintf('t=%d, 团队 %d: A* 寻路失败! (被火困住)\n', t, k);
                        agent.state = 'TRAPPED';
                    else
                        agent.path = path(2:end, :); % (移除第一个点, 即当前点)
                    end
                end
                
                % (移动一步)
                if ~isempty(agent.path)
                    agent.pos = agent.path(1, :); % (移动到路径上的下一个点)
                    agent.path(1, :) = []; % (从路径中移除该点)
                    
                    if isempty(agent.path)
                        % (已到达目的地)
                        agent.state = 'SWEEPING';
                        agent.sweep_timer = 0;
                        % fprintf('t=%d, 团队 %d: 到达 %s, 开始清扫。\n', t, k, agent.tasks(agent.current_task_idx).id);
                    end
                end
                
            case 'SWEEPING'
                % (状态 3: 清扫)
                T_base = agent.tasks(agent.current_task_idx).base_sweep_time;
                T_REDUNDANCY = 1.5;
                % (我们可以在此添加【随机性】)
                T_base_sample = T_base + (T_base * 0.4 * rand()) - (T_base * 0.2);
                
                t_sweep_total = T_base_sample * T_REDUNDANCY;
                
                agent.sweep_timer = agent.sweep_timer + 1;
                if agent.sweep_timer > t_sweep_total
                    agent.state = 'IDLE';
                    agent.current_task_idx = agent.current_task_idx + 1;
                end

            case 'RETURNING'
                % (状态 4: 返回出口)
                if isempty(agent.path)
                    % (找到最近的出口)
                    target_pos = exits_grid(1).pos; % (简化: 总是去 E1)
                    [path] = astar_grid(move_cost_map, agent.pos, target_pos);
                    if isempty(path)
                        agent.state = 'TRAPPED';
                    else
                        agent.path = path(2:end, :);
                    end
                end
                
                if ~isempty(agent.path)
                    agent.pos = agent.path(1, :);
                    agent.path(1, :) = [];
                    if isempty(agent.path)
                        agent.state = 'FINISHED';
                        % fprintf('t=%d, 团队 %d: 已安全返回出口。\n', t, k);
                    end
                end
                
            case 'TRAPPED'
                % (什么都不做)
            case 'FINISHED'
                % (什么都不做)
        end
        
        agents(k) = agent; % (写回数组)
    end
end