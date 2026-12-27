import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import 'services/whisper.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dir = '/data/data/org.eu.mumulhl.ciyue/files/model';
  final s = SpeechSession();
  try {
    await s.preparePersian(dir);
    final previous = <int, String>{};
    for (final i in [1, 0, 1, 0, 1, 1]) {
      final pcm = Int16List.view(File('$dir/$i.raw').readAsBytesSync().buffer);
      final watch = Stopwatch()..start();
      final r = await s.decodeSpeech(dir, pcm, 'fa', persianDir: dir);
      print('WARM clip=$i ms=${watch.elapsedMilliseconds} text=${r.text}');
      final english = Int16List.view(File('$dir/en.raw').readAsBytesSync().buffer);
      final en = await s.decodeSpeech('$dir/en', english, 'en', persianDir: dir);
      print('English: ${en.text}');
      if (!en.text.toLowerCase().contains('how are you')) throw StateError('English');
      if (r.text.isEmpty ||
          r.language != 'fa' ||
          previous.putIfAbsent(i, () => r.text) != r.text)
        throw StateError('inconsistent');
    }
    if (previous[0] == previous[1]) throw StateError('stale result');
    print('WARM PASS six turns');
  } catch (e, st) {
    print('WARM FAIL $e $st');
  } finally {
    await s.close();
  }
}
