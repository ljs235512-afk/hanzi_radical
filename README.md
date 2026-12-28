# hanzi_radical —— 汉字偏旁拆解与检索库（MoonBit）

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![MoonBit](https://img.shields.io/badge/MoonBit-wasm-blue.svg)](https://www.moonbitlang.com)
[![Tests](https://img.shields.io/badge/tests-10%2F10%20passing-brightgreen.svg)](#运行演示与测试)
[![GitHub stars](https://img.shields.io/github/stars/ljs235512-afk/hanzi_radical?style=social)](https://github.com/ljs235512-afk/hanzi_radical)
汉字都是有亲戚的——河、海、泪、汗，身上都流着「氵」的血。

`hanzi_radical` 把汉字小游戏《偏旁寻亲》的题库与判定逻辑抽成一个可复用的
MoonBit 开源库：内置 19 个常用偏旁、206 个常用字，每个偏旁附名称与一条
小知识（如「贝」旁为什么多与钱有关、「月」旁为什么多是身体部位），
并对 46 个「一字含多个入选偏旁」的字做了交叉标注（例：明 = 日 + 月，
露 = 雨 + 口 + ⻊），保证检索与出题判定不冤枉任何一个字。

零第三方依赖，只用 MoonBit 标准库。

## 功能

| 函数 | 说明 | 示例 |
| --- | --- | --- |
| `all_radicals()` | 全部 19 个偏旁分组 | — |
| `radical_count()` / `char_count()` | 偏旁数 / 汉字总数 | `19` / `206` |
| `find_radical(r)` | 按偏旁字形查分组（名称、小知识、字池） | `find_radical('氵')` → 三点水 |
| `chars_of(r)` | 含指定偏旁的常用字 | `chars_of('氵')` → 河、湖、海、江… |
| `primary_radical(ch)` | 某字的主偏旁 | `primary_radical('河')` → `Some('氵')` |
| `radicals_of(ch)` | 某字含有的全部入选偏旁（主 + 额外） | `radicals_of('明')` → `['日', '月']` |
| `contains_radical(ch, r)` | 判断某字是否含某偏旁 | `contains_radical('明', '月')` → `true` |
| `relatives(ch)` | 同主偏旁的「亲戚字」（不含自身） | `relatives('河')` → 湖、海、江… |
| `common_radicals(a, b)` | 两字共同含有的偏旁 | `common_radicals('明', '肝')` → `['月']` |
| `search(keyword)` | 按偏旁名称/小知识关键词检索 | `search("钱")` → 贝字旁 |
| `quiz_round(seed, grid, answers)` | 确定性种子出题一轮九宫格 | 见下 |
| `score_round(answers, selected, secs, combo)` | 一轮计分（原游戏规则） | 见下 |
| `grade(score)` / `title_for_score(score)` | 总分评级与称号 | `4500` → `S`「偏旁宗师」 |

查不到时不报错：`find_radical` / `primary_radical` 返回 `None`，
其余返回空数组。

## 出题与计分（源自《偏旁寻亲》）

`quiz_round(seed, 9, 4)` 生成一轮题目：目标偏旁 1 个、九宫格 9 字、
其中正确答案 4 个。干扰字保证不含目标偏旁（主偏旁与额外偏旁都排除），
不会出现「其实也对却判错」。同一种子永远生成同一题，便于复现与分享；
内部用 xorshift32 确定性随机，无外部依赖。

`score_round` 与原游戏一致：选对一个 +100，错选一个 −50；整轮全对
另得完美奖 50 + 连对加成（此前连续完美轮数 ×20）+ 时间奖励（剩余秒数 ×2）。

## 用法

作为依赖引入（发布到 mooncakes 后）：

```bash
moon add ljs235512-afk/hanzi_radical
```

```moonbit
fn main {
  // 按偏旁查字
  let water = @hanzi_radical.chars_of('氵')        // ['河', '湖', '海', ...]
  // 按字查偏旁
  let parts = @hanzi_radical.radicals_of('明')      // ['日', '月']
  // 出一题
  let round = @hanzi_radical.quiz_round(20261228, 9, 4)
  println("目标偏旁：\{round.radical}，答案：\{round.answers}")
}
```


## 运行演示与测试

需要先安装 MoonBit 工具链（<https://www.moonbitlang.com/download>），然后：

```bash
moon run cmd/main   # 演示程序：查字、查偏旁、亲戚字、检索、出题、评级
moon test           # 黑盒测试（10 个用例，覆盖全部公开 API 与出题公平性）
moon check          # 类型检查
```

演示输出节选（种子固定，结果可复现）：

```
=== hanzi_radical 汉字偏旁库演示 ===
库中共 19 个偏旁、206 个常用字

【按字查偏旁】「明」含偏旁：日、月
【按字查偏旁】「露」含偏旁：雨、口、⻊
【共同偏旁】「明」与「肝」共同含：月
【检索「钱」】命中偏旁「贝」贝字旁

【出题演示】目标偏旁「月」，九宫格：
  恨 酒 娘
  婚 腿 腰
  炉 肺 肾
  答案：腿、腰、肾、肺
```

## 数据说明

- 19 个偏旁：氵、木、扌、艹、女、口、忄、日、月、火、石、虫、鱼、鸟、
  贝、⻊、讠、车、雨；每组 10~14 个常用字，共 206 字，组间不重复。
- 每个偏旁附一条小知识，适合识字教学、亲子认字、汉字类小游戏复用。
- 46 个字标注了额外偏旁（如「摸」除扌外还含艹、日），
  `radicals_of` / `contains_radical` / 出题干扰项排除都以此为准。

## 项目结构

```
moon.mod                  模块元数据
moon.pkg                  库包声明
hanzi_radical.mbt         公开 API 与出题/计分逻辑
data.mbt                  19 偏旁数据 + 46 字额外偏旁标注
hanzi_radical_test.mbt    黑盒测试（moon test）
cmd/main/main.mbt         演示程序（moon run cmd/main）
pkg.generated.mbti        moon info 生成的公开接口
```

## 许可

MIT。数据与文案源自作者的汉字小游戏《偏旁寻亲》，可自由复用于教学与游戏。
