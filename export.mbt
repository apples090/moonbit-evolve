///|
/// 进化结果导出 JSON：方便把逐代报告喂给前端画图、
/// 或存档复盘。手写序列化，不引入额外依赖。

///|
fn json_escape(s : String) -> String {
  let mut out = ""
  for ch in s {
    if ch == '"' {
      out = out + "\\\""
    } else if ch == '\\' {
      out = out + "\\\\"
    } else {
      out = out + ch.to_string()
    }
  }
  out
}

///|
pub fn report_to_json(reports : Array[GenerationReport]) -> String {
  let mut out = "{\"generations\":["
  for i = 0; i < reports.length(); i = i + 1 {
    let r = reports[i]
    if i > 0 {
      out = out + ","
    }
    out = out +
      "{\"generation\":\{r.generation},\"best\":\"\{json_escape(expr_to_string(simplify(r.best)))}\",\"best_error\":\{r.best_error},\"mean_error\":\{r.mean_error}}"
  }
  out = out + "]}"
  out
}

///|
/// 只导出最终结果的一行摘要 JSON。
pub fn best_to_json(reports : Array[GenerationReport]) -> String {
  if reports.length() == 0 {
    "{\"formula\":null}"
  } else {
    let last = reports[reports.length() - 1]
    "{\"formula\":\"\{json_escape(expr_to_string(simplify(last.best)))}\",\"error\":\{last.best_error},\"generations\":\{reports.length()}}"
  }
}
