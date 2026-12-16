import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/sunrise.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('昼夜动画预览', () async {
    final dir = Platform.environment['MOVIE_DIR']!;
    await (FontLoader('CatFont')..addFont(
          Future.value(
            ByteData.sublistView(File('$dir/cjk.otf').readAsBytesSync()),
          ),
        ))
        .load();
    for (int n = 0; n < 300; n++) {
      final dark = n >= 150, i = n ~/ 50 % 3;
      final rec = ui.PictureRecorder(), c = Canvas(rec)..scale(3);
      Sunrise(
        dark,
        cat: i,
        garden: i,
        phase: n % 50 / 49,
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

      write('喵喵铃   /   ${dark ? "夜晚" : "白天"}', 25, 13);
      write(['07:00', '07:15', '07:30'][i], 43, 44);
      write('${cats[i]}   ·   ${gardens[i]}', 114, 15);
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
