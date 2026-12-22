"""Check the exported game through its actual canvas and engine, including a cold offline launch."""
from pathlib import Path
import functools, http.server, threading, sys
from playwright.sync_api import sync_playwright

server = http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(http.server.SimpleHTTPRequestHandler,directory='build/web'))
threading.Thread(target=server.serve_forever,daemon=True).start()
url = sys.argv[1] if len(sys.argv)>1 else f'http://127.0.0.1:{server.server_port}/'
prefix = 'live' if len(sys.argv)>1 else 'web'
with sync_playwright() as pw:
    browser=pw.chromium.launch(channel='chrome',args=['--enable-unsafe-swiftshader','--use-angle=swiftshader','--no-sandbox'])
    ctx=browser.new_context(viewport={'width':844,'height':390},device_scale_factor=1,has_touch=True,is_mobile=True)
    p=ctx.new_page()
    errors=[]
    def log(msg):
        if msg.type=='error' and 'favicon' not in msg.text:
            errors.append(msg.text[:250])
            print(msg.text[:250],flush=True)
    p.on('console',log)
    p.on('pageerror',lambda err:errors.append(str(err)))
    def launch():
        p.goto(url,wait_until='domcontentloaded',timeout=120000)
        p.wait_for_selector('#status',state='hidden',timeout=100000)
        p.wait_for_function("typeof Pelagia!=='undefined' && !!document.querySelector('canvas')")
        p.wait_for_timeout(2900)
    def shot(file):
        p.wait_for_timeout(650)
        p.screenshot(path='docs/'+prefix+file+'.png')
    def tap(x,y):
        box=p.locator('canvas').bounding_box()
        scale=min(box['width']/1440,box['height']/900)
        p.touchscreen.tap(box['x']+box['width']/2+(x-720)*scale,box['y']+box['height']/2+(y-450)*scale)
        p.wait_for_timeout(700)
    def read(op):
        return p.evaluate('op=>Array.from(new Float32Array(Pelagia.request(0,op,0,0,0,0,"").buffer))',op)
    launch()
    shot("TouchHome")
    tap(224,371)
    shot('TouchMap')
    assert len(read(25))==72 and read(2)[0]==0
    tap(1190,243)
    tap(1060,518)
    assert read(26)[2]==1
    tap(1050,587)
    tap(1290,520)
    assert read(26)[2]==2
    tap(600,40)
    assert read(2)[0]==12
    shot('TouchPact')
    tap(451,755)
    shot('TouchCity')
    tap(1193,829)
    assert p.evaluate("new Float32Array(Pelagia.request(0,30,1,0,0,0,'').buffer)[5]")==1
    tap(1145,307)
    tap(1080,830)
    shot('TouchFreight')
    assert read(32)[3]==1
    tap(785,850)
    shot('TouchEmpire')
    tap(1145,794)
    shot('TouchProvince')
    assert read(35)[:2]==[1,0]
    tap(475,845)
    tap(1052,350)
    p.wait_for_timeout(1800)
    print('PASS touch, diplomacy, time and save input',flush=True)
    p.evaluate("async()=>{await navigator.serviceWorker.ready}")
    p.wait_for_timeout(1200)
    ctx.set_offline(True)
    launch()
    tap(201,576)
    shot('OfflineFiles')
    tap(937,349)
    shot('OfflineRestore')
    assert len(read(25))==72 and read(2)[0]==12 and read(26)[2]==2
    assert p.evaluate("new Float32Array(Pelagia.request(0,30,1,0,0,0,'').buffer)[5]")==1
    assert read(32)[3]==1
    assert read(35)[:2]==[1,0]
    tap(164,753)
    shot('RestoredEmpire')
    print('PASS offline relaunch, city construction, province, road and saved alliance',flush=True)
    def chamber():
        return p.evaluate("Array.from(new Float32Array(Pelagia.request(0,37,1,0,0,0,'').buffer))")
    for _ in range(7):
        tap(525,48)
    p.locator('#deck button',has_text="朝政").tap()
    p.wait_for_timeout(1200)
    tap(1098,826)
    assert chamber()[0]==1
    tap(1098,520)
    tap(1098,826)
    assert chamber()[3]==2
    p.wait_for_timeout(3300)
    shot('Royal')
    p.locator('#deck button',has_text="新区").tap()
    p.wait_for_timeout(1200)
    tap(1098,826)
    assert chamber()[14]==1.25
    shot('RoyalPlan')
    tap(842,235)
    for _ in range(4):
        tap(525,48)
    assert chamber()[7]==1
    shot('RoyalNews')
    tap(1098,573)
    assert chamber()[7]==0 and chamber()[5]==68
    p.locator('#deck button',has_text='战场').tap()
    p.wait_for_timeout(1400)
    shot('RoyalBattle')
    tap(680,846)
    print('PASS offline dynasty, heir, farm, crisis and battle view',flush=True)
    assert not errors,errors
    browser.close()
server.shutdown()
