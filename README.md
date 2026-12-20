<div align="center">

<img src="docs/cats/friend0.png" alt="守在床头的三花猫" width="210">

# 喵喵铃 · 今天谁值班？

**选一只猫陪你起床。闹钟留在手机里，清晨留给自己。**

Android 8.0+　·　Flutter + Android 原生　·　无广告　·　不联网

[下载 Android 正式版](https://github.com/vicky02aaa/miaomiaoRing/releases/latest)　·　[第一次使用](USER_GUIDE.md)　·　[隐私政策](PRIVACY_POLICY.md)　·　[更新记录](CHANGELOG.md)

<img src="docs/v050/welcome.png" width="30%" alt="夜间首页和闹钟列表"> <img src="docs/v050/manage.png" width="30%" alt="批量管理闹钟"> <img src="docs/v050/privacy.png" width="30%" alt="隐私与数据管理">

<sub>在 Flutter 测试环境中运行正式版页面并截图，闹钟和权限使用示例数据。</sub>

</div>

## 今晚先做三件事

1. **让系统放行。** 首次启动按七步向导操作。手机有自启动开关时请打开，允许通知、精准闹钟和锁屏提醒，电池策略选「无限制」。在设置的「权限与后台 · 响铃检查」里可重走向导。
2. **挑一种起床方式。** 轻点「添加闹钟」，选好时间、日期、铃声和挑战。默认不贪睡，可选 1 到 5 次，每次固定 5 分钟。
3. **锁屏试一次。** 点首页「15 秒试响」后锁屏，检查声音、振动和解锁入口。试响不会计入起床历史。系统强行停止、关机或厂商限制可能中断提醒，重新打开应用后请核对下次响铃。

## 从早到晚

| 想做什么 | 从这里开始 |
| --- | --- |
| 让猫咪打个招呼 | 轻点、抚摸或长按首页猫咪。六位值班员有各自的自然喵声，闹钟新增「老吴~内个内个」 |
| 换一片清晨风景 | 在「猫咪与主题」中挑选六套场景配色，包括橘宝、雪团和乌米主题 |
| 明早不用起那么早 | 在重复闹钟上跳过下一次。长按复制，左滑删除后可撤销 |
| 假期一次关掉多个闹钟 | 点「我的闹钟」旁的清单图标。排序按钮可切换时刻与下次响铃顺序 |
| 午休一会儿 | 点「添加闹钟」左侧的 Zzz，设置一次小睡 |
| 怕睡迷糊直接关掉 | 选计算、找鱼、记忆、摇动、猫爪校准等挑战。需要时可二次确认紧急停止 |
| 看看最近起得怎么样 | 打开「历史记录」，按月份、日期和结果查看本机记录 |
| 卸载后还想保留数据 | 在「设置 → 数据与隐私 → 备份与恢复」授权本地公共目录并手动导出。重装后选回同一目录，先导入再导出 |
| 查看项目与联系作者 | 在「设置 → 关于喵喵铃」查看应用介绍、使用条款、隐私说明和作者信息；反馈企鹅号可一键复制 |

<div align="center">
<img src="docs/cats/friend0.png" width="15%" alt="值班猫一"><img src="docs/cats/friend1.png" width="15%" alt="值班猫二"><img src="docs/cats/friend2.png" width="15%" alt="值班猫三"><img src="docs/cats/friend3.png" width="15%" alt="值班猫四"><img src="docs/cats/friend4.png" width="15%" alt="值班猫五"><img src="docs/cats/friend5.png" width="15%" alt="值班猫六">
</div>

## v0.5.3 · iPhone 适配中

[查看 iPhone 预览源码](https://github.com/vicky02aaa/miaomiaoRing/tree/ios-053/iPhone) · [查看构建记录](https://github.com/vicky02aaa/miaomiaoRing/actions/workflows/iphone-preview.yml)

iPhone 预览版面向 iOS 26 及以上，使用系统 AlarmKit 调度单次和每日闹钟。响铃时可选择算术挑战，也可直接停止。Android 版的完整挑战、备份和统计功能尚未同步。构建产物只供开发验证，未签名 IPA 无法直接安装。当前 Android 正式版为 v0.5.2。

## 从 v0.5.0 或 RC.3 升级

保留原应用，使用同签名 APK 覆盖安装。旧工作日、休息日规则继续生效，编辑时可改为按星期或指定日期。v0.5.1 新增「老吴~内个内个」原音频铃声（用户已确认持有授权），它使用新编号 -19。旧编号 -18 仍播放「猫步晨曲」，六只猫的闹钟改用自然喵声。v0.5.2 增加独立关于页，展示使用说明、隐私与条款、作者信息及发布日期。

## 给开发者

Flutter 3.38.9 / Dart 3.10.8，JDK 17，Android SDK 36，NDK 27.2.12479018，CMake 3.22.1，Gradle 8.14。构建机需要下载依赖。应用运行时无需网络。

```sh
flutter pub get
# 设置 ANDROID_HOME 和 JSON_JAR 后可覆盖 Android 与 org.json 测试
bash tools/test.sh
flutter build apk --debug
```

发行包需要本地 android/key.properties，字段为 storeFile、storePassword、keyAlias、keyPassword。签名材料由维护者单独保管。执行 `flutter build apk --release`、`cd android && ./gradlew lintRelease`，回到项目根目录运行 `bash tools/verify-release.sh`。正式包名为 `app.miaomiaoling.alarm.stable`。

| 代码入口 | 负责的事情 |
| --- | --- |
| lib/main.dart、editor.dart、manage.dart | 首页、编辑、批量和隐私 |
| lib/guide.dart、backup.dart、history.dart | 引导、备份和历史 |
| AlarmBook、Arrival、Schedule、RestoreReceiver | 排期、去重、系统事件恢复 |
| RingService、RingActivity、WakeSession、Player | 锁屏响铃、挑战、输出路由 |
| LocalBackup、BackupFolder、BackupSwap | 预览、合并、授权目录与失败恢复 |

[源码审计](AUDIT_REPORT.md) · [测试与已知边界](TEST_REPORT.md) · [安装包校验](VERIFICATION.md) · [第三方许可与音频来源](THIRD_PARTY_NOTICES.md)

## 许可证

This project is licensed under the MIT License - see the LICENSE file for details.

[查看 MIT 许可证](LICENSE) · 第三方组件与音频素材遵循各自的[授权条款](THIRD_PARTY_NOTICES.md)。
