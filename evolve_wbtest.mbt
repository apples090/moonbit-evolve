///|
test "eval computes arithmetic and protected division" {
  // (x * x) + x + 1 at x = 2 => 7
  let e = Add(Add(Mul(Var, Var), Var), Const(1.0))
  assert_eq(eval(e, 2.0), 7.0)
  assert_eq(eval(e, 0.0), 1.0)
  // protected division: x / 0 => 1, never crashes
  assert_eq(eval(Div(Var, Const(0.0)), 5.0), 1.0)
  assert_eq(eval(Sub(Var, Const(1.0)), 3.0), 2.0)
}

///|
test "size and depth" {
  let e = Add(Mul(Var, Var), Const(1.0))
  assert_eq(size(e), 5)
  assert_eq(depth(e), 3)
  assert_eq(size(Var), 1)
}

///|
test "expr_to_string renders readable formula" {
  let e = Add(Mul(Var, Var), Const(1.0))
  assert_eq(expr_to_string(e), "((x * x) + 1)")
}

///|
test "rng is reproducible with same seed" {
  let a = Rng::new(42)
  let b = Rng::new(42)
  for _i = 0; _i < 10; _i = _i + 1 {
    assert_eq(a.next_int(1000), b.next_int(1000))
  }
  let c = Rng::new(7)
  let v = c.next_double()
  assert_true(v >= 0.0 && v < 1.0)
}

///|
test "random_expr respects depth bound and is evaluable" {
  let rng = Rng::new(123)
  for _i = 0; _i < 50; _i = _i + 1 {
    let e = random_expr(rng, 4)
    assert_true(depth(e) <= 4)
    let y = eval(e, 1.5)
    assert_true(y == y) // not NaN
  }
}

///|
test "error_of is near zero for the true formula" {
  let truth = Add(Add(Mul(Var, Var), Var), Const(1.0))
  let err = error_of(truth, target_samples())
  assert_true(err < 0.001)
  // a wrong formula has clearly larger error
  assert_true(error_of(Var, target_samples()) > 1.0)
}

///|
test "crossover and mutate produce evaluable expressions" {
  let rng = Rng::new(99)
  let a = Add(Mul(Var, Var), Const(1.0))
  let b = Sub(Var, Const(2.0))
  for _i = 0; _i < 20; _i = _i + 1 {
    let child = crossover(rng, a, b)
    assert_true(size(child) >= 1)
    let y = eval(child, 0.5)
    assert_true(y == y)
    let mutant = mutate(rng, a)
    let z = eval(mutant, 0.5)
    assert_true(z == z)
  }
}

///|
test "tournament_select picks from population" {
  let rng = Rng::new(5)
  let pop : Array[Individual] = [
    { expr: Var, error: 10.0, },
    { expr: Const(1.0), error: 0.5, },
    { expr: Const(2.0), error: 3.0, },
  ]
  // with k = population size repeated, the best should win often;
  // at minimum the result is always a member expression
  let picked = tournament_select(pop, rng, 3)
  assert_true(size(picked) >= 1)
}

///|
test "evolution improves fitness over generations" {
  let config = { ..default_config(), population: 200, generations: 40, }
  let reports = evolve(config, target_samples())
  assert_true(reports.length() >= 2)
  let first = reports[0]
  let last = reports[reports.length() - 1]
  // best error strictly improves (elite preservation makes it monotonic)
  assert_true(last.best_error < first.best_error)
  assert_true(last.best_error < 0.05)
  // monotonic non-increasing best error thanks to elite preservation
  for i = 1; i < reports.length(); i = i + 1 {
    assert_true(reports[i].best_error <= reports[i - 1].best_error)
  }
}

///|
test "sin and cos nodes evaluate and render" {
  assert_true(abs_d(eval(Sin(Const(0.0)), 0.0)) < 0.000001)
  assert_true(abs_d(eval(Cos(Const(0.0)), 0.0) - 1.0) < 0.000001)
  assert_eq(expr_to_string(Sin(Var)), "sin(x)")
  assert_eq(size(Cos(Var)), 2)
  assert_eq(depth(Sin(Mul(Var, Var))), 3)
}

///|
test "simplify removes redundancy and folds constants" {
  assert_true(simplify(Sub(Var, Var)) == Const(0.0))
  assert_true(simplify(Mul(Var, Const(1.0))) == Var)
  assert_true(simplify(Add(Const(1.0), Const(2.0))) == Const(3.0))
  assert_true(simplify(Mul(Const(0.0), Sin(Var))) == Const(0.0))
  // semantics preserved on samples
  let e = Add(Mul(Var, Const(1.0)), Sub(Var, Var))
  assert_eq(eval(simplify(e), 2.5), eval(e, 2.5))
}

///|
test "parse_csv_samples skips header comments and bad rows" {
  let text = "x,y\n# comment\n0,1\n1, 3\nbad,row\n2,7\n"
  let samples = parse_csv_samples(text)
  assert_eq(samples.length(), 3)
  assert_eq(samples[1].0, 1.0)
  assert_eq(samples[2].1, 7.0)
  assert_eq(parse_csv_samples("").length(), 0)
}

///|
test "report_to_json exports generations and best" {
  let reports : Array[GenerationReport] = [
    { generation: 0, best: Var, best_error: 2.0, mean_error: 5.0, },
    {
      generation: 1,
      best: Add(Var, Const(1.0)),
      best_error: 0.5,
      mean_error: 2.0,
    },
  ]
  let json = report_to_json(reports)
  assert_true(json.contains("\"generation\":1"))
  assert_true(json.contains("(x + 1)"))
  assert_true(best_to_json(reports).contains("\"generations\":2"))
  assert_eq(best_to_json([]), "{\"formula\":null}")
}

///|
test "validate_config catches bad parameters" {
  assert_eq(validate_config(default_config()).length(), 0)
  let bad = { ..default_config(), population: 1, mutation_rate: 2.0, }
  assert_true(validate_config(bad).length() >= 2)
  match evolve_checked(default_config(), []) {
    Err(problems) => assert_true(problems.length() >= 1)
    Ok(_) => assert_true(false)
  }
  match
    evolve_checked(
      { ..default_config(), population: 20, generations: 3, },
      target_samples(),
    ) {
    Ok(reports) => assert_true(reports.length() >= 1)
    Err(_) => assert_true(false)
  }
}

///|
test "diversity_stats measures uniqueness and depth" {
  let pop : Array[Individual] = [
    { expr: Var, error: 1.0, },
    { expr: Var, error: 1.0, },
    { expr: Add(Var, Const(1.0)), error: 3.0, },
    { expr: Sin(Var), error: 5.0, },
  ]
  let stats = diversity_stats(pop)
  assert_eq(stats.unique_ratio, 0.75)
  assert_true(stats.mean_depth > 1.0)
  assert_true(stats.error_spread > 0.0)
  assert_eq(diversity_stats([]).unique_ratio, 0.0)
}

///|
test "island model evolves with migration" {
  let config = { ..default_config(), population: 60, generations: 30, }
  let reports = evolve_islands(config, target_samples(), 3, 5)
  assert_true(reports.length() >= 2)
  let last = reports[reports.length() - 1]
  assert_true(last.best_error < reports[0].best_error)
  assert_true(last.best_error < 0.05)
}

///|
test "edge cases: extreme values stay finite" {
  // protected division near zero, deep nesting, large x
  let e = Div(Var, Sub(Var, Var))
  assert_eq(eval(e, 100.0), 1.0)
  let deep = Sin(Cos(Sin(Cos(Var))))
  let y = eval(deep, 1000.0)
  assert_true(y == y && abs_d(y) <= 1.0)
  // error cap: exploding formula gets capped, not inf/nan
  let boom = Mul(Mul(Var, Var), Mul(Var, Var))
  let err = error_of(boom, [(100.0, 0.0)])
  assert_true(err == err && err <= 1000001.0)
}

///|
test "edge cases: rng bounds and seed normalization" {
  let rng = Rng::new(0)
  for _i = 0; _i < 100; _i = _i + 1 {
    let v = rng.next_int(7)
    assert_true(v >= 0 && v < 7)
  }
  let neg = Rng::new(-5)
  assert_true(neg.next_double() >= 0.0)
}

///|
test "edge cases: simplify is idempotent" {
  let rng = Rng::new(2026)
  for _i = 0; _i < 50; _i = _i + 1 {
    let e = random_expr(rng, 4)
    let once = simplify(e)
    assert_true(simplify(once) == once)
    assert_true(size(once) <= size(e))
  }
}
