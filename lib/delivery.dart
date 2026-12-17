import 'package:flutter/material.dart';
import 'model.dart';

Future<void> delivery(BuildContext context, Book book) => Navigator.push<void>(
  context,
  MaterialPageRoute(builder: (_) => Delivery(book)),
);

// 仅跳转系统公开设置，厂商菜单随系统版本变化。
String powerGuide(String brand) => switch (brand.toLowerCase().trim()) {
  'xiaomi' || 'redmi' || 'poco' => '在应用管理中允许自启动，将省电策略设为无限制，并检查锁屏显示和后台弹出界面。',
  'huawei' || 'honor' => '在应用启动管理里关闭自动管理，允许自启动、关联启动和后台活动。',
  'oppo' || 'oneplus' || 'realme' => '检查应用电池管理中的后台活动和自启动，并允许锁屏通知。',
  'vivo' || 'iqoo' => '在权限管理中检查自启动、后台弹出界面，并允许后台高耗电。',
  'samsung' => '在后台使用限制里将喵喵铃移出深度休眠列表，并检查锁屏通知。',
  _ => '检查后台电池限制、自启动和锁屏通知。',
};

class Delivery extends StatelessWidget {
  final Book book;
  const Delivery(this.book, {super.key});

  Future<void> toggle(BuildContext context, bool value) async {
    if (value && !book.overlay) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('允许响铃时自动打开？'),
          content: const Text(
            '手机解锁时，闹钟可以打断当前应用，直接进入所选小游戏或关闭页。需要在系统的「显示在其他应用上层」中选择「喵喵铃」并允许。此权限允许覆盖其他应用，喵喵铃用它显示响铃卡片或请求打开响铃页。也可以只使用悬浮通知。',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('仅用通知'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('去授权'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    await book.run('autoOpen', value);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('后台与响铃')),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: book,
        builder: (context, _) {
          final scheme = Theme.of(context).colorScheme;
          String clock(int time) {
            final d = DateTime.fromMillisecondsSinceEpoch(time);
            return '${d.month}月${d.day}日 ${hm(d.hour, d.minute)}:${two(d.second)}';
          }

          final next = DateTime.fromMillisecondsSinceEpoch(book.systemAt);
          Widget tile(
            IconData icon,
            String label,
            String detail,
            String? action, {
            bool warn = false,
          }) => ListTile(
            leading: Icon(icon, color: warn ? scheme.error : scheme.primary),
            title: Text(label),
            subtitle: Text(detail),
            trailing: action == null ? null : const Icon(Icons.chevron_right),
            onTap: action == null ? null : () => book.run(action),
          );
          Widget group(String title, List<Widget> items) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 18, 0, 8),
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: scheme.primary,
                  ),
                ),
              ),
              Material(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: Column(children: items),
              ),
            ],
          );
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
            children: [
              group('闹钟健康检查', [
                tile(
                  Icons.fact_check_outlined,
                  book.issues.isEmpty && !book.restricted && book.battery
                      ? '基础权限正常'
                      : '发现需检查的设置',
                  '已开启且未到点的预约：${book.armed} 条。系统只公开全局最近一条闹钟，不能逐条确认厂商调度。',
                  null,
                  warn:
                      book.issues.isNotEmpty ||
                      book.restricted ||
                      !book.battery,
                ),
                tile(
                  Icons.refresh_rounded,
                  '重新登记所有已开启的闹钟',
                  '不修改闹钟规则，重新请求系统调度。',
                  'repair',
                ),
                tile(
                  Icons.notifications_outlined,
                  book.reminderAllowed ? '提前提醒通知已启用' : '提前提醒通知已关闭',
                  '独立于响铃通知，点按管理。',
                  'reminderSettings',
                  warn: !book.reminderAllowed,
                ),
                tile(
                  Icons.volume_up_outlined,
                  book.audible ? '系统闹钟音量正常' : '系统闹钟音量为零',
                  '耳机模式受媒体音量和连接状态影响。',
                  'volume',
                  warn: !book.audible,
                ),
                tile(
                  Icons.science_outlined,
                  book.test == 0 ? '15 秒后台试响' : '试响已预约 · 点按取消',
                  '预约后返回桌面、划掉后台卡片并锁屏。响铃后返回此页查看触发记录。',
                  book.test == 0 ? 'test' : 'cancelTest',
                ),
              ]),
              group('响铃诊断', [
                tile(
                  Icons.screen_lock_portrait_outlined,
                  book.full ? '锁屏全屏权限已开启' : '允许锁屏全屏提醒',
                  book.full ? '锁屏时由系统决定是否显示全屏。' : '暂时通过通知进入响铃页，点按检查权限。',
                  book.full ? null : 'full',
                  warn: !book.full,
                ),
                if (book.brand.isNotEmpty)
                  tile(
                    Icons.phone_android,
                    '${book.brand} 后台设置建议',
                    '${powerGuide(book.brand)} 菜单名称可能因系统版本而异。点按打开应用信息。',
                    'details',
                  ),
                ExpansionTile(
                  title: const Text('本机诊断记录'),
                  subtitle: Text('最近 ${book.events.length} 条 · 最多保存 30 条'),
                  children: [
                    if (book.events.isEmpty)
                      const ListTile(title: Text('暂无记录，可先进行后台试响')),
                    for (final e in book.events)
                      ListTile(
                        title: Text(e['event']),
                        subtitle: Text(
                          '${clock(e['time'])}${e['due'] is int && e['due'] > 0 ? " · 预约 ${clock(e['due'])}" : ""}',
                        ),
                      ),
                    if (book.events.isNotEmpty)
                      TextButton(
                        onPressed: () async {
                          final clear = await showDialog<bool>(
                            context: context,
                            builder: (c) => AlertDialog(
                              title: const Text('清除本机诊断记录？'),
                              content: const Text('保留闹钟和起床历史。'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(c, false),
                                  child: const Text('取消'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(c, true),
                                  child: const Text('确认清除'),
                                ),
                              ],
                            ),
                          );
                          if (clear == true) await book.run('clearEvents');
                        },
                        child: const Text('清除诊断记录'),
                      ),
                  ],
                ),
              ]),
              group('系统级闹钟', [
                tile(
                  Icons.alarm_rounded,
                  !book.exact
                      ? '允许闹钟和提醒'
                      : book.systemAt > 0
                      ? '系统下一次响铃 · ${next.month}月${next.day}日 ${hm(next.hour, next.minute)}'
                      : '默认使用系统闹钟调度',
                  !book.exact
                      ? '缺少精确闹钟权限，点按去开启。'
                      : '所有已开启的闹钟和贪睡都交给 Android 定时。系统只展示全局最近一条，铃声和小游戏由喵喵铃处理。',
                  book.exact ? null : 'exact',
                  warn: !book.exact,
                ),
              ]),
              group('省电与后台运行', [
                tile(
                  Icons.battery_saver_outlined,
                  book.battery ? '已加入省电白名单' : '建议加入省电白名单',
                  book.battery
                      ? '当前已豁免 Android 电池优化。'
                      : '点按后切换到「所有应用」，找到「喵喵铃」，选择「不优化」。可降低后台受限的风险，也可能增加耗电。',
                  'battery',
                  warn: !book.battery,
                ),
                tile(
                  Icons.settings_applications_outlined,
                  book.restricted ? '系统已限制后台运行' : '应用后台设置',
                  '在应用信息中检查电池用量，选择「无限制」。部分手机还需开启自启动、后台弹出界面和锁屏显示。',
                  'details',
                  warn: book.restricted,
                ),
                if (!book.battery || book.restricted)
                  SwitchListTile(
                    title: const Text('首页提醒我检查省电设置'),
                    value: !book.hidePower,
                    onChanged: (v) => book.run('hidePower', !v),
                  ),
              ]),
              if (book.arrived > 0)
                group('最近一次触发记录', [
                  tile(
                    Icons.history_rounded,
                    book.stage,
                    '预约  ${clock(book.due)}\n收到  ${clock(book.arrived)}',
                    null,
                  ),
                ]),
              group('响铃时打开', [
                SwitchListTile(
                  title: const Text('常驻响铃卡片'),
                  value: book.pin,
                  subtitle: Text(
                    !book.pin
                        ? '仅使用系统通知。'
                        : book.overlay
                        ? '响铃期间保持显示，直到进入喵喵铃或手动划走。划走不会停铃。'
                        : '需要上层显示权限，未授权时只能显示系统通知。',
                  ),
                  onChanged: (v) => book.run('pin', v),
                ),
                if (book.pin && !book.overlay)
                  tile(
                    Icons.push_pin_outlined,
                    '允许常驻卡片',
                    '点按后选择喵喵铃，允许显示在其他应用上层。',
                    'overlay',
                    warn: true,
                  ),
                tile(
                  Icons.notifications_active_outlined,
                  book.notifications ? '悬浮通知 · 高优先级已开' : '开启响铃通知',
                  '在「闹钟响铃」中允许横幅或悬浮通知。普通闹钟可直接关闭，游戏闹钟点按进入本次游戏。',
                  'notifications',
                  warn: !book.notifications,
                ),
                SwitchListTile(
                  title: const Text('解锁时后台自动打开'),
                  subtitle: Text(
                    !book.autoOpen
                        ? '不自动切换当前应用。'
                        : book.overlay
                        ? '已授权，响铃时尝试直接进入。若系统拦截，请点通知。'
                        : '尚未授权，当前仅使用通知。',
                  ),
                  value: book.autoOpen,
                  onChanged: (v) => toggle(context, v),
                ),
                if (book.autoOpen || book.overlay)
                  tile(
                    Icons.layers_outlined,
                    book.overlay ? '管理上层显示权限' : '去授权上层显示',
                    book.overlay ? '关闭自动打开后，也可以在系统中撤销权限。' : '在系统列表中选择喵喵铃。',
                    'overlay',
                    warn: !book.overlay,
                  ),
              ]),
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  '建议在闹钟的「唤醒任务」中点「15 秒试响」，分别切换到其他应用和锁屏测试。勿扰模式、强行停止和厂商后台限制可能影响提醒。',
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
