// The Player's desktop window (window_manager): full screen, and quitting.
import 'dart:io';

import 'package:nutria_fmv_playback/nutria_fmv_playback.dart';
import 'package:window_manager/window_manager.dart';

/// The app's own window.
class DesktopWindow implements PlayerWindow {
  const DesktopWindow();

  @override
  Future<void> setTitle(String title) => windowManager.setTitle(title);

  @override
  Future<bool> isFullScreen() => windowManager.isFullScreen();

  @override
  Future<void> setFullScreen(bool fullScreen) =>
      windowManager.setFullScreen(fullScreen);

  @override
  Future<void> quit() async {
    await windowManager.destroy();
    exit(0);
  }
}
