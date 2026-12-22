# v0.5.4 安装包核对

[正式版 APK](https://github.com/vicky02aaa/miaomiaoRing/releases/download/v0.5.4/miaomiaoRing-v0.5.4-Android.apk) · [校验清单](https://github.com/vicky02aaa/miaomiaoRing/releases/download/v0.5.4/SHA256SUMS-v0.5.4.txt)

- 包名 `app.miaomiaoling.alarm.stable`，版本 0.5.4，版本号 34
- APK SHA-256 `bf4b4dc54cc19b112634a5cb298887d5f913863889874034719457b599ea3383`
- 同 v0.5.3 正式证书，APK v2、v3 验签通过。

# v0.5.3 安装包核对

[正式版 APK](https://github.com/vicky02aaa/miaomiaoRing/releases/download/v0.5.3/miaomiaoRing-v0.5.3-Android.apk) · [完整校验清单](https://github.com/vicky02aaa/miaomiaoRing/releases/download/v0.5.3/SHA256SUMS-v0.5.3.txt)

- 包名 `app.miaomiaoling.alarm.stable`，版本 0.5.3，版本号 33
- APK 大小 65800395 字节
- APK SHA-256 `52d9b3da489805f7a56f26f3460ec36cf9190019c6776e42a752ae519c305886`
- 证书 SHA-256 `b34771b0dcb0fb6516fc4ac81beeef65fbe1a85a4d881f3a844e3642549c4042`
- APK v2、v3 签名、对齐与权限检查通过。未申请联网权限。

# v0.5.1 安装包核对

| 项目 | 值 |
| --- | --- |
| Android 包名 | app.miaomiaoling.alarm.stable |
| versionName / versionCode | 0.5.1 / 31 |
| 最低 / 目标 API | 26 / 36 |
| 处理器 | arm64-v8a、armeabi-v7a、x86_64 |
| APK 大小 | 66,291,172 字节 |
| APK SHA-256 | 340325221ebecb519a6de8892b9b702741225b74551113df5ca7932f725afdc6 |
| 签名证书 SHA-256 | b34771b0dcb0fb6516fc4ac81beeef65fbe1a85a4d881f3a844e3642549c4042 |
| RC.3 安装包 SHA-256 | 14d8360f091439330f13722a0c07f22e61da2eb4b6a03ec93ebfdc89eb8048af |

Android 构建工具已核对新旧 APK 的签名证书摘要相同。新包 ZIP 完整性、16 KiB 对齐、应用标识、版本、权限及 21 个音频文件的字节集合检查通过。未发现 INTERNET 或广泛存储权限。

## 下载后检查

将同一发布页的四个附件和 SHA256SUMS.txt 放在一个目录，执行以下命令。GitHub 自动生成的 Source code 归档有自己的目录前缀和元数据，不使用手工附件的摘要。

```sh
sha256sum -c SHA256SUMS.txt
apksigner verify --verbose --print-certs miaomiaoRing-v0.5.1-Android.apk
aapt dump permissions miaomiaoRing-v0.5.1-Android.apk
zipalign -c -P 16 4 miaomiaoRing-v0.5.1-Android.apk
```

请勿安装证书或摘要不匹配的包。项目根目录的 tools/verify-release.sh 还会使用 Git 索引核对意外纳入版本控制的签名与构建文件。解压的源码没有 Git 元数据，需在 Git 工作树中运行该脚本。


## v0.5.1 正式包校验

- APK：`build/app/outputs/flutter-apk/app-release.apk`
- package：`app.miaomiaoling.alarm.stable`
- versionName：`0.5.1`，versionCode：`31`
- 签名证书 SHA-256：`b34771b0dcb0fb6516fc4ac81beeef65fbe1a85a4d881f3a844e3642549c4042`，与 v0.5.0 相同
- APK SHA-256：`340325221ebecb519a6de8892b9b702741225b74551113df5ca7932f725afdc6`
- 权限、APK 资源及完整性：通过
