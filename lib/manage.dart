import 'package:flutter/material.dart';
import 'model.dart';

Future<bool> confirmAction(
  BuildContext context,
  String title,
  String body,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('确认'),
          ),
        ],
      ),
    ) ??
    false;

class Manage extends StatefulWidget {
  final Book book;
  const Manage(this.book, {super.key});
  @override
  State<Manage> createState() => _ManageState();
}

class _ManageState extends State<Manage> {
  final ids = <int>{};
  bool busy = false;
  Future<void> apply(String action) async {
    if (busy || ids.isEmpty) return;
    final b = widget.book;
    setState(() => busy = true);
    try {
      if (action == 'delete' &&
          !await confirmAction(
            context,
            '删除选中的 ${ids.length} 个闹钟？',
            '将一并取消响铃和预提醒，无法撤销。',
          ))
        return;
      if (!mounted) return;
      if (action == 'on' && !await b.allowed(context)) return;
      if (!mounted) return;
      final results = await b.run('manage', {
        'action': action,
        'ids': ids.toList(),
      });
      if (!mounted || !results) return;
      setState(() => ids.retainAll(b.failedIds));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ids.isEmpty ? '操作完成' : '有 ${ids.length} 个未处理，请检查日期、权限或贪睡状态',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.book,
    builder: (context, _) {
      final rows = widget.book.soonest
          ? widget.book.ordered
          : widget.book.alarms;
      final all = rows.isNotEmpty && rows.every((a) => ids.contains(a.id));
      return Scaffold(
        appBar: AppBar(
          title: Text(
            '已选 ${ids.length}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            TextButton(
              onPressed: busy
                  ? null
                  : () => setState(() {
                      ids.clear();
                      if (!all) ids.addAll(rows.map((a) => a.id));
                    }),
              child: Text(all ? '取消全选' : '全选'),
            ),
          ],
        ),
        body: rows.isEmpty
            ? const Center(child: Text('还没有闹钟'))
            : ListView.builder(
                itemCount: rows.length,
                itemBuilder: (_, i) {
                  final a = rows[i];
                  return Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 5,
                    ),
                    elevation: 0,
                    color: ids.contains(a.id)
                        ? Theme.of(
                            context,
                          ).colorScheme.primary.withValues(alpha: .12)
                        : Theme.of(context).colorScheme.surface,
                    child: CheckboxListTile(
                      value: ids.contains(a.id),
                      title: Text(
                        a.time,
                        style: const TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        a.label +
                            " · " +
                            (a.snoozing
                                ? '贪睡中 · 暂不可修改'
                                : a.enabled
                                ? '已开启'
                                : '已关闭'),
                      ),
                      onChanged: busy
                          ? null
                          : (v) => setState(() {
                              if (v == true) {
                                ids.add(a.id);
                              } else {
                                ids.remove(a.id);
                              }
                            }),
                    ),
                  );
                },
              ),
        bottomNavigationBar: SafeArea(
          child: Wrap(
            alignment: WrapAlignment.spaceEvenly,
            children: [
              for (final e in {'on': '开启', 'off': '关闭', 'delete': '删除'}.entries)
                TextButton(
                  onPressed: busy || ids.isEmpty ? null : () => apply(e.key),
                  child: Text(
                    e.value,
                    style: TextStyle(
                      color: e.key == 'delete' && ids.isNotEmpty
                          ? Theme.of(context).colorScheme.error
                          : null,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class Privacy extends StatelessWidget {
  final Book book;
  const Privacy(this.book, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('隐私与数据管理')),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: book,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              '你的清晨，只留在你的设备上',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              '喵喵铃没有联网权限、广告、账号或追踪。闹钟、历史、设置和导入的声音仅保存在本机。传感器只用于挑战。手动导出的文件由你管理，其他获授权的应用也可能读取，请为备份设置密码。',
            ),
            const Divider(),
            for (final p in [
              ('精准闹钟', book.exact, 'exact', '关闭后无法准点登记'),
              ('响铃通知', book.notifications, 'notifications', '关闭后可能看不到响铃入口'),
              ('全屏提醒', book.full, 'full', '关闭后锁屏可能只显示通知'),
              ('忽略电池优化', book.battery, 'battery', '受限时后台可能延迟'),
              ('悬浮窗', book.overlay, 'overlay', '关闭后不能显示悬浮提醒'),
            ])
              ListTile(
                title: Text(p.$1),
                subtitle: Text('${p.$2 ? "已允许" : "未开启"} · ${p.$4}'),
                onTap: () => book.run(p.$3),
              ),
            ListTile(
              title: const Text('开源许可与音频'),
              subtitle: const Text(
                '猫叫素材 Yair Haklai · CC BY-SA 4.0，已剪辑与调音。点按查看组件许可。',
              ),
              onTap: () =>
                  showLicensePage(context: context, applicationName: '喵喵铃'),
            ),
            const Divider(),
            for (final a in [
              ('clearHistory', '清除起床历史', '永久删除起床统计与挑战记录，保留闹钟。'),
              ('resetPrefs', '恢复默认设置', '重置主题、音量、排序和后台偏好，解除目录授权，保留闹钟与历史。'),
              (
                'wipe',
                '删除全部应用内部数据',
                '闹钟、通知、记录、导入音频及应用内备份将被清除，应用会关闭。公共目录文件仍保留。',
              ),
            ])
              ListTile(
                title: Text(a.$2),
                subtitle: Text(a.$3),
                onTap: () async {
                  if (await confirmAction(context, '${a.$2}？', a.$3) &&
                      context.mounted) {
                    if (await book.run(a.$1) && context.mounted)
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(const SnackBar(content: Text('已完成')));
                  }
                },
              ),
          ],
        ),
      ),
    ),
  );
}
