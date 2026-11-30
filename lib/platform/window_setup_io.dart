import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:window_manager/window_manager.dart';

bool get _isDesktop =>
    defaultTargetPlatform == TargetPlatform.macOS ||
    defaultTargetPlatform == TargetPlatform.windows ||
    defaultTargetPlatform == TargetPlatform.linux;

/// 桌面端：设置初始窗口大小与最小尺寸。
Future<void> setupDesktopWindow() async {
  if (!_isDesktop) return;
  final window = WindowManager.instance.getCurrent();
  if (window == null) return;
  window.title = 'fish_rice';
  window.setSize(const Size(1280, 860).toNative(), false);
  window.minimumSize = const Size(960, 700).toNative();
  window.center();
  window.show();
  window.focus();
}

/// macOS 会在启动后恢复上次的窗口尺寸，首帧后再校正一次。
void scheduleWindowCorrection() {
  if (!_isDesktop) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    Future<void>.delayed(const Duration(milliseconds: 600), () {
      final window = WindowManager.instance.getCurrent();
      window?.setSize(const Size(1280, 860).toNative(), false);
      window?.center();
    });
  });
}
