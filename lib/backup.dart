import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'model.dart';

class BackupPage extends StatefulWidget {
  final Book book;
  const BackupPage(this.book, {super.key});
  @override
  State<BackupPage> createState() => _BackupState();
}

class _BackupState extends State<BackupPage> {
  final password = TextEditingController();
  bool audio = true, busy = false, replace = false;
  Map? info, preview;
  String message = '';
  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    try {
      final raw = await Book.bridge.invokeMethod<String>('backupInfo');
      if (mounted) setState(() => info = jsonDecode(raw!));
    } on PlatformException {
      if (mounted) setState(() => message = '无法读取本地统计');
    }
  }

  @override
  void dispose() {
    password.dispose();
    Book.bridge.invokeMethod('discardBackup');
    super.dispose();
  }

  Future<void> run(String method) async {
    if (busy) return;
    if ((method == 'saveDefault' || method == 'exportBackup') &&
        password.text.isNotEmpty &&
        password.text.length < 8) {
      setState(() => message = '导出密码至少需要 8 个字符');
      return;
    }
    if (method == 'restoreBackup') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(replace ? '确认覆盖本机数据？' : '合并备份？'),
          content: Text(
            replace
                ? '将替换全部闹钟、历史、设置与导入铃声。请先导出当前数据。'
                : '保留本机设置，跳过相同修订的闹钟和同一条历史。不同修订可能产生同时间闹钟。',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(replace ? '确认覆盖' : '确认合并'),
            ),
          ],
        ),
      );
      if (!mounted || ok != true) return;
    }
    setState(() {
      busy = true;
      message = '';
    });
    try {
      if (method == 'restoreBackup') {
        await Book.bridge.invokeMethod<bool>(method, replace);
        await widget.book.run('state');
        await refresh();
        preview = null;
        message = '恢复完成，请核对下次响铃时间。';
      } else {
        final raw = await Book.bridge.invokeMethod<String>(method, {
          'password': password.text,
          'audio': audio,
        });
        if (raw == null) return;
        if (method == 'openBackup' || method == 'loadDefault') {
          preview = jsonDecode(raw);
          replace = false;
        } else {
          if (method == 'chooseTree' || method == 'forgetTree') {
            await refresh();
            message = method == 'chooseTree'
                ? '已授权，可以自动导入或导出'
                : '已切回应用内备份，公共文件未删除';
          } else if (method == 'saveDefault') {
            await refresh();
            message = '已校验并保存默认备份';
          } else {
            message = '备份已保存到所选位置';
          }
        }
      }
    } on PlatformException catch (e) {
      preview = null;
      message = e.message ?? '操作失败';
    } finally {
      if (mounted) {
        password.clear();
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final data = preview ?? info;
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: Text(preview == null ? '备份与恢复' : '恢复预览')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: s.primaryContainer,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        preview == null
                            ? Icons.folder_copy_outlined
                            : Icons.verified_outlined,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        preview == null ? '本机数据' : '备份校验通过',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (data != null) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final e in {
                          'alarms': '闹钟',
                          'history': '起床记录',
                          'sounds': '导入铃声',
                        }.entries)
                          Column(
                            children: [
                              Text(
                                '${data[e.key]}',
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineMedium,
                              ),
                              Text(e.value),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      preview == null
                          ? '导入铃声占用 ${(data['bytes'] / 1048576).toStringAsFixed(1)} MB'
                          : '备份时间  ${DateTime.fromMillisecondsSinceEpoch(data['time']).toString().substring(0, 16)}',
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (preview == null) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('包含自定义铃声'),
                subtitle: const Text('始终包含闹钟、起床历史和偏好设置'),
                value: audio,
                onChanged: busy ? null : (v) => setState(() => audio = v),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: password,
                enabled: !busy,
                obscureText: true,
                enableSuggestions: false,
                autocorrect: false,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: '备份密码（可选）',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
              ),
              const SizedBox(height: 10),
              const Text('留空将保存为未加密文件。读取加密备份前请先填写原密码，密码遗失无法找回。'),
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: busy ? null : () => run('saveDefault'),
                icon: const Icon(Icons.file_upload_outlined),
                label: const Text('导出本地备份'),
              ),
              FilledButton.tonalIcon(
                onPressed: busy ? null : () => run('loadDefault'),
                icon: const Icon(Icons.restore_rounded),
                label: const Text('自动导入默认备份'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('使用公共目录'),
                subtitle: const Text('仅在手动导出或导入时访问。卸载重装后，重新选择原目录即可查找备份。'),
                value: info?['external'] == true,
                onChanged: busy
                    ? null
                    : (v) => run(v ? 'chooseTree' : 'forgetTree'),
              ),
              if (info?['external'] == true)
                const Text(
                  '当前使用所选目录中的 MiaomiaoRing.mlb。导出会校验并替换同名备份。重新安装后请先导入，避免覆盖。关闭此项可使用应用内备份。',
                )
              else ...[
                Text(
                  (info?['localTime'] ?? 0) > 0
                      ? '最近备份  ${DateTime.fromMillisecondsSinceEpoch(info!['localTime']).toString().substring(0, 16)}'
                      : '暂无默认备份',
                ),
                const Text(
                  '默认保存在本机应用内 latest.mlb。新备份校验后覆盖上一份。自动导入会先预览，确认后才写入。卸载或清除数据会删除默认备份，换机请先另存文件。',
                ),
              ],
              const Divider(height: 28),
              OutlinedButton.icon(
                onPressed: busy ? null : () => run('exportBackup'),
                icon: const Icon(Icons.save_alt),
                label: const Text('另存备份到文件'),
              ),
              OutlinedButton.icon(
                onPressed: busy ? null : () => run('openBackup'),
                icon: const Icon(Icons.file_open_outlined),
                label: const Text('选择备份并预览'),
              ),
            ] else ...[
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('合并恢复')),
                  ButtonSegment(value: true, label: Text('覆盖恢复')),
                ],
                selected: {replace},
                onSelectionChanged: busy
                    ? null
                    : (v) => setState(() => replace = v.first),
              ),
              const SizedBox(height: 18),
              Text(
                replace ? '覆盖将替换本机闹钟、历史、偏好和导入铃声。' : '保留现有数据与偏好；跳过同一版本的闹钟及重复历史。',
                style: TextStyle(color: replace ? s.error : s.onSurface),
              ),
              const SizedBox(height: 12),
              const Text('过期的指定日期闹钟会关闭。缺少的自定义铃声改用晨光琴音。请仅恢复可信备份。'),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: busy ? null : () => run('restoreBackup'),
                child: const Text('开始恢复'),
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () {
                        Book.bridge.invokeMethod('discardBackup');
                        setState(() => preview = null);
                      },
                child: const Text('取消预览'),
              ),
            ],
            if (busy) const LinearProgressIndicator(),
            if (message.isNotEmpty)
              Text(message, style: TextStyle(color: s.primary)),
            const Divider(height: 32),
            const Text('请在无试响、无贪睡、无正在响铃且一分钟内没有预约时操作。文件上限 512 MB，请选择手机本地目录。'),
          ],
        ),
      ),
    );
  }
}
