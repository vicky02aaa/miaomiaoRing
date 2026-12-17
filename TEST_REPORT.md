# 喵喵铃 0.4.7 测试报告

2026-12-17 · Android 18 号构建 · 基线 v0.4.6

## 自动化结果

- Flutter 静态分析未报告问题，33 项 Flutter 测试通过。旧版编辑后 skip 由 2099-01-05 变为空字符串，修复后保留。新增日期边界、异常行、旧任务、5000 条预约选择测试。
- Java 通过 21 项排期、19 项触发恢复及编号检查、28 条唤醒流程、32 种启动组合、14 项音频输出策略，以及诊断、历史、渐强、贪睡、随机和校准测试。
- 发行包通过长期证书、包名、版本、无 INTERNET 权限、ZIP 完整性、16 KB 对齐和老吴 MP3 逐字节检查。
- APK SHA-256 为 31bc03568113134bea74792d106a2160095f7fa6bdcda241debb3c41f6a00ef7。
- 运行命令为 sh tools/test.sh、flutter build apk --release --no-pub、bash tools/verify-release.sh 和 bash tools/build-smoke.sh。需设置 JSON_JAR 与 ANDROID_HOME。Java 编译仍有 API 弃用提示。

## 未验证

设备测试包已编译，ADB 设备列表为空。没有运行设备端插桩、真实升级、锁屏、重启、同分钟排队、音频焦点、蓝牙断连、视频解码及长时间待机测试。不可据此推断实际响铃成功率。验收步骤见 VERIFICATION.md。
