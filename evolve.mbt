///|
/// evolve —— 会自己进化的程序（遗传编程引擎）
///
/// 核心思想：不写死公式，而是让一群随机生成的表达式
/// 在「选择—交叉—变异—精英保留」的循环里逐代进化，
/// 自己长出能拟合目标函数的公式。符号回归是默认演示任务
/// （拟合 y = x² + x + 1），但引擎本身与目标函数无关：
/// 只要给出一组 (x, y) 样本，它就能进化出表达式去拟合。

///|
/// 表达式树：变量、常量与四则运算。
/// 除法是「受保护除法」：分母接近 0 时返回 1，
/// 保证任意随机表达式都可求值、不会崩溃——
/// 这是遗传编程能自由探索的前提。
#derive(Eq)
pub enum Expr {
  Var
  Const(Double)
  Add(Expr, Expr)
  Sub(Expr, Expr)
  Mul(Expr, Expr)
  Div(Expr, Expr)
  Sin(Expr)
  Cos(Expr)
}

///|
/// 可复现的伪随机数发生器（Park–Miller 最小标准 LCG）。
/// 同一种子产生同一条进化轨迹，方便演示与测试复现。
pub(all) struct Rng {
  mut state : Int64
}

///|
pub fn Rng::new(seed : Int32) -> Rng {
  let s = seed.to_int64() % 2147483646L
  { state: if s <= 0L { s + 2147483646L } else { s }, }
}

///|
fn Rng::advance(self : Rng) -> Int64 {
  self.state = self.state * 48271L % 2147483647L
  self.state
}

///|
/// 返回 [0, bound) 的整数。
pub fn Rng::next_int(self : Rng, bound : Int32) -> Int32 {
  let v = self.advance()
  (v % bound.to_int64()).to_int()
}

///|
/// 返回 [0, 1) 的浮点数。
pub fn Rng::next_double(self : Rng) -> Double {
  self.advance().to_double() / 2147483647.0
}

///|
/// 以概率 p 返回 true。
pub fn Rng::chance(self : Rng, p : Double) -> Bool {
  self.next_double() < p
}

///|
/// 进化参数。
pub(all) struct Config {
  population : Int32
  generations : Int32
  tournament : Int32
  crossover_rate : Double
  mutation_rate : Double
  max_depth : Int32
  elite : Int32
  seed : Int32
}

///|
pub fn default_config() -> Config {
  {
    population: 120,
    generations: 100,
    tournament: 4,
    crossover_rate: 0.85,
    mutation_rate: 0.25,
    max_depth: 4,
    elite: 2,
    seed: 42,
  }
}

///|
/// 种群个体：表达式 + 其误差（越小越好）。
pub(all) struct Individual {
  expr : Expr
  error : Double
}

///|
/// 每一代的进化报告。
pub(all) struct GenerationReport {
  generation : Int32
  best : Expr
  best_error : Double
  mean_error : Double
}

///|
fn abs_d(v : Double) -> Double {
  if v < 0.0 {
    -v
  } else {
    v
  }
}

///|
/// 对表达式求值。
pub fn eval(expr : Expr, x : Double) -> Double {
  match expr {
    Var => x
    Const(c) => c
    Add(a, b) => eval(a, x) + eval(b, x)
    Sub(a, b) => eval(a, x) - eval(b, x)
    Mul(a, b) => eval(a, x) * eval(b, x)
    Sin(a) => @math.sin(eval(a, x))
    Cos(a) => @math.cos(eval(a, x))
    Div(a, b) => {
      let d = eval(b, x)
      if abs_d(d) < 0.000000001 {
        1.0
      } else {
        eval(a, x) / d
      }
    }
  }
}

///|
/// 表达式节点数（复杂度）。
pub fn size(expr : Expr) -> Int32 {
  match expr {
    Var => 1
    Const(_) => 1
    Add(a, b) => 1 + size(a) + size(b)
    Sub(a, b) => 1 + size(a) + size(b)
    Mul(a, b) => 1 + size(a) + size(b)
    Div(a, b) => 1 + size(a) + size(b)
    Sin(a) => 1 + size(a)
    Cos(a) => 1 + size(a)
  }
}

///|
/// 表达式深度。
pub fn depth(expr : Expr) -> Int32 {
  match expr {
    Var => 1
    Const(_) => 1
    Add(a, b) => 1 + max_i(depth(a), depth(b))
    Sub(a, b) => 1 + max_i(depth(a), depth(b))
    Mul(a, b) => 1 + max_i(depth(a), depth(b))
    Div(a, b) => 1 + max_i(depth(a), depth(b))
    Sin(a) => 1 + depth(a)
    Cos(a) => 1 + depth(a)
  }
}

///|
fn max_i(a : Int32, b : Int32) -> Int32 {
  if a > b {
    a
  } else {
    b
  }
}

///|
/// 把表达式打印成人类可读的公式。
pub fn expr_to_string(expr : Expr) -> String {
  match expr {
    Var => "x"
    Const(c) => format_const(c)
    Add(a, b) => "(\{expr_to_string(a)} + \{expr_to_string(b)})"
    Sub(a, b) => "(\{expr_to_string(a)} - \{expr_to_string(b)})"
    Mul(a, b) => "(\{expr_to_string(a)} * \{expr_to_string(b)})"
    Div(a, b) => "(\{expr_to_string(a)} / \{expr_to_string(b)})"
    Sin(a) => "sin(\{expr_to_string(a)})"
    Cos(a) => "cos(\{expr_to_string(a)})"
  }
}

///|
fn format_const(c : Double) -> String {
  if c == 1.0 {
    "1"
  } else if c == 2.0 {
    "2"
  } else if c == 0.5 {
    "0.5"
  } else if c == -1.0 {
    "(-1)"
  } else {
    "\{c}"
  }
}

///|
/// 随机生成一棵深度不超过 max_depth 的表达式树。
/// 终端集：变量 x 与常量 {1, 2, 0.5, -1}；
/// 函数集：+ - * /（受保护除法）与 sin / cos。
pub fn random_expr(rng : Rng, max_depth : Int32) -> Expr {
  if max_depth <= 1 || rng.chance(0.25) {
    if rng.chance(0.6) {
      Var
    } else {
      match rng.next_int(4) {
        0 => Const(1.0)
        1 => Const(2.0)
        2 => Const(0.5)
        _ => Const(-1.0)
      }
    }
  } else {
    match rng.next_int(6) {
      0 => Add(random_expr(rng, max_depth - 1), random_expr(rng, max_depth - 1))
      1 => Sub(random_expr(rng, max_depth - 1), random_expr(rng, max_depth - 1))
      2 => Mul(random_expr(rng, max_depth - 1), random_expr(rng, max_depth - 1))
      3 => Div(random_expr(rng, max_depth - 1), random_expr(rng, max_depth - 1))
      4 => Sin(random_expr(rng, max_depth - 1))
      _ => Cos(random_expr(rng, max_depth - 1))
    }
  }
}

///|
/// 默认演示任务的样本：y = x² + x + 1，x ∈ [-2, 2]。
pub fn target_samples() -> Array[(Double, Double)] {
  let samples : Array[(Double, Double)] = []
  for i = 0; i <= 16; i = i + 1 {
    let x = -2.0 + i.to_double() * 0.25
    samples.push((x, x * x + x + 1.0))
  }
  samples
}

///|
/// 适应度评估：均方误差 + 复杂度惩罚（简约压力）。
/// 惩罚项让进化偏爱更简单的公式，避免表达式无节制膨胀（bloat）。
pub fn error_of(expr : Expr, samples : Array[(Double, Double)]) -> Double {
  let mut total = 0.0
  for s in samples {
    let pred = eval(expr, s.0)
    if pred != pred || abs_d(pred) > 1000000.0 {
      total = total + 1000000.0
    } else {
      let diff = pred - s.1
      total = total + diff * diff
    }
  }
  total / samples.length().to_double() + size(expr).to_double() * 0.0001
}

///|
/// 锦标赛选择：随机抽 k 个个体，取误差最小者。
pub fn tournament_select(pop : Array[Individual], rng : Rng, k : Int32) -> Expr {
  let mut best = pop[rng.next_int(pop.length())]
  for _i = 1; _i < k; _i = _i + 1 {
    let cand = pop[rng.next_int(pop.length())]
    if cand.error < best.error {
      best = cand
    }
  }
  best.expr
}

///|
/// 取先序遍历第 target 个节点处的子树。
fn subtree_at(expr : Expr, target : Int32, counter : Array[Int32]) -> Expr? {
  let idx = counter[0]
  counter[0] = idx + 1
  if idx == target {
    Some(expr)
  } else {
    match expr {
      Var => None
      Const(_) => None
      Add(a, b) =>
        first_some(subtree_at(a, target, counter), fn() {
          subtree_at(b, target, counter)
        })
      Sub(a, b) =>
        first_some(subtree_at(a, target, counter), fn() {
          subtree_at(b, target, counter)
        })
      Mul(a, b) =>
        first_some(subtree_at(a, target, counter), fn() {
          subtree_at(b, target, counter)
        })
      Div(a, b) =>
        first_some(subtree_at(a, target, counter), fn() {
          subtree_at(b, target, counter)
        })
      Sin(a) => subtree_at(a, target, counter)
      Cos(a) => subtree_at(a, target, counter)
    }
  }
}

///|
fn first_some(a : Expr?, fallback : () -> Expr?) -> Expr? {
  match a {
    Some(_) => a
    None => fallback()
  }
}

///|
/// 把先序遍历第 target 个节点处的子树替换为 replacement。
fn replace_at(
  expr : Expr,
  target : Int32,
  replacement : Expr,
  counter : Array[Int32],
) -> Expr {
  let idx = counter[0]
  counter[0] = idx + 1
  if idx == target {
    replacement
  } else {
    match expr {
      Var => expr
      Const(_) => expr
      Add(a, b) =>
        Add(
          replace_at(a, target, replacement, counter),
          replace_at(b, target, replacement, counter),
        )
      Sub(a, b) =>
        Sub(
          replace_at(a, target, replacement, counter),
          replace_at(b, target, replacement, counter),
        )
      Mul(a, b) =>
        Mul(
          replace_at(a, target, replacement, counter),
          replace_at(b, target, replacement, counter),
        )
      Div(a, b) =>
        Div(
          replace_at(a, target, replacement, counter),
          replace_at(b, target, replacement, counter),
        )
      Sin(a) => Sin(replace_at(a, target, replacement, counter))
      Cos(a) => Cos(replace_at(a, target, replacement, counter))
    }
  }
}

///|
/// 交叉：把 a 的一棵随机子树换成 b 的一棵随机子树，
/// 像生物的基因重组一样混合两个父代的「公式基因」。
pub fn crossover(rng : Rng, a : Expr, b : Expr) -> Expr {
  let at = rng.next_int(size(a))
  let bt = rng.next_int(size(b))
  match subtree_at(b, bt, [0]) {
    Some(sub) => replace_at(a, at, sub, [0])
    None => a
  }
}

///|
/// 变异：把一棵随机子树替换为全新随机生成的子树，
/// 为种群注入新基因，避免早熟收敛。
pub fn mutate(rng : Rng, expr : Expr) -> Expr {
  let at = rng.next_int(size(expr))
  replace_at(expr, at, random_expr(rng, 2), [0])
}

///|
fn sort_by_error(pop : Array[Individual]) -> Unit {
  pop.sort_by(fn(a, b) {
    if a.error < b.error {
      -1
    } else if a.error > b.error {
      1
    } else {
      0
    }
  })
}

///|
/// 运行进化：逐代选择、交叉、变异，精英个体直接保留到下一代。
/// 返回每一代的报告（最优表达式、最优误差、平均误差）。
pub fn evolve(
  config : Config,
  samples : Array[(Double, Double)],
) -> Array[GenerationReport] {
  let rng = Rng::new(config.seed)
  let mut pop : Array[Individual] = []
  for _i = 0; _i < config.population; _i = _i + 1 {
    let e = random_expr(rng, config.max_depth)
    pop.push({ expr: e, error: error_of(e, samples), })
  }
  let reports : Array[GenerationReport] = []
  for gen = 0; gen < config.generations; gen = gen + 1 {
    sort_by_error(pop)
    let mut mean = 0.0
    for ind in pop {
      mean = mean + ind.error
    }
    mean = mean / pop.length().to_double()
    reports.push({
      generation: gen,
      best: pop[0].expr,
      best_error: pop[0].error,
      mean_error: mean,
    })
    if pop[0].error < 0.001 {
      break
    }
    let next : Array[Individual] = []
    // 精英保留：最优的几个个体原样进入下一代
    for i = 0; i < config.elite && i < pop.length(); i = i + 1 {
      next.push(pop[i])
    }
    while next.length() < config.population {
      let p1 = tournament_select(pop, rng, config.tournament)
      let mut child = if rng.chance(config.crossover_rate) {
        let p2 = tournament_select(pop, rng, config.tournament)
        crossover(rng, p1, p2)
      } else {
        p1
      }
      if rng.chance(config.mutation_rate) {
        child = mutate(rng, child)
      }
      // 深度上限：防止表达式膨胀失控
      if depth(child) > config.max_depth + 3 {
        child = mutate(rng, p1)
      }
      next.push({ expr: child, error: error_of(child, samples), })
    }
    pop = next
  }
  reports
}
