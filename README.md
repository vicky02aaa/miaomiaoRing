# 喵喵铃 0.1.0

第一阶段可安装的 Android 闹钟。界面用 Flutter 和 Dart 编写，闹钟调度、音频服务和锁屏页使用 Android Java。无需账号，支持离线使用。工程仅包含 Android 手机端。

## 安装和第一次试响

1. 在 Android 8.0 或更高版本的手机上打开随附 APK，按系统提示安装。包名为 `app.miaomiaoling.alarm`。如手机提示安装来源受限，仅对你信任的文件管理器临时放行，安装完可随即关闭。
2. 打开「设置 → 响铃检查」。按提示开启通知、闹钟和提醒、锁屏全屏提醒，调高「闹钟」音量。若系统按类别显示通知，请确认「闹钟响铃」允许高优先级提醒。
3. 返回首页，点「15 秒试响」后立即锁屏。第一次授权后需再点一次。确认声音、振动和关闭按钮可用。已解锁时，部分系统只显示横幅，点通知可打开响铃页。
4. 点「添加闹钟」，上下滚动小时与分钟，点选重复日、铃声、贪睡与振动，点「保存并开启」。保存后检查首页显示的日期和倒计时。点已有闹钟可修改或删除，右侧开关控制启用状态。
5. 建议正式使用前再设一个两分钟后的闹钟，切到桌面、锁屏，试一次「再睡 1 分钟」。初次测试期间请保留原有备用闹钟。

## 行为与限制

- 24 小时制。没有选星期时，只在下一个符合时间的时刻响一次，随后自动关闭。周一至五按星期计算，不查询节假日或调休日历。
- 贪睡可选关闭、1、3、5、10 或 15 分钟。编辑贪睡中的闹钟会结束本次贪睡并重新排期。同一时刻的多个提醒依次响铃。普通闹钟最多响 10 分钟，快速试响最多 1 分钟。
- 智能唤醒默认关闭。开启后首次响铃在 30 秒内从低音量逐渐升到系统闹钟音量，贪睡后直接使用系统闹钟音量。不采集睡眠、健康或麦克风数据。
- 支持跟随系统、浅色和深色。内置两段原创合成铃声，也可以选系统默认闹钟声。在铃声列表里点播放图标试听，点名字选中。
- 使用手机本地时区。夏令时不存在的时刻按时差顺延，重复时刻只排第一次。设备断电期间无法响铃。启动恢复时，刚逾期不超过一分钟的普通闹钟会补响，较早的单次闹钟会关闭。
- 手机厂商的后台管控、自动启动权限、勿扰模式和闹钟音量都可能影响响铃。若锁屏试响异常，请检查相应设置。系统强行停止应用后，重新打开喵喵铃并确认下一次响铃。
- 闹钟和偏好保存在本机的设备保护存储区，供重启后首次解锁前排程。锁屏可能显示闹钟名称，请避免在名称中填写敏感内容。卸载或清除数据会删除闹钟。本版没有同步、广告、内购、iOS 包或商店发布。

## 开发与构建

已验证的工具组合为 Flutter 3.38.9、Dart 3.10.8、JDK 17、Android SDK 36、Build Tools 35.0.0 和 36.0.0、NDK 27.0.12077973、CMake 3.22.1、Gradle 8.14、AGP 8.11.1。安装对应 Android 工具后，在项目根目录执行以下命令。

```sh
flutter pub get
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --release --no-pub
```

生成文件在 `build/app/outputs/flutter-apk/app-release.apk`，包含 arm64-v8a、armeabi-v7a 和 x86_64。首次构建需要联网取得依赖。在 Linux 或 macOS 下，`tools/test.sh` 还会调用 JDK 执行独立的日期计算用例。可用 `python3 tools/tones.py` 重新生成两段内置音频。

随附 APK 采用本次构建机的内测调试证书签名，私钥不在工程中。第一次自行打包前，请准备并备份自己的长期签名。如果本地签名与已装的内测版不同，安卓无法覆盖安装。请先记录闹钟再卸载旧版，重装后重新设置。

如需自己的签名，请在 `android/key.properties` 中设置绝对路径 `storeFile`、`storePassword`、`keyAlias` 和 `keyPassword`。这些文件已排除出 Git。未提供时自动使用本机调试证书。源码压缩包同时包含一个 Git bundle，直接解压即可阅读或构建。若要保留提交记录，可在解压位置用 `git clone history.bundle development` 获得带历史的工程副本。

## 设备测试

以下命令用于空白测试模拟器。先在同一环境中构建并安装内测应用，用本机调试证书构建测试包。测试包独立安装，正式应用中没有测试入口。设备需允许通知和精确闹钟，测试会触发真实音频。

```sh
adb install -r build/app/outputs/flutter-apk/app-release.apk
bash tools/build-smoke.sh
adb install -r build/smoke/smoke.apk
adb shell am instrument -w app.miaomiaoling.smoke/app.miaomiaoling.alarm.AlarmSmoke
adb uninstall app.miaomiaoling.smoke
```

测试覆盖预约、过期回调过滤、重复排程、贪睡排程、重新登记、删除，以及等待系统回调后检查服务、播放器和停止动作。调度逻辑测试和重新登记测试不能替代在实体手机上重启、锁屏、开启省电或长时间待机后的检查。

## 文件索引

| 路径 | 作用 |
| --- | --- |
| lib/main.dart、lib/editor.dart | 首页、设置、闹钟编辑和权限入口 |
| lib/model.dart | 闹钟数据和 Flutter 通道 |
| lib/sunrise.dart | 原创三花猫和昼夜插图 |
| android/app/src/main/java/app/miaomiaoling/alarm | 排程、系统广播、响铃服务、音频和锁屏页 |
| test、tools | 时间计算测试、Flutter 交互测试和 Android 设备测试 |
