function [gBestScore, gBest, cg_curve] = ICAOA(N, iter, lb, ub, dim, fobj, alpha, beta, gamma, delta, initial_energy, pCR, F_scale, elite_rate)
    
    %% 默认参数处理
    if nargin < 14, elite_rate = 0.1; end       % 精英比例默认10%
    if nargin < 13, F_scale = 0.5; end          % DE缩放因子默认0.5
    if nargin < 12, pCR = 0.9; end             % DE交叉概率默认0.9
    if nargin < 11, initial_energy = 100.0; end
    if nargin < 10, delta = 1e-4; end
    if nargin < 9, gamma = 0.1; end
    if nargin < 8, beta = 0.1; end
    if nargin < 7, alpha = 0.5; end
    
    %% 确保边界是向量
    if isscalar(lb), lb = repmat(lb, 1, dim); end
    if isscalar(ub), ub = repmat(ub, 1, dim); end
    
    %% 预计算常用值
    range = ub - lb;
    nElite = max(1, floor(N * elite_rate));  % 精英个体数量
    
    %% 初始化种群
    pos = lb + range .* rand(N, dim);
    energies = initial_energy * ones(N, 1);
    
    % 批量计算初始适应度
    fitness = zeros(N, 1);
    for i = 1:N
        fitness(i) = fobj(pos(i, :));
    end
    
    % 全局最优初始化
    [gBestScore, best_idx] = min(fitness);
    gBest = pos(best_idx, :);
    cg_curve = zeros(1, iter);
    
    %% 主优化循环
    for t = 1:iter
        % ========== 精英策略1：排序并识别精英个体 ==========
        [sorted_fitness, sort_idx] = sort(fitness);
        elite_idx = sort_idx(1:nElite);          % 精英个体索引
        non_elite_idx = sort_idx(nElite+1:end);  % 非精英个体索引
        
        % 保存精英个体位置和适应度（确保不被破坏）
        elite_pos = pos(elite_idx, :);
        elite_fitness = fitness(elite_idx);
        
        % 保存旧位置和适应度
        old_positions = pos;
        old_fitness = fitness;
        
        % 选择领导者（基于概率，优先从精英中选择）
        if rand < 0.7 && nElite > 0
            % 70%概率从精英中选择领导者
            leader_idx = elite_idx(randi(nElite));
        else
            % 30%概率按适应度轮盘赌选择
            probs = 1 ./ (1 + fitness);
            [~, leader_idx] = max(probs);
        end
        leader_position = pos(leader_idx, :);
        
        % ========== 精英策略2：精英个体局部搜索优化 ==========
        % 对精英个体进行高斯局部搜索，精细 exploitation
        for i = 1:nElite
            idx = elite_idx(i);
            % 自适应高斯扰动：随着迭代减小扰动幅度
            sigma = 0.01 * range * (1 - t/iter);  
            
            % 生成邻域解
            local_candidate = pos(idx, :) + sigma .* randn(1, dim);
            local_candidate = max(min(local_candidate, ub), lb);
            
            % 评估邻域解
            local_fit = fobj(local_candidate);
            
            % 贪婪选择：如果更好则更新
            if local_fit < fitness(idx)
                pos(idx, :) = local_candidate;
                fitness(idx) = local_fit;
                energies(idx) = initial_energy; % 重置能量
            end
        end
        
        % 向量化位置更新（只更新非精英个体）
        n_update = length(non_elite_idx);
        
        if n_update > 0
            % ========== CAOA原始更新机制 ==========
            r = rand(n_update, dim);
            
            pos_to_update = pos(non_elite_idx, :);
            leader_diff = leader_position - pos_to_update;
            caoa_new_pos = pos_to_update + alpha * leader_diff + beta * (1 - 2 * r);
            
            % 边界处理
            caoa_new_pos = max(min(caoa_new_pos, ub), lb);
            
            % ========== DE变异和交叉机制 ==========
            de_new_pos = zeros(n_update, dim);
            
            for i = 1:n_update
                global_idx = non_elite_idx(i);
                
                % ========== 精英策略3：DE变异引入精英指导 ==========
                % 以50%概率使用精英个体作为基向量或差分向量
                if rand < 0.5 && nElite >= 2
                    % 使用两个精英个体作为差分向量
                    elite_r = elite_idx(randperm(nElite, 2));
                    r1 = elite_r(1); r2 = elite_r(2);
                    
                    % 选择第三个随机个体（可以是精英或非精英）
                    candidates = setdiff(1:N, global_idx);
                    r3 = candidates(randi(length(candidates)));
                    
                    % 精英引导的变异：朝向精英学习
                    mutant = pos(r1, :) + F_scale * (pos(r2, :) - pos(r3, :));
                else
                    % 标准DE/rand/1
                    candidates = setdiff(1:N, global_idx);
                    idx = candidates(randperm(length(candidates), 3));
                    r1 = idx(1); r2 = idx(2); r3 = idx(3);
                    mutant = pos(r1, :) + F_scale * (pos(r2, :) - pos(r3, :));
                end
                
                % 边界反射处理
                mutant = reflect_bounds(mutant, lb, ub);
                
                % 二项式交叉（引入精英交叉概率）
                j_rand = randi(dim);
                trial = pos(global_idx, :);
                
                % 精英策略4：自适应交叉概率（精英个体有更高交叉率）
                adaptive_pCR = pCR * (1 + 0.1 * (1 - t/iter));
                
                for j = 1:dim
                    if rand < adaptive_pCR || j == j_rand
                        trial(j) = mutant(j);
                    end
                end
                
                de_new_pos(i, :) = trial;
            end
            
            % ========== 混合策略：CAOA和DE的混合 ==========
            % 动态混合概率：后期更多使用DE
            hybrid_prob = 0.5 + 0.3 * (t/iter);  % 从0.5增加到0.8
            hybrid_mask = rand(n_update, 1) < hybrid_prob;
            
            new_pos = caoa_new_pos;
            new_pos(hybrid_mask, :) = de_new_pos(hybrid_mask, :);
            
            % 批量计算新适应度
            new_fitness = zeros(n_update, 1);
            for i = 1:n_update
                new_fitness(i) = fobj(new_pos(i, :));
            end
            
            % ========== 精英策略5：锦标赛选择 + 贪婪选择 ==========
            % 对比旧解和新解，保留更优的
            improved_mask = new_fitness < old_fitness(non_elite_idx);
            
            % 对于未改进的解，尝试精英引导的反向学习
            worse_mask = ~improved_mask;
            if any(worse_mask)
                worse_idx = find(worse_mask);
                for i = 1:length(worse_idx)
                    idx = worse_idx(i);
                    global_idx = non_elite_idx(idx);
                    
                    % 精英引导的反向学习：朝向精英中心反向
                    elite_center = mean(elite_pos, 1);
                    reverse_pos = 2 * elite_center - pos(global_idx, :);
                    reverse_pos = max(min(reverse_pos, ub), lb);
                    
                    reverse_fit = fobj(reverse_pos);
                    
                    % 与当前解和精英最差比较
                    if reverse_fit < new_fitness(idx)
                        new_pos(idx, :) = reverse_pos;
                        new_fitness(idx) = reverse_fit;
                    elseif reverse_fit < elite_fitness(end)
                        % 如果比最差精英好，替换最差精英
                        new_pos(idx, :) = reverse_pos;
                        new_fitness(idx) = reverse_fit;
                    else
                        % 随机重置但偏向精英区域
                        new_pos(idx, :) = elite_center + 0.1 * range .* randn(1, dim);
                        new_pos(idx, :) = max(min(new_pos(idx, :), ub), lb);
                        new_fitness(idx) = fobj(new_pos(idx, :));
                    end
                end
            end
            
            % 更新非精英个体
            pos(non_elite_idx, :) = new_pos;
            fitness(non_elite_idx) = new_fitness;
        end
        
        % 确保精英个体不被覆盖（双重保险）
        pos(elite_idx, :) = elite_pos;
        fitness(elite_idx) = elite_fitness;
        
        % 向量化能量更新
        distances = sqrt(sum((pos - old_positions).^2, 2));
        energies = energies - gamma * distances;
        
        % 重置精英能量
        energies(elite_idx) = max(energies(elite_idx), initial_energy * 0.5);
        
        % 批量处理能量耗尽的个体
        depleted = energies <= 0;
        depleted(elite_idx) = false;  % 精英不耗尽
        n_depleted = sum(depleted);
        
        if n_depleted > 0
            depleted_idx = find(depleted);
            for i = 1:n_depleted
                idx = depleted_idx(i);
                
                % ========== 精英策略6：能量重生使用精英指导 ==========
                % DE/current-to-best/1 变异，其中best从精英中选择
                best_elite = elite_idx(randi(nElite));
                candidates = setdiff(1:N, idx);
                r_idx = candidates(randperm(length(candidates), 2));
                r1 = r_idx(1); r2 = r_idx(2);
                
                pos(idx, :) = pos(best_elite, :) + F_scale * (pos(r1, :) - pos(r2, :));
                pos(idx, :) = max(min(pos(idx, :), ub), lb);
                
                fitness(idx) = fobj(pos(idx, :));
                energies(idx) = initial_energy;
            end
        end
        
        % ========== 精英策略7：定期精英重组（每10代）==========
        if mod(t, 10) == 0 && nElite >= 2
            % 对精英个体进行重组，生成新的潜在精英
            for i = 1:2:nElite-1
                parent1 = elite_idx(i);
                parent2 = elite_idx(i+1);
                
                % 精英交叉
                offspring = 0.5 * (pos(parent1, :) + pos(parent2, :)) + ...
                          0.1 * range .* (rand(1, dim) - 0.5);
                offspring = max(min(offspring, ub), lb);
                
                offspring_fit = fobj(offspring);
                
                % 如果 offspring 比当前最差精英好，则替换
                if offspring_fit < sorted_fitness(end)
                    replace_idx = sort_idx(end);
                    pos(replace_idx, :) = offspring;
                    fitness(replace_idx) = offspring_fit;
                    energies(replace_idx) = initial_energy;
                end
            end
        end
        
        % 更新全局最优
        [min_fit, min_idx] = min(fitness);
        if min_fit < gBestScore
            gBestScore = min_fit;
            gBest = pos(min_idx, :);
        end
        
        % 记录收敛曲线
        cg_curve(t) = gBestScore;
        
       
    end
end

%% 边界反射处理函数
function x = reflect_bounds(x, lb, ub)
    for j = 1:length(x)
        if x(j) > ub(j)
            x(j) = ub(j) - (x(j) - ub(j));
            x(j) = min(x(j), ub(j));
        elseif x(j) < lb(j)
            x(j) = lb(j) + (lb(j) - x(j));
            x(j) = max(x(j), lb(j));
        end
    end
    x = max(min(x, ub), lb);
end