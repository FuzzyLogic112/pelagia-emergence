"""Pack explicit release files. Run after build.ps1 with a portable NSIS 3 directory."""
import argparse
from pathlib import Path
import shutil
import struct
import subprocess
import zipfile

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
DEST = BUILD / "release"
WIN = BUILD / "windows"
WEB = BUILD / "web"
PREFIX = "Emergence-1.0.0-"
NOTICES = ["Godot-COPYRIGHT.txt", "Godot-CPP-LICENSE.txt", "Godot-LICENSE.txt",
           "NotoSerifSC-OFL.txt", "OFL.txt", "Quaternius-CC0.txt", "README.md", "LICENSE", "NOTICE.md"]
GAME = NOTICES + ["Emergence.exe", "pelagia.dll", "crest.ico", "NSIS-COPYING.txt"]
BROWSER = NOTICES + ["app-sw.js", "crest-512.png", "index.apple-touch-icon.png",
                      "index.audio.position.worklet.js", "index.audio.worklet.js", "index.html",
                      "index.icon.png", "index.js", "index.pck", "index.png", "index.wasm",
                      "manifest.webmanifest", "ocean.wasm", "runtime.js"]


def icon():
    sizes = [48, 72, 96, 144, 192]
    pngs = [(ROOT / "tools/app-assets" / f"crest-{s}.png").read_bytes() for s in sizes]
    offset = 6 + 16 * len(sizes)
    with (WIN / "crest.ico").open("wb") as stream:
        stream.write(struct.pack("<HHH", 0, 1, len(sizes)))
        for size, png in zip(sizes, pngs):
            stream.write(struct.pack("<BBBBHHII", size, size, 0, 0, 1, 32, len(png), offset))
            offset += len(png)
        stream.write(b"".join(pngs))


def archive(folder, files, name):
    with zipfile.ZipFile(DEST / (PREFIX + name + ".zip"), "w", zipfile.ZIP_DEFLATED, compresslevel=8) as z:
        for filename in files:
            z.write(folder / filename, filename)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--nsis", type=Path, default=BUILD / "packaging/nsis")
    args = parser.parse_args()
    nsis = args.nsis.resolve()
    DEST.mkdir(parents=True, exist_ok=True)
    icon()
    shutil.copyfile(nsis / "COPYING", WIN / "NSIS-COPYING.txt")
    for folder in [WIN, WEB]:
        for name in ["README.md", "LICENSE", "NOTICE.md"]:
            shutil.copyfile(ROOT / name, folder / name)
    for key, command in [("install", 'File "..\\build\\windows\\'), ("uninstall", 'Delete "$INSTDIR\\')]:
        (BUILD / f"{key}-files.nsh").write_text("".join(command + name + '"\n' for name in GAME), "utf8")
    subprocess.run([str(nsis / "makensis.exe"), "/INPUTCHARSET", "UTF8", "setup.nsi"],
                   cwd=ROOT / "tools", check=True)
    archive(WIN, GAME, "Windows-x64-Portable")
    archive(WEB, BROWSER, "Web")
    print("Packed Windows setup, portable and Web packages.")
