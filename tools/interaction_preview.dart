import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/sunrise.dart';

void main() {
  test('渲染六只猫咪的新增表情', () async {
    final out = Directory('build/interaction-preview')
      ..createSync(recursive: true);
    const moods = [
      Mood.pet,
      Mood.love,
      Mood.cuddle,
      Mood.curious,
      Mood.yawn,
      Mood.stretch,
    ];
    for (int i = 0; i < moods.length; i++) {
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)..translate(0, 66);
      Sunrise(
        false,
        cat: i,
        portrait: true,
        mood: moods[i],
        phase: .5,
      ).paint(c, const ui.Size(522, 312));
      final img = await rec.endRecording().toImage(522, 378);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      File(
        '${out.path}/${moods[i].name}.png',
      ).writeAsBytesSync(data!.buffer.asUint8List());
      img.dispose();
    }
  });
}
