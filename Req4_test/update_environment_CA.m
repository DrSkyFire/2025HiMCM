% --- update_environment_CA.m ---
% (Req4 CA v2.2 - 修复了火灾和【烟雾】扩散逻辑)
function [fire_map_new, smoke_map_new] = update_environment_CA(fire_map, smoke_map, env_map, P_SPREAD, SMOKE_DIFFUSION)
    
    [H, W, Z] = size(fire_map);
    fire_map_new = fire_map;
    smoke_map_new = smoke_map;
    
    neighbors = [-1, 0; 1, 0; 0, -1; 0, 1];
    
    for z = 1:Z
        for y = 2:(H-1)
            for x = 2:(W-1)
                
                % --- 规则 1: 火灾蔓延 (已修复) ---
                if fire_map(y, x, z) == 0 && env_map(y, x, z) ~= 1 % (可燃物 或 空地)
                    for n = 1:4
                        ny = y+neighbors(n,1); nx = x+neighbors(n,2);
                        if ny > 0 && ny <= H && nx > 0 && nx <= W
                            if fire_map(ny, nx, z) == 1 && rand() < P_SPREAD
                                fire_map_new(y, x, z) = 1; % (点燃)
                                break;
                            end
                        end
                    end
                end
                
                % ==================================================================
                %   !!! 关键 Bug 修复: 烟雾扩散逻辑 !!!
                %   旧逻辑(错误): (avg - diffusion)
                %   新逻辑(正确): (avg * diffusion) + (self * (1-diffusion))
                % ==================================================================
                if fire_map(y, x, z) == 1
                    smoke_map_new(y, x, z) = 1.0;% 火源 = 最大烟雾 [cite: 970-1015, 1009-1115]
                elseif env_map(y, x, z) ~= 1 % (不是墙)
                    
                    smoke_sum_neighbors = 0; 
                    neighbor_count = 0;
                    
                    for n = 1:4
                        ny = y+neighbors(n,1); nx = x+neighbors(n,2);
                        if ny > 0 && ny <= H && nx > 0 && nx <= W
                            if env_map(ny, nx, z) ~= 1 % (邻居不是墙)
                                smoke_sum_neighbors = smoke_sum_neighbors + smoke_map(ny, nx, z);
                                neighbor_count = neighbor_count + 1;
                            end
                        end
                    end
                    
                    avg_neighbor_smoke = 0;
                    if neighbor_count > 0
                        avg_neighbor_smoke = smoke_sum_neighbors / neighbor_count;
                    end
                    
                    % (新值 = 旧值的 (1-D) + 邻居的 (D))
                    smoke_map_new(y, x, z) = (smoke_map(y, x, z) * (1.0 - SMOKE_DIFFUSION)) + ...
                                              (avg_neighbor_smoke * SMOKE_DIFFUSION);
                end
                % ==================================================================
            end
        end
    end
end