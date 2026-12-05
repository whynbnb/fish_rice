import 'package:fish_rice/data/call_profiles.dart';
import 'package:fish_rice/models/channel.dart';
import 'package:fish_rice/models/model_spec.dart';
import 'package:fish_rice/models/plan_config.dart';
import 'package:fish_rice/models/planner_config.dart';
import 'package:fish_rice/models/saved_plan.dart';
import 'package:fish_rice/services/app_store.dart';
import 'package:fish_rice/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('默认不携带任何用户数据，模型库来自 opencode', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(await AppStore.open())..load();

    expect(state.models.length, 31);
    expect(state.channels.length, 1);
    expect(state.channels.first.id, kDefaultChannelId);
    expect(state.models.first.id, kBaseModelId);
    expect(state.config.budget, 0);
    expect(state.config.profileId, kDefaultProfileId);
    expect(state.config.inputPerRequest, kDefaultInputPerRequest);
    expect(state.config.mix, isEmpty);
    expect(state.visibleModels.length, 31);
    expect(state.hiddenCount, 0);
    expect(state.plan.isEmpty, isTrue);
  });

  test('持久化写入可手动 flush', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.open();
    final state = AppState(store)..load();
    state.setBudget(10);
    await state.flushPersistence();

    final raw = store.decode(store.read())!;
    expect((raw['config'] as Map)['budget'], 10);
  });

  test('本地数据损坏时回退到默认状态', () async {
    SharedPreferences.setMockInitialValues({
      'fish_rice.data.v2': '{"theme":123,"catalogVersion":"bad"}',
    });
    final state = AppState(await AppStore.open())..load();

    expect(state.models.length, 31);
    expect(state.themeMode.name, 'system');
    expect(state.scenarios, isEmpty);
  });

  test('人民币价格按汇率规则换算并可重算', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(await AppStore.open())..load();

    expect(state.exchange.rate, 6.7);
    final base = state.modelById(kBaseModelId)!;
    expect(base.cny.input, closeTo(1.005, 1e-9));
    expect(base.cny.output, closeTo(4.02, 1e-9));

    state.setExchangeRate(7.2);
    state.setExchangeDecimals(2);
    final count = state.applyExchangeToModels();
    expect(count, 31);
    expect(state.modelById(kBaseModelId)!.cny.input, closeTo(1.08, 1e-9));
    expect(state.modelById(kBaseModelId)!.cny.output, closeTo(4.32, 1e-9));
  });

  test('内置模型同步完整，非 DeepSeek 模型没有峰时加价', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(await AppStore.open())..load();

    expect(state.models.length, 31);
    expect(state.modelById('glm-5.3')!.peakMultiplier, 1);
    expect(state.modelById('gemini-4-argon')!.peakMultiplier, 1);
    expect(state.modelById('deepseek-v4.1-flash')!.peakMultiplier, 2);
    expect(state.modelById('deepseek-v4.1-flash')!.offPeakMultiplier, 1);
    expect(state.modelById('deepseek-v4-pro')!.offPeakMultiplier, 1);
    expect(state.modelById('glm-5.3')!.offPeakMultiplier, 1);
    expect(state.modelById('gemini-4-argon')!.usd.input, 4);
    expect(state.modelById('glm-5.4')!.note, contains('2026-12-03'));

    for (final model in state.models) {
      if (model.usd.isZero) continue;
      expect(
        model.cny.input,
        closeTo(model.usd.input * 6.7, 0.0001),
        reason: model.id,
      );
      expect(
        model.cny.output,
        closeTo(model.usd.output * 6.7, 0.0001),
        reason: model.id,
      );
    }
  });

  test('旧版模型库启动时自动合并到当前快照', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.open();
    final state = AppState(store)..load();
    state.saveModel(
      state.modelById('glm-5.3')!.copyWith(priceMultiplier: 0.8, hidden: true),
    );
    state.addMixModel('glm-5.3');
    await state.flushPersistence();

    final raw = store.decode(store.read())!;
    raw.remove('catalogVersion');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fish_rice.data.v2', store.encode(raw));

    final next = AppState(await AppStore.open())..load();
    expect(next.models.length, 31);
    expect(next.modelById('glm-5.3')!.priceMultiplier, 0.8);
    expect(next.modelById('glm-5.3')!.hidden, true);
    expect(next.modelById('step-5')!.name, 'Step 5');
    expect(next.config.mix.single.modelId, 'glm-5.3');
  });

  test('模型库清空后重启保持为空', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(await AppStore.open())..load();
    for (final model in [...state.models]) {
      state.removeModel(model.id);
    }
    expect(state.models, isEmpty);
    await state.flushPersistence();

    final next = AppState(await AppStore.open())..load();
    expect(next.models, isEmpty);
  });

  test('模型库升级保留用户额度、上下文与备注', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.open();
    final state = AppState(store)..load();
    state.setExchangeRate(7.2);
    state.applyExchangeToModels();
    state.saveModel(
      state
          .modelById('glm-5.3')!
          .copyWith(
            goAllowance: 123,
            goPlusAllowance: 456,
            contextWindow: 123456,
            note: '自定义备注',
          ),
    );
    await state.flushPersistence();

    final raw = store.decode(store.read())!;
    raw.remove('catalogVersion');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fish_rice.data.v2', store.encode(raw));

    final next = AppState(await AppStore.open())..load();
    final model = next.modelById('glm-5.3')!;
    expect(model.goAllowance, 123);
    expect(model.goPlusAllowance, 456);
    expect(model.contextWindow, 123456);
    expect(model.note, '自定义备注');
    expect(model.cny.input, closeTo(model.usd.input * 7.2, 0.0001));
  });

  test('规划结果按状态版本缓存', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(await AppStore.open())..load();
    state.setBudget(100);
    state.addMixModel(kBaseModelId);
    state.saveCurrentScenario();

    final plan = state.plan;
    final range = state.planTokenRange;
    final compare = state.comparisonPlans;
    final scenarios = state.scenarioPlans;
    expect(identical(state.plan, plan), isTrue);
    expect(identical(state.planTokenRange, range), isTrue);
    expect(identical(state.comparisonPlans, compare), isTrue);
    expect(identical(state.scenarioPlans, scenarios), isTrue);

    state.setBudget(200);
    expect(identical(state.plan, plan), isFalse);
    expect(identical(state.planTokenRange, range), isFalse);
    expect(identical(state.comparisonPlans, compare), isFalse);
    expect(identical(state.scenarioPlans, scenarios), isFalse);
  });

  test('模型库升级修正 v5 的错误谷时倍率并保留自定义', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.open();
    final state = AppState(store)..load();
    // 模拟 v5 本地数据：DeepSeek 被写成 0.5×，用户自定义的 GLM 保持不变。
    state.saveModel(
      state.modelById(kBaseModelId)!.copyWith(offPeakMultiplier: 0.5),
    );
    state.saveModel(
      state.modelById('deepseek-v4-pro')!.copyWith(offPeakMultiplier: 0.5),
    );
    state.saveModel(
      state.modelById('glm-5.3')!.copyWith(offPeakMultiplier: 0.8),
    );
    await state.flushPersistence();

    final raw = store.decode(store.read())!;
    raw['catalogVersion'] = 5;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fish_rice.data.v2', store.encode(raw));

    final next = AppState(await AppStore.open())..load();
    expect(next.modelById(kBaseModelId)!.offPeakMultiplier, 1);
    expect(next.modelById('deepseek-v4-pro')!.offPeakMultiplier, 1);
    expect(next.modelById('glm-5.3')!.offPeakMultiplier, 0.8);
  });

  test('隐藏模型后计划与混搭同步移除', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(await AppStore.open())..load();
    state.setBudget(100);
    state.setCacheHitRate(0.6);
    state.setInputPerRequest(20000);
    state.setOutputPerRequest(2000);
    state.addMixModel(kBaseModelId);
    state.addMixModel('glm-5.3');

    expect(state.plan.usages.length, 2);
    expect(state.plan.totalTokens, greaterThan(0));

    state.toggleModelVisibility(kBaseModelId);
    expect(state.hiddenCount, 1);
    expect(state.visibleModels.any((m) => m.id == kBaseModelId), isFalse);
    expect(state.config.mix.any((e) => e.modelId == kBaseModelId), isFalse);
    expect(state.plan.usages.length, 1);

    state.toggleModelVisibility(kBaseModelId);
    expect(state.hiddenCount, 0);
    expect(state.visibleModels.any((m) => m.id == kBaseModelId), isTrue);
  });

  test('隐藏基准模型后倍率基准保持不变', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(await AppStore.open())..load();
    state.setBudget(100);
    state.setCacheHitRate(0.6);
    state.setInputPerRequest(20000);
    state.setOutputPerRequest(2000);
    state.addMixModel('glm-5.3');

    final before = state.plan.usages.single.multiplier;
    state.toggleModelVisibility(kBaseModelId);

    expect(state.plan.usages.single.multiplier, closeTo(before, 1e-9));
  });

  test('混搭只剩一个模型时也能移除，清空后计划为空', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(await AppStore.open())..load();
    state.setBudget(100);
    state.addMixModel(kBaseModelId);

    expect(state.config.mix.length, 1);
    expect(state.plan.usages.length, 1);

    state.removeMixModel(kBaseModelId);
    expect(state.config.mix, isEmpty);
    expect(state.plan.isEmpty, isTrue);
  });

  test('调用画像预设可切换，手动修改后变为自定义', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(await AppStore.open())..load();

    state.applyCallProfile('claude-code');
    expect(state.config.profileId, 'claude-code');
    expect(state.config.cacheHitRate, 0.85);
    expect(state.config.inputPerRequest, 84000);
    expect(state.config.outputPerRequest, 300);

    state.setCacheHitRate(0.9);
    expect(state.config.profileId, kCustomProfileId);
    expect(state.config.cacheHitRate, 0.9);
  });

  test('切换套餐档位保留用量节奏', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(await AppStore.open())..load();
    state.setPlanDailyTasks(50);
    state.setPlanDailyWindows(3);
    state.setPlanOverflowToPayg(false);

    state.setPlanTier(PlanTier.goPlus);

    expect(state.planConfig.tier, PlanTier.goPlus);
    expect(state.planConfig.price, 40);
    expect(state.planConfig.allowance, 180);
    expect(state.planConfig.dailyTasks, 50);
    expect(state.planConfig.dailyWindows, 3);
    expect(state.planConfig.overflowToPayg, isFalse);
  });

  test('峰时与谷时占比合计不超过 100%', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(await AppStore.open())..load();

    state.setPeakShare(0.7);
    state.setOffPeakShare(0.5);
    expect(state.config.peakShare, closeTo(0.7, 1e-9));
    expect(state.config.offPeakShare, closeTo(0.3, 1e-9));

    state.setPeakShare(0.2);
    state.setOffPeakShare(0.4);
    expect(state.config.offPeakShare, closeTo(0.4, 1e-9));

    state.setPeakShare(0.8);
    expect(state.config.peakShare, closeTo(0.6, 1e-9));
    expect(state.config.offPeakShare, closeTo(0.4, 1e-9));
  });

  test('保存多个方案、自动命名并载入', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(await AppStore.open())..load();
    state.setBudget(100);
    state.setInputPerRequest(20000);
    state.setOutputPerRequest(2000);
    state.addMixModel(kBaseModelId);
    state.addMixModel('glm-5.3');
    state.setMixWeight(kBaseModelId, 0.25);
    state.setMixWeight('glm-5.3', 0.75);
    state.setCacheHitRate(0.95);

    final first = state.saveCurrentScenario();
    expect(first, '缓存 95% · 1:3');
    expect(state.scenarios.length, 1);
    expect(
      state.scenarioPlan(state.scenarios.first).totalTokens,
      greaterThan(0),
    );

    state.setCacheHitRate(0.98);
    state.setMixWeight(kBaseModelId, 0.5);
    state.setMixWeight('glm-5.3', 0.5);
    final second = state.saveCurrentScenario();
    expect(second, '缓存 98% · 1:1');
    expect(state.scenarios.length, 2);
    expect(state.scenarios.first.name, second);

    final oldId = state.scenarios.last.id;
    state.applyScenario(oldId);
    expect(state.config.cacheHitRate, 0.95);
    expect(state.config.mix.first.weight, 0.25);

    state.renameScenario(oldId, '95 缓存 / 1:3');
    expect(
      state.scenarios.firstWhere((scenario) => scenario.id == oldId).name,
      '95 缓存 / 1:3',
    );

    state.removeScenario(oldId);
    expect(state.scenarios.length, 1);
  });

  test('方案保存模型价格快照，后续改价不影响结果', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(await AppStore.open())..load();
    state.setBudget(10);
    state.setCacheHitRate(0.6);
    state.setInputPerRequest(20000);
    state.setOutputPerRequest(2000);
    state.addMixModel(kBaseModelId);
    state.saveCurrentScenario();

    final before = state.scenarioPlan(state.scenarios.first).totalTokens;
    expect(state.scenarios.first.models, isNotEmpty);

    final base = state.modelById(kBaseModelId)!;
    state.saveModel(
      base.copyWith(
        usd: const TokenPricing(cacheInput: 0.003, input: 30, output: 120),
      ),
    );

    final after = state.scenarioPlan(state.scenarios.first).totalTokens;
    expect(after, closeTo(before, 1e-9));
  });

  test('方案快照可序列化', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(await AppStore.open())..load();
    state.addMixModel(kBaseModelId);
    state.saveCurrentScenario();

    final saved = state.scenarios.first;
    final copy = SavedPlan.fromJson(saved.toJson());
    expect(copy.models.length, saved.models.length);
    expect(copy.models.first.id, kBaseModelId);
  });

  test('载入方案时过滤当前已隐藏的模型', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(await AppStore.open())..load();
    state.addMixModel(kBaseModelId);
    state.addMixModel('glm-5.3');
    state.saveCurrentScenario();
    final id = state.scenarios.first.id;

    state.toggleModelVisibility(kBaseModelId);
    state.applyScenario(id);

    expect(
      state.config.mix.any((entry) => entry.modelId == kBaseModelId),
      isFalse,
    );
    expect(state.config.mix.any((entry) => entry.modelId == 'glm-5.3'), isTrue);
  });

  test('重置全部设置会清空方案', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(await AppStore.open())..load();
    state.setBudget(100);
    state.saveCurrentScenario();
    expect(state.scenarios, isNotEmpty);

    state.resetAll();
    expect(state.scenarios, isEmpty);
    expect(state.config.budget, 0);
    expect(state.models.length, 31);
  });

  test('自定义渠道，删除后模型回到默认渠道', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(await AppStore.open())..load();

    state.addChannel('DeepSeek');
    final custom = state.channels.last;
    expect(custom.name, 'DeepSeek');

    final base = state.modelById(kBaseModelId)!;
    state.saveModel(base.copyWith(channelId: custom.id));
    expect(state.modelById(kBaseModelId)!.channelId, custom.id);

    state.removeChannel(custom.id);
    expect(state.channels.length, 1);
    expect(state.modelById(kBaseModelId)!.channelId, kDefaultChannelId);
  });
}
