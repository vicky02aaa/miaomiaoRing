import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'model.dart';

const appReleaseDate = '2026年12月22日';

String appVersionLabel(String version) => '喵喵铃 v$version · 发布于 $appReleaseDate';

class AboutPage extends StatelessWidget {
  final String version;
  const AboutPage({super.key, required this.version});

  static const _repository = 'https://github.com/vicky02aaa/miaomiaoRing';
  static const _qq = '2959226819';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(8, 18, 8, 10),
      child: Text(
        text,
        style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w700),
      ),
    );

    Widget section(List<Widget> children) => Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );

    const bodyStyle = TextStyle(height: 1.65);

    return Scaffold(
      appBar: AppBar(title: const Text('关于喵喵铃')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
          children: [
            heading('软件介绍'),
            section([
              const Text(
                '喵喵铃是一款有猫咪陪伴的离线闹钟。你可以为不同的日子设置闹钟，挑选喜欢的猫咪、场景和铃声，也可以随时安排一次小睡。',
                style: bodyStyle,
              ),
              const SizedBox(height: 10),
              const Text(
                '担心睡迷糊了随手关掉闹钟？试试抓住小鱼、记住猫爪或猫爪校准。完成挑战再关铃，起床后还能在历史记录里回顾每天的表现。',
                style: bodyStyle,
              ),
            ]),
            heading('使用条款与隐私'),
            section([
              const Text(
                '喵喵铃免费、无广告，无需账号。闹钟、起床记录和导入的铃声保存在本机。卸载前请先导出备份。',
                style: bodyStyle,
              ),
              const SizedBox(height: 10),
              const Text('应用按现状提供。重要日程前，建议先锁屏试响，确认提醒正常。', style: bodyStyle),
            ]),
            heading('作者信息'),
            section([
              const Text('凪', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 3),
              const SelectableText('vicky02aaa', style: bodyStyle),
              const Divider(height: 24),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'GitHub 项目地址',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  TextButton(
                    key: const ValueKey('open-repository'),
                    onPressed: () async {
                      try {
                        await Book.bridge.invokeMethod<void>('openRepository');
                      } on PlatformException {
                        tip('无法打开链接，请复制下方地址到浏览器');
                      }
                    },
                    child: const Text('点个小🌟'),
                  ),
                ],
              ),
              const SelectableText(_repository, style: bodyStyle),
              const SizedBox(height: 12),
              const Text(
                '反馈与联系',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  const Expanded(
                    child: SelectableText('企鹅号 2959226819', style: bodyStyle),
                  ),
                  TextButton.icon(
                    key: const ValueKey('copy-qq'),
                    onPressed: () async {
                      await Clipboard.setData(const ClipboardData(text: _qq));
                      tip('企鹅号已复制');
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('复制'),
                  ),
                ],
              ),
              const Divider(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.favorite_border_rounded,
                  color: scheme.primary,
                ),
                title: const Text('支持作者'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(builder: (_) => const SupportPage()),
                ),
              ),
            ]),
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Center(
                child: Text(
                  appVersionLabel(version),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SupportPage extends StatelessWidget {
  const SupportPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('支持作者')),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              children: [
                const Text(
                  '谢谢你喜欢喵喵铃。支持完全自愿，所有功能都可以免费使用。',
                  style: TextStyle(height: 1.6),
                ),
                const SizedBox(height: 8),
                const Text('点图片可放大，付款前请核对收款人。'),
                for (final item in const [
                  ('微信支付', 'assets/support/wechat.png'),
                  ('支付宝', 'assets/support/alipay.jpg'),
                ]) ...[
                  const SizedBox(height: 22),
                  Text(item.$1, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Semantics(
                    label: '放大${item.$1}收款码',
                    button: true,
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => Scaffold(
                            appBar: AppBar(title: Text(item.$1)),
                            body: SafeArea(
                              child: InteractiveViewer(
                                maxScale: 4,
                                child: Center(
                                  child: Image.asset(
                                    item.$2,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      child: Image.asset(
                        item.$2,
                        width: double.infinity,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
