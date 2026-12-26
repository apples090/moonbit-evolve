///|
/// 演示：让程序自己进化出公式 y = x² + x + 1。
/// 没人事先告诉它答案——它只有一群随机表达式和「误差越小越好」这一条规则。
/// 运行：moon run cmd/main
fn main {
  let config = @lib.default_config()
  let samples = @lib.target_samples()
  println("🧬 会自己进化的程序 —— 遗传编程演示")
  println(
    "目标：进化出能拟合 y = x² + x + 1 的表达式（引擎事先不知道答案）",
  )
  println(
    "种群 \{config.population} · 最多 \{config.generations} 代 · 锦标赛选择 · 交叉率 \{config.crossover_rate} · 变异率 \{config.mutation_rate}",
  )
  println("")
  let reports = @lib.evolve(config, samples)
  for r in reports {
    println(
      "第 \{r.generation} 代 | 最优误差 \{r.best_error} | 平均误差 \{r.mean_error} | \{@lib.expr_to_string(r.best)}",
    )
  }
  let last = reports[reports.length() - 1]
  println("")
  println("🏁 进化完成，共 \{reports.length()} 代")
  println("进化出的公式：y = \{@lib.expr_to_string(last.best)}")
  println("最优误差：\{last.best_error}")
  println("验算（x -> 进化公式预测 / 真实值）：")
  for s in samples {
    println("  x = \{s.0} -> \{@lib.eval(last.best, s.0)} / \{s.1}")
  }
}
