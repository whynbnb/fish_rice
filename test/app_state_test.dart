import 'package:fish_rice/data/call_profiles.dart';
import 'package:fish_rice/models/channel.dart';
import 'package:fish_rice/models/planner_config.dart';
import 'package:fish_rice/services/app_store.dart';
import 'package:fish_rice/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('默认不携带任何用户数据，模型库来自 opencode', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(await AppStore.open())..load();

    expect(state.models.length, 32);
    expect(state.channels.length, 1);
    expect(state.channels.first.id, kDefaultChannelId);
    expect(state.models.first.id, kBaseModelId);
    expect(state.config.budget, 0);
    expect(state.config.profileId, kDefaultProfileId);
    expect(state.config.inputPerRequest, kDefaultInputPerRequest);
    expect(state.config.mix, isEmpty);
    expect(state.visibleModels.length, 32);
    expect(state.hiddenCount, 0);
    expect(state.plan.isEmpty, isTrue);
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
    expect(state.scenarioPlan(state.scenarios.first).totalTokens,
        greaterThan(0));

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
