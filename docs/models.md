# Model library

[简体中文](models.zh-CN.md) · English

## Source and snapshot

- Source: [opencode.ai/console/go — Pricing](https://opencode.ai/console/go#pricing)
- Snapshot: **2026-12-05**
- Models: **31**
- Prices are USD list prices per 1M tokens. OpenCode subscription discounts are ignored.
- CNY prices are converted from USD with the exchange-rate rule in Settings; they are not OpenCode's own CNY quotes.

The source of truth is [`lib/data/default_models.dart`](../lib/data/default_models.dart).

## Representative prices

| Model | Cache input | Cache write | Input | Output | Channel |
| --- | --- | --- | --- | --- | --- |
| DeepSeek V4.1 Flash 1017 | $0.003 | $0 | $0.15 | $0.6 | OpenCode Go |
| DeepSeek V4 Pro | $0.022 | $0 | $0.66 | $1.98 | OpenCode Go |
| GLM-5.3 | $0.26 | $0 | $1.4 | $4.4 | OpenCode Go |
| GLM-5.4 | $0.26 | $0 | $1.4 | $4.4 | OpenCode Go |
| MiniMax M4 | $0.05 | $0 | $0.8 | $3.1 | OpenCode Go |
| Step 5 | $0.1 | $0 | $1 | $2.7 | OpenCode Go |
| Claude Haiku 5.5 | $0.01 | $0.125 | $0.1 | $0.5 | OpenCode Go |
| GPT-5.6 Luna | $0.02 | $0.25 (30m) | $0.2 | $1.2 | OpenCode Go |
| Gemini 4 Argon | $0.2 | $0 | $4 | $20 | OpenCode Go |

The app contains the full set, including free models and region notes. Prices can be edited per model; the table above is only the default snapshot.

## Long-context tiers

Long-context pricing applies to the **entire request**: once the input reaches the threshold, input, cache and output all use that tier's multipliers.

- Grok 4.7: 200K+, 2× for the whole request.
- GPT-6: 272K+, 2× input / 1.5× output.
- Claude Haiku 5.5: 100K+, 5×.

The planner warns when the current input already enters a long-context tier.

## Cache writes

Models can define short- and long-TTL cache-write prices. When long TTL is selected, `cacheWriteLong` is used if set; otherwise the short-TTL price is the fallback.

## Free models

Free models appear in results with **Free / ∞ tokens** and do not consume budget. They are excluded from total spend but remain visible in mixes and comparisons.

## Channels

- Default channel: **OpenCode Go**.
- Custom channels can be added (DeepSeek, OpenRouter, etc.).
- Models can be assigned to any channel in the model editor.
- Deleting a custom channel moves its models back to the default channel; prices are kept.

## Search and visibility

- Search by model or vendor.
- Filter by channel.
- Hide/show models. Hidden models disappear from the planner mix picker and comparison page, but their prices stay in the library.

## Exchange rate

- Default: **1 USD = 6.70 CNY**.
- Presets: 6.6667, 6.70, 6.8182, 7.20.
- Custom rate and rounding precision are supported.
- CNY = USD × rate, rounded to the selected precision.

The default rate is anchored to DeepSeek's official dual-currency prices, so it is an estimate rather than an official OpenCode rate.

## Local data

The library, custom models, plans and settings are stored locally with `shared_preferences`; the app does not send data to a server.

The current storage key is `fish_rice.data.v3`. Incompatible or corrupt data is discarded and the app falls back to defaults. There is intentionally no data migration: the project has not been released yet, so old formats are simply ignored.
