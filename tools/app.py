"""Add the scoped installable game shell to a completed Godot Web export."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil

ASSETS = Path(__file__).resolve().parent / "app-assets"
ROOT = ASSETS.parents[1]
PORTRAIT = """<aside id="turn" role="status">
  <img src="index.icon.png" alt="">
  <strong>请将设备横置</strong>
  <p>横屏后即可继续演化</p>
</aside>"""


def install(folder):
    index = folder / "index.html"
    html = index.read_text("utf-8-sig")
    if 'id="turn"' not in html:
        if not all(tag in html for tag in ['id="status-splash"', 'src="runtime.js"', '"canvasResizePolicy":2', '</head>', '<body>']):
            raise ValueError("Run tools/build.ps1 before packaging the game")
        html = html.replace('<html lang="en">', '<html lang="zh-CN">')
        html = re.sub(r'<meta name="viewport"[^>]+>', '<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=contain">', html)
        html = html.replace("<title>Pelagia Emergence</title>", "<title>涌现 · 数字生命</title>")
        html = html.replace("</head>", "<!--pelagia-->\n<!--/pelagia-->\n</head>")
        html = html.replace('<body>', '<body>\n' + PORTRAIT)
        html = html.replace('src="index.png" alt="">', 'src="index.icon.png" alt="">\n<strong>涌现</strong><small>EMERGENCE</small>')
    rails = (ASSETS / "rails.html").read_text("utf-8-sig")
    if '<!--deck-->' not in html:
        html = html.replace('</canvas>', '</canvas>\n<!--deck--><!--/deck-->')
    html = re.sub(r"<!--deck-->.*?<!--/deck-->", lambda _: "<!--deck-->" + rails + "<!--/deck-->", html, flags=re.S)
    head = (ASSETS / "head.html").read_text("utf-8-sig")
    html = re.sub(r"<!--pelagia-->.*?<!--/pelagia-->", lambda _: "<!--pelagia-->\n" + head + "<!--/pelagia-->", html, flags=re.S)
    index.write_text(html, encoding="utf-8", newline="\n")
    for source, dest in [(192, "index.icon.png"), (180, "index.apple-touch-icon.png"), (512, "crest-512.png")]:
        shutil.copyfile(ASSETS / f"crest-{source}.png", folder / dest)
    shutil.copyfile(ASSETS / "manifest.webmanifest", folder / "manifest.webmanifest")
    resources = ["index.html", "index.icon.png", "index.apple-touch-icon.png", "crest-512.png",
                 "manifest.webmanifest", "index.js", "index.wasm", "index.pck", "runtime.js", "ocean.wasm",
                 "index.audio.position.worklet.js", "index.audio.worklet.js"]
    worker = (ASSETS / "worker.js").read_text("utf-8-sig").replace("__ASSETS__", json.dumps(resources))
    digest = hashlib.sha256(worker.encode())
    for name in resources:
        with (folder / name).open("rb") as stream:
            digest.update(hashlib.file_digest(stream, "sha256").digest())
    version = digest.hexdigest()[:20]
    (folder / "app-sw.js").write_text(worker.replace("__BUILD__", version), encoding="utf-8", newline="\n")
    print(f"Pelagia PWA {version}: {len(resources)} offline files in {folder}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", nargs="?", type=Path, default=ROOT / "build" / "web")
    install(parser.parse_args().folder)
