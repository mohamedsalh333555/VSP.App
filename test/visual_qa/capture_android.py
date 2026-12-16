"""Offline Android QA: navigate actual installed staging APK, never submit forms."""
import json
import os
import re
import subprocess
import time
import xml.etree.ElementTree as ET
from pathlib import Path

PACKAGE = os.environ.get("VSP_VISUAL_PACKAGE", "app.vsp.sports.staging")
OUT = Path("android-visual-evidence")
OUT.mkdir(exist_ok=True)
results = []

LAUNCHER_COMPONENT = None

def adb(*args):
    return subprocess.check_output(["adb", *args], stderr=subprocess.STDOUT, timeout=40)

def shell(*args):
    return adb("shell", *args).decode(errors="replace").strip()

def tree():
    shell("uiautomator", "dump", "/sdcard/vsp-visual.xml")
    return ET.fromstring(adb("exec-out", "cat", "/sdcard/vsp-visual.xml"))

def node_for(labels, timeout=40):
    labels = set(labels)
    until = time.monotonic() + timeout
    while time.monotonic() < until:
        try:
            for node in tree().iter("node"):
                if node.get("package") != PACKAGE:
                    continue
                values = [node.get("text", ""), node.get("content-desc", "")]
                if any(labels.intersection(v.splitlines()) for v in values):
                    return node
        except (ET.ParseError, subprocess.SubprocessError):
            pass
        time.sleep(1)
    raise RuntimeError("Expected app label not found: " + repr(labels))

def tap(*labels):
    node = node_for(labels)
    x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.get("bounds", "")))
    shell("input", "tap", str((x1+x2)//2), str((y1+y2)//2))
    time.sleep(1)

def capture(name, lang, width, expected):
    node_for(expected)
    time.sleep(1)
    xml = tree()
    filename = f"{name}-{lang}-{width}"
    png = adb("exec-out", "screencap", "-p")
    if not png.startswith(b"\x89PNG"):
        raise RuntimeError("Invalid screenshot")
    (OUT / (filename + ".png")).write_bytes(png)
    (OUT / (filename + ".xml")).write_bytes(ET.tostring(xml, encoding="utf-8"))
    results.append({"file": filename + ".png", "width_dp": width, "language": lang, "screen": name})

def _dismiss_fixture_launcher_anr():
    nodes = list(tree().iter("node"))
    if not any(
        node.get("package") == "android"
        and node.get("text", "").startswith("Pixel Launcher isn")
        and "responding" in node.get("text", "")
        for node in nodes
    ):
        return False
    close = next(
        node for node in nodes
        if node.get("package") == "android" and node.get("text") == "Close app"
    )
    x1, y1, x2, y2 = map(int, re.findall(r"\d+", close.get("bounds", "")))
    shell("input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))
    return True


def start_welcome(lang):
    # Launch the APK directly rather than handing activity selection to Pixel Launcher.
    global LAUNCHER_COMPONENT
    if LAUNCHER_COMPONENT is None:
        output = shell("cmd", "package", "resolve-activity", "--brief",
                       "-a", "android.intent.action.MAIN",
                       "-c", "android.intent.category.LAUNCHER", PACKAGE)
        LAUNCHER_COMPONENT = next(
            line.strip() for line in output.splitlines() if line.strip().startswith(PACKAGE + "/")
        )
    print(f"Launching fixture application for language {lang}", flush=True)
    shell("am", "force-stop", PACKAGE)
    if shell("pm", "clear", PACKAGE) != "Success":
        raise RuntimeError("Fixture data could not be reset")
    command = ("am", "start", "-W", "-a", "android.intent.action.MAIN",
               "-c", "android.intent.category.LAUNCHER", "-n", LAUNCHER_COMPONENT)
    output = shell(*command)
    if "Error" in output:
        raise RuntimeError("Fixture activity failed to start: " + output)
    try:
        node_for(["Live the Pro Vibe"], timeout=30)
    except RuntimeError:
        if _dismiss_fixture_launcher_anr():
            shell(*command)
        node_for(["Live the Pro Vibe"], timeout=45)
    if lang == "ar":
        tap("Arabic", "العربية")
        node_for(["عِش أجواء الاحتراف"])

def open_roles(lang):
    start_welcome(lang)
    tap("تخطي" if lang == "ar" else "Skip")
    node_for(["جاهز للبداية؟!" if lang == "ar" else "Ready to Start?!"])

# The runner blocks IPv4 and IPv6 egress before launching the APK.
# Only pre-auth screens are inspected; no credential entry or payment.
try:
    for width, height in [(320, 640), (390, 844)]:
        shell("wm", "size", f"{width*2}x{height*2}")
        shell("wm", "density", "320")
        for lang in ["en", "ar"]:
            is_ar = lang == "ar"
            start_welcome(lang)
            capture("welcome-1", lang, width, ["عِش أجواء الاحتراف" if is_ar else "Live the Pro Vibe"])
            tap("التالي" if is_ar else "Next")
            capture("welcome-2", lang, width, ["كُن بطل منطقتك" if is_ar else "Be the Area Champion"])
            tap("تخطي" if is_ar else "Skip")
            capture("welcome-3", lang, width, ["جاهز للبداية؟!" if is_ar else "Ready to Start?!"])
            tap("ابدأ كلاعب" if is_ar else "Start as a player")
            capture("player-account", lang, width, ["سجل كلاعب وشارك في أقوى التحديات" if is_ar else "Register as player and start your journey"])
            open_roles(lang)
            tap("أنا صاحب ملعب" if is_ar else "I own a venue")
            capture("owner-account", lang, width, ["سجل كصاحب ملعب لتفعيل نظام حجوزاتك" if is_ar else "Register as owner and manage your pitch"])
            open_roles(lang)
            tap("تسجيل دخول" if is_ar else "Login")
            node_for(["تسجيل الدخول بالبريد وكلمة المرور" if is_ar else "Credential Access"])
            fields = [node for node in tree().iter("node")
                      if node.get("package") == PACKAGE
                      and node.get("class") == "android.widget.EditText"
                      and node.get("enabled") == "true"]
            if len(fields) != 2 or sorted(node.get("password") for node in fields) != ["false", "true"]:
                raise RuntimeError("Login must expose an email field and a password field")
            capture("login", lang, width, ["تسجيل دخول" if is_ar else "Login"])
except Exception:
    # Preserve the last real screen and hierarchy for debugging without masking failure.
    try:
        (OUT / "failure.png").write_bytes(adb("exec-out", "screencap", "-p"))
        (OUT / "failure.xml").write_bytes(ET.tostring(tree(), encoding="utf-8"))
    except (ET.ParseError, subprocess.SubprocessError):
        pass
    raise
finally:
    (OUT / "manifest.json").write_text(json.dumps({"source": "installed staging APK on Android emulator", "network": "blocked", "scope": "unauthenticated screens only", "results": results}, ensure_ascii=False, indent=2))
    try:
        (OUT / "logcat.txt").write_bytes(adb("logcat", "-d", "-t", "1000"))
    except subprocess.SubprocessError as error:
        (OUT / "logcat-unavailable.txt").write_text(str(error))
if len(results) != 24:
    raise RuntimeError(f"Expected 24 screenshots, got {len(results)}")
