///|
/// CSV 样本导入：把用户自己的数据喂给进化引擎。
/// 格式：每行 "x,y"，可带表头行（非数字行自动跳过），
/// 空行与 # 开头的注释行跳过，无法解析的行跳过。

///|
fn split_fields(line : String) -> Array[String] {
  let fields : Array[String] = []
  let mut cur = ""
  for ch in line {
    if ch == ',' {
      fields.push(cur)
      cur = ""
    } else if ch != ' ' && ch != '\t' && ch != '\r' {
      cur = cur + ch.to_string()
    }
  }
  fields.push(cur)
  fields
}

///|
fn parse_num(s : String) -> Double? {
  try @string.parse_double(s) catch {
    _ => None
  } noraise {
    v => Some(v)
  }
}

///|
pub fn parse_csv_samples(text : String) -> Array[(Double, Double)] {
  let samples : Array[(Double, Double)] = []
  let mut line = ""
  let lines : Array[String] = []
  for ch in text {
    if ch == '\n' {
      lines.push(line)
      line = ""
    } else {
      line = line + ch.to_string()
    }
  }
  if line != "" {
    lines.push(line)
  }
  for l in lines {
    let fields = split_fields(l)
    if fields.length() >= 2 {
      match (parse_num(fields[0]), parse_num(fields[1])) {
        (Some(x), Some(y)) => samples.push((x, y))
        _ => ()
      }
    }
  }
  samples
}
