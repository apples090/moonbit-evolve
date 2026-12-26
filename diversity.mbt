///|
/// 种群多样性统计：多样性过低说明种群早熟收敛、
/// 基因库枯竭，需要加大变异或引入迁移。

///|
pub(all) struct DiversityStats {
  unique_ratio : Double // 唯一表达式占比 [0,1]
  mean_depth : Double
  mean_size : Double
  error_spread : Double // 误差标准差
}

///|
pub fn diversity_stats(pop : Array[Individual]) -> DiversityStats {
  if pop.length() == 0 {
    { unique_ratio: 0.0, mean_depth: 0.0, mean_size: 0.0, error_spread: 0.0, }
  } else {
    let seen : Array[String] = []
    let mut depth_sum = 0.0
    let mut size_sum = 0.0
    let mut error_sum = 0.0
    for ind in pop {
      let key = expr_to_string(ind.expr)
      if !seen.contains(key) {
        seen.push(key)
      }
      depth_sum = depth_sum + depth(ind.expr).to_double()
      size_sum = size_sum + size(ind.expr).to_double()
      error_sum = error_sum + ind.error
    }
    let n = pop.length().to_double()
    let mean_error = error_sum / n
    let mut var_sum = 0.0
    for ind in pop {
      let d = ind.error - mean_error
      var_sum = var_sum + d * d
    }
    {
      unique_ratio: seen.length().to_double() / n,
      mean_depth: depth_sum / n,
      mean_size: size_sum / n,
      error_spread: (var_sum / n).sqrt(),
    }
  }
}
