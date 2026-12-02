// Finding a story's media: next to the story by the shared order, or
// served from inside a bundle with byte ranges.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nutria_fmv_player/core/media_paths.dart';
import 'package:nutria_fmv_player/services/story_media.dart';
import 'package:nutria_fmv_protocol/bundle.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('story'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('the order: as written, media/<name>, <name>, the absolute path', () {
    expect(mediaCandidates('clips/a.mp4', r'C:\s'), [
      p.join(r'C:\s', 'clips', 'a.mp4'),
      p.join(r'C:\s', 'media', 'a.mp4'),
      p.join(r'C:\s', 'a.mp4'),
    ]);
    expect(mediaCandidates(r'D:\old\b.mp4', r'C:\s').last, r'D:\old\b.mp4');
  });

  test('a folder story finds a file that moved into media', () {
    final moved = File(p.join(dir.path, 'media', 'a.mp4'))
      ..createSync(recursive: true);
    final media = FolderMedia(dir.path);
    expect(media.playable('../elsewhere/a.mp4'), moved.path);
    expect(media.playable('gone.mp4'), 'gone.mp4', reason: 'not found');
  });

  test('a bundle serves its files, with ranges', () async {
    final source = File(p.join(dir.path, 'v.bin'))
      ..writeAsBytesSync(List.generate(5000, (i) => i % 256));
    final path = p.join(dir.path, 's.fmvpack');
    final writer = await FmvBundleWriter.create(path);
    await writer.addText(kFmvBundleStory, '{}');
    await writer.addFile('media/v.bin', source.path);
    await writer.close();
    final media = await BundleMedia.serve(await FmvBundle.open(path));
    addTearDown(media.close);

    final url = media.playable('media/v.bin');
    expect(url, startsWith('http://127.0.0.1:'));
    expect(media.playable(r'C:\old\v.bin'), url, reason: 'by its name');
    final client = HttpClient();
    addTearDown(client.close);
    final request = await client.getUrl(Uri.parse(url));
    request.headers.set(HttpHeaders.rangeHeader, 'bytes=1000-1003');
    final response = await request.close();
    expect(response.statusCode, HttpStatus.partialContent);
    expect(
      response.headers.value(HttpHeaders.contentRangeHeader),
      'bytes 1000-1003/5000',
    );
    final body = await response.fold<List<int>>([], (a, b) => a..addAll(b));
    expect(body, [for (var i = 1000; i < 1004; i++) i % 256]);
    expect(await media.text(kFmvBundleStory), '{}');
  });
}
