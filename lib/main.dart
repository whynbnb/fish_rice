import 'package:material_ui/material_ui.dart';

import 'platform/window_setup.dart';
import 'services/app_store.dart';
import 'state/app_state.dart';
import 'ui/home_shell.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupDesktopWindow();

  final store = await AppStore.open();
  final state = AppState(store)..load();
  runApp(FishRiceApp(state: state));

  scheduleWindowCorrection();
}

class FishRiceApp extends StatefulWidget {
  final AppState state;

  const FishRiceApp({super.key, required this.state});

  @override
  State<FishRiceApp> createState() => _FishRiceAppState();
}

class _FishRiceAppState extends State<FishRiceApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      widget.state.flushPersistence();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        return MaterialApp(
          title: 'fish_rice',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(Brightness.light),
          darkTheme: buildAppTheme(Brightness.dark),
          themeMode: state.themeMode,
          locale: const Locale('zh', 'CN'),
          supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: HomeShell(state: state),
        );
      },
    );
  }
}
