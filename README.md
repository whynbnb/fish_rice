# fish_rice

**大肥鱼 × 米饭 = token 预算计算器。**

`fish_rice` 是一个跨平台的 token plan / coding plan 用量计算器：输入预算、缓存命中率、典型输入输出，算出这笔钱还能换来多少 token；也可以把多个模型混搭，按预算或用量份额拆分，看看每种模型分别能吃掉多少。

名字来自 DeepSeek 的拟人形象「大肥鱼」和 token 的谐音「米饭」——预算是饭，token 是米。

![fish_rice icon](assets/icon/app_icon.png)

## 界面

![规划器](docs/screenshots/planner.png)

<p align="center"><img src="docs/screenshots/mobile.png" width="300" alt="移动端" /></p>

## 功能

- **预算 → token**：目标金额（USD / CNY）、周期（一次性 / 每周 / 每月）、100% 自主设置。
- **调用画像**：理论缓存命中率、典型输入 / 输出 token、输入输出比例、峰时占比。
- **峰值计价**：DeepSeek 峰时 2×，每个模型可单独设置峰时倍数。
- **混搭与倍率**：GLM 2× DS 这类倍率直接由有效单价推导；混搭支持两种拆分方式：
  - **按预算分**：把预算按权重切给每个模型；
  - **按用量分**：按 token 使用比例混搭，自动分摊费用。
- **模型明细**：每个模型的可用 token、请求数、花费、份额、倍率、混合单价。
- **模型对比**：同预算下所有模型的可用 token 排行、有效单价表、目标 token 反算预算。
- **模型库**：内置 DeepSeek V4.1 Flash 价格；其余为可编辑示例；支持自定义模型、双币种价格、峰时倍数。
- **本地优先**：价格、方案、主题全部保存在本机（shared_preferences），不联网。
- **桌面 + 移动**：macOS / Windows / Android 为主，Web / Linux / iOS 为次级支持。

## 计算方式

每条请求的输入成本按缓存命中率折算：

```text
输入有效单价 = cache × p_cache + (1 - cache) × p_in
每条请求成本 = (in × 输入有效单价 + out × p_out) / 1M
混合单价     = 每条请求成本 / (in + out) × 1M
可用 token   = 预算 ÷ 混合单价 × 1M
倍率         = 模型混合单价 ÷ DeepSeek 混合单价
```

峰时价格 = 平时价格 × 峰时倍数，再按峰时占比加权。

混搭时权重归一化为份额：预算模式按份额切预算，用量模式按份额切 token，两者都保持总花费等于预算。

## 内置价格

| 模型 | 缓存输入 | 输入 | 输出 | 备注 |
| --- | --- | --- | --- | --- |
| DeepSeek V4.1 Flash（1017） | ¥0.02 / $0.003 | ¥1 / $0.15 | ¥4 / $0.6 | 基准，峰时 2× |
| GLM（2× DS） | ¥0.04 / $0.006 | ¥2 / $0.3 | ¥8 / $1.2 | 按 2 倍倍率估算的示例 |
| Claude Sonnet（示例） | ¥2.13 / $0.3 | ¥21.3 / $3 | ¥106.5 / $15 | 示例价格 |
| GPT-5.1（示例） | ¥0.89 / $0.125 | ¥8.88 / $1.25 | ¥71 / $10 | 示例价格 |

> 除 DeepSeek V4.1 Flash 外，其余价格仅用于演示对比，请以官方价格为准；所有价格都可以在应用内直接编辑。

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
  data/            内置模型价格
  logic/           预算与倍率计算引擎
  models/          模型、币种、规划配置
  services/        shared_preferences 本地存储
  state/           全局 AppState
  ui/
    pages/         规划器 / 对比 / 模型库 / 设置
    widgets/       品牌插画、玻璃卡片、输入组件
    theme.dart     海洋 + 米饭主题
```

## 设计

- 深海蓝作为主色，米饭米白作为浅色背景，橙色对应大肥鱼。
- 桌面使用侧边栏 + 双栏布局，移动端使用底部导航 + 单列。
- 数字使用 tabular figures，预算和 token 会做数值滚动动画。
- 品牌插画全部由 `CustomPainter` 绘制，不依赖图片资源；应用图标由同一套绘制代码导出。
