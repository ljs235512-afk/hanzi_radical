// 黑盒测试：只用公开 API 验证行为。运行：moon test

///|
test "数据规模：19 个偏旁、206 个字" {
  assert_eq(@hanzi_radical.radical_count(), 19)
  assert_eq(@hanzi_radical.char_count(), 206)
  assert_eq(@hanzi_radical.all_radicals().length(), 19)
}

///|
test "按偏旁查字" {
  let water = @hanzi_radical.chars_of('氵')
  assert_true(water.contains('河'))
  assert_true(water.contains('海'))
  assert_true(!water.contains('林'))
  // 不在库中的偏旁返回空
  assert_eq(@hanzi_radical.chars_of('龍').length(), 0)
  match @hanzi_radical.find_radical('氵') {
    Some(g) => assert_eq(g.name, "三点水")
    None => assert_true(false)
  }
  assert_true(@hanzi_radical.find_radical('龍') is None)
}

///|
test "按字查偏旁：主偏旁与额外偏旁" {
  assert_eq(@hanzi_radical.primary_radical('河'), Some('氵'))
  assert_eq(@hanzi_radical.primary_radical('龍'), None)
  // 明：主偏旁日，额外含月
  assert_eq(@hanzi_radical.radicals_of('明'), ['日', '月'])
  // 露：主偏旁雨，额外含口、⻊
  assert_eq(@hanzi_radical.radicals_of('露'), ['雨', '口', '⻊'])
  assert_eq(@hanzi_radical.radicals_of('河'), ['氵'])
  assert_eq(@hanzi_radical.radicals_of('龍').length(), 0)
}

///|
test "contains_radical 含额外偏旁判定" {
  assert_true(@hanzi_radical.contains_radical('河', '氵'))
  assert_true(@hanzi_radical.contains_radical('明', '月'))
  assert_true(!@hanzi_radical.contains_radical('河', '木'))
  assert_true(!@hanzi_radical.contains_radical('龍', '氵'))
}

///|
test "亲戚字与共同偏旁" {
  let kin = @hanzi_radical.relatives('河')
  assert_true(kin.contains('海'))
  assert_true(!kin.contains('河'))
  assert_eq(kin.length(), @hanzi_radical.chars_of('氵').length() - 1)
  assert_eq(@hanzi_radical.relatives('龍').length(), 0)
  // 明与晴同含日；明与肝同含月
  assert_eq(@hanzi_radical.common_radicals('明', '晴'), ['日'])
  assert_eq(@hanzi_radical.common_radicals('明', '肝'), ['月'])
  assert_eq(@hanzi_radical.common_radicals('河', '林').length(), 0)
}

///|
test "关键词检索偏旁名称与小知识" {
  let by_name = @hanzi_radical.search("三点水")
  assert_eq(by_name.length(), 1)
  assert_eq(by_name[0].radical, '氵')
  // 小知识里提到钱：贝字旁应命中
  let by_tip = @hanzi_radical.search("钱")
  assert_true(by_tip.any(fn(g) { g.radical == '贝' }))
  assert_eq(@hanzi_radical.search("").length(), 0)
  assert_eq(@hanzi_radical.search("不存在的词xyz").length(), 0)
}

///|
test "出题：九宫格、答案数、干扰字不含目标偏旁" {
  for seed in [1, 2, 3, 42, 20261228, 0, -7] {
    let round = @hanzi_radical.quiz_round(seed, 9, 4)
    assert_eq(round.grid.length(), 9)
    assert_eq(round.answers.length(), 4)
    // 答案都在格子里且都含目标偏旁
    for a in round.answers {
      assert_true(round.grid.contains(a))
      assert_true(@hanzi_radical.contains_radical(a, round.radical))
    }
    // 非答案字绝不含目标偏旁（公平性）
    for c in round.grid {
      if !round.answers.contains(c) {
        assert_true(!@hanzi_radical.contains_radical(c, round.radical))
      }
    }
    // 格子内无重复字
    for i in 0..<round.grid.length() {
      for j in (i + 1)..<round.grid.length() {
        assert_true(round.grid[i] != round.grid[j])
      }
    }
  }
}

///|
test "出题：同一种子结果确定" {
  let a = @hanzi_radical.quiz_round(42, 9, 3)
  let b = @hanzi_radical.quiz_round(42, 9, 3)
  assert_eq(a, b)
}

///|
test "计分：选对、错选、完美奖与连对加成" {
  let answers = ['河', '海', '泪']
  // 全对 + 完美奖 50 + 连对 0 + 时间 10*2
  assert_eq(@hanzi_radical.score_round(answers, answers, 10, 0), 300 + 50 + 20)
  // 全对且此前连对 2 轮：多 40
  assert_eq(
    @hanzi_radical.score_round(answers, answers, 10, 2),
    300 + 50 + 40 + 20,
  )
  // 错选一个、漏选一个：200 - 50，无完美奖
  assert_eq(
    @hanzi_radical.score_round(answers, ['河', '海', '林'], 10, 0),
    150,
  )
  // 全不选：0 分
  assert_eq(@hanzi_radical.score_round(answers, [], 10, 0), 0)
}

///|
test "评级与称号边界" {
  assert_eq(@hanzi_radical.grade(4200), "S")
  assert_eq(@hanzi_radical.grade(4199), "A")
  assert_eq(@hanzi_radical.grade(3400), "A")
  assert_eq(@hanzi_radical.grade(2600), "B")
  assert_eq(@hanzi_radical.grade(1800), "C")
  assert_eq(@hanzi_radical.grade(1799), "D")
  assert_eq(@hanzi_radical.title_for_score(5000), "偏旁宗师")
  assert_eq(@hanzi_radical.title_for_score(0), "认亲新手")
}
