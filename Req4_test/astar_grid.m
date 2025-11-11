% --- astar_grid.m ---
% (Req4 求解器 v2.1 - 真正可运行的 Dijkstra 寻路算法)
% (使用 Base MATLAB, 不依赖工具箱)
function [path] = astar_grid(cost_map, start_pos, end_pos)

    [H, W, Z] = size(cost_map);
    
    % (Dijkstra 算法的数据结构)
    % 1. 距离图
    dist = ones(H, W, Z) * Inf;
    % 2. 访问图
    visited = false(H, W, Z);
    % 3. 父节点图 (用于回溯路径)
    parent = zeros(H, W, Z, 3);
    
    % (设置起点)
    dist(start_pos(1), start_pos(2), start_pos(3)) = 0;
    
    % (6 个邻居的相对坐标 [dy, dx, dz])
    neighbors = [-1, 0, 0; 1, 0, 0; 0, -1, 0; 0, 1, 0; 0, 0, -1; 0, 0, 1];
    
    % ==================================================================
    %   Dijkstra 主循环 (O(V^2) - 计算量大)
    % ==================================================================
    for iter = 1:(H*W*Z) 
        
        % --- 1. 找到开放列表中距离最小的节点 'u' ---
        % (这是 Base MATLAB 中最慢的部分, 因为没有优先队列)
        min_dist = Inf;
        u_pos = [];
        
        for z = 1:Z
            for y = 1:H
                for x = 1:W
                    if ~visited(y, x, z) && dist(y, x, z) < min_dist
                        min_dist = dist(y, x, z);
                        u_pos = [y, x, z];
                    end
                end
            end
        end
        
        % --- 2. 检查停止条件 ---
        if isempty(u_pos) || all(u_pos == end_pos) || isinf(min_dist)
            break; % (已找到路径, 或无解)
        end
        
        visited(u_pos(1), u_pos(2), u_pos(3)) = true;
        
        % --- 3. 检查 6 个邻居 'v' ---
        for n = 1:6
            v_pos = u_pos + neighbors(n, :);
            
            % (检查边界)
            if all(v_pos >= 1) && v_pos(1)<=H && v_pos(2)<=W && v_pos(3)<=Z
                
                % (检查是否访问过 或 是否是墙/成本无限)
                if ~visited(v_pos(1), v_pos(2), v_pos(3)) && ~isinf(cost_map(v_pos(1), v_pos(2), v_pos(3)))
                    
                    % (Dijkstra 更新)
                    new_dist = dist(u_pos(1), u_pos(2), u_pos(3)) ...
                             + cost_map(v_pos(1), v_pos(2), v_pos(3));
                    
                    if new_dist < dist(v_pos(1), v_pos(2), v_pos(3))
                        dist(v_pos(1), v_pos(2), v_pos(3)) = new_dist;
                        parent(v_pos(1), v_pos(2), v_pos(3), :) = u_pos;
                    end
                end
            end
        end
    end
    
    % --- 4. 回溯路径 ---
    path = [];
    if isinf(dist(end_pos(1), end_pos(2), end_pos(3)))
        return; % (未找到路径, 返回空)
    end
    
    curr_pos = end_pos;
    path = curr_pos;
    
    while any(curr_pos ~= start_pos)
        parent_pos = squeeze(parent(curr_pos(1), curr_pos(2), curr_pos(3), :))';
        if all(parent_pos == 0), break; end 
        path = [parent_pos; path];
        curr_pos = parent_pos;
    end
end