% --- update_environment_CA.m ---
% (Req4 CA 环境更新规则)
function [fire_map_new, smoke_map_new] = update_environment_CA(fire_map, smoke_map, env_map, P_SPREAD, SMOKE_DIFFUSION)
    
    [H, W, Z] = size(fire_map);
    fire_map_new = fire_map;
    smoke_map_new = smoke_map;
    
    % (定义邻居 [dy, dx])
    neighbors = [-1, 0; 1, 0; 0, -1; 0, 1];
    
    for z = 1:Z
        for y = 2:(H-1)
            for x = 2:(W-1)
                
                % --- 规则 1: 火灾蔓延 ---
                if fire_map(y, x, z) == 0 && env_map(y, x, z) == 2 % (2=可燃物)
                    for n = 1:4
                        if fire_map(y+neighbors(n,1), x+neighbors(n,2), z) == 1 && rand() < P_SPREAD
                            fire_map_new(y, x, z) = 1; % (点燃)
                            break;
                        end
                    end
                end
                
                % --- 规则 2: 烟雾扩散 (平滑/模糊) ---
                if fire_map(y, x, z) == 1
                    smoke_map_new(y, x, z) = 1.0; % 火源 = 最大烟雾 
                elseif env_map(y, x, z) ~= 1 % (不是墙)
                    
                    smoke_sum = smoke_map(y,x,z); % (自己)
                    count = 1;
                    
                    for n = 1:4
                        ny = y+neighbors(n,1);
                        nx = x+neighbors(n,2);
                        if env_map(ny, nx, z) ~= 1 % (邻居不是墙)
                            smoke_sum = smoke_sum + smoke_map(ny, nx, z);
                            count = count + 1;
                        end
                    end
                    % (烟雾是邻居的平均值, 并略微衰减)
                    smoke_map_new(y, x, z) = max(0, (smoke_sum / count) * (1.0 - SMOKE_DIFFUSION));
                end
            end
        end
    end
end