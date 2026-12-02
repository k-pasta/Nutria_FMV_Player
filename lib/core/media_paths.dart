// Where a story's media are looked for: the rule shared by every story the
// Player opens from a folder.
import 'package:path/path.dart' as p;

/// The folder a story's copied media are in, next to the story (or at the
/// root of a bundle).
const kMediaFolder = 'media';

/// Where to look for media file [written] (as the story writes it) of a
/// story in [storyDir], in order:
/// 1. the path as written, from the story's folder (exact, even when two
///    files share a name);
/// 2. `media/<file name>` next to the story;
/// 3. `<file name>` next to the story;
/// 4. the path itself when it's absolute (stories exported before paths
///    were relative).
List<String> mediaCandidates(String written, String storyDir) {
  // Stories may be written on another system: both separators count.
  final parts = written.split(RegExp(r'[\\/]'));
  final name = parts.last;
  final absolute =
      p.isAbsolute(written) || RegExp(r'^[A-Za-z]:').hasMatch(written);
  return [
    if (!absolute) p.normalize(p.joinAll([storyDir, ...parts])),
    p.join(storyDir, kMediaFolder, name),
    p.join(storyDir, name),
    if (absolute) written,
  ];
}
