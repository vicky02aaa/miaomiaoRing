import 'package:flutter/material.dart';
import 'model.dart';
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
          ['intro', 'startup', 'hideCard', 'lockDisplay', 'popup'].contains(key))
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
          '自启动',
          '建议配置为自启动，保障服务持续可用。',
          '手机重启后，系统可能需要重新登记闹钟。请在应用信息或「应用启动管理」中允许喵喵铃自启动。找不到独立开关时，请选择下方对应选项。',
          Icons.restart_alt_rounded,
          b.startup.isNotEmpty,
        ),
        'exact': (
          '允许精确闹钟',
          '允许系统按指定时刻安排提醒。',
          '例如设置 7:30 后，手机待机时也能按时请求响铃。未授权可能延迟或无法安排闹钟。请在「闹钟和提醒」中允许喵喵铃。',
          Icons.alarm_rounded,
          b.exact,
        ),
        'notifications': (
          '开启响铃通知',
          '通知提供进入响铃页、贪睡或停止的入口。',
          '即使没打开应用，也能从通知栏处理闹钟。请允许通知，将「闹钟响铃」设为高优先级，并开启横幅或悬浮通知。关闭后可能看不到这些入口。',
          Icons.notifications_active_outlined,
          b.notifications,
        ),
        'lockDisplay': (
          '锁屏显示',
          '允许响铃通知出现在锁屏界面。此项由手机系统管理。',
          '在「应用信息 → 通知管理 → 闹钟响铃」中允许锁屏通知，也请检查系统的锁屏通知设置。隐藏通知时，锁屏上可能看不到闹钟。需要保护隐私时可隐藏通知详情。',
          Icons.lock_clock_outlined,
          b.lockDisplay.isNotEmpty,
        ),
        'full': (
          '允许锁屏全屏提醒',
          '允许闹钟在锁屏时请求打开响铃页面。',
          '希望屏幕亮起后直接看到关闭按钮或小游戏，请在「全屏通知」中允许喵喵铃。关闭时可能只显示通知，仍需手动点开。',
          Icons.fullscreen,
          b.full,
        ),
        'popup': (
          '后台弹出界面',
          '让仍在响铃的闹钟在解锁后尝试打开响铃页。此操作可能打断当前应用。',
          '在「应用信息 → 其他权限」中查找「后台弹出界面」或「后台显示界面」。部分手机没有独立开关。若系统拦截，可点通知进入。下一步还需允许上层显示。',
          Icons.open_in_new,
          b.popup.isNotEmpty,
        ),
        'overlay': (
          '悬浮提醒与解锁跳转',
          '响铃页未显示时，在其他应用上方保留提醒卡片。点卡片进入响铃页，划掉卡片不会停止响铃。',
          '开启后请在「显示在其他应用上层」里选喵喵铃并允许。这项权限允许覆盖其他应用。未授权时请用系统通知。可在「权限与后台 · 响铃检查」分别关闭自动打开和悬浮卡片。',
          Icons.picture_in_picture_alt,
          b.pin && b.autoOpen && b.overlay,
        ),
        'battery': (
          '将省电策略设为无限制',
          '允许响铃服务在后台运行，降低提醒延迟或声音中断的风险。',
          '手机省电时可能暂停后台应用。只需将喵喵铃设为「无限制」或「不优化」，无需关闭整机省电。这可能增加待机耗电。',
          Icons.battery_saver_outlined,
          b.battery && !b.restricted,
        ),
        'hideCard': (
          '隐藏最近任务卡片',
          '这是可选的界面设置，保留卡片不影响正常使用。',
          '隐藏后不容易在多任务界面误划喵喵铃，可从桌面重新进入。隐藏卡片无法阻止系统清理或强行停止。',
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
          bottomNavigationBar: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: busy || position == 0 ? null : previous,
                    child: const Text('上一步'),
                  ),
                  if (!done)
                    OutlinedButton(
                      onPressed: busy ? null : () {
                        if (!item.$5) later.add(keys[position]);
                        setState(() {
                          replay = true;
                          cursor = position + 1;
                        });
                      },
                      child: Text(position == keys.length - 1 ? '查看概览' : '下一步'),
                    ),
                ],
              ),
            ),
          ),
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
                  ['startup', 'popup', 'lockDisplay'].contains(key)
                      ? '建议配置 · 手动确认'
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
                    '从头查看全部步骤',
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
                            : k == 'intro'
                            ? '已阅读'
                            : k == 'startup'
                            ? (b.startup == 'na' ? '本机没有独立开关' : '已手动确认')
                            : k == 'lockDisplay' || k == 'popup'
                            ? ((k == 'popup' ? b.popup : b.lockDisplay) == 'na'
                                ? '本机没有独立开关' : '已手动确认')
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
                ] else if (key == 'lockDisplay' || key == 'popup') ...[
                  button('打开应用信息', () => run('details')),
                  link('我已检查并开启', () => run(keys[position], 'yes')),
                  link('本机没有独立开关', () => run(keys[position], 'na')),
                ] else if (key == 'overlay') ...[
                  button('开启悬浮提醒与解锁跳转', () => run('ringDisplay')),
                  if (b.overlay) link('管理上层显示权限', () => run('overlay')),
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
                if (!done && key != 'intro')
                  Text(item.$5 ? '已完成，可直接进入下一步。' : '下一步仅切换页面，未确认的项目会保留为待检查。'),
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
