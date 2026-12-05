import 'package:fish_rice/models/planner_config.dart';
import 'package:fish_rice/services/app_store.dart';
import 'package:fish_rice/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('按新鲜输入设置时保留缓存读取并重算总输入', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(await AppStore.open())..load();
    state.setInputPerRequest(1000);
    state.setCacheHitRate(0.5);

    state.setFreshInputTokens(700);
    expect(state.config.inputPerRequest, closeTo(1200, 1e-9));
    expect(state.config.cacheHitRate, closeTo(500 / 1200, 1e-9));

    state.setCacheReadTokens(300);
    expect(state.config.inputPerRequest, closeTo(1000, 1e-9));
    expect(state.config.cacheHitRate, closeTo(0.3, 1e-9));
  });

  test('token 结构模式下总输入与命中率保持一致', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(await AppStore.open())..load();
    state.setInputMode(InputMode.tokenStructure);
    state.setInputPerRequest(800);
    state.setCacheHitRate(0);
    state.setCacheReadTokens(50000);

    expect(state.config.inputMode, InputMode.tokenStructure);
    expect(state.config.inputPerRequest, closeTo(50800, 1e-9));
    expect(state.config.cacheHitRate, closeTo(50000 / 50800, 1e-9));
  });

  test('输入方式可序列化', () {
    final copy = PlannerConfig.fromJson(
      const PlannerConfig(inputMode: InputMode.tokenStructure).toJson(),
    );
    expect(copy.inputMode, InputMode.tokenStructure);
    expect(PlannerConfig.fromJson(const {}).inputMode, InputMode.cacheRate);
  });
}
