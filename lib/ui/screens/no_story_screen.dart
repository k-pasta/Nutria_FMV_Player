// The Player with no story: the button to open one, and why the last one
// couldn't be opened.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutria_fmv_player/app/playthrough.dart';

class NoStoryScreen extends ConsumerWidget {
  const NoStoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final problem = ref.watch(playthroughProvider.select((p) => p.problem));
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton(
            onPressed: ref.read(playthroughProvider.notifier).openStory,
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Text('Open a Story…', style: TextStyle(fontSize: 18)),
            ),
          ),
          if (problem != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Couldn\'t open $problem: it isn\'t a story made with '
                'Nutria FMV Maker, or it can\'t be read.',
                style: const TextStyle(color: Colors.white70),
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }
}
