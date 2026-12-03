#!/usr/bin/env bash
set -euo pipefail

apk=build/app/outputs/flutter-apk/app-staging-debug.apk
package=app.vsp.sports.designreview
adb install -r "$apk"
adb logcat -c
adb shell monkey -p "$package" -c android.intent.category.LAUNCHER 1
for _ in {1..40}; do
  if adb logcat -d -s flutter:I | grep -F 'Supabase initialized securely' >/dev/null; then
    break
  fi
  sleep 2
done
sleep 3
adb shell pidof "$package" >/dev/null
log="$(adb logcat -d -s flutter:I AndroidRuntime:E)"
grep -F 'Supabase initialized securely' <<<"$log"
if grep -E 'app/no-app|package/flavor mismatch|VSP configuration does not match|Uncaught Flutter Error|FATAL EXCEPTION' <<<"$log"; then
  exit 1
fi
