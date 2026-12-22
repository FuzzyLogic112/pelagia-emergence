"""Browser smoke test of the shipped PWA at a nested scope, including offline launch."""
import argparse
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Thread
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[1]
SCOPE = "/pelagia-origins/emergence/"


class Nested(SimpleHTTPRequestHandler):
    def do_GET(self):
        if not self.path.startswith(SCOPE):
            self.send_error(404)
            return
        self.path = "/" + self.path[len(SCOPE):]
        super().do_GET()

    def log_message(self, *_):
        pass


def run(folder):
    server = ThreadingHTTPServer(("127.0.0.1", 0), partial(Nested, directory=folder))
    Thread(target=server.serve_forever, daemon=True).start()
    url = f"http://127.0.0.1:{server.server_port}{SCOPE}"
    with sync_playwright() as pw:
        browser = pw.chromium.launch(channel="chrome", args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"])
        context = browser.new_context(viewport={"width": 844, "height": 390}, has_touch=True, is_mobile=True)
        page = context.new_page()
        errors = []
        page.on("pageerror", lambda e: errors.append(str(e)))
        page.on("console", lambda m: print(m.text[:180]) if m.type == "error" else None)
        page.goto(url, timeout=100000)
        page.wait_for_selector("#status", state="hidden", timeout=90000)
        page.wait_for_function("!!navigator.serviceWorker.controller", timeout=40000)
        assert page.evaluate("async () => (await navigator.serviceWorker.ready).scope") == url
        assert page.evaluate("async () => (await navigator.serviceWorker.getRegistration('/')) === undefined")
        assert not page.locator("#turn").is_visible()
        assert page.locator("#canvas").bounding_box() == {"x": 0, "y": 0, "width": 844, "height": 390}
        page.wait_for_timeout(1600)
        page.screenshot(path=str(ROOT / "build" / "app-landscape.png"))
        page.set_viewport_size({"width": 390, "height": 844})
        page.locator("#turn").wait_for()
        page.wait_for_function("window.innerWidth === 390 && visualViewport.scale === 1")
        page.screenshot(path=str(ROOT / "build" / "app-portrait.png"))
        page.set_viewport_size({"width": 844, "height": 390})
        page.locator("#turn").wait_for(state="hidden")
        context.set_offline(True)
        server.shutdown()
        page.close()
        page = context.new_page()
        page.on("pageerror", lambda e: errors.append(str(e)))
        response = page.goto(url, timeout=100000)
        assert response.from_service_worker
        page.wait_for_selector("#status", state="hidden", timeout=90000)
        assert page.evaluate("!!window.Pelagia && !!document.querySelector('#canvas').getContext('webgl2')")
        assert not errors, errors
        page.wait_for_timeout(1400)
        page.screenshot(path=str(ROOT / "build" / "app-offline.png"))
        browser.close()
        print("PASS: nested scope, landscape, portrait, WebGL2 and offline cold page launch")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", nargs="?", type=Path, default=ROOT / "build" / "web")
    run(parser.parse_args().folder)
