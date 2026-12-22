import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'model.dart';

const appReleaseDate = '2026年12月22日';

String appVersionLabel(String version) =>
    '喵喵铃 v$version · 发布于 $appReleaseDate';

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
              const SizedBox(height: 4),
              const Text(
                '喵喵铃是一款闹钟与唤醒小游戏应用，帮助赖床用户通过完成指定任务关闭闹钟，逐步清醒起床。',
                style: bodyStyle,
              ),
              const SizedBox(height: 12),
              const Text(
                '喵喵铃免费、无广告，无需账号。你可以选择喜欢的猫咪，也可以直接关闭闹钟或设置唤醒任务。新建闹钟默认可贪睡 2 次，每次 5 分钟。在「响铃与贪睡」中可关闭或设为 1 到 5 次。已有闹钟保留原设置。',
                style: bodyStyle,
              ),
              const SizedBox(height: 12),
              const Text(
                '响铃时可在锁屏查看通知。开启「解锁时后台自动打开」并允许上层显示后，解锁时若仍在响铃，应用会尝试打开响铃页。若系统拦截，可点悬浮卡片或通知进入。',
                style: bodyStyle,
              ),
              const SizedBox(height: 12),
              Text(
                '互动喵声素材：Yair Haklai · Audio file of cat meowing.ogg，Wikimedia Commons，CC BY-SA 4.0。',
                style: bodyStyle.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 6),
            ]),
            heading('使用条款与隐私'),
            section([
              const SizedBox(height: 4),
              const Text(
                '应用按现状提供，不作担保。重要日程前，请先锁屏试响，确认声音、振动和提醒入口。',
                style: bodyStyle,
              ),
              const SizedBox(height: 14),
              const Text(
                '闹钟、偏好、历史记录和导入的音频只保存在设备上。应用不申请联网权限。卸载前，请手动导出备份到公共目录。',
                style: bodyStyle,
              ),
              const SizedBox(height: 14),
              const Text(
                '自 v0.5.3 起，项目自有代码采用 Apache-2.0，允许依约商用、修改和再分发。',
                style: bodyStyle,
              ),
              const SizedBox(height: 14),
              const Text('项目仓库', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const SelectableText(_repository, style: bodyStyle),
              const SizedBox(height: 6),
            ]),
            heading('开源许可与品牌'),
            section([
              const Text(
                '欢迎分享截图和评测，请注明来源。品牌、猫咪美术与第三方音频另有说明，修改版请明确标注非官方身份。',
                style: bodyStyle,
              ),
              for (final item in const [
                ('许可说明 · 中文 / English', 'LICENSING.md'),
                ('Apache License 2.0', 'LICENSE'),
                ('版权与署名 · NOTICE', 'NOTICE'),
                ('品牌与美术 · Brand', 'BRAND.md'),
                ('组件与音频 · Credits', 'THIRD_PARTY_NOTICES.md'),
              ])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(item.$1),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final text = await rootBundle.loadString(item.$2);
                    if (!context.mounted) return;
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => Scaffold(
                          appBar: AppBar(title: Text(item.$1)),
                          body: SafeArea(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(20),
                              child: SelectableText(text, style: bodyStyle),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              TextButton(
                onPressed: () => showLicensePage(
                  context: context,
                  applicationName: '喵喵铃',
                  applicationVersion: version,
                ),
                child: const Text('查看依赖库许可证'),
              ),
            ]),
            heading('作者信息'),
            section([
              const SizedBox(height: 4),
              const Text('作者署名', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 3),
              const Text('凪', style: bodyStyle),
              const SizedBox(height: 12),
              const Text('GitHub 用户名', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 3),
              const SelectableText('vicky02aaa', style: bodyStyle),
              const SizedBox(height: 12),
              const Text('反馈与联系', style: TextStyle(fontWeight: FontWeight.w600)),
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
              const SizedBox(height: 8),
            ]),
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Center(
                child: Text(
                  appVersionLabel(version),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
