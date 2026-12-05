import 'package:fish_rice/services/app_store.dart';
import 'package:fish_rice/state/app_state.dart';
import 'package:fish_rice/ui/pages/settings_page.dart';
import 'package:fish_rice/ui/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('设置页展示汇率换算并可重算', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState(await AppStore.open())..load();

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.dark),
        home: Scaffold(body: SettingsPage(state: state)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('汇率换算'), findsOneWidget);
    expect(find.text('重算'), findsOneWidget);
    expect(find.text('示例：\$0.15 × 6.7 = ¥1.005'), findsOneWidget);

    await tester.tap(find.text('DS Flash 6.67'));
    await tester.pumpAndSettle();
    expect(state.exchange.rate, closeTo(6.6667, 1e-9));
    expect(find.text('示例：\$0.15 × 6.6667 = ¥1'), findsOneWidget);

    await tester.tap(find.text('重算'));
    await tester.pumpAndSettle();
    final base = state.modelById('deepseek-v4.1-flash')!;
    expect(base.cny.input, closeTo(1.0, 1e-9));
  });
}
