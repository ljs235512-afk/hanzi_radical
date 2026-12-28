// hanzi_radical：汉字偏旁拆解与检索库。
//
// 把汉字小游戏《偏旁寻亲》的题库与判定逻辑抽成可复用的 MoonBit 开源库：
// - 按偏旁查字（氵 -> 河湖海江……）
// - 按字查偏旁（明 -> 日、月；含「额外偏旁」交叉标注）
// - 判断某字是否含某偏旁、找同偏旁「亲戚字」、求两字共同偏旁
// - 按偏旁名称/小知识关键词检索
// - 确定性种子出题（九宫格寻亲一轮）与计分、评级，逻辑与原游戏一致

///|
/// 一个偏旁分组：偏旁字形、名称、小知识、含该偏旁的常用字池。
#derive(Debug, Eq)
pub struct Radical {
  radical : Char
  name : String
  tip : String
  chars : String
}

///|
/// 一轮「偏旁寻亲」题目：目标偏旁、九宫格字面、正确答案集合。
#derive(Debug, Eq)
pub struct QuizRound {
  radical : Char
  grid : Array[Char]
  answers : Array[Char]
}

///|
/// 全部偏旁分组（19 个常用偏旁）。
pub fn all_radicals() -> Array[Radical] {
  radicals_data.copy()
}

///|
/// 偏旁分组数量。
pub fn radical_count() -> Int32 {
  radicals_data.length()
}

///|
/// 字池中汉字总数（各组字池互不重复）。
pub fn char_count() -> Int32 {
  let mut total = 0
  for g in radicals_data {
    total += g.chars.length()
  }
  total
}

///|
/// 按偏旁字形查找分组，找不到返回 None。
pub fn find_radical(r : Char) -> Radical? {
  for g in radicals_data {
    if g.radical == r {
      return Some(g)
    }
  }
  None
}

///|
/// 含指定偏旁的常用字列表；偏旁不在库中时返回空数组。
pub fn chars_of(r : Char) -> Array[Char] {
  match find_radical(r) {
    Some(g) => string_to_chars(g.chars)
    None => []
  }
}

///|
/// 某字所属的主偏旁（字池归属）；不在库中返回 None。
pub fn primary_radical(ch : Char) -> Char? {
  for g in radicals_data {
    if string_contains_char(g.chars, ch) {
      return Some(g.radical)
    }
  }
  None
}

///|
/// 某字含有的全部入选偏旁：主偏旁在前，额外偏旁在后。
/// 例：radicals_of('明') == ['日', '月']；不在库中返回空数组。
pub fn radicals_of(ch : Char) -> Array[Char] {
  let result : Array[Char] = []
  match primary_radical(ch) {
    Some(r) => result.push(r)
    None => ()
  }
  for (c, rs) in extra_data {
    if c == ch {
      for r in rs {
        if !result.contains(r) {
          result.push(r)
        }
      }
    }
  }
  result
}

///|
/// 判断某字是否含有指定偏旁（主偏旁或额外偏旁均算）。
pub fn contains_radical(ch : Char, r : Char) -> Bool {
  radicals_of(ch).contains(r)
}

///|
/// 找某字的「亲戚」：与它同主偏旁的其他字（不含自身）。
/// 不在库中返回空数组。
pub fn relatives(ch : Char) -> Array[Char] {
  match primary_radical(ch) {
    Some(r) => chars_of(r).filter(fn(c) { c != ch })
    None => []
  }
}

///|
/// 两字共同含有的偏旁（交集，顺序按第一个字的偏旁顺序）。
pub fn common_radicals(a : Char, b : Char) -> Array[Char] {
  let bs = radicals_of(b)
  radicals_of(a).filter(fn(r) { bs.contains(r) })
}

///|
/// 按关键词检索偏旁分组：匹配偏旁名称或小知识文本。
/// 例：search("水") 可命中三点水；search("钱") 可命中贝字旁。
pub fn search(keyword : String) -> Array[Radical] {
  if keyword.length() == 0 {
    return []
  }
  radicals_data.filter(fn(g) {
    string_contains(g.name, keyword) || string_contains(g.tip, keyword)
  })
}

///|
/// 确定性出题：用种子生成一轮九宫格题目。
/// grid_size 为格子数（原游戏 9），answer_count 为正确答案个数（原游戏 3~5）。
/// 干扰字保证不含目标偏旁（主偏旁与额外偏旁都排除），不会出现判错争议。
/// 同一种子永远生成同一题，便于复现、测试与分享题目。
pub fn quiz_round(
  seed : Int32,
  grid_size : Int32,
  answer_count : Int32,
) -> QuizRound {
  let rng = Rng::new(seed)
  let g = radicals_data[rng.next_below(radicals_data.length())]
  let pool = shuffled(string_to_chars(g.chars), rng)
  let n_answers = clamp(answer_count, 1, pool.length())
  let answers = take(pool, n_answers)
  // 干扰字池：其他分组中、且不含目标偏旁的字
  let distract_pool : Array[Char] = []
  for other in radicals_data {
    if other.radical != g.radical {
      for c in string_to_chars(other.chars) {
        if !contains_radical(c, g.radical) && !distract_pool.contains(c) {
          distract_pool.push(c)
        }
      }
    }
  }
  let distractors = shuffled(distract_pool, rng)
  let n_distract = clamp(grid_size - n_answers, 0, distractors.length())
  let grid = shuffled(answers + take(distractors, n_distract), rng)
  { radical: g.radical, grid, answers, }
}

///|
/// 一轮计分，与原游戏规则一致：
/// 选对一个 +100，错选一个 -50；
/// 整轮全对（无错选、无漏选）另得完美奖 50 + 连对加成 combo*20
/// + 时间奖励 seconds_left*2。combo 为此前连续完美轮数。
pub fn score_round(
  answers : Array[Char],
  selected : Array[Char],
  seconds_left : Int32,
  combo : Int32,
) -> Int32 {
  let mut score = 0
  let mut wrong = 0
  for c in selected {
    if answers.contains(c) {
      score += 100
    } else {
      score -= 50
      wrong += 1
    }
  }
  let missed = answers.filter(fn(c) { !selected.contains(c) }).length()
  if wrong == 0 && missed == 0 && answers.length() > 0 {
    score += 50 + combo * 20 + seconds_left * 2
  }
  score
}

///|
/// 总分评级字母（与原游戏一致）：S/A/B/C/D。
pub fn grade(score : Int32) -> String {
  if score >= 4200 {
    "S"
  } else if score >= 3400 {
    "A"
  } else if score >= 2600 {
    "B"
  } else if score >= 1800 {
    "C"
  } else {
    "D"
  }
}

///|
/// 总分评级称号（与原游戏一致）。
pub fn title_for_score(score : Int32) -> String {
  match grade(score) {
    "S" => "偏旁宗师"
    "A" => "寻亲高手"
    "B" => "字里行家"
    "C" => "初识亲缘"
    _ => "认亲新手"
  }
}

// ---------- 内部工具 ----------

///|
fn string_to_chars(s : String) -> Array[Char] {
  let result : Array[Char] = []
  for c in s.iter() {
    result.push(c)
  }
  result
}

///|
fn string_contains_char(s : String, ch : Char) -> Bool {
  for c in s.iter() {
    if c == ch {
      return true
    }
  }
  false
}

///|
/// 子串查找（按 Char 比较，适用于本库的中文文本）。
fn string_contains(haystack : String, needle : String) -> Bool {
  let hay = string_to_chars(haystack)
  let nee = string_to_chars(needle)
  if nee.length() == 0 || nee.length() > hay.length() {
    return false
  }
  for start in 0..<=(hay.length() - nee.length()) {
    let mut ok = true
    for i in 0..<nee.length() {
      if hay[start + i] != nee[i] {
        ok = false
        break
      }
    }
    if ok {
      return true
    }
  }
  false
}

///|
fn clamp(v : Int32, lo : Int32, hi : Int32) -> Int32 {
  if v < lo {
    lo
  } else if v > hi {
    hi
  } else {
    v
  }
}

///|
/// xorshift32 确定性随机数发生器：同一种子同序列，无外部依赖。
priv struct Rng {
  mut state : Int32
}

///|
fn Rng::new(seed : Int32) -> Rng {
  // 种子为 0 时 xorshift 会锁死，映射到固定非零值
  { state: if seed == 0 { 0x2545F491 } else { seed }, }
}

///|
fn Rng::next(self : Rng) -> Int32 {
  let mut x = self.state
  x = x ^ (x << 13)
  x = x ^ (x >> 17)
  x = x ^ (x << 5)
  self.state = x
  x
}

///|
/// 返回 [0, n) 内的整数；n <= 0 时返回 0。
fn Rng::next_below(self : Rng, n : Int32) -> Int32 {
  if n <= 0 {
    return 0
  }
  let v = self.next() % n
  if v < 0 {
    v + n
  } else {
    v
  }
}

///|
/// Fisher-Yates 洗牌（返回新数组，不改原数组）。
fn shuffled(arr : Array[Char], rng : Rng) -> Array[Char] {
  let a = arr.copy()
  for i = a.length() - 1; i > 0; i = i - 1 {
    let j = rng.next_below(i + 1)
    let t = a[i]
    a[i] = a[j]
    a[j] = t
  }
  a
}

///|
/// 取数组前 n 个元素（n 超界时取全部）。
fn take(arr : Array[Char], n : Int32) -> Array[Char] {
  let result : Array[Char] = []
  let limit = clamp(n, 0, arr.length())
  for i in 0..<limit {
    result.push(arr[i])
  }
  result
}
