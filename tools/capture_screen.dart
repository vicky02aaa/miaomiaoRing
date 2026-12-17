import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/main.dart';

Future<void> prepareScreen(WidgetTester t) async {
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
            Future.value(ByteData.sublistView(File(f.value).readAsBytesSync())),
          ))
          .load();
    });
  }
  t.view.physicalSize = const Size(412, 915);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Future<GlobalKey> mountScreen(
  WidgetTester t,
  Widget page, {
  bool dark = false,
}) async {
  final k = GlobalKey();
  final a = palette(dark);
  final th = a.copyWith(
    listTileTheme: a.listTileTheme.copyWith(
      subtitleTextStyle: a.listTileTheme.subtitleTextStyle?.copyWith(
        fontFamily: "Noto",
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: a.filledButtonTheme.style?.copyWith(
        textStyle: const WidgetStatePropertyAll(
          TextStyle(
            fontFamily: "Noto",
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ),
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
        home: page,
      ),
    ),
  );

  await t.pump();
  await t.pump(const Duration(milliseconds: 650));
  return k;
}

Future<void> captureScreen(WidgetTester t, GlobalKey k, String name) async {
  expect(t.takeException(), isNull);
  await t.runAsync(() async {
    final img =
        await (k.currentContext!.findRenderObject()! as RenderRepaintBoundary)
            .toImage(pixelRatio: 2);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    File('../$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    img.dispose();
  });
}
