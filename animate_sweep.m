% --- animate_sweep_v4_3D.m ---
% (Req4 动态展示 v4.1 - 修复了 strcmp 导致的崩溃)
function animate_sweep(optimal_k, optimalPaths, nodes, moveCost, sweepCost, roomMap, allResults, moveCost_base)
    
    fprintf('\n--- 11. 正在生成 3D 动态清扫动画 ---\n');
    
    PLAYBACK_SPEED = 50.0; 
    Z_OFFSET = 20; 
    
    % --- 1. 创建事件时间表 ---
    max_time = 0;
    timelines = cell(optimal_k, 1);
    team_total_times = zeros(optimal_k, 1);

    for i = 1:optimal_k
        path = optimalPaths{i};
        if isempty(path), continue; end
        [timeline_i, total_time_i] = get_path_timeline(path, nodes, moveCost, sweepCost, roomMap, Z_OFFSET);
        timelines{i} = timeline_i;
        team_total_times(i) = total_time_i;
    end
    
    max_time_k = allResults(optimal_k);
    if isinf(max_time_k), max_time_k = 600; end
    
    % --- 2. 设置绘图 ---
    figure('WindowState', 'maximized', 'Color', 'w');
    ax = axes; 
    hold(ax, 'on');
    
    colors = containers.Map({'room', 'exit', 'stair', 'junction'}, {'k.', 'g^', 'bs', 'cx'});
    rho_colors = cool(6); 
    
    for i = 1:length(nodes)
        node = nodes(i);
        z_pos = (node.floor - 1) * Z_OFFSET;
        
        marker = colors(node.type); 
        
        rho_index = min(6, max(1, floor(node.rho_od * 10) + 1));
        
        scatter3(ax, node.x, node.y, z_pos, 50, rho_colors(rho_index,:), 'filled', 'Marker', marker(2));
        text(ax, node.x + 0.2, node.y, z_pos, node.id, 'Interpreter', 'none', 'FontSize', 8);
    end
    
    % --- 绘制 3D 走廊/楼梯连接 ---
    for i = 1:length(nodes)
        for j = (i+1):length(nodes)
            % *** 修复: 使用 moveCost_base ***
            if moveCost_base(i, j) < Inf && moveCost_base(i, j) > 0 
                
                n1 = nodes(i);
                n2 = nodes(j);
                z1 = (n1.floor - 1) * Z_OFFSET;
                z2 = (n2.floor - 1) * Z_OFFSET;
                
                line_color = [0.8 0.8 0.8]; % 灰色走廊
                
                if strcmp(n1.type, 'stair') && strcmp(n2.type, 'stair')
                    line_color = [0.1 0.1 0.8]; % 蓝色楼梯
                end
                
                plot3(ax, [n1.x, n2.x], [n1.y, n2.y], [z1, z2], ...
                    'Color', line_color, 'LineStyle', '--');
            end
        end
    end
    
    axis equal; 
    grid on;
    view(3); 
    rotate3d on; 
    
    % --- 3. 创建 K 个团队的"动画句柄" (3D) ---
    team_colors = lines(optimal_k); 
    team_handles = gobjects(optimal_k, 1);
    team_text_handles = gobjects(optimal_k, 1);
    for i = 1:optimal_k
        if isempty(timelines{i}), continue; end
        start_x = timelines{i}.X(1);
        start_y = timelines{i}.Y(1);
        start_z = timelines{i}.Z(1);
        team_handles(i) = plot3(ax, start_x, start_y, start_z, 'o', ...
            'MarkerFaceColor', team_colors(i,:), 'MarkerSize', 12, 'LineWidth', 2);
        team_text_handles(i) = text(ax, start_x, start_y, start_z + 2, ...
            sprintf('Team %d (Waiting)', i), 'Color', team_colors(i,:), 'FontWeight', 'bold');
    end
    
    % --- 4. 动画主循环 (3D) ---
    time_step = 1.0; 
    pause_duration = time_step / PLAYBACK_SPEED; 
    h_title = title(ax, sprintf('3D 清扫模拟 (K=%d) | 时间: 0 / %.0f 秒', optimal_k, max_time_k));
    for time_t = 0 : time_step : ceil(max_time_k)
        for i = 1:optimal_k
            if isempty(timelines{i}), continue; end
            timeline_i = timelines{i};
            current_x = interp1(timeline_i.Time, timeline_i.X, time_t, 'linear', 'extrap');
            current_y = interp1(timeline_i.Time, timeline_i.Y, time_t, 'linear', 'extrap');
            current_z = interp1(timeline_i.Time, timeline_i.Z, time_t, 'linear', 'extrap');
            idx = find(timeline_i.Time <= time_t, 1, 'last');
            if isempty(idx), idx = 1; end
            current_status = timeline_i.Status{idx};
            if time_t >= team_total_times(i)
                current_x = timeline_i.X(end);
                current_y = timeline_i.Y(end);
                current_z = timeline_i.Z(end);
                current_status = 'Finished';
            end
            set(team_handles(i), 'XData', current_x, 'YData', current_y, 'ZData', current_z);
            set(team_text_handles(i), 'Position', [current_x, current_y, current_z + 2]);
            set(team_text_handles(i), 'String', sprintf('Team %d (%s)', i, current_status));
        end
        set(h_title, 'String', sprintf('3D 清扫模拟 (K=%d) | 时间: %d / %.0f 秒', optimal_k, time_t, max_time_k));
        pause(pause_duration);
    end
    
    set(h_title, 'String', sprintf('3D 清扫模拟 (K=%d) | 完成! | 总时间: %.2f 秒', optimal_k, max_time_k));
    fprintf('动画生成完毕。\n');
end