///|
/// 配置参数校验：参数不合法时给出明确的问题列表，
/// 而不是在进化中途崩溃或静默产生怪结果。

///|
pub fn validate_config(config : Config) -> Array[String] {
  let problems : Array[String] = []
  if config.population < 2 {
    problems.push("population 至少为 2")
  }
  if config.generations < 1 {
    problems.push("generations 至少为 1")
  }
  if config.tournament < 1 || config.tournament > config.population {
    problems.push("tournament 须在 1..population 之间")
  }
  if config.crossover_rate < 0.0 || config.crossover_rate > 1.0 {
    problems.push("crossover_rate 须在 [0,1] 之间")
  }
  if config.mutation_rate < 0.0 || config.mutation_rate > 1.0 {
    problems.push("mutation_rate 须在 [0,1] 之间")
  }
  if config.max_depth < 1 {
    problems.push("max_depth 至少为 1")
  }
  if config.elite < 0 || config.elite >= config.population {
    problems.push("elite 须小于 population")
  }
  problems
}

///|
/// 带校验的进化入口：配置或样本不合法时返回问题列表，
/// 合法时返回逐代报告。Left=问题，Right=报告。
pub fn evolve_checked(
  config : Config,
  samples : Array[(Double, Double)],
) -> Result[Array[GenerationReport], Array[String]] {
  let problems = validate_config(config)
  if samples.length() == 0 {
    problems.push("样本不能为空")
  }
  if problems.length() > 0 {
    Err(problems)
  } else {
    Ok(evolve(config, samples))
  }
}
