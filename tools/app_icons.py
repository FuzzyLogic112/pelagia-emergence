"""Regenerate the original emblem after editing crest.svg. Requires Playwright and Chrome."""
import base64
from pathlib import Path
from playwright.sync_api import sync_playwright

folder = Path(__file__).resolve().parent / 'app-assets'
svg = (folder / 'crest.svg').read_text(encoding='utf-8-sig')
with sync_playwright() as pw:
    chrome = pw.chromium.launch(channel='chrome')
    page = chrome.new_page()
    for size in [48, 72, 96, 144, 180, 192, 512, 1024]:
        data = page.evaluate("""async ([source, size]) => {
            const image = new Image();
            image.src = 'data:image/svg+xml;charset=UTF-8,' + encodeURIComponent(source);
            await image.decode();
            const canvas = document.createElement('canvas');
            canvas.width = canvas.height = size;
            const ctx = canvas.getContext('2d', {alpha:false});
            ctx.drawImage(image, 0, 0, size, size);
            return canvas.toDataURL().split(',')[1];
        }""", [svg, size])
        (folder / f'crest-{size}.png').write_bytes(base64.b64decode(data))
    data = page.evaluate("""async source => {
        const image = new Image();
        image.src = 'data:image/svg+xml;charset=UTF-8,' + encodeURIComponent(source);
        await image.decode();
        const canvas = document.createElement('canvas');
        canvas.width = canvas.height = 1024;
        const ctx = canvas.getContext('2d', {alpha:false});
        ctx.fillStyle = '#03101f';
        ctx.fillRect(0, 0, 1024, 1024);
        ctx.beginPath();
        ctx.arc(512, 512, 80, 0, 2 * Math.PI);
        ctx.clip();
        ctx.drawImage(image, 432, 432, 160, 160);
        return canvas.toDataURL().split(',')[1];
    }""", svg)
    (folder / 'splash.png').write_bytes(base64.b64decode(data))
    chrome.close()
