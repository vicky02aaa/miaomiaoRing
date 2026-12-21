import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaomiaoling/about.dart';
import 'package:miaomiaoling/model.dart';

void main() {
  testWidgets('离线打开 Apache 许可正文', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: AboutPage(version: '0.5.3')),
    );
    final entry = find.text('Apache License 2.0');
    await tester.scrollUntilVisible(
      entry,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(entry);
    await tester.pumpAndSettle();
    final license = await tester.runAsync(() async {
      final text = await rootBundle.loadString('LICENSE');
      await tester.tap(entry);
      await Future<void>.delayed(Duration.zero);
      return text;
    });
    await tester.pumpAndSettle();
    expect(license, contains('Grant of Patent License'));
    expect(
      find.byWidgetPredicate(
        (widget) => widget is SelectableText && widget.data == license,
      ),
      findsOneWidget,
    );
  });

  testWidgets('关于页展示介绍、使用说明、作者和版本发布日期', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        scaffoldMessengerKey: messenger,
        home: const AboutPage(version: '0.5.3'),
      ),
    );
    await tester.pumpAndSettle();

    final scrollable = find.byType(Scrollable).first;
    expect(find.text('软件介绍'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('使用条款与隐私'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('使用条款与隐私'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('作者信息'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('作者信息'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('凪'),
      120,
      scrollable: scrollable,
    );
    expect(find.text('凪'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('vicky02aaa'),
      120,
      scrollable: scrollable,
    );
    expect(find.text('vicky02aaa'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('企鹅号 2959226819'),
      120,
      scrollable: scrollable,
    );
    expect(find.textContaining('企鹅号 2959226819'), findsOneWidget);
    expect(find.byType(CircleAvatar), findsNothing);
    await tester.scrollUntilVisible(
      find.textContaining('喵喵铃 v0.5.3 · 发布于 2026年12月22日'),
      300,
      scrollable: scrollable,
    );
    expect(
      find.textContaining('喵喵铃 v0.5.3 · 发布于 2026年12月22日'),
      findsOneWidget,
    );
  });

  testWidgets('复制反馈企鹅号到剪贴板', (tester) async {
    String? copied;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await tester.pumpWidget(
      MaterialApp(
        scaffoldMessengerKey: messenger,
        home: const AboutPage(version: '0.5.3'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('copy-qq')),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    final copyButton = find.byKey(const ValueKey('copy-qq'));
    await tester.ensureVisible(copyButton);
    await tester.pumpAndSettle();
    await tester.tap(copyButton);
    await tester.pumpAndSettle();

    expect(copied, '2959226819');
    expect(find.text('企鹅号已复制'), findsOneWidget);
  });
}
