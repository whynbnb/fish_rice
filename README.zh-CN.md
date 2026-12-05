<p align="center">
  <img src="assets/icon/app_icon.png" width="132" alt="fish_rice icon">
</p>

<h1 align="center">fish_rice</h1>

<p align="center"><strong>大肥鱼 × 米饭 = token 预算计算器。</strong></p>

<p align="center">
  <a href="README.md">English</a> · 简体中文
</p>

<p align="center">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-yellow.svg"></a>
  <a href="https://dart.dev"><img alt="Dart 3.14" src="https://img.shields.io/badge/Dart-3.14-0175C2?logo=dart&logoColor=white"></a>
  <a href="https://flutter.dev"><img alt="Flutter 3.50" src="https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white"></a>
</p>

> Vibe Coding 而成（DeepSeek V4.1 Flash 1017 / OpenCode）

`fish_rice` 是一个跨平台的 **token plan / coding plan** 用量计算器：输入预算、缓存命中率和典型输入输出，算出这笔钱还能换来多少 token；也可以把多个模型混搭，按预算或用量份额拆分，比较每种模型的分配与花费。

名字来自 DeepSeek 的拟人形象「大肥鱼」和 token 的谐音「米饭」——预算是饭，token 是米。

## 界面

| 规划器 | 模型库 | 方案对比 |
| --- | --- | --- |
| ![规划器](docs/screenshots/planner.png) | ![模型库](docs/screenshots/models.png) | ![方案对比](docs/screenshots/scenarios.png) |

> 截图为填写示例数据后的效果。首次启动时预算与混搭为空，调用画像默认使用 **OpenCode Go 典型**。

## 功能

- **预算 → token**：支持 USD / CNY，以及单次 / 每周 / 每月周期。
- **缓存感知计价**：缓存命中率、缓存写入、短时 / 长时 TTL 与推理 token。
- **按任务计算**：上下文增长、压缩、逐轮缓存曲线与逐轮成本。
- **真实价格档位**：峰谷计价、长上下文阶梯、模型倍率（小数、整数、分数）。
- **模型混搭**：按预算份额或 token 份额拆分。
- **对比工具**：模型排行、反算预算、敏感性扫描、交叉点与任务换算。
- **套餐规划**：OpenCode Go / Go Plus 窗口、用量节奏、超额与回本点。
- **本地优先**：内置 31 个 OpenCode Go 模型，自定义渠道、搜索、隐藏/显示、双币种，无需账号或网络。

## 快速开始

需要 Flutter 3.50+ 与 Dart 3.14+。

```bash
flutter pub get
flutter run -d macos      # 或 windows / android
```

构建：

```bash
flutter build apk --release
flutter build macos
```

完整构建目标、Android 签名与图标生成见 [开发说明](docs/development.zh-CN.md)。

## 计算方式

```text
价格系数 = (峰占比 × 峰时倍数
          + 谷占比 × 谷时倍数
          + 平占比 × 1) × 模型倍率

输入有效单价 = (缓存率 × p_cache
             + 未命中率 × ((1 - 写入占比) × p_in
                          + 写入占比 × p_write)) × 价格系数

单请求成本 = (输入 × 输入有效单价 + (输出 + 推理) × 输出价 × 价格系数) / 1M
混合单价   = 单请求成本 / (输入 + 输出) × 1M
可用 token = 预算 / 混合单价 × 1M
```

`p_cache`、`p_in`、`p_write` 分别是模型的缓存价、输入价与缓存写入价。模型库显示的是谷时基准价（1×），峰时按倍数上浮。DeepSeek 默认峰时 2×、谷时 1×。

## 平台支持

| 平台 | 支持级别 |
| --- | --- |
| macOS · Windows · Android | Tier 1 |
| Web · Linux · iOS | Tier 2 |

## 文档

- [使用与计算说明](docs/guide.zh-CN.md)
- [模型库与价格](docs/models.zh-CN.md)
- [开发、构建与图标](docs/development.zh-CN.md)

## 许可证

[MIT](LICENSE) © 2026 0x574859
