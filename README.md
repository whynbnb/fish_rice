<p align="center">
  <img src="assets/icon/app_icon.png" width="132" alt="fish_rice icon">
</p>

<h1 align="center">fish_rice</h1>

<p align="center"><strong>Big Fat Fish × Rice — a token budget calculator.</strong></p>

<p align="center">
  <a href="README.zh-CN.md">简体中文</a> · English
</p>

<p align="center">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-yellow.svg"></a>
  <a href="https://dart.dev"><img alt="Dart 3.14" src="https://img.shields.io/badge/Dart-3.14-0175C2?logo=dart&logoColor=white"></a>
  <a href="https://flutter.dev"><img alt="Flutter 3.50" src="https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white"></a>
</p>

> Built with Vibe Coding (DeepSeek V4.1 Flash 1017 / OpenCode)

`fish_rice` is a cross-platform calculator for **token plans** and **coding plans**. Enter a budget, cache hit rate and typical input/output, and see how many tokens that budget buys. Mix several models by budget or token share to compare allocation and cost.

The name combines DeepSeek's mascot "Big Fat Fish" with "rice" — a homophone for tokens in Chinese. The budget is the meal; tokens are the rice.

## Screenshots

| Planner | Models | Scenario compare |
| --- | --- | --- |
| ![Planner](docs/screenshots/planner.png) | ![Models](docs/screenshots/models.png) | ![Scenario compare](docs/screenshots/scenarios.png) |

> Screenshots use example data. A fresh install starts with no budget or mix; the default call profile is **OpenCode Go typical**.

## Features

- **Budget → tokens**: USD or CNY, one-off / weekly / monthly periods.
- **Cache-aware pricing**: cache hit rate, cache writes, short/long TTL and reasoning tokens.
- **Multi-turn tasks**: context growth, compaction, per-turn cache curves and turn-by-turn costs.
- **Real price tiers**: peak/off-peak pricing, long-context tiers and per-model multipliers (decimals, integers, fractions).
- **Model mixing**: split a budget by budget share or by token share.
- **Comparison tools**: model ranking, reverse budget, sensitivity scans, crossover points and task estimates.
- **Quota planning**: OpenCode Go / Go Plus windows, usage pacing, overage and break-even.
- **Local-first library**: 31 models from OpenCode Go, custom channels, search, hide/show, dual currency, no account or network.

## Quick start

Requires Flutter 3.50+ and Dart 3.14+.

```bash
flutter pub get
flutter run -d macos      # or windows / android
```

Build:

```bash
flutter build apk --release
flutter build macos
```

See [Development](docs/development.md) for all build targets, Android signing and icon generation.

## How it calculates

```text
price factor = (peak share × peak multiplier
              + off-peak share × off-peak multiplier
              + remaining share × 1) × model multiplier

input price = (cache rate × p_cache
             + miss rate × ((1 - write share) × p_in
                          + write share × p_write)) × price factor

request cost  = (input × input price + (output + reasoning) × output price × price factor) / 1M
blended price = request cost / (input + output) × 1M
tokens        = budget / blended price × 1M
```

`p_cache`, `p_in` and `p_write` are the model's cache, input and cache-write prices. The library price is the off-peak baseline (1×); peak pricing is a multiple of it. For DeepSeek the defaults are peak 2× and off-peak 1×.

## Platform support

| Platform | Support |
| --- | --- |
| macOS · Windows · Android | Tier 1 |
| Web · Linux · iOS | Tier 2 |

## Documentation

- [Guide & calculation details](docs/guide.md)
- [Model library & pricing](docs/models.md)
- [Development, build & icons](docs/development.md)

## License

[MIT](LICENSE) © 2026 0x574859
