///|
/// 第二个演示：进化拟合 y = sin(x) + x/2。
/// 有了 sin/cos 函数集后，引擎能自己发现三角公式。
/// 运行：moon run cmd/sin
fn main {
  let samples : Array[(Double, Double)] = []
  for i = 0; i <= 24; i = i + 1 {
    let x = -3.0 + i.to_double() * 0.25
    samples.push((x, @math.sin(x) + x * 0.5))
  }
  let config = { ..@lib.default_config(), population: 200, generations: 60, }
  println("🧬 进化拟合 y = sin(x) + x/2（引擎事先不知道答案）")
  let reports = @lib.evolve_islands(config, samples, 4, 5)
  for r in reports {
    println(
      "第 \{r.generation} 代 | 最优误差 \{r.best_error} | \{@lib.expr_to_string(@lib.simplify(r.best))}",
    )
  }
  let last = reports[reports.length() - 1]
  println(
    "🏁 进化出的公式：y = \{@lib.expr_to_string(@lib.simplify(last.best))}",
  )
  println(@lib.best_to_json(reports))
}
