///|
/// 表达式化简器：进化出的公式常带冗余结构（如 x - x、x * 1、
/// 常量折叠前的 1 + 2），化简后更易读，也方便人工核对。
/// 化简保持语义不变（受保护除法下 x / x 不化简，避免 x=0 时语义变化）。

///|
pub fn simplify(expr : Expr) -> Expr {
  match expr {
    Var => Var
    Const(_) => expr
    Sin(a) =>
      match simplify(a) {
        Const(c) => Const(@math.sin(c))
        s => Sin(s)
      }
    Cos(a) =>
      match simplify(a) {
        Const(c) => Const(@math.cos(c))
        s => Cos(s)
      }
    Add(a, b) => {
      let (sa, sb) = (simplify(a), simplify(b))
      match (sa, sb) {
        (Const(x), Const(y)) => Const(x + y)
        (Const(0.0), _) => sb
        (_, Const(0.0)) => sa
        _ => Add(sa, sb)
      }
    }
    Sub(a, b) => {
      let (sa, sb) = (simplify(a), simplify(b))
      match (sa, sb) {
        (Const(x), Const(y)) => Const(x - y)
        (_, Const(0.0)) => sa
        _ => if sa == sb { Const(0.0) } else { Sub(sa, sb) }
      }
    }
    Mul(a, b) => {
      let (sa, sb) = (simplify(a), simplify(b))
      match (sa, sb) {
        (Const(x), Const(y)) => Const(x * y)
        (Const(0.0), _) => Const(0.0)
        (_, Const(0.0)) => Const(0.0)
        (Const(1.0), _) => sb
        (_, Const(1.0)) => sa
        _ => Mul(sa, sb)
      }
    }
    Div(a, b) => {
      let (sa, sb) = (simplify(a), simplify(b))
      match (sa, sb) {
        (Const(x), Const(y)) =>
          if abs_d(y) < 0.000000001 {
            Const(1.0)
          } else {
            Const(x / y)
          }
        (_, Const(1.0)) => sa
        (Const(0.0), Const(_)) => Const(0.0)
        _ => Div(sa, sb)
      }
    }
  }
}
