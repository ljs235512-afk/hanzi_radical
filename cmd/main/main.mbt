///|
/// 演示程序：moon run cmd/main
fn main {
  println("=== hanzi_radical 汉字偏旁库演示 ===")
  println(
    "库中共 \{@lib.radical_count()} 个偏旁、\{@lib.char_count()} 个常用字",
  )
  println("")
  // 1. 按偏旁查字
  match @lib.find_radical('氵') {
    Some(g) => {
      println("【按偏旁查字】「氵」\{g.name}")
      println("  小知识：\{g.tip}")
      println("  含氵的字：\{chars_to_string(@lib.chars_of('氵'))}")
    }
    None => println("未找到")
  }
  println("")
  // 2. 按字查偏旁
  for ch in ['明', '露', '河'] {
    println(
      "【按字查偏旁】「\{ch}」含偏旁：\{chars_to_string(@lib.radicals_of(ch))}",
    )
  }
  println("")
  // 3. 亲戚字与共同偏旁
  println(
    "【亲戚字】「河」的亲戚：\{chars_to_string(@lib.relatives('河'))}",
  )
  println(
    "【共同偏旁】「明」与「肝」共同含：\{chars_to_string(@lib.common_radicals('明', '肝'))}",
  )
  println("")
  // 4. 关键词检索
  let hits = @lib.search("钱")
  for g in hits {
    println("【检索「钱」】命中偏旁「\{g.radical}」\{g.name}")
  }
  println("")
  // 5. 出题演示（种子固定，可复现）
  let round = @lib.quiz_round(20261228, 9, 4)
  println("【出题演示】目标偏旁「\{round.radical}」，九宫格：")
  for row in 0..<3 {
    let mut line = "  "
    for col in 0..<3 {
      line = line + round.grid[row * 3 + col].to_string() + " "
    }
    println(line)
  }
  println("  答案：\{chars_to_string(round.answers)}")
  let score = @lib.score_round(round.answers, round.answers, 12, 1)
  println(
    "  若全对且剩 12 秒、此前连对 1 轮，本轮得分：\{score}",
  )
  println("")
  println(
    "【评级】总分 4500 -> \{@lib.grade(4500)} 级「\{@lib.title_for_score(4500)}」",
  )
}

///|
fn chars_to_string(chars : Array[Char]) -> String {
  let mut s = ""
  for i in 0..<chars.length() {
    if i > 0 {
      s = s + "、"
    }
    s = s + chars[i].to_string()
  }
  s
}
