% --- build_grid_from_excel.m ---
% (Req4 辅助 v2.3 - 修复了"base_sweep_time"字段缺失的 Bug)
function [env_map, fire_map, smoke_map, tasks_grid, exits_grid] = ...
    build_grid_from_excel(excelFile, scale)

    % --- 1. 读取 Excel 数据 ---
    nodesTable = readtable(excelFile, 'Sheet', 'nodes');
    connTable = readtable(excelFile, 'Sheet', 'connections', 'ReadRowNames', false);
    roomTypeTable = readtable(excelFile, 'Sheet', 'room_types'); %
    nodes_struct = table2struct(nodesTable);
    idMap = containers.Map({nodes_struct.id}, 1:length(nodes_struct));
    
    % --- 2. 坐标归一化 (v2.1 修复) ---
    all_x = [nodes_struct.x]; all_y = [nodes_struct.y];
    min_x = min(all_x); max_x = max(all_x);
    min_y = min(all_y); max_y = max(all_y);
    max_z = max([nodes_struct.floor]);
    GRID_PADDING = 2; 

    W_grid = round((max_x - min_x) * scale) + 1 + (2 * GRID_PADDING);
    H_grid = round((max_y - min_y) * scale) + 1 + (2 * GRID_PADDING);
    Z_grid = max_z;
    
    env_map = ones(H_grid, W_grid, Z_grid); 
    fire_map = zeros(H_grid, W_grid, Z_grid);
    smoke_map = zeros(H_grid, W_grid, Z_grid);
    
    nodes_grid = [];
    tasks_grid = [];
    exits_grid = [];
    
    grid_pos_map = containers.Map('KeyType', 'char', 'ValueType', 'any');
    
    % (为 room_types 创建一个 Map, 以提高查找速度)
    roomMap = containers.Map(roomTypeTable.type_name, roomTypeTable.t_sweep_base);
    DEFAULT_SWEEP_TIME = 30; % (如果找不到, 默认 30s)

    % --- 3. 栅格化节点 ---
    fprintf('   (正在栅格化 %d 个节点...)\n', length(nodes_struct));
    for i = 1:length(nodes_struct)
        node = nodes_struct(i);
        
        x_grid = round((node.x - min_x) * scale) + 1 + GRID_PADDING;
        y_grid = round((node.y - min_y) * scale) + 1 + GRID_PADDING;
        z_grid = node.floor;
        pos_grid = [y_grid, x_grid, z_grid];
        
        grid_pos_map(node.id) = pos_grid;
        
        node_type_str = node.type;
        if iscell(node_type_str), node_type_str = node_type_str{1}; end
        
        node_state = 0; % (Junction/Stair)
        if strcmp(node_type_str, 'room')
            node_state = 2; % (Room)
            
            room_type_str = node.room_type;
            if iscell(room_type_str), room_type_str = room_type_str{1}; end
            
            % ==================================================================
            %   !!! 关键 Bug 修复: 确保 .base_sweep_time 总是被赋值 !!!
            % ==================================================================
            if ~isempty(room_type_str) && isKey(roomMap, room_type_str)
                task_sweep_time = roomMap(room_type_str);
            else
                % (在 room_types 中未找到, 使用默认值)
                fprintf('警告: 房间类型 "%s" (节点 %s) 在 room_types 中未定义。使用默认清扫时间。\n', room_type_str, node.id);
                task_sweep_time = DEFAULT_SWEEP_TIME;
            end
            
            task.id = node.id;
            task.pos = pos_grid;
            task.base_sweep_time = task_sweep_time; % (现在此字段【总是】存在)
            tasks_grid = [tasks_grid; task];
            % ==================================================================
            
        elseif strcmp(node_type_str, 'exit')
            node_state = 4; % (Exit)
            exit.id = node.id;
            exit.pos = pos_grid;
            exits_grid = [exits_grid; exit];
        end
        
        node_grid.id = node.id;
        node_grid.pos = pos_grid;
        node_grid.type = node_type_str;
        nodes_grid = [nodes_grid; node_grid];
        
        env_map(y_grid, x_grid, z_grid) = node_state;
        if node.rho_od > 0.4, fire_map(y_grid, x_grid, z_grid) = 1; end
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