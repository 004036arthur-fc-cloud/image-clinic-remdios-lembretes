import subprocess,os
from playwright.sync_api import sync_playwright
R=os.path.dirname(os.path.abspath(__file__));sv=subprocess.Popen(['node',R+'/servidor.mjs'],stdout=subprocess.PIPE,text=True);assert 'pronto' in sv.stdout.readline()
try:
  with sync_playwright() as p:
    b=p.chromium.launch()
    for s in('paciente','doutora'):
      for ap in('Pixel 7','iPhone 13'):
        c=b.new_context(**p.devices[ap]);q=c.new_page();e=[];q.on('pageerror',lambda x:e.append(str(x)));q.on('console',lambda m:e.append(m.text) if m.type=='error' else None)
        q.goto(f'http://127.0.0.1:8099/{s}/');q.evaluate('navigator.serviceWorker.ready.then(()=>1)');q.wait_for_timeout(500)
        cd=c.new_cdp_session(q);m=cd.send('Page.getAppManifest');ie=cd.send('Page.getInstallabilityErrors')['installabilityErrors']
        bt=q.locator('[data-a=instalar]:visible').first;vis=bt.count();os.makedirs('/tmp/fotos',exist_ok=True)
        if vis: bt.click();q.wait_for_timeout(200)
        dlg=q.locator('#comoinstalar[open]').count();q.screenshot(path=f'/tmp/fotos/app_{s}_{ap[:3]}.png')
        if dlg:q.click('#comoinstalar button')
        c.set_offline(True);q.reload();q.wait_for_timeout(700);off=q.locator('#em').count();guard=q.evaluate("caches.keys().then(async k=>(await Promise.all(k.map(async n=>(await (await caches.open(n)).keys()).map(r=>new URL(r.url).pathname)))).flat())")
        print(s,ap,'| manifest erros',m.get('errors'),'| instalável',ie,'| botão',vis,'| ajuda',dlg,'| abre sem internet',off,'| api guardada',any('/api/' in g for g in guard),'| largura',q.evaluate('document.documentElement.scrollWidth<=innerWidth'),'| erros',[x for x in e if 'ERR_' not in x])
finally: sv.kill()
