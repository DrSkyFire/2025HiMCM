% --- run_dynamic_simulation.m ---
% (Req4 仿真 v2.5 - 修复了"plot 句柄数目不匹配"的崩溃)
function [t_finish, log] = run_dynamic_simulation(env_map, fire_map, smoke_map, ...
    agents, T_max, V_hall_base, P_SPREAD, SMOKE_DIFFUSION, exits_grid, enable_visualization)
    
    log = cell(T_max, 1);
    num_agents = length(agents);
    t_finish = Inf;

    % ==================================================================
    %   可视化设置 (已修改)
    % ==================================================================
    if enable_visualization
        fprintf('   (可视化已开启)\n');
        figure('WindowState', 'maximized', 'Color', 'w');
        num_floors = size(env_map, 3);
        ax = gobjects(num_floors, 1);
        h_smoke = gobjects(num_floors, 1);
        
        % (*** 关键修复 1: h_fire 现在是一个 cell 数组 ***)
        % (因为它在每帧的点数都会变化)
        h_fire_handles = cell(num_floors, 1);
        
        t_layout = tiledlayout(num_floors, 1, 'TileSpacing', 'compact');
        
        for f = 1:num_floors
            ax(f) = nexttile(t_layout);
            
            % 1. 绘制纯色背景
            [H, W] = size(env_map(:,:,f));
            bg = ones(H, W, 3); % (白色地板)
            bg(env_map(:,:,f) == 1) = 0.5; % (灰色墙壁)
            imshow(bg);
            
            hold on;
            
            % 2. 叠加烟雾 (使用 'hot' colormap, 半透明)
            h_smoke(f) = imagesc(smoke_map(:,:,f), 'AlphaData', 0.4);
            colormap(ax(f), 'hot'); 
            clim(ax(f), [0 1]); 
            
            % 3. 叠加火 (初始帧)
            [fire_y, fire_x] = find(fire_map(:,:,f) == 1);
            h_fire_handles{f} = plot(ax(f), fire_x, fire_y, 'rs', ...
                'MarkerFaceColor', 'r', 'MarkerSize', 8, 'LineStyle', 'none');
            
            set(ax(f), 'YDir', 'normal');
            axis equal;
            title(sprintf('Floor %d', f));
        end
        
        team_colors = lines(length(agents));
        h_agents = gobjects(length(agents), 1);
        for k = 1:length(agents)
            pos = agents(k).pos;
            h_agents(k) = plot(ax(pos(3)), pos(2), pos(1), 'o', ...
                'MarkerFaceColor', team_colors(k,:), 'MarkerSize', 10, 'LineWidth', 2, 'MarkerEdgeColor', 'k');
        end
        h_title = title(t_layout, '动态仿真 | 时间: 0s');
    end
    % ==================================================================
    
    % --- 主循环 (t = 1:T_max) ---
    for t = 1:T_max
        
        [fire_map, smoke_map] = update_environment_CA(fire_map, smoke_map, env_map, P_SPREAD, SMOKE_DIFFUSION);
        agents = update_agents_ABS(agents, fire_map, smoke_map, env_map, V_hall_base, t, exits_grid);
        
        log{t} = agents;
        
        % ... (检查是否 all_finished, 此处省略) ...
        all_finished = true;
        for k = 1:num_agents
            if ~strcmp(agents(k).state, 'FINISHED')
                all_finished = false;
                break;
            end
        end
        if all_finished
            t_finish = t;
            fprintf('--- 仿真在 t=%d 秒时完成 ---\n', t);
            break;
        end
        
        % --- 可视化更新 ---
        if enable_visualization && mod(t, 5) == 0 
            for f = 1:num_floors
                % (只更新动态层: 烟雾和火)
                set(h_smoke(f), 'CData', smoke_map(:,:,f));
                
                % ==================================================================
                %   !!! 关键 Bug 修复 2: Delete 和 Re-plot !!!
                % ==================================================================
                delete(h_fire_handles{f}); % (1. 删除旧的火)
                
                [fire_y, fire_x] = find(fire_map(:,:,f) == 1); % (2. 找到新的火)
                
                h_fire_handles{f} = plot(ax(f), fire_x, fire_y, 'rs', ... % (3. 重新绘制)
                    'MarkerFaceColor', 'r', 'MarkerSize', 8, 'LineStyle', 'none');
                % ==================================================================
            end
            
            for k = 1:length(agents)
                pos = agents(k).pos;
                if get(h_agents(k), 'Parent') ~= ax(pos(3))
                    set(h_agents(k), 'Parent', ax(pos(3)));
                end
                set(h_agents(k), 'XData', pos(2), 'YData', pos(1));
            end
            
            set(h_title, 'String', sprintf('动态仿真 | 时间: %ds', t));
            drawnow;
            pause(0.01); 
        end
    end
    
    if isinf(t_finish)
        fprintf('--- 仿真超时 (T_max = %d) ---\n', T_max);
    end
end