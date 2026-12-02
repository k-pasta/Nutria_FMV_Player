// The viewer's settings: volume, subtitles and full screen.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutria_fmv_player/app/playthrough.dart';
import 'package:nutria_fmv_player/app/settings.dart';
import 'package:nutria_fmv_player/app/window.dart';
import 'package:nutria_fmv_player/ui/default_screens.dart';
import 'package:nutria_fmv_player/ui/screens/player_screen.dart';
import 'package:nutria_fmv_protocol/nutria_fmv_protocol.dart';
import 'package:nutria_fmv_screens/nutria_fmv_screens.dart';

/// Volume, subtitles and full screen, on the story's settings screen (or
/// the default one).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final playthrough = ref.read(playthroughProvider.notifier);
    final project = playthrough.story?.project;
    final languages = project?.info.languages ?? const <String>[];
    // The choices, in order: off, then the story's languages (or just "on"
    // without any).
    final options = <(String?, String)>[
      (kSubtitlesOff, 'Off'),
      if (languages.length < 2)
        (null, 'On')
      else
        for (final (i, code) in languages.indexed)
          (i == 0 ? null : code, fmvLanguageLabel(code)),
    ];
    final current = options.indexWhere((o) => o.$1 == settings.subtitles);
    return ColoredBox(
      // A screen of its own: what's behind doesn't show through.
      color: Colors.black,
      child: PlayerScreen(
        screen: designedOr(
          project?.settingsScreen ?? const FmvMenuScreen(),
          kDefaultSettingsScreen,
        ),
        content: ScreenContent(
          title: project?.info.title,
          volume: settings.volume,
          onVolume: notifier.setVolume,
          subtitles: options[current < 0 ? 0 : current].$2,
          onSubtitles: (direction) {
            final next = (current + direction) % options.length;
            notifier.setSubtitles(options[next].$1);
          },
          fullScreen: ref.watch(fullScreenProvider),
          onFullScreen: ref.read(fullScreenProvider.notifier).toggle,
          onButton: (kind) {
            if (kind == 'back') playthrough.closeSettings();
          },
        ),
      ),
    );
  }
}
