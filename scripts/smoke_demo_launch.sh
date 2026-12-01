#!/usr/bin/env bash
set -euo pipefail
pkg=app.vsp.sports.shieldreview2
mkdir -p demo-diagnostics
collect() {
  adb logcat -d > demo-diagnostics/EMULATOR-LOG.txt || true
  adb exec-out screencap -p > demo-diagnostics/EMULATOR-SCREEN.png || true
  adb shell dumpsys activity activities > demo-diagnostics/ACTIVITIES.txt || true
  adb shell dumpsys window > demo-diagnostics/WINDOWS.txt || true
  adb shell uiautomator dump /sdcard/vsp-final.xml >/dev/null 2>&1 && adb pull /sdcard/vsp-final.xml demo-diagnostics/EMULATOR-WINDOW.xml >/dev/null || true
}
trap collect EXIT
adb install -r -g "$RUNNER_TEMP/vsp-emulator.apk"
adb shell pm grant "$pkg" android.permission.POST_NOTIFICATIONS || true
adb shell input keyevent KEYCODE_WAKEUP
adb shell wm dismiss-keyguard || true
adb logcat -c
adb shell am start -W -n "$pkg/app.vsp.sports.MainActivity"
ready=0
for i in $(seq 1 60); do
  adb logcat -d -s flutter:I > "$RUNNER_TEMP/vsp-launch.log"
  if grep -Fq 'VSP_DEMO_WELCOME_RENDERED' "$RUNNER_TEMP/vsp-launch.log"; then ready=1; break; fi
  sleep 1
done
test "$ready" = 1
# Verify the rendered app is the active foreground window and has accessible content.
# Wait for splash, system permission overlays and Flutter semantics to settle.
visible=0
for i in $(seq 1 15); do
  adb shell dumpsys window > demo-diagnostics/WINDOWS.txt
  adb shell dumpsys activity activities > demo-diagnostics/ACTIVITIES.txt
  if adb shell uiautomator dump /sdcard/vsp-window.xml && adb pull /sdcard/vsp-window.xml demo-diagnostics/EMULATOR-WINDOW.xml; then
    if python3 - <<'PY'
import xml.etree.ElementTree as ET
from pathlib import Path
pkg='app.vsp.sports.shieldreview2'
root=ET.parse('demo-diagnostics/EMULATOR-WINDOW.xml')
nodes=list(root.iter('node'))
print('Visible UI packages:', sorted({n.get('package','') for n in nodes}))
print('Visible UI labels:', [(n.get('text') or n.get('content-desc') or '')[:120] for n in nodes if (n.get('text') or n.get('content-desc'))][:30])
focus=[l for l in Path('demo-diagnostics/WINDOWS.txt').read_text().splitlines() if 'mCurrentFocus=' in l]
print('Window focus:',focus)
assert any(pkg in l for l in focus), 'Demo window is not focused'
assert any(n.get('package')==pkg and (n.get('text') or n.get('content-desc') or '').strip() for n in nodes), 'No visible demo UI labels'
PY
    then visible=1; break; fi
  fi
  sleep 2
done
adb shell pidof "$pkg"
test "$visible" = 1
adb logcat -d -s flutter:I > "$RUNNER_TEMP/vsp-launch.log"
if grep -E 'FATAL EXCEPTION|\[core/no-app\]|No Firebase App' "$RUNNER_TEMP/vsp-launch.log"; then exit 1; fi
echo 'Release emulator welcome screen rendered and foreground content verified'
