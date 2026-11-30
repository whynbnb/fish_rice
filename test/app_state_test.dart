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
    expect(state.models.first.id, kBaseModelId);
    expect(state.config.budget, 0);
    expect(state.config.cacheHitRate, 0);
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
}
