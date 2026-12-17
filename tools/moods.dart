import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/sunrise.dart';

void main() {
  test('导出原生角色表情与唤醒关键帧', () async {
    final out = Directory('android/app/src/main/res/drawable-nodpi');
    for (int cat = 0; cat < cats.length; cat++) {
      for (int i = 0; i < 9; i++) {
        final rec = ui.PictureRecorder(), c = ui.Canvas(rec);
        Sunrise(
          false,
          portrait: true,
          cat: cat,
          mood: i == 0
              ? Mood.sleep
              : i == 1
              ? Mood.cheer
              : i == 2
              ? Mood.pout
              : Mood.wake,
          phase: i < 3 ? 0.5 : (i - 3) / 10,
        ).paint(c, const ui.Size(522, 312));
        final pic = rec.endRecording(), img = await pic.toImage(522, 312);
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        File(
          '${out.path}/pose${cat}_$i.png',
        ).writeAsBytesSync(data!.buffer.asUint8List());
        img.dispose();
        pic.dispose();
      }
    }
  });
}
