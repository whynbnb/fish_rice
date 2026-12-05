import 'package:fish_rice/services/app_store.dart';
import 'package:fish_rice/state/app_state.dart';
import 'package:fish_rice/models/planner_config.dart';
import 'package:fish_rice/ui/pages/models_page.dart';
import 'package:fish_rice/ui/pages/planner_page.dart';
import 'package:fish_rice/ui/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('按倍率填充模型价格', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.open();
    final state = AppState(store)..load();

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.dark),
        home: Scaffold(body: ModelsPage(state: state)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('添加模型'));
    await tester.pumpAndSettle();

    expect(find.text('按 DeepSeek 倍率快速填写'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text('缓存写入'),
      ),
      findsNWidgets(2),
    );
    expect(
      find.descendant(of: find.byType(Dialog), matching: find.text('渠道')),
      findsOneWidget,
    );

    await tester.tap(find.text('填充'));
    await tester.pumpAndSettle();

    // DeepSeek 美元价格 ×2：0.003 -> 0.006，0.15 -> 0.3，0.6 -> 1.2
    expect(find.text('0.006'), findsOneWidget);
    expect(find.text('0.3'), findsOneWidget);
    expect(find.text('1.2'), findsOneWidget);
  });
  testWidgets('规划器混搭行修改折扣与倍数会写回模型', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.open();
    final state = AppState(store)..load();
    state.addMixModel(kBaseModelId);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.dark),
        home: Scaffold(body: PlannerPage(state: state)),
      ),
    );
    await tester.pumpAndSettle();

    final discountField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.labelText == '折扣',
    );
    expect(find.text('价格系数'), findsOneWidget);
    expect(discountField, findsOneWidget);
    await tester.enterText(discountField, '0.8');
    await tester.pumpAndSettle();

    final model = state.modelById(kBaseModelId)!;
    expect(model.discount, closeTo(0.8, 1e-9));
    expect(state.modelById(kBaseModelId)!.discount, closeTo(0.8, 1e-9));
  });
  testWidgets('模型编辑器按汇率换算人民币价格', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.open();
    final state = AppState(store)..load();

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.dark),
        home: Scaffold(body: ModelsPage(state: state)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('添加模型'));
    await tester.pumpAndSettle();

    final fields = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), '汇率测试模型');
    await tester.enterText(fields.at(13), '2');
    await tester.enterText(fields.at(14), '8');
    await tester.ensureVisible(find.text('按汇率换算'));
    await tester.tap(find.text('按汇率换算'));
    await tester.pumpAndSettle();

    final cnyInput = tester.widget<TextField>(fields.at(9)).controller!;
    final cnyOutput = tester.widget<TextField>(fields.at(10)).controller!;
    expect(cnyInput.text, '13.4');
    expect(cnyOutput.text, '53.6');

    await tester.tap(find.text('添加'));
    await tester.pumpAndSettle();
    final saved = state.models.last;
    expect(saved.name, '汇率测试模型');
    expect(saved.cny.input, closeTo(13.4, 1e-9));
    expect(saved.cny.output, closeTo(53.6, 1e-9));
  });
}

