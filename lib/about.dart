import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'model.dart';

const appReleaseDate = '2026年12月18日';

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
                '项目源码公开，可供大家学习与体验。正式许可协议后续补充。',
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
                '喵喵铃免费开放，目前供大家个人学习与体验。欢迎自行体验学习，但请不要将本软件用于商业用途，也不要进行恶意的二次打包分发。项目的正式许可协议后续会补充完善，后续的使用、分发相关规范，以更新后的协议内容为准。',
                style: bodyStyle,
              ),
              const SizedBox(height: 14),
              const Text(
                '软件产生的闹钟配置、个人设置以及历史记录等全部数据，都只会保存在你的设备本地，不会上传到任何远程服务器，不用担心数据外流。',
                style: bodyStyle,
              ),
              const SizedBox(height: 14),
              const Text(
                '本应用以当前状态提供给大家使用。作者会尽力维护程序稳定可用，但无法保证软件在所有设备、所有系统环境下都完全不出问题。如果有重要的日程需要依靠闹钟提醒，建议你提前核对好闹钟时间、应用权限以及系统相关设置，并且预先测试响铃是否正常。请合理安排使用。',
                style: bodyStyle,
              ),
              const SizedBox(height: 14),
              const Text('项目仓库', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const SelectableText(_repository, style: bodyStyle),
              const SizedBox(height: 6),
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
