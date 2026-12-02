// The Player's window: full screen, and quitting.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

/// Whether the window fills the screen.
class FullScreenNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  Future<void> toggle() async {
    final next = !await windowManager.isFullScreen();
    await windowManager.setFullScreen(next);
    state = next;
  }
}

final fullScreenProvider = NotifierProvider<FullScreenNotifier, bool>(
  FullScreenNotifier.new,
);

/// Leaves the app (the window closes).
Future<void> quitApp() async {
  await windowManager.destroy();
  exit(0);
}
