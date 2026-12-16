import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/sunrise.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('伙伴表情与叫声预览', () async {
    final dir = Platform.environment['MOVIE_DIR']!;
    await (FontLoader('CatFont')..addFont(
          Future.value(
            ByteData.sublistView(File('$dir/cjk.otf').readAsBytesSync()),
          ),
        ))
        .load();
    for (int n = 0; n < 216; n++) {
      final i = n ~/ 72, dark = i == 2, k = n % 72;
      final stage = k < 16
          ? 0
          : k < 36
          ? 1
          : k < 50
          ? 2
          : 3;
      final rec = ui.PictureRecorder(), c = Canvas(rec)..scale(3);
      Sunrise(
        dark,
        cat: i,
        garden: i,
        mood: [Mood.sleep, Mood.wake, Mood.pout, Mood.cheer][stage],
        phase: k % 18 / 17,
      ).paint(c, const Size(352, 168));
      void write(String msg, double y, double size) {
        final p = TextPainter(
          text: TextSpan(
            text: msg,
            style: TextStyle(
              fontFamily: 'CatFont',
              fontSize: size,
              color: dark ? Colors.white : const Color(0xff412d34),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        p.paint(c, Offset(20, y));
        p.dispose();
      }

      write('喵喵铃   /   伙伴图鉴    0${i + 1}', 23, 13);
      write(cats[i], 44, 36);
      write(['呼呼大睡', '起床啦！', '哎呀，再来一次', '挑战成功！'][stage], 108, 17);
      final pic = rec.endRecording(), img = await pic.toImage(1056, 504);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      File(
        '$dir/${n.toString().padLeft(4, "0")}.png',
      ).writeAsBytesSync(data!.buffer.asUint8List());
      img.dispose();
      pic.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 4)));
}
