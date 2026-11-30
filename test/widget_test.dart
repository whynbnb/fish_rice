import 'package:fish_rice/main.dart';
import 'package:fish_rice/services/app_store.dart';
import 'package:fish_rice/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('planner renders budget and result', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.open();
    final state = AppState(store)..load();

    await tester.pumpWidget(FishRiceApp(state: state));
    await tester.pumpAndSettle();

    expect(find.text('用量规划'), findsWidgets);
    expect(find.text('目标预算'), findsOneWidget);
    expect(find.text('可用 token'), findsOneWidget);
  });
}
