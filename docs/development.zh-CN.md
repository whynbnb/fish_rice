# 开发说明

[English](development.md) · 简体中文

## 环境要求

- Flutter **3.50+**
- Dart **3.14+**
- 对应平台的工具链：Xcode（macOS / iOS）、Visual Studio（Windows）、Android SDK（Android）

## 运行

```bash
flutter pub get

flutter run -d macos
flutter run -d windows      # 需要在 Windows 上
flutter run -d android
```

## 构建

```bash
flutter build macos
flutter build windows        # 需要在 Windows 上
flutter build apk --release
flutter build web            # tier 2
flutter build linux          # 需要在 Linux 上
flutter build ios            # 需要 Xcode + 签名
```

### Android

- Android Gradle 配置优先使用阿里云 Maven 镜像，无法访问时回退到 Google Maven。
- 正式分发前，把 `android/key.properties.example` 复制为 `android/key.properties` 并填写 keystore 信息。
- 没有 `key.properties` 时，release 构建会回退到 debug 签名，仅适合本地验证。

## 测试

```bash
flutter test
flutter analyze
```

`flutter test` 覆盖计算引擎、状态、套餐逻辑、方案与 UI smoke test。

## 图标

图标源文件是 `assets/icon/app_icon_source.png`。重新生成全部平台图标：

```bash
dart run tool/gen_icons.dart
```

脚本会：

1. 按内容边界裁出插画。
2. 按各平台安全区生成主图。
3. 调用 `flutter_launcher_icons` 生成 Android / iOS / macOS / Windows / Web 图标。
4. 用更小安全区的版本覆盖 Web maskable 图标。
5. 生成 Windows 多尺寸 ICO。
6. 生成 256px PNG 供 Linux 窗口图标使用。

安全区比例：

| 目标 | 插画占比 |
| --- | --- |
| Android 自适应前景 | 56%（保证计算器不被圆形遮罩裁掉） |
| iOS / Android 传统图标 / Windows / Web | 80% |
| Web maskable | 62%（落在 80% 安全圆） |
| macOS 底板 | 底板 82%，插画 66% |
| Linux 窗口图标 | 80% |

## 目录结构

```text
lib/
  core/            数字 / token / 金额格式化
  data/            opencode 模型价格快照
  logic/           预算、套餐与倍率计算引擎
  models/          模型、币种、规划配置
  services/        shared_preferences 本地存储
  state/           全局 AppState
  ui/
    pages/         规划器 / 方案 / 对比 / 模型库 / 设置
    widgets/       品牌插画、玻璃卡片、输入组件
    theme.dart     海洋 + 米饭主题
```

## 设计说明

- 深海蓝作为主色，米饭米白作为浅色背景，橙色对应大肥鱼。
- 桌面使用侧边栏 + 双栏布局；移动端使用底部导航 + 单列。
- 数字使用 tabular figures，预算和 token 会有数值滚动动画。
- 品牌插画由 `CustomPainter` 绘制；应用图标使用独立源图生成。

## 本地数据

- 存储：`shared_preferences`，key 为 `fish_rice.data.v3`。
- 应用本地优先，不请求网络 API 获取价格或方案。
- 不兼容或损坏的数据会被直接忽略，回退到默认状态。
- 没有迁移层：项目尚未发版，旧格式直接丢弃。
