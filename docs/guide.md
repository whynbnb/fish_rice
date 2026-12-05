# Guide & calculation details

[简体中文](guide.zh-CN.md) · English

This document explains how `fish_rice` turns a budget into tokens. For the built-in model data, see [models.md](models.md); for build and development instructions, see [development.md](development.md).

## Per-request pricing

Each request is priced with the cache hit rate and the active price tier:

```text
if input >= long-context threshold:
    p_cache / p_in / p_out = base price × tier multipliers

price factor = (peak share × peak multiplier
              + off-peak share × off-peak multiplier
              + remaining share × 1)
              × model multiplier

input price = cache rate × p_cache × price factor
            + (1 - cache rate) × ((1 - write share) × p_in
                                 + write share × p_write) × price factor

request cost = (input × input price
              + (output + reasoning) × p_out × price factor) / 1M

blended price = request cost / (input + output) × 1M
tokens affordable = budget / blended price × 1M
multiplier vs DeepSeek = model blended price / DeepSeek blended price
```

### Peak / off-peak pricing

Peak and off-peak shares are configurable; the remaining share is charged at the normal 1× price.

- The price shown in the model library is the **off-peak baseline (1×)**.
- Peak price = baseline × model peak multiplier.
- DeepSeek defaults to peak 2× and off-peak 1×, so peak is exactly twice the off-peak price.
- The multipliers belong to the model and are shared between the model editor and the planner mix rows.

### Cache writes and TTL

`writeShare` is the share of cache misses that are written to cache. That portion is priced at the cache-write price instead of the normal input price.

- Short and long TTL are supported (for example 5m/1h or 30m/12h).
- Long TTL uses `cacheWriteLong` when available and falls back to the short-TTL price.
- The net cache saving shown in results deducts the cache-write premium.

### Token input modes

Input can be entered in two ways:

- **Cache rate**: total input plus a cache hit rate.
- **Fresh + cached**: fresh input `F` and cached input `C`; the app derives total input `F + C` and hit rate `C / (F + C)`.

Reasoning / thinking tokens are billed at the output price and included in both output and total tokens.

## Multi-turn tasks

In task mode, context accumulates across turns:

```text
task input = Σ context at turn t
task output = turns × output per turn
task cost = cache-adjusted input cost + output cost + compaction cost
tasks affordable = budget / task cost
```

### Per-turn cache curve

- Turn 1 uses the first-turn hit rate.
- The rate then ramps linearly to the steady rate over the configured ramp turns.
- After context compaction, the curve restarts from the first-turn rate.
- Turn-by-turn cost cards show context, hit rate and cost for each turn.
- When the curve is disabled, a single cache rate is used.

### Context compaction

Compaction cost is the cost of reading the current context plus emitting the summary. A smaller compacted context reduces later resends, but compaction itself is not free.

## Quota limits

OpenCode Go and Go Plus are modeled as a monthly fee plus a per-model monthly USD allowance. The same allowance is shared across windows:

```text
5-hour window  = monthly allowance × 20%
weekly window  = monthly allowance × 50%
monthly window = monthly allowance × 100%
requests per window = window allowance / request cost
```

- Each model can override its Go / Go Plus allowance; blank uses the plan default.
- Allowance multiplier = monthly allowance / monthly fee.
- Pay-as-you-go break-even = monthly fee / request cost.
- Defaults: Go $10 / $60, Go Plus $40 / $180.

### Usage pacing and overage

Usage is assumed to be spread evenly through the day:

```text
covered daily spend = min(daily spend,
                          5-hour allowance × windows per day,
                          weekly allowance / 7,
                          monthly allowance / 30)
30-day overflow     = (daily spend - covered daily spend) × 30
Go + overflow cost  = monthly fee + 30-day overflow
```

The quota card first identifies the bottleneck (5-hour / weekly / monthly), then reports in-quota tasks and savings. When "pay for overage" is off, only in-quota usage counts toward savings.

## Sensitivity analysis

The compare page can:

- Fix the budget and scan cache hit rate from 0% to 100%, showing affordable tokens and blended price.
- Fix the call profile and scan input length from 10K to 500K, exposing long-context tier jumps.
- Compute cache-write payback: `(write price - input price) / (input price - cache read price)`.

## Model crossover

- **Cache-rate crossover**: treat each model's cost as a linear function of hit rate and solve for equality; the cheaper model is recommended below / above that point.
- **Input-length crossover**: sample from 10K to 1M, find the reversal interval and mark long-context tiers.
- Both use the current call profile and model multipliers, so they update when the calculation mode or multipliers change.

## Reverse calculation

- **Target tokens → budget**: given a desired token volume, compute the required budget for each model.
- **Target requests / tasks → budget and tokens**: given a request count (per-request mode) or task count (per-task mode), compute cost, total tokens and turns. Task mode multiplies by turns per task.

## Task estimates

Total tasks are divided by relative effort, using one request as 1:

| Task | Relative effort |
| --- | --- |
| One-shot edit | 1 |
| Bug fix | 3 |
| Small CLI | 6 |
| Feature PR | 12 |
| Weekend project | 24 |

These are order-of-magnitude references. Project complexity, model capability and retry count can change the real result. In per-request mode, tasks equal requests; in per-task mode, each multi-turn task counts as one task.

## Cache-rate range

Result cards also show the affordable-token range at cache rate ±10 percentage points. The range adjusts the fixed cache rate, the first-turn rate and the steady rate together, then recomputes the result. This keeps the fact that cache rate is an estimate visible in the output.

## Call profiles

| Profile | Cache rate | Writes | Typical input | Typical output | Basis |
| --- | --- | --- | --- | --- | --- |
| OpenCode Go typical | 98.8% | 0% | 65,800 | 250 | Assumption used by opencode to calculate Go limits (800 new + 65,000 cached + 250 output) |
| OpenCode measured | 94% | 1% | 95,000 | 250 | Requesty 2026-10: 93.75% cache rate, ~95K average input |
| Claude Code measured | 85% | 5% | 84,000 | 300 | Requesty 2026-10: 85.22% cache rate, ~84K average input |
| Long context | 95% | 1% | 150,000 | 300 | Agent Burn Index 2026-10 input distribution (median 99.7K, p90 280K) |
| Light Q&A | 50% | 0% | 4,000 | 600 | Non-agent scenario estimate |

References:

- [Requesty — coding agent cache hit rate, Oct 2026](https://www.requesty.ai/data/coding-agent-cache-hit-rate-oct-2026)
- [Standard Compute — Agent Burn Index, Oct 2026](https://standardcompute.com/agent-burn-index)
- [Ruvicode — coding agent token usage per task](https://ruvicode.com/blog/coding-agent-token-usage-per-task)

Selecting a preset fills its values; editing any value switches the profile to "Custom". The default profile is **OpenCode Go typical**, and the budget still starts at 0.

## Mixing models

Mix weights are normalized into shares:

- **By budget**: split the budget by weight.
- **By usage**: split tokens by weight and allocate cost.

Both modes keep total spend equal to the budget. Free models do not consume budget and are excluded from total spend.

## Exchange rate

The CNY price is USD price × exchange rate, rounded to the configured precision. The default rate is 6.70, derived from DeepSeek's official dual-currency prices: Flash `$0.15 ↔ ¥1` is about 6.67, Pro `$1.98 ↔ ¥13.5` is about 6.82.

The rate and precision can be changed in **Settings → Exchange rate**. "Recalculate" rewrites all CNY prices; the model editor can also convert an individual model.
