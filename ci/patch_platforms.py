"""`flutter create` sonrası platform dosyalarını XENON UNIT CONVERTER için düzenler.

Hem CI'da hem yerelde kullanılır:
    flutter create --platforms=android,windows --org com.uguracikel --project-name xenon_unit_converter .
    python ci/patch_platforms.py
"""
import pathlib
import re
import shutil

root = pathlib.Path(__file__).resolve().parent.parent
APP = "Xenon Unit Converter"
EXE = "XenonUnitConverter"

# ───── Android manifest ─────
mf = root / "android/app/src/main/AndroidManifest.xml"
if mf.exists():
    s = mf.read_text(encoding="utf-8")
    s = re.sub(r'android:label="[^"]*"', f'android:label="{APP}"', s, count=1)
    if "android.permission.INTERNET" not in s:
        s = re.sub(r"(<manifest[^>]*>)",
                   r'\1\n    <uses-permission android:name="android.permission.INTERNET"/>', s, count=1)
    # url_launcher (Android 11+) için https bağlantılarını açabilme sorgusu
    intent = ('        <intent>\n'
              '            <action android:name="android.intent.action.VIEW"/>\n'
              '            <data android:scheme="https"/>\n'
              '        </intent>\n')
    if 'android:scheme="https"' not in s:
        if "</queries>" in s:
            s = s.replace("    </queries>", intent + "    </queries>", 1)
        else:
            s = s.replace("</manifest>", "    <queries>\n" + intent + "    </queries>\n</manifest>", 1)
    mf.write_text(s, encoding="utf-8")
    print("manifest ok")

# ───── Android imzalama ─────
for name in ("build.gradle.kts", "build.gradle"):
    g = root / "android/app" / name
    if not g.exists():
        continue
    s = g.read_text(encoding="utf-8")
    kts = name.endswith(".kts")
    if "xenon-release.jks" not in s:
        if kts:
            block = '''    signingConfigs {
        create("release") {
            storeFile = file(System.getenv("XENON_KEYSTORE") ?: "../../ci/xenon-release.jks")
            storePassword = System.getenv("XENON_KEYSTORE_PASSWORD") ?: "xenon-unit-converter"
            keyAlias = "xenon"
            keyPassword = System.getenv("XENON_KEYSTORE_PASSWORD") ?: "xenon-unit-converter"
        }
    }

    buildTypes {'''
            s = s.replace("    buildTypes {", block, 1)
            s = s.replace('signingConfig = signingConfigs.getByName("debug")',
                          'signingConfig = signingConfigs.getByName("release")')
        else:
            block = '''    signingConfigs {
        release {
            storeFile file(System.getenv("XENON_KEYSTORE") ?: "../../ci/xenon-release.jks")
            storePassword System.getenv("XENON_KEYSTORE_PASSWORD") ?: "xenon-unit-converter"
            keyAlias "xenon"
            keyPassword System.getenv("XENON_KEYSTORE_PASSWORD") ?: "xenon-unit-converter"
        }
    }

    buildTypes {'''
            s = s.replace("    buildTypes {", block, 1)
            s = s.replace("signingConfig signingConfigs.debug", "signingConfig signingConfigs.release")
    g.write_text(s, encoding="utf-8")
    print(f"{name} ok")

# ───── Android ikonları ─────
res = root / "android/app/src/main/res"
if res.exists():
    for d in ("mdpi", "hdpi", "xhdpi", "xxhdpi", "xxxhdpi"):
        dst = res / f"mipmap-{d}" / "ic_launcher.png"
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(root / f"ci/icons/android/mipmap-{d}.png", dst)
    print("android icons ok")

# ───── Windows ─────
cm = root / "windows/CMakeLists.txt"
if cm.exists():
    s = cm.read_text(encoding="utf-8")
    s = re.sub(r'set\(BINARY_NAME "[^"]*"\)', f'set(BINARY_NAME "{EXE}")', s)
    cm.write_text(s, encoding="utf-8")
    print("cmake ok")

rc = root / "windows/runner/Runner.rc"
if rc.exists():
    s = rc.read_text(encoding="utf-8", errors="ignore")
    s = re.sub(r'VALUE "FileDescription", "[^"]*"', f'VALUE "FileDescription", "{APP}"', s)
    s = re.sub(r'VALUE "ProductName", "[^"]*"', f'VALUE "ProductName", "{APP}"', s)
    s = re.sub(r'VALUE "CompanyName", "[^"]*"', 'VALUE "CompanyName", "uguracikel.com.tr"', s)
    s = re.sub(r'VALUE "InternalName", "[^"]*"', f'VALUE "InternalName", "{EXE}"', s)
    s = re.sub(r'VALUE "OriginalFilename", "[^"]*"', f'VALUE "OriginalFilename", "{EXE}.exe"', s)
    s = re.sub(r'VALUE "LegalCopyright", "[^"]*"', 'VALUE "LegalCopyright", "uguracikel.com.tr"', s)
    rc.write_text(s, encoding="utf-8")
    print("rc ok")

mc = root / "windows/runner/main.cpp"
if mc.exists():
    s = mc.read_text(encoding="utf-8")
    s = s.replace('L"xenon_unit_converter"', f'L"{APP}"')
    s = s.replace("Win32Window::Size size(1280, 720);", "Win32Window::Size size(1360, 860);")
    mc.write_text(s, encoding="utf-8")
    print("main.cpp ok")

ico = root / "windows/runner/resources/app_icon.ico"
if ico.parent.exists():
    shutil.copyfile(root / "ci/icons/app_icon.ico", ico)
    print("windows icon ok")
