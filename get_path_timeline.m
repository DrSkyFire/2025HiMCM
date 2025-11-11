% --- get_path_timeline_v4_3D.m ---
% (Req4 动画辅助 v4 - 输出 3D 坐标)
function [timeline, total_time] = get_path_timeline(path, nodes, moveCost, sweepCost, roomMap, Z_OFFSET)
    
    if isempty(path) || length(path) < 2
        timeline = table(0, 0, 0, 0, {'Invalid Path'}, 'VariableNames', {'Time', 'X', 'Y', 'Z', 'Status'});
        total_time = 0;
        return;
    end
    
    Events_Time = [];
    Events_X = [];
    Events_Y = [];
    Events_Z = []; % <-- 已更改
    Events_Status = {};
    
    startNode = path(1);
    task_order = path(2:end-1);
    endNode = path(end);
    lastNode = startNode;
    
    currentTime = 0;
    
    % --- 0. 初始状态 (t=0) ---
    Events_Time(end+1) = currentTime;
    Events_X(end+1) = nodes(startNode).x;
    Events_Y(end+1) = nodes(startNode).y;
    Events_Z(end+1) = (nodes(startNode).floor - 1) * Z_OFFSET; % <-- 已更改
    Events_Status{end+1} = 'Waiting (t_pre)';

    % % --- 1. 预动作时间 ---
    % if ~isempty(task_order)
    %     first_room_id = task_order(1);
    %     currentTime = currentTime + nodes(first_room_id).t_pre_p95;
    % end
    
    % --- 2. 循环遍历所有任务节点 ---
    for k = 1:length(task_order)
        currentNode = task_order(k);
        t_move = moveCost(lastNode, currentNode);
        
        % (A) 添加"开始移动"事件
        t_start_move = currentTime + 1e-6;
        Events_Time(end+1) = t_start_move;
        Events_X(end+1) = nodes(lastNode).x;
        Events_Y(end+1) = nodes(lastNode).y;
        Events_Z(end+1) = (nodes(lastNode).floor - 1) * Z_OFFSET; % <-- 已更改
        Events_Status{end+1} = sprintf('Moving to %s', nodes(currentNode).id);
        
        % (B) 曼哈顿中间点 (仅限同层)
        if t_move > 0 && nodes(lastNode).floor == nodes(currentNode).floor
            x1 = nodes(lastNode).x; y1 = nodes(lastNode).y;
            x2 = nodes(currentNode).x; y2 = nodes(currentNode).y;
            dist_x = abs(x1 - x2); dist_y = abs(y1 - y2);
            dist_total = dist_x + dist_y;
            
            if dist_total > 1e-6 && dist_x > 1e-6 && dist_y > 1e-6
                t_move_x = t_move * (dist_x / dist_total);
                t_corner = t_start_move + t_move_x; 
                Events_Time(end+1) = t_corner;
                Events_X(end+1) = x2; 
                Events_Y(end+1) = y1;
                Events_Z(end+1) = (nodes(lastNode).floor - 1) * Z_OFFSET; % <-- 已更改
                Events_Status{end+1} = sprintf('Moving to %s', nodes(currentNode).id);
            end
        end
        
        % (C) 添加"到达"事件 (包括楼层变换)
        currentTime = currentTime + t_move;
        Events_Time(end+1) = currentTime; 
        Events_X(end+1) = nodes(currentNode).x;
        Events_Y(end+1) = nodes(currentNode).y;
        Events_Z(end+1) = (nodes(currentNode).floor - 1) * Z_OFFSET; % <-- 已更改
        Events_Status{end+1} = sprintf('Sweeping %s', nodes(currentNode).id);

        % (D) 清扫事件
        t_sweep = sweepCost(currentNode);
        currentTime = currentTime + t_sweep;
        
        Events_Time(end+1) = currentTime;
        Events_X(end+1) = nodes(currentNode).x;
        Events_Y(end+1) = nodes(currentNode).y;
        Events_Z(end+1) = (nodes(currentNode).floor - 1) * Z_OFFSET; % <-- 已更改
        Events_Status{end+1} = sprintf('Leaving %s', nodes(currentNode).id);
        
        lastNode = currentNode;
    end

    % --- 3. 移动到最终出口 ---
    t_move_exit = moveCost(lastNode, endNode);
    
    % (E) 添加"开始返回"事件
    t_start_return = currentTime + 1e-6;
    Events_Time(end+1) = t_start_return;
    Events_X(end+1) = nodes(lastNode).x;
    Events_Y(end+1) = nodes(lastNode).y;
    Events_Z(end+1) = (nodes(lastNode).floor - 1) * Z_OFFSET; % <-- 已更改
    Events_Status{end+1} = sprintf('Returning to Exit %s', nodes(endNode).id);
    
    % (F) 曼哈顿中间点 (返回)
    if t_move_exit > 0 && nodes(lastNode).floor == nodes(endNode).floor
        % ... (与 (B) 中相同的曼哈顿逻辑) ...
        x1 = nodes(lastNode).x; y1 = nodes(lastNode).y;
        x2 = nodes(endNode).x; y2 = nodes(endNode).y;
        dist_x = abs(x1 - x2); dist_y = abs(y1 - y2);
        dist_total = dist_x + dist_y;
        
        if dist_total > 1e-6 && dist_x > 1e-6 && dist_y > 1e-6
            t_move_x = t_move_exit * (dist_x / dist_total);
            t_corner_exit = t_start_return + t_move_x;
            Events_Time(end+1) = t_corner_exit;
            Events_X(end+1) = x2;
            Events_Y(end+1) = y1;
            Events_Z(end+1) = (nodes(lastNode).floor - 1) * Z_OFFSET; % <-- 已更改
            Events_Status{end+1} = sprintf('Returning to Exit %s', nodes(endNode).id);
        end
    end
    
    % (G) 添加"完成"事件
    currentTime = currentTime + t_move_exit;
    Events_Time(end+1) = currentTime;
    Events_X(end+1) = nodes(endNode).x;
    Events_Y(end+1) = nodes(endNode).y;
    Events_Z(end+1) = (nodes(endNode).floor - 1) * Z_OFFSET; % <-- 已更改
    Events_Status{end+1} = 'Finished';
    
    total_time = currentTime;
    
    timeline_table = table(Events_Time', Events_X', Events_Y', Events_Z', Events_Status', ...
        'VariableNames', {'Time', 'X', 'Y', 'Z', 'Status'});
    
    [~, unique_indices] = unique(timeline_table.Time);
    timeline = timeline_table(unique_indices, :);
end