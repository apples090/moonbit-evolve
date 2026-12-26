///|
/// 岛屿模型：多个子种群（岛屿）独立进化，每隔若干代
/// 把各岛最优个体迁移到相邻岛屿，兼顾探索与利用，
/// 缓解单一种群早熟收敛。

///|
fn island_step(
  config : Config,
  samples : Array[(Double, Double)],
  pop : Array[Individual],
  rng : Rng,
) -> Array[Individual] {
  sort_by_error(pop)
  let next : Array[Individual] = []
  for i = 0; i < config.elite && i < pop.length(); i = i + 1 {
    next.push(pop[i])
  }
  while next.length() < config.population {
    let p1 = tournament_select(pop, rng, config.tournament)
    let mut child = if rng.chance(config.crossover_rate) {
      crossover(rng, p1, tournament_select(pop, rng, config.tournament))
    } else {
      p1
    }
    if rng.chance(config.mutation_rate) {
      child = mutate(rng, child)
    }
    if depth(child) > config.max_depth + 3 {
      child = mutate(rng, p1)
    }
    next.push({ expr: child, error: error_of(child, samples), })
  }
  next
}

///|
/// islands 个岛屿并行进化，migration_interval 代迁移一次：
/// 每岛最优个体复制到下一岛，替换其最差个体。
/// 返回全局最优个体的逐代报告（按迁移轮次记录）。
pub fn evolve_islands(
  config : Config,
  samples : Array[(Double, Double)],
  islands : Int32,
  migration_interval : Int32,
) -> Array[GenerationReport] {
  let island_count = if islands < 1 { 1 } else { islands }
  let interval = if migration_interval < 1 { 1 } else { migration_interval }
  let rngs : Array[Rng] = []
  let pops : Array[Array[Individual]] = []
  for i = 0; i < island_count; i = i + 1 {
    let rng = Rng::new(config.seed + i * 7919)
    rngs.push(rng)
    let pop : Array[Individual] = []
    for _j = 0; _j < config.population; _j = _j + 1 {
      let e = random_expr(rng, config.max_depth)
      pop.push({ expr: e, error: error_of(e, samples), })
    }
    pops.push(pop)
  }
  let reports : Array[GenerationReport] = []
  for gen = 0; gen < config.generations; gen = gen + 1 {
    for i = 0; i < island_count; i = i + 1 {
      pops[i] = island_step(config, samples, pops[i], rngs[i])
    }
    // 迁移：环形把每岛最优送到下一岛
    if (gen + 1) % interval == 0 && island_count > 1 {
      let bests : Array[Individual] = []
      for i = 0; i < island_count; i = i + 1 {
        sort_by_error(pops[i])
        bests.push(pops[i][0])
      }
      for i = 0; i < island_count; i = i + 1 {
        let target = pops[(i + 1) % island_count]
        sort_by_error(target)
        target[target.length() - 1] = bests[i]
      }
    }
    // 记录全局最优
    let mut global_best = pops[0][0]
    let mut mean = 0.0
    let mut count = 0
    for i = 0; i < island_count; i = i + 1 {
      for ind in pops[i] {
        mean = mean + ind.error
        count = count + 1
        if ind.error < global_best.error {
          global_best = ind
        }
      }
    }
    reports.push({
      generation: gen,
      best: global_best.expr,
      best_error: global_best.error,
      mean_error: mean / count.to_double(),
    })
    if global_best.error < 0.001 {
      break
    }
  }
  reports
}
