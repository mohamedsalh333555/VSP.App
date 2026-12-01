#!/usr/bin/env bash
set -euo pipefail
pkg=app.vsp.sports.shieldreview2
adb install -r "$RUNNER_TEMP/vsp-emulator.apk"
adb shell pm clear "$pkg"
adb logcat -c
adb shell am start -W -n "$pkg/app.vsp.sports.MainActivity"
ready=0
for i in $(seq 1 45); do
  adb logcat -d -s flutter:I > "$RUNNER_TEMP/vsp-launch.log"
  if grep -Fq 'VSP_DEMO_WELCOME_RENDERED' "$RUNNER_TEMP/vsp-launch.log"; then ready=1; break; fi
  sleep 1
done
adb logcat -d > demo-output/EMULATOR-LOG.txt
adb exec-out screencap -p > demo-output/EMULATOR-SCREEN.png
test "$ready" = 1
adb shell pidof "$pkg"
adb shell uiautomator dump /sdcard/vsp-window.xml
adb pull /sdcard/vsp-window.xml demo-output/EMULATOR-WINDOW.xml
python3 - <<'PY'
import xml.etree.ElementTree as ET
root=ET.parse('demo-output/EMULATOR-WINDOW.xml')
nodes=list(root.iter('node'))
assert any(n.get('package')=='app.vsp.sports.shieldreview2' for n in nodes), 'App is not foreground'
assert any((n.get('text') or n.get('content-desc') or '').strip() for n in nodes if n.get('package')=='app.vsp.sports.shieldreview2'), 'No visible accessible content'
PY
if grep -E 'FATAL EXCEPTION|\[core/no-app\]|No Firebase App' "$RUNNER_TEMP/vsp-launch.log"; then exit 1; fi
echo 'Release emulator welcome screen rendered and foreground content verified'
