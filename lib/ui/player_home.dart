// What the Player shows: the button to open a story, the story's main menu,
// or the video with its answers, subtitles and the pause menu; settings,
// saved games and credits over them. Screens are drawn by the shared
// nutria_fmv_screens package, as the Maker's designer shows them.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutria_fmv_player/app/playthrough.dart';
import 'package:nutria_fmv_player/ui/screens/menu_screen.dart';
import 'package:nutria_fmv_player/ui/screens/no_story_screen.dart';
import 'package:nutria_fmv_player/ui/screens/playing_view.dart';
import 'package:nutria_fmv_player/ui/screens/saves_screen.dart';
import 'package:nutria_fmv_player/ui/screens/settings_screen.dart';

/// The whole Player window.
class PlayerHome extends ConsumerWidget {
  const PlayerHome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phase = ref.watch(playthroughProvider.select((p) => p.phase));
    final settingsOpen = ref.watch(
      playthroughProvider.select((p) => p.settingsOpen),
    );
    final savesOpen = ref.watch(playthroughProvider.select((p) => p.savesOpen));
    return ColoredBox(
      color: Colors.black,
      child: Stack(
        children: [
          Positioned.fill(
            child: switch (phase) {
              Phase.noStory => const NoStoryScreen(),
              Phase.menu => const MenuScreen(),
              Phase.playing => const PlayingView(),
            },
          ),
          if (savesOpen) const Positioned.fill(child: SavesScreen()),
          if (settingsOpen) const Positioned.fill(child: SettingsScreen()),
        ],
      ),
    );
  }
}
