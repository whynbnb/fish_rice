import '../models/model_spec.dart';
import '../models/planner_config.dart';


/// 内置模型。DeepSeek 价格来自用户给定数据；其余为可编辑的示例。
const List<ModelSpec> kDefaultModels = [
  ModelSpec(
    id: kBaseModelId,
    name: 'DeepSeek V4.1 Flash',
    vendor: 'DeepSeek',
    cny: TokenPricing(cacheInput: 0.02, input: 1, output: 4),
    usd: TokenPricing(cacheInput: 0.003, input: 0.15, output: 0.6),
    peakMultiplier: 2,
    note: '1017 版本 · 命中缓存 / 输入 / 输出（每百万 token）',
    colorIndex: 0,
    builtIn: true,
  ),
  ModelSpec(
    id: 'glm-2x',
    name: 'GLM（2× DS）',
    vendor: 'Zhipu',
    cny: TokenPricing(cacheInput: 0.04, input: 2, output: 8),
    usd: TokenPricing(cacheInput: 0.006, input: 0.3, output: 1.2),
    peakMultiplier: 2,
    note: '按 DeepSeek 两倍倍率估算，可编辑成真实价格',
    colorIndex: 1,
    builtIn: true,
  ),
  ModelSpec(
    id: 'claude-sonnet',
    name: 'Claude Sonnet（示例）',
    vendor: 'Anthropic',
    cny: TokenPricing(cacheInput: 2.13, input: 21.3, output: 106.5),
    usd: TokenPricing(cacheInput: 0.3, input: 3, output: 15),
    peakMultiplier: 1,
    note: '示例价格 · 缓存读 / 输入 / 输出，以官方为准',
    colorIndex: 3,
    builtIn: true,
  ),
  ModelSpec(
    id: 'gpt-5.1',
    name: 'GPT-5.1（示例）',
    vendor: 'OpenAI',
    cny: TokenPricing(cacheInput: 0.89, input: 8.88, output: 71),
    usd: TokenPricing(cacheInput: 0.125, input: 1.25, output: 10),
    peakMultiplier: 1,
    note: '示例价格 · 缓存输入 / 输入 / 输出，以官方为准',
    colorIndex: 2,
    builtIn: true,
  ),
];

List<ModelSpec> defaultModelCopy() => [
      for (final model in kDefaultModels) model,
    ];
