#!/usr/bin/env python3
"""Validate the compiled APK manifest, not merely the source templates."""
import sys
from xml.etree import ElementTree as ET

ANDROID = "{http://schemas.android.com/apk/res/android}"
TARGETS = {
    "prod": ("app.vsp.sports", "io.supabase.fluttervsp", "vspapp"),
    "staging": (
        "app.vsp.sports.designreview",
        "io.supabase.fluttervsp.staging",
        "vspapp.designreview",
    ),
}

def check(ok, message):
    if not ok:
        raise SystemExit(message)

flavor, filename = sys.argv[1:]
package, auth_scheme, app_scheme = TARGETS[flavor]
root = ET.parse(filename).getroot()
check(root.get("package") == package, "Incorrect APK application ID")
data = root.findall(".//intent-filter/data")
for host in ("login-callback", "reset-callback"):
    check(
        any(e.get(ANDROID + "scheme") == auth_scheme and e.get(ANDROID + "host") == host for e in data),
        f"Missing isolated {host} route",
    )
check(any(e.get(ANDROID + "scheme") == app_scheme for e in data), "Incorrect app-link scheme")
if flavor == "staging":
    check(
        not any(
            e.get(ANDROID + "scheme") in {"vspapp", "io.supabase.fluttervsp"}
            or e.get(ANDROID + "host") in {"vspapp.online", "vsp.app"}
            for e in data
        ),
        "Staging claims a production link",
    )
    check(
        not any(
            e.get(ANDROID + "name") == "com.google.firebase.provider.FirebaseInitProvider"
            for e in root.findall(".//provider")
        ),
        "Staging bundles Firebase auto-init",
    )
else:
    check(
        any(e.get(ANDROID + "host") == "vspapp.online" for e in data),
        "Production App Link was removed",
    )
print(f"Verified {flavor} Android manifest: {package}")
