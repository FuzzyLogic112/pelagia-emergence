"""Stage Android and/or Xcode projects with Capacitor. No signing or uploads."""
import argparse
import json
import os
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
from xml.etree import ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "mobile"
ASSETS = ROOT / "tools" / "app-assets"
PACKAGE = json.loads((SOURCE / "package.json").read_text("utf-8-sig"))
VERSION = PACKAGE["version"]
MAJOR, MINOR, PATCH = map(int, VERSION.split("."))
BUILD = 10000 * MAJOR + 100 * MINOR + PATCH
NAVY = "#03101f"


def android(folder):
    main = folder / "android/app/src/main"
    android_ns = "http://schemas.android.com/apk/res/android"
    ET.register_namespace("android", android_ns)
    manifest = main / "AndroidManifest.xml"
    tree = ET.parse(manifest)
    activity = tree.find("./application/activity")
    activity.set("{" + android_ns + "}screenOrientation", "sensorLandscape")
    tree.write(manifest, encoding="utf-8", xml_declaration=True)
    app = main.parents[1] / "build.gradle"
    gradle = app.read_text("utf-8")
    gradle = re.sub(r"versionCode \d+", f"versionCode {BUILD}", gradle)
    gradle = re.sub(r'versionName "[^"]+"', f'versionName "{VERSION}"', gradle)
    app.write_text(gradle, "utf-8")
    res = main / "res"
    for density, size in [("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)]:
        for icon in ["ic_launcher", "ic_launcher_round", "ic_launcher_foreground"]:
            shutil.copyfile(ASSETS / f"crest-{size}.png", res / f"mipmap-{density}/{icon}.png")
    background = res / "values/ic_launcher_background.xml"
    background.write_text(f'<resources><color name="ic_launcher_background">{NAVY}</color></resources>', "utf-8")
    for icon in ["ic_launcher", "ic_launcher_round"]:
        (res / f"mipmap-anydpi-v26/{icon}.xml").write_text("""<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground>
        <inset android:drawable="@mipmap/ic_launcher_foreground" android:inset="18%" />
    </foreground>
</adaptive-icon>
""", "utf-8")
    for splash in res.glob("drawable*/splash.png"):
        shutil.copyfile(ASSETS / "splash.png", splash)
    styles = res / "values/styles.xml"
    xml = styles.read_text("utf-8").replace("@drawable/splash", NAVY)
    if "windowSplashScreenBackground" not in xml:
        xml = xml.replace('parent="Theme.SplashScreen">', '''parent="Theme.SplashScreen">
        <item name="windowSplashScreenBackground">@color/ic_launcher_background</item>''')
    styles.write_text(xml, "utf-8")


def ios(folder):
    xcode = folder / "ios/App"
    info = xcode / "App/Info.plist"
    data = plistlib.loads(info.read_bytes())
    for key in ["UISupportedInterfaceOrientations", "UISupportedInterfaceOrientations~ipad"]:
        data[key] = ["UIInterfaceOrientationLandscapeLeft", "UIInterfaceOrientationLandscapeRight"]
    data["UIRequiresFullScreen"] = True
    data["CFBundleDevelopmentRegion"] = "zh_CN"
    info.write_bytes(plistlib.dumps(data, sort_keys=False))
    project = xcode / "App.xcodeproj/project.pbxproj"
    contents = re.sub(r"MARKETING_VERSION = [^;]+;", f"MARKETING_VERSION = {VERSION};", project.read_text("utf-8"))
    contents = re.sub(r"CURRENT_PROJECT_VERSION = [^;]+;", f"CURRENT_PROJECT_VERSION = {BUILD};", contents)
    project.write_text(contents, "utf-8")
    catalog = xcode / "App/Assets.xcassets"
    shutil.copyfile(ASSETS / "crest-1024.png", catalog / "AppIcon.appiconset/AppIcon-512@2x.png")
    for splash in catalog.glob("Splash.imageset/*.png"):
        shutil.copyfile(ASSETS / "splash.png", splash)


def prepare(platform, web, folder):
    if not (web / "app-sw.js").is_file() or 'id="turn"' not in (web / "index.html").read_text("utf-8-sig"):
        raise SystemExit("Run python tools/app.py after exporting Web")
    if web.resolve() == (folder / "www").resolve():
        raise SystemExit("Use the unmodified build/web directory as input")
    folder.mkdir(parents=True, exist_ok=True)
    lock = folder / "package-lock.json"
    changed = not lock.exists() or lock.read_bytes() != (SOURCE / lock.name).read_bytes()
    for item in ["package.json", "package-lock.json", "capacitor.config.json"]:
        shutil.copyfile(SOURCE / item, folder / item)
    cli = folder / "node_modules/@capacitor/cli/bin/capacitor"

    def run(*command):
        subprocess.run(command, check=True, cwd=folder, env={**os.environ, "CI": "1"})

    if changed or not cli.exists():
        run(shutil.which("npm") or "npm", "ci", "--ignore-scripts", "--no-audit", "--no-fund")
    targets = ["ios", "android"] if platform == "both" else [platform]
    # Capacitor 7 detects Swift Package Manager on the next CLI invocation.
    # Suppress add's implicit sync so the first sync already uses SwiftPM.
    config = folder / "capacitor.config.json"
    temporary = json.loads(config.read_text("utf-8-sig"))
    temporary["webDir"] = "before-export"
    config.write_text(json.dumps(temporary, ensure_ascii=False), "utf-8")
    try:
        for target in targets:
            if not (folder / target).exists():
                extra = ["--packagemanager", "SPM"] if target == "ios" else []
                run("node", str(cli), "add", target, *extra)
    finally:
        shutil.copyfile(SOURCE / config.name, config)
    www = folder / "www"
    www.mkdir(exist_ok=True)
    for file in web.iterdir():
        if file.is_file() and file.name != "app-sw.js":
            shutil.copyfile(file, www / file.name)
    shutil.copyfile(folder / "node_modules/@capacitor/core/LICENSE", www / "Capacitor-LICENSE.txt")
    # Files are packaged locally, so native updates never use browser caches.
    index = www / "index.html"
    html = re.sub(r'<script>\s*if \(window\.isSecureContext.*?</script>', '', index.read_text("utf-8-sig"), flags=re.S)
    if "serviceWorker.register" in html:
        raise ValueError("Unexpected web bootstrap, refusing to bundle a service worker")
    index.write_text(html, "utf-8")
    for target in targets:
        run("node", str(cli), "sync", target)
        (ios if target == "ios" else android)(folder)
        public = folder / ("ios/App/App/public" if target == "ios" else "android/app/src/main/assets/public")
        for asset in ["index.pck", "index.wasm", "ocean.wasm", "index.html"]:
            if (public / asset).read_bytes() != (www / asset).read_bytes():
                raise ValueError(f"Stale {target} asset {asset}")
        print(f"{target} {VERSION} ({BUILD}) staged at {folder / target}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("platform", choices=["android", "ios", "both"])
    parser.add_argument("--web", type=Path, default=ROOT / "build/web")
    parser.add_argument("--out", type=Path, default=ROOT / "build/mobile")
    args = parser.parse_args()
    prepare(args.platform, args.web.resolve(), args.out.resolve())
