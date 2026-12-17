import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/history.dart';
import 'package:miaomiaoling/main.dart';
import 'package:miaomiaoling/model.dart';

void main() {
  testWidgets('渲染月历统计示例（虚构数据）', (t) async {
    final kit = Platform.environment['KIT']!;
    for (final f in {
      'Noto': '$kit/noto.otf',
      'Roboto': '$kit/noto.otf',
      'Ahem': '$kit/noto.otf',
      'MaterialIcons':
          '$kit/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    }.entries) {
      await t.runAsync(() async {
        await (FontLoader(f.key)..addFont(
              Future.value(
                ByteData.sublistView(File(f.value).readAsBytesSync()),
              ),
            ))
            .load();
      });
    }
    t.view.physicalSize = const Size(412, 1080);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final month = monthKey(DateTime.now());
    final sample = [
      (17, 'completed', 4000, 0),
      (16, 'completed', 12000, 0),
      (15, 'timeout', 180000, 2),
      (14, 'completed', 80000, 1),
      (12, 'completed', 3000, 0),
      (11, 'completed', 15000, 0),
      (10, 'emergency', 20000, 0),
      (9, 'completed', 12000, 0),
      (8, 'ringing', 0, 0),
      (7, 'completed', 6000, 0),
      (5, 'completed', 90000, 1),
      (4, 'completed', 17000, 0),
    ];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      Book.bridge,
      (call) async => jsonEncode([
        for (int i = 0; i < sample.length; i++)
          {
            'key': 'demo-$i',
            'day': '$month-${two(sample[i].$1)}',
            'time': '07:30',
            'label': '示例记录',
            'status': sample[i].$2,
            'elapsed': sample[i].$3,
            'snoozes': sample[i].$4,
            'due': 100000,
            'ended': sample[i].$2 == 'ringing' ? 0 : 100000 + sample[i].$3,
          },
      ]),
    );
    addTearDown(() => messenger.setMockMethodCallHandler(Book.bridge, null));
    final k = GlobalKey();
    final a = palette(false);
    final th = a.copyWith(
      textTheme: a.textTheme.apply(fontFamily: 'Noto'),
      primaryTextTheme: a.primaryTextTheme.apply(fontFamily: 'Noto'),
      appBarTheme: a.appBarTheme.copyWith(
        titleTextStyle: a.appBarTheme.titleTextStyle?.copyWith(
          fontFamily: 'Noto',
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            fontFamily: 'Noto',
            fontSize: 12,
            color: a.colorScheme.onSurface,
          ),
        ),
      ),
    );
    await t.pumpWidget(
      RepaintBoundary(
        key: k,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: const Locale('zh', 'CN'),
          supportedLocales: const [Locale('zh', 'CN')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: th,
          home: HistoryPage(Book()),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('本月统计'));
    await t.pumpAndSettle();
    await t.runAsync(() async {
      final img =
          await (k.currentContext!.findRenderObject()! as RenderRepaintBoundary)
              .toImage(pixelRatio: 2);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      File(
        '../喵喵铃-本地统计-v0.4.5.png',
      ).writeAsBytesSync(data!.buffer.asUint8List());
      img.dispose();
    });
    await t.pumpWidget(const SizedBox.shrink());
  });
}
