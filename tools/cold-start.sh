#!/usr/bin/env bash
# 测试专用手机运行。需已安装并授权、解锁，音量适中，首页无正在试响或等待响铃的任务。
# 只清理后台进程，禁止改用 force-stop，后者会撤销系统预约。
set -eu
pkg=app.miaomiaoling.alarm.stable
adb shell am start -W -n "$pkg/app.miaomiaoling.alarm.MainActivity" >/dev/null
sleep 2
point=$(adb exec-out uiautomator dump /dev/tty | python3 -c '
import sys,re,xml.etree.ElementTree as ET
s=sys.stdin.read().split("</hierarchy>")[0]+"</hierarchy>"
for n in ET.fromstring(s).iter("node"):
    if "15 秒试响" in (n.get("content-desc","")+n.get("text","")):
        a,b,c,d=map(int,re.findall(r"[0-9]+",n.get("bounds")))
        print((a+c)//2,(b+d)//2)
        break
else: sys.exit("未找到首页试响按钮")')
adb shell input tap $point
sleep 1
adb shell input keyevent KEYCODE_HOME
sleep 2
adb shell am kill "$pkg"
sleep 1
if adb shell pidof "$pkg" >/dev/null; then echo "系统没有清理进程，本次测试无效"; exit 2; fi
for n in $(seq 1 26); do
    if adb shell dumpsys activity services "$pkg" | grep -q 'isForeground=true'; then
        echo "后台进程消失后响铃服务已重新进入前台。请核对实际声音和横幅并关铃。"
        exit 0
    fi
    sleep 1
done
echo "未发现前台响铃服务。请核对系统限制及应用触发记录。"
exit 1
