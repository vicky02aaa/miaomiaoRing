import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/sunrise.dart';

// 复用首页矢量画师，为原生锁屏生成透明头像。使用 flutter test tools/render_cats.dart。
void main() {
  test('绘制全部锁屏角色和昼夜样例', () async {
    final dir = Directory('android/app/src/main/res/drawable-nodpi')
      ..createSync(recursive: true);
    Directory('docs').createSync(recursive: true);
    for (int i = 0; i < cats.length; i++) {
      for (int k = 0; k < 3; k++) {
        final rec = ui.PictureRecorder();
        final size = k == 0 ? const ui.Size(696, 416) : const ui.Size(704, 336);
        final c = ui.Canvas(rec);
        if (k != 0) c.scale(2);
        Sunrise(
          k == 2,
          cat: i,
          garden: i % gardens.length,
          portrait: k == 0,
          phase: k == 2 ? 0 : .32,
        ).paint(c, k == 0 ? size : const ui.Size(352, 168));
        final img = await rec.endRecording().toImage(
          size.width.toInt(),
          size.height.toInt(),
        );
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        File(
          k == 0 ? '${dir.path}/friend$i.png' : 'docs/scene$i-$k.png',
        ).writeAsBytesSync(data!.buffer.asUint8List());
        img.dispose();
      }
    }
  });
}
