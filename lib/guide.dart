import 'package:flutter/material.dart';
import 'model.dart';
import 'delivery.dart';
import 'sunrise.dart';

class SetupGuide extends StatefulWidget {
  final Book book;
  final bool review;
  const SetupGuide(this.book, {this.review = false, super.key});
  @override
  State<SetupGuide> createState() => _GuideState();
}

class _GuideState extends State<SetupGuide> {
  // 暂缓只影响本轮。系统权限始终按返回应用后的实际状态判断。
  final later = <String>{};
  bool busy = false;
  int? cursor;
  bool replay = false;
  @override
  void initState() {
    super.initState();
    if (widget.review) {
      cursor = 0;
      replay = true;
    }
  }

  void advance() {
    setState(() {
      cursor = replay ? (cursor ?? 0) + 1 : null;
    });
  }

  Future<void> run(String key, [Object? value]) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final ok = await widget.book.run(key, value);
      if (ok &&
          mounted &&
          cursor != null &&
          ['intro', 'startup', 'hideCard'].contains(key))
        advance();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.book,
    builder: (context, _) {
      final b = widget.book, s = Theme.of(context).colorScheme;
      final steps = <String, (String, String, String, IconData, bool)>{
        'intro': (
          '数据只留在本机',
          '闹钟、起床记录、偏好和导入的音频都保存在本机。喵喵铃没有联网权限，不上传数据，也不需要账号。',
          '卸载或清除数据会丢失记录。只有你主动导出时才会生成备份，请选择本地目录并妥善保管。',
          Icons.lock_outline_rounded,
          b.intro,
        ),
        'startup': (
          '一定要允许自启动',
          '有自启动开关的手机必须开启。否则重启或清理后台后，系统可能拦截闹钟重新登记。',
          '打开应用信息，找到「喵喵铃」。${powerGuide(b.brand)} 找不到时，在系统设置搜索「自启动」或「应用启动管理」。系统不提供统一检测，返回后请手动确认。',
          Icons.restart_alt_rounded,
          b.startup.isNotEmpty,
        ),
        'exact': (
          '允许精确闹钟',
          '让系统按你设定的时间触发闹钟，减少待机延迟。',
          '在「闹钟和提醒」中允许喵喵铃设置精确闹钟。',
          Icons.alarm_rounded,
          b.exact,
        ),
        'notifications': (
          '开启响铃通知',
          '通知提供贪睡和紧急停止入口，锁屏时也能操作。',
          '允许通知，再将「闹钟响铃」通知类别设为高优先级，允许提醒。',
          Icons.notifications_active_outlined,
          b.notifications,
        ),
        'full': (
          '允许锁屏全屏提醒',
          '锁屏时直接显示关闭按钮和唤醒任务。',
          '在全屏通知设置中允许喵喵铃。关闭时可能只显示通知。',
          Icons.fullscreen,
          b.full,
        ),
        'battery': (
          '将省电策略设为无限制',
          '后台限制可能延迟响铃或中断声音。只需调整喵喵铃，无需关闭整机省电。',
          '在应用耗电管理中允许后台活动，选择「无限制」。在电池优化列表切换到全部应用，找到喵喵铃并选择「不优化」。这可能增加待机耗电。',
          Icons.battery_saver_outlined,
          b.battery && !b.restricted,
        ),
        'hideCard': (
          '隐藏最近任务卡片',
          '减少在多任务界面误划、主动划掉喵喵铃的机会。部分手机划掉卡片后会限制后台响铃。',
          '开启后从桌面图标进入，响铃通知仍会显示。此功能无法阻止系统清理或强行停止，可随时在设置中关闭。',
          Icons.layers_clear_outlined,
          b.cardChoice,
        ),
      };
      final pending = steps.keys.where((k) => !steps[k]!.$5).toList();
      final keys = steps.keys.toList();
      final key = cursor == null
          ? pending.where((k) => !later.contains(k)).firstOrNull
          : cursor! >= keys.length
          ? null
          : keys[cursor!];
      final position = key == null ? keys.length : keys.indexOf(key);
      void previous() => setState(() {
        cursor = position - 1;
      });
      void next() {
        if (replay) {
          advance();
        } else {
          setState(() => cursor = null);
        }
      }

      final done = key == null;
      final item =
          steps[key] ??
          (
            pending.isEmpty ? '响铃准备就绪' : '还有设置待检查',
            pending.isEmpty
                ? '建议锁屏进行一次 15 秒试响，确认音量和提醒方式。'
                : '稍后可在「设置 → 权限与后台 · 响铃检查 → 响铃设置向导」继续，未完成的设置可能影响响铃。',
            '强行停止后，请重新打开喵喵铃并核对下一次响铃。',
            Icons.fact_check_outlined,
            true,
          );
      final pos = done ? steps.length : steps.keys.toList().indexOf(key) + 1;
      Widget button(String label, VoidCallback fn) =>
          FilledButton(onPressed: busy ? null : fn, child: Text(label));
      Widget link(String label, VoidCallback fn) =>
          TextButton(onPressed: busy ? null : fn, child: Text(label));
      return PopScope(
        canPop: position == 0,
        onPopInvokedWithResult: (popped, result) {
          if (!popped && !busy && position > 0) previous();
        },
        child: Scaffold(
          body: SafeArea(
            child: ListView(
              key: ValueKey(key),
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
              children: [
                Row(
                  children: [
                    if (position > 0)
                      IconButton(
                        tooltip: '上一步',
                        onPressed: busy ? null : previous,
                        icon: const Icon(Icons.arrow_back_rounded),
                      )
                    else
                      Icon(Icons.pets, color: s.primary),
                    const SizedBox(width: 9),
                    const Expanded(
                      child: Text(
                        '喵喵铃 · 响铃设置',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    Text('$pos / ${steps.length}'),
                  ],
                ),
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: pos / steps.length,
                  borderRadius: BorderRadius.circular(8),
                  minHeight: 6,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 155,
                  child: CustomPaint(
                    painter: Sunrise(
                      Theme.of(context).brightness == Brightness.dark,
                      cat: b.cat,
                      garden: b.garden,
                      mood: done ? Mood.cheer : Mood.curious,
                      phase: .5,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  key == 'startup'
                      ? '必做 · 手动确认'
                      : key == 'hideCard'
                      ? '建议开启 · 可选'
                      : done
                      ? '设置概览'
                      : key == 'intro'
                      ? '隐私承诺'
                      : '返回后自动检查',
                  style: TextStyle(
                    color: s.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  item.$1,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  item.$2,
                  style: const TextStyle(fontSize: 16, height: 1.55),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: s.surface,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(item.$4, color: s.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          item.$3,
                          style: const TextStyle(height: 1.55),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                if (done) ...[
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        '随时重新引导\n首页右上角「设置」→「权限与后台 · 响铃检查」→「响铃设置向导」。已完成的项目无需重复授权。',
                      ),
                    ),
                  ),
                  link(
                    '从头查看七步',
                    () => setState(() {
                      replay = true;
                      cursor = 0;
                    }),
                  ),
                  for (final k in steps.keys.skip(1))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        steps[k]!.$5
                            ? Icons.check_circle_outline
                            : Icons.pending_outlined,
                      ),
                      title: Text(steps[k]!.$1),
                      subtitle: Text(
                        !steps[k]!.$5
                            ? '待检查'
                            : k == 'startup'
                            ? (b.startup == 'na' ? '本机没有独立开关' : '已手动确认')
                            : k == 'hideCard'
                            ? (b.hideCard ? '已隐藏' : '保留卡片')
                            : '系统检测通过',
                      ),
                      onTap: () => setState(() {
                        later.remove(k);
                        cursor = keys.indexOf(k);
                      }),
                    ),
                  button(widget.review ? '返回设置' : '进入喵喵铃', () {
                    if (widget.review) {
                      Navigator.pop(context);
                    } else {
                      run('guided');
                    }
                  }),
                ] else if (key == 'intro')
                  button('开始设置', () => run('intro'))
                else if (key == 'startup') ...[
                  button('打开应用信息', () => run('details')),
                  link('我已开启自启动', () => run('startup', 'yes')),
                  link('本机没有独立自启动开关', () => run('startup', 'na')),
                ] else if (key == 'hideCard') ...[
                  button('开启隐藏', () => run('hideCard', true)),
                  link('保留任务卡片', () => run('hideCard', false)),
                ] else ...[
                  button(
                    '去系统设置',
                    () =>
                        run(key == 'battery' && b.restricted ? 'details' : key),
                  ),
                  if (key == 'battery')
                    link('打开应用耗电管理入口', () => run('details')),
                  link('稍后检查', () {
                    later.add(key);
                    next();
                  }),
                ],
                if (!done && cursor != null && item.$5 && key != 'intro')
                  link('已完成，下一步', next),
                if (widget.review && !done)
                  link('返回设置', () => Navigator.pop(context)),
                const SizedBox(height: 12),
                Text(
                  '全部数据本地存储 · 无联网权限',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: s.onSurfaceVariant, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
