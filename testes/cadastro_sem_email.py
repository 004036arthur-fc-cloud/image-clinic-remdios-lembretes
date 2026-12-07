import subprocess,os
from playwright.sync_api import sync_playwright
R=os.path.dirname(os.path.abspath(__file__));sv=subprocess.Popen(['node',R+'/servidor.mjs'],stdout=subprocess.PIPE,text=True,env={**os.environ,'EMAIL':'0'});assert 'pronto' in sv.stdout.readline()
ok=0;errs=[]
def t(n,c):
    global ok
    if c: ok+=1
    else: print('FALHOU:',n)
try:
  with sync_playwright() as p:
    b=p.chromium.launch();U='http://127.0.0.1:8099/'
    def pg(s,**k):
        q=b.new_context(locale='pt-BR',**k).new_page();q.set_default_timeout(6000);q.on('pageerror',lambda e:errs.append(str(e)));q.on('dialog',lambda d:d.accept());q.goto(U+s+'/');q.wait_for_timeout(400);return q
    d=pg('doutora');d.fill('#em','doutora@teste');d.fill('#pw','senha-de-teste');d.click('button:has-text("Entrar")');d.fill('#cd','654321');d.click('button:has-text("Confirmar")');d.click('#dt-pacientes');d.locator('.pi:has-text("Ana Lopes")').click();d.click('button:has-text("Gerar código")');d.wait_for_selector('[data-a=dCopy]');cod=d.inner_text('[data-a=dCopy]').replace('Código','').strip()
    q=pg('paciente',viewport={'width':390,'height':844});q.screenshot(path='/tmp/fotos/cad.png');q.click('#lg-ent');t('entrar desligado',q.locator('#em').is_disabled() and q.locator('.lg > button.p').count()==0);q.screenshot(path='/tmp/fotos/ent.png');q.click('#lg-cad')
    q.fill('#code','ZZZZZ-ZZZZZ');q.fill('#em','ana@teste');q.check('#ok');q.locator('.lg > button.p').click();q.wait_for_timeout(600);t('código errado','não encontrado' in q.inner_text('#lerr'));q.fill('#code',cod);q.check('#ok');q.click('button:has-text("Confirmar")');q.wait_for_timeout(900);t('entrou','Ana' in q.inner_text('h1'));q.reload();q.wait_for_timeout(900);t('continua dentro','Ana' in q.inner_text('h1'))
    z=pg('paciente');z.fill('#code',cod);z.fill('#em','ana@teste');z.check('#ok');z.locator('.lg > button.p').click();z.wait_for_timeout(600);t('e-mail repetido','já tem cadastro' in z.inner_text('#lerr'));z.fill('#em','outra@teste');z.locator('.lg > button.p').click();z.wait_for_timeout(600);t('código usado','não encontrado' in z.inner_text('#lerr'))
    d.click('#dt-pacientes');d.locator('.pi:has-text("Carlos")').click();d.click('button:has-text("Gerar código")');d.wait_for_selector('[data-a=dCopy]');c2=d.inner_text('[data-a=dCopy]').replace('Código','').strip();w=pg('paciente');w.fill('#code',c2);w.fill('#em','carlos@teste');w.check('#ok');w.locator('.lg > button.p').click();w.wait_for_timeout(1000);t('cadastro direto','Carlos' in w.inner_text('h1'));w.click('[data-a=logout]');w.wait_for_timeout(400);t('saiu',w.locator('#lg-cad').count()==1)
    print(ok,'passaram',errs)
finally: sv.kill()
