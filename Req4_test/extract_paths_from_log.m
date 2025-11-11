% --- extract_paths_from_log.m ---
% (Req4 辅助 v2.1 - 修复了"空白"任务 ID 的 Bug)
function [path_summary] = extract_paths_from_log(log, t_finish)

    if isinf(t_finish)
        t_finish = length(log);
    end
    % (确保日志不为空)
    if isempty(log) || isempty(log{1})
        path_summary = [];
        return;
    end
    num_agents = length(log{1});
    path_summary = repmat(struct('events', {{}}, 'total_time', 0), num_agents, 1);
    
    last_state = cell(num_agents, 1);
    
    for k = 1:num_agents
        last_state{k} = log{1}(k).state;
    end
    
    for t = 2:t_finish
        current_agents = log{t};
        for k = 1:num_agents
            agent = current_agents(k);
            
            % (检查状态是否发生变化)
            if ~strcmp(agent.state, last_state{k})
                
                event_str = '';
                task_id_str = ''; % (初始化为空)
                
                % (尝试获取当前任务 ID)
                if agent.current_task_idx <= size(agent.tasks, 1)
                    % ==================================================================
                    %   !!! 关键 Bug 修复: 将 Cell 转换为 Char !!!
                    % ==================================================================
                    task_id_cell = agent.tasks(agent.current_task_idx).id;
                    if iscell(task_id_cell)
                        task_id_str = task_id_cell{1};
                    else
                        task_id_str = task_id_cell; % (以防万一它已经是 string)
                    end
                end

                if strcmp(agent.state, 'MOVING')
                    event_str = sprintf('[t=%d s] 状态: MOVING (前往 %s)', t, task_id_str);
                    
                elseif strcmp(agent.state, 'SWEEPING')
                    % (在 SWEEPING 状态, 索引仍然指向我们刚到达的任务)
                    % (我们需要找到上一个 MOVING 状态的任务 ID)
                    
                    % (一个更简单的修复: 在 update_agents_ABS 中修复 idx 增量)
                    % (一个更简单的修复: 在 extract_log 中修复)
                    
                    % (在 t-1 时刻, 状态是 MOVING, idx 是 N)
                    % (在 t 时刻, 状态是 SWEEPING, idx 仍然是 N)
                    % (因此, 上面的 task_id_str 是正确的)
                    event_str = sprintf('[t=%d s] 状态: SWEEPING (到达 %s)', t, task_id_str);
                    
                elseif strcmp(agent.state, 'RETURNING')
                    event_str = sprintf('[t=%d s]  STATE: RETURNING (任务完成)', t);
                    
                elseif strcmp(agent.state, 'FINISHED')
                    event_str = sprintf('[t=%d s] 状态: FINISHED (安全返回)', t);
                    path_summary(k).total_time = t;
                    
                elseif strcmp(agent.state, 'TRAPPED')
                    event_str = sprintf('[t=%d s] 状态: TRAPPED (寻路失败)', t);
                    path_summary(k).total_time = t;
                end
                
                if ~isempty(event_str)
                    path_summary(k).events{end+1} = event_str;
                end
                
                last_state{k} = agent.state; % (更新状态)
            end
        end
    end
end