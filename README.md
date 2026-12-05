# fish_rice

**大肥鱼 × 米饭 = token 预算计算器。**

`fish_rice` 是一个跨平台的 token plan / coding plan 用量计算器：输入预算、缓存命中率、典型输入输出，算出这笔钱还能换来多少 token；也可以把多个模型混搭，按预算或用量份额拆分，看看每种模型分别能吃掉多少。

名字来自 DeepSeek 的拟人形象「大肥鱼」和 token 的谐音「米饭」——预算是饭，token 是米。

![fish_rice icon](assets/icon/app_icon.png)

### 品牌标记

「emoji 风格」的胖鲸鱼 + 米饭碗：圆滚滚的蓝色鲸鱼带着大眼睛、腮红和微笑，头顶喷着小水花；下方是盛满白米饭的白瓷碗，碗身一圈蓝色花纹。造型故意贴近 🐳 与 🍚 的视觉语言，饱满圆润，16px 下依然可辨识。

源文件由 `flutter test tool/icon_gen_test.dart` 生成，再用 `flutter pub run flutter_launcher_icons:main` 分发到各平台。

## 界面

![规划器](docs/screenshots/planner.png)

![模型库](docs/screenshots/models.png)

![方案对比](docs/screenshots/scenarios.png)

> 截图为填写示例数据后的效果；首次启动时预算与混搭为空，调用画像默认使用「OpenCode Go 典型」。


## 功能

- **预算 → token**：目标金额（USD / CNY）、周期（单次 / 每周 / 每月），全部由你填写。
- **调用画像**：理论缓存命中率、缓存写入占比、典型输入 / 输出 token、输入输出比例、峰时占比；内置多套 coding agent 预设，可一键切换或改为自定义。
- **峰谷计价**：峰时 / 谷时占比可调，峰时与谷时倍数按模型设置；未覆盖的时段按平时价。
- **模型倍率**：在模型库原价之上乘一个模型倍率，支持 `0.8`、`2`、`3/4` 这样的小数、整数和分数；规划器混搭行可直接改每个模型的倍率，与模型库联动。
- **缓存写入**：模型库支持 cache write 价格与短时 / 长时两档 TTL（如 5m/1h、30m/12h），按未命中输入中的写入比例计入成本。
- **按任务计算**：除了按单次请求，还可以模拟一个多轮 coding agent 任务：设置初始上下文、每轮新增上下文、轮次、每轮输出，并可选启用上下文压缩；结果会给出每任务成本、可做任务数和每天任务数。
- **逐轮缓存曲线**：按任务模式下可设置首轮缓存命中率、稳定命中率与爬升轮次，逐轮计算缓存变化，并展示每一轮的上下文、命中率与成本。
- **推理 token**：可设置每请求 / 每轮的 reasoning token，按输出价计入成本，并包含在输出与总 token 中。
- **套餐限额**：支持 OpenCode Go / Go Plus / 自定义套餐，按模型的月度美元额度估算 5 小时（20%）、每周（50%）、每月（100%）窗口能跑多少 token、请求或任务，并给出额度倍率与按量付费回本点。
- **用量节奏与超额**：填写每天任务数和每天使用几个 5 小时窗口，模拟先撞哪个限额、可持续任务数，以及 30 天按量付费与「Go + 超额」成本对比。
- **敏感性分析**：在对比页扫描缓存命中率与单次输入长度，查看可用 token 和混合单价如何变化，并给出缓存写入的回本次数。
- **长上下文阶梯价**：单次请求输入达到阈值后整条请求按阶梯价计价，例如 Grok 4.7 的 200K、GPT-6 的 272K、Claude Haiku 5.5 的 100K；规划器会提示当前输入是否已进入阶梯。
- **混搭与倍率**：倍率直接由有效单价推导（例如 GLM-5.3 约为 DS 的 9.3×）；混搭支持两种拆分方式：
  - **按预算分**：把预算按权重切给每个模型；
  - **按用量分**：按 token 使用比例混搭，自动分摊费用。
- **方案对比**：把当前规划器保存为方案快照，多个方案并排对比；自动按「缓存 95% · 1:3」命名，支持重命名、删除、载入规划器。
- **模型明细**：每个模型的可用 token、请求数、花费、份额、倍率、混合单价。
- **模型对比**：同预算下所有模型的可用 token 排行、有效单价表、目标 token 反算预算。
- **模型库**：内置 31 个来自 opencode.ai/console/go Pricing 的最新模型（美元原价，OpenCode 折扣忽略）；支持搜索、渠道过滤、隐藏/显示、自定义模型、双币种价格、模型倍率与峰谷倍数。
- **汇率换算**：人民币价格由美元价格按汇率规则换算，默认锚定 DeepSeek 官方价（1 USD ≈ 6.70 CNY）；汇率、取整精度可自定义，并支持一键重算全部模型。
- **渠道**：内置 OpenCode Go；可自行添加 DeepSeek 等渠道，模型可归属到任意渠道。
- **只带模型库**：不预置预算与混搭；调用画像提供可切换的预设，其余计算参数由你填写。
- **本地优先**：价格、方案、主题全部保存在本机（shared_preferences），不联网。
- **桌面 + 移动**：macOS / Windows / Android 为主，Web / Linux / iOS 为次级支持。

## 计算方式

每条请求的输入成本按缓存命中率折算：

```text
若 in ≥ 长上下文阈值：p_cache / p_in / p_out = 基础价 × 各自阶梯倍率
价格系数 = (峰占比 × 峰时倍数 + 谷占比 × 谷时倍数 + 平占比)
         × 模型倍率
输入有效单价 = cache × p_cache × 价格系数
             + (1 - cache) × [(1 - writeShare) × p_in + writeShare × p_write] × 价格系数
每条请求成本 = (in × 输入有效单价 + (out + reasoning) × p_out × 价格系数) / 1M
混合单价     = 每条请求成本 / (in + out) × 1M
可用 token   = 预算 ÷ 混合单价 × 1M
倍率         = 模型混合单价 ÷ DeepSeek 混合单价
```

峰时 + 谷时不超过 100%，剩余部分按平时价（1×）。模型倍率与谷时倍数都属于模型本身，在模型编辑器或规划器混搭行中设置，两处联动，默认均为 1。倍率输入支持小数、整数和分数，例如 `0.8`、`2`、`3/4`。

长上下文阶梯按「整条请求」生效：只要单次请求输入达到阈值，输入、缓存和输出都会按该档倍率计算，而不是只对超出部分加价。缓存写入支持短时 / 长时两档 TTL：`p_write` 在长时模式下优先取 `cacheWriteLong`，未配置时回退到短时价。

按任务模式把每轮上下文累加后计价：

```text
每任务输入 = Σ 第 t 轮上下文（启用压缩时，从压缩后上下文重新增长）
每任务输出 = 轮次 × 每轮输出
每任务成本 = 各轮缓存修正输入成本 + 每任务输出成本 + 压缩成本
可用任务   = 预算 ÷ 每任务成本
```

压缩成本按「读入当前上下文 + 输出摘要」计算，并计入总成本；压缩后上下文越小，后续轮次重发越少，但压缩本身也有开销。

逐轮缓存曲线：第 1 轮使用首轮命中率，之后线性爬升，到「爬升轮次」后使用稳定命中率。按任务卡片会逐轮展示上下文、缓存命中率与成本；关闭曲线时仍使用单一缓存率。

### 套餐限额

Go 与 Go Plus 都是「固定月费 + 每模型月度美元额度」，同一模型的额度按百分比共享：

```text
5 小时窗口 = 月度额度 × 20%
每周窗口   = 月度额度 × 50%
每月窗口   = 月度额度 × 100%
窗口可用请求 = 窗口额度 ÷ 单请求成本
```

模型库可以为每个模型单独填写 Go / Go Plus 月度额度；留空时使用套餐默认额度。额度倍率 = 月度额度 ÷ 月费，按量付费回本点 = 月费 ÷ 单请求成本。默认 Go 为 \$10 / \$60，Go Plus 为 \$40 / \$180，可在规划器中切换或自定义。

用量节奏按每天匀速使用估算：

```text
每天可覆盖花费 = min(每天花费, 5 小时额度 × 窗口数, 每周额度 ÷ 7, 每月额度 ÷ 30)
30 天超出部分  = (每天花费 - 每天可覆盖花费) × 30
Go + 超额成本  = 月费 + 30 天超出部分
```

表格会先标出最先撞到的窗口（5 小时 / 每周 / 每月），再给出可持续任务数和节省金额。

### 敏感性

对比页的敏感性卡片会：

- 固定预算，扫描缓存命中率 0% → 100%，展示可用 token 与混合单价；
- 固定调用画像，扫描输入长度 10K → 500K，展示长上下文阶梯跳变；
- 计算缓存写入回本次数：`(写入价 - 普通输入价) ÷ (普通输入价 - 缓存读取价)`。

人民币价格 = 美元价格 × 汇率，并按设置的精度四舍五入。默认汇率 6.70 由 DeepSeek 官方双币种价格反推：Flash 的 `$0.15 ↔ ¥1` 约 6.67，Pro 的 `$1.98 ↔ ¥13.5` 约 6.82。

`writeShare` 是「缓存写入占比」：未命中输入中写入缓存的比例，写入部分按 cache write 计价。`reasoning` 是按输出价计费的推理 / thinking token，默认 0，可在调用画像中按请求或按轮设置。

## 调用画像预设

| 预设 | 缓存率 | 写入 | 典型输入 | 典型输出 | 依据 |
| --- | --- | --- | --- | --- | --- |
| OpenCode Go 典型 | 98.8% | 0% | 65,800 | 250 | opencode 计算 Go 限额的假设（800 新输入 + 65,000 缓存 + 250 输出） |
| OpenCode 实测 | 94% | 1% | 95,000 | 250 | Requesty 2026-10：OpenCode 缓存率 93.75%、平均输入约 95K |
| Claude Code 实测 | 85% | 5% | 84,000 | 300 | Requesty 2026-10：Claude Code 缓存率 85.22%、平均输入约 84K |
| 长上下文 | 95% | 1% | 150,000 | 300 | Agent Burn Index 2026-10 输入分布（中位 99.7K，p90 280K） |
| 轻量问答 | 50% | 0% | 4,000 | 600 | 非 agent 场景估算 |

参考：

- [Requesty — coding agent cache hit rate, Oct 2026](https://www.requesty.ai/data/coding-agent-cache-hit-rate-oct-2026)
- [Standard Compute — Agent Burn Index, Oct 2026](https://standardcompute.com/agent-burn-index)
- [Ruvicode — coding agent token usage per task](https://ruvicode.com/blog/coding-agent-token-usage-per-task)

选中预设后可继续手动调整任意参数，调整后预设显示为「自定义」。默认使用 OpenCode Go 典型；预算仍为 0，需要手动填写。

峰时价格 = 平时价格 × 峰时倍数，再按峰时占比加权。

混搭时权重归一化为份额：预算模式按份额切预算，用量模式按份额切 token，两者都保持总花费等于预算。

## 模型库

模型库来自 [opencode.ai/console/go](https://opencode.ai/console/go#pricing) 的 Pricing 视图，共 31 个模型，使用每百万 token 的美元原价，订阅折扣忽略。数据快照：2026-12-05。

| 模型 | 缓存输入 | 缓存写入 | 输入 | 输出 | 渠道 |
| --- | --- | --- | --- | --- | --- |
| DeepSeek V4.1 Flash 1017 | $0.003 | $0 | $0.15 | $0.6 | OpenCode Go |
| DeepSeek V4 Pro | $0.022 | $0 | $0.66 | $1.98 | OpenCode Go |
| GLM-5.3 | $0.26 | $0 | $1.4 | $4.4 | OpenCode Go |
| GLM-5.4 | $0.26 | $0 | $1.4 | $4.4 | OpenCode Go |
| MiniMax M4 | $0.05 | $0 | $0.8 | $3.1 | OpenCode Go |
| Step 5 | $0.1 | $0 | $1 | $2.7 | OpenCode Go |
| Claude Haiku 5.5 | $0.01 | $0.125 | $0.1 | $0.5 | OpenCode Go |
| GPT-5.6 Luna | $0.02 | $0.25（30m） | $0.2 | $1.2 | OpenCode Go |
| Gemini 4 Argon | $0.2 | $0 | $4 | $20 | OpenCode Go |

完整 31 个模型（含免费模型、长上下文与限地区备注）在应用内。长上下文阶梯已内置到计算：Grok 4.7 在 200K 以上整条请求 2×，GPT-6 在 272K 以上输入 2× / 输出 1.5×，Claude Haiku 5.5 在 100K 以上 5×；GPT-6、Qwen4 Max 等还区分短时 / 长时缓存写入价。模型库支持搜索、渠道过滤与隐藏/显示：隐藏的模型不会出现在规划器的混搭选择或对比页，价格仍保留。

人民币价格使用设置中的汇率规则自动换算，默认 1 USD = 6.70 CNY。升级到新版模型快照时，会保留你设置的倍率、隐藏状态与渠道；自定义模型不受影响。

默认渠道为 **OpenCode Go**。在模型库的「管理渠道」中可以添加 DeepSeek、OpenRouter 等自定义渠道；删除自定义渠道时，其模型会回到默认渠道，不会丢失价格。模型编辑器中可以为每个模型选择归属渠道。

> 页面只提供美元原价，人民币价是按 DeepSeek 官方价锚定的汇率换算结果，并非 OpenCode 直接标价。汇率与精度可在「设置 → 汇率换算」中修改，修改后点「重算」即可覆盖全部模型的人民币价；模型编辑器中也可以单独按当前汇率换算。

## 运行

```bash
flutter pub get

# macOS
flutter run -d macos

# Windows（在 Windows 上）
flutter run -d windows

# Android
flutter run -d android
```

## 构建

```bash
flutter build macos
flutter build windows        # 需要 Windows 主机
flutter build apk --release
flutter build web            # tier 2
flutter build linux          # 需要 Linux 主机
flutter build ios            # 需要 Xcode + 签名
```

> Android 构建在 `android/settings.gradle.kts` 与 `android/build.gradle.kts` 中优先使用阿里云 Maven 镜像，无法访问 Google Maven 时仍可拉取依赖；官方仓库保留为回退。

## 测试

```bash
flutter test                 # 计算引擎 + 首屏 smoke test
flutter test tool/icon_gen_test.dart   # 重新生成品牌图标
```

图标由 `FishRiceArt` 自绘插画在测试中渲染导出，再交给 `flutter_launcher_icons` 生成各平台尺寸：

```bash
dart run flutter_launcher_icons
```

## 目录

```text
lib/
  core/            数字 / token / 金额格式化
  data/            opencode 模型价格快照
  logic/           预算与倍率计算引擎
  models/          模型、币种、规划配置
  services/        shared_preferences 本地存储
  state/           全局 AppState
  ui/
    pages/         规划器 / 方案 / 对比 / 模型库 / 设置
    widgets/       品牌插画、玻璃卡片、输入组件
    theme.dart     海洋 + 米饭主题
```

## 设计

- 深海蓝作为主色，米饭米白作为浅色背景，橙色对应大肥鱼。
- 桌面使用侧边栏 + 双栏布局，移动端使用底部导航 + 单列。
- 数字使用 tabular figures，预算和 token 会做数值滚动动画。
- 品牌插画全部由 `CustomPainter` 绘制，不依赖图片资源；应用图标由同一套绘制代码导出。
