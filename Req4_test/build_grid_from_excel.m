% --- build_grid_from_excel.m ---
% (Req4 辅助 v2.1 - 修复了"负索引"崩溃 Bug)
function [env_map, fire_map, smoke_map, tasks_grid, exits_grid] = ...
    build_grid_from_excel(excelFile, scale)

    % --- 1. 读取 Excel 数据 ---
    nodesTable = readtable(excelFile, 'Sheet', 'nodes');
    connTable = readtable(excelFile, 'Sheet', 'connections', 'ReadRowNames', false);
    roomTypeTable = readtable(excelFile, 'Sheet', 'room_types', 'ReadRowNames', false);
    nodes = table2struct(nodesTable);
    idMap = containers.Map({nodes.id}, 1:length(nodes));
    
    % --- 2. [新] 坐标归一化 ---
    all_x = [nodes.x];
    all_y = [nodes.y];
    min_x = min(all_x);
    max_x = max(all_x);
    min_y = min(all_y);
    max_y = max(all_y);
    max_z = max([nodes.floor]);
    
    GRID_PADDING = 2; % (在地图周围留出 2 格的边距)

    % (计算新的、安全的网格尺寸)
    W_grid = round((max_x - min_x) * scale) + 1 + (2 * GRID_PADDING);
    H_grid = round((max_y - min_y) * scale) + 1 + (2 * GRID_PADDING);
    Z_grid = max_z;
    
    % (env_map: 0=空地, 1=墙, 2=可燃物/房间)
    env_map = ones(H_grid, W_grid, Z_grid); % (1. 默认都是墙)
    fire_map = zeros(H_grid, W_grid, Z_grid);
    smoke_map = zeros(H_grid, W_grid, Z_grid);
    
    tasks_grid = [];
    exits_grid = [];
    
    % (创建一个 Map 来存储栅格化后的坐标, 以便连接)
    grid_pos_map = containers.Map('KeyType', 'char', 'ValueType', 'any');

    % --- 3. 栅格化节点 (Rooms, Exits, Junctions) ---
    fprintf('   (正在栅格化 %d 个节点...)\n', length(nodes));
    for i = 1:length(nodes)
        node = nodes(i);
        
        % ==================================================================
        %   !!! 关键 Bug 修复: 坐标归一化 !!!
        % ==================================================================
        x_grid = round((node.x - min_x) * scale) + 1 + GRID_PADDING;
        y_grid = round((node.y - min_y) * scale) + 1 + GRID_PADDING;
        z_grid = node.floor;
        
        pos_grid = [y_grid, x_grid, z_grid];
        grid_pos_map(node.id) = pos_grid;
        
        % (检查类型)
        node_type_str = node.type;
        if iscell(node_type_str), node_type_str = node_type_str{1}; end
        
        node_state = 0; % (0=空地/Junction/Stair)
        if strcmp(node_type_str, 'room')
            node_state = 2; % (2=可燃物/房间)
            
            room_type_str = node.room_type;
            if iscell(room_type_str), room_type_str = room_type_str{1}; end
            
            roomData = roomTypeTable(strcmp(string(roomTypeTable.type_name), room_type_str), :);
            
            task.id = node.id;
            task.pos = pos_grid;
            task.base_sweep_time = roomData.t_sweep_base;
            tasks_grid = [tasks_grid; task];
            
        elseif strcmp(node_type_str, 'exit')
            node_state = 4; % (4=出口)
            exit.id = node.id;
            exit.pos = pos_grid;
            exits_grid = [exits_grid; exit];
        end
        
        % (这是之前崩溃的行, 现在 y_grid 和 x_grid 保证是正整数)
        env_map(y_grid, x_grid, z_grid) = node_state;
        
        % (设置火源)
        if node.rho_od > 0.4 
            fire_map(y_grid, x_grid, z_grid) = 1;
        end
    end
    
    % --- 4. 栅格化连接 (走廊/楼梯) ---
    fprintf('   (正在栅格化 %d 条连接...)\n', height(connTable));
    for k = 1:height(connTable)
        row = connTable(k, :);
        if isempty(row.node_A_id) || (iscell(row.node_A_id) && isempty(row.node_A_id{1}))
            continue; 
        end
        
        id_A_str = row.node_A_id{1};
        id_B_str = row.node_B_id{1};
        
        n1_pos = grid_pos_map(id_A_str); % (获取栅格化坐标)
        n2_pos = grid_pos_map(id_B_str);
        
        % (使用简化的"画线"算法, Bresenham 的简化版)
        current_pos = n1_pos;
        while any(current_pos ~= n2_pos)
            diff = n2_pos - current_pos;
            [~, max_dim] = max(abs(diff));
            move = sign(diff(max_dim));
            current_pos(max_dim) = current_pos(max_dim) + move;
            
            if env_map(current_pos(1), current_pos(2), current_pos(3)) == 1 % (如果是墙)
                env_map(current_pos(1), current_pos(2), current_pos(3)) = 0; % (将其变为空地/走廊)
            end
        end
    end
end