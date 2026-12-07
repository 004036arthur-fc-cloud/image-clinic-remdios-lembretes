import subprocess,time,os,sys
from playwright.sync_api import sync_playwright
R=os.path.dirname(os.path.abspath(__file__));sv=subprocess.Popen(['node',R+'/servidor.mjs'],stdout=subprocess.PIPE,text=True);assert 'pronto' in sv.stdout.readline()
U='http://127.0.0.1:8099/';errs=[];ok=0;T='/tmp/fotos/';os.makedirs(T,exist_ok=True)
def t(n,c):
    global ok
    if c: ok+=1
    else: print('FALHOU:',n)
try:
  with sync_playwright() as pw:
    b=pw.chromium.launch()
    def pg(site,w=1280,h=820):
        c=b.new_context(viewport={'width':w,'height':h},reduced_motion='reduce',locale='pt-BR',timezone_id='America/Sao_Paulo');c.set_default_timeout(6000);q=c.new_page();q.on('pageerror',lambda e:errs.append(site+' '+str(e)));q.on('console',lambda m:errs.append(site+' '+m.text) if m.type=='error' and 'ERR_' not in m.text else None);q.on('dialog',lambda d:d.accept());q.goto(U+site+'/');q.wait_for_timeout(400);return q
    def entra(q,em):
        q.fill('#em',em);q.fill('#pw','senha-de-teste');q.click('button:has-text("Entrar")');q.wait_for_selector('#cd');q.fill('#cd','654321');q.click('button:has-text("Confirmar")');q.wait_for_selector('#dt-caixa')
    d=pg('doutora');d.screenshot(path=T+'d_login.png');d.fill('#em','doutora@teste');d.fill('#pw','errada');d.click('button:has-text("Entrar")');d.wait_for_timeout(300);t('senha errada','errados' in d.inner_text('#lerr'))
    d.fill('#pw','senha-de-teste');d.click('button:has-text("Entrar")');d.wait_for_selector('#cd');t('mostra QR',d.locator('img[alt^="Código QR"]').count()==1);d.screenshot(path=T+'d_2fa.png');d.fill('#cd','000000');d.click('button:has-text("Confirmar")');d.wait_for_timeout(300);t('código errado','errado' in d.inner_text('#lerr'));d.fill('#cd','654321');d.click('button:has-text("Confirmar")');d.wait_for_selector('#dt-caixa')
    x=pg('doutora');x.fill('#em','intruso@teste');x.fill('#pw','senha-de-teste');x.click('button:has-text("Entrar")');x.wait_for_timeout(500);t('intruso barrado','não é da equipe' in x.inner_text('body'))
    # convite
    d.click('#dt-pacientes');d.wait_for_timeout(200);d.locator('.pi:has-text("Ana Lopes")').click();d.click('button:has-text("Gerar código")');d.wait_for_selector('button:has-text("Código ")');cod=d.inner_text('[data-a=dCopy]').replace('Código','').strip();t('código',len(cod)==11);d.screenshot(path=T+'d_pac.png')
    p=pg('paciente',390,844);p.screenshot(path=T+'p_login.png');t('sem entrada da doutora','Área da doutora' not in p.content())
    def login(q,em):
        q.fill('#em',em);q.click('button:has-text("Receber código")');q.wait_for_selector('#ot');q.fill('#ot','123456');q.click('.lg button:has-text("Entrar")')
    p.fill('#em','ana@teste');p.click('button:has-text("Receber código")');p.wait_for_selector('#ot');p.fill('#ot','999999');p.click('.lg button:has-text("Entrar")');p.wait_for_timeout(300);t('otp errado','errado' in p.inner_text('#lerr'));p.fill('#ot','123456');p.click('.lg button:has-text("Entrar")');p.wait_for_selector('#code');p.screenshot(path=T+'p_convite.png')
    p.fill('#code','AAAAA-BBBBB');p.check('#ok');p.click('button:has-text("Confirmar")');p.wait_for_timeout(400);t('convite errado','não encontrado' in p.inner_text('#lerr'));p.fill('#code',cod);p.click('button:has-text("Confirmar")');p.wait_for_timeout(900);t('ana entrou','Effaclar' in p.content() or 'CeraVe' in p.content());p.screenshot(path=T+'p_hoje.png')
    e=pg('paciente');login(e,'outro@teste');e.wait_for_selector('#code');e.fill('#code',cod);e.check('#ok');e.click('button:has-text("Confirmar")');e.wait_for_timeout(400);t('código não vale 2 vezes','não encontrado' in e.inner_text('#lerr'))
    m=pg('paciente');login(m,'doutora@teste');m.wait_for_timeout(600);t('doutora não entra no app do paciente','é da equipe' in m.inner_text('body'))
    # marcar uso e recarregar
    bt=p.locator('#app [data-a=done]').first;bt.click();p.wait_for_timeout(400);p.reload();p.wait_for_timeout(900);d.wait_for_timeout(900);t('uso guardado no servidor',p.evaluate("JSON.stringify(me().done)")!='{}' if False else p.locator('#app [data-a=done]').first.get_attribute('aria-pressed')=='true')
    # mensagem -> doutora -> resposta
    def msg(q,tx):
        q.locator('[data-a=tab][data-v=msg]:visible').first.click();q.fill('#txt',tx);q.locator('form[data-f=send] button:not([type=button])').last.click();q.wait_for_timeout(700)
    msg(p,'Preciso remarcar a consulta');t('enviou','Mensagem enviada' in p.inner_text('#toast'));d.click('#dt-caixa');d.click('#fl-nova');d.wait_for_timeout(1500);t('chegou na doutora','remarcar a consulta' in d.inner_text('body'));d.screenshot(path=T+'d_caixa.png')
    msg(p,'Está coçando muito');t('faz triagem',p.locator('#flno').count()==1);p.select_option('#rid',index=1);p.check('#flno');p.click('button:has-text("Enviar")');p.wait_for_timeout(700);t('manda parar','Pare de usar' in p.inner_text('h1'));p.click('button:has-text("Voltar para a conversa")')
    d.click('#fl-dra');d.wait_for_timeout(1500);d.locator('.mi:has-text("coçando")').first.click();d.click('text=Pode voltar a usar');d.click('button:has-text("Responder")');d.wait_for_timeout(600);t('respondeu','Resposta enviada' in d.inner_text('#toast'));p.wait_for_timeout(1500);t('paciente recebeu','Pode voltar a usar' in p.inner_text('body'));p.screenshot(path=T+'p_msg.png')
    msg(p,'Estou com falta de ar');t('urgência','pronto-socorro agora' in p.inner_text('h1') and 'não chegou' not in p.inner_text('body'));d.click('#dt-caixa');d.click('#fl-dra');d.wait_for_timeout(1500);t('urgência chegou na doutora','falta de ar' in d.inner_text('body'));d.screenshot(path=T+'d_urg.png');p.screenshot(path=T+'p_urg.png');p.click('button:has-text("Voltar para a conversa")')
    p.evaluate("fetch('/api/cai',{method:'POST',body:JSON.stringify({a:{v:true},s:{}})})");p.wait_for_timeout(200);msg(p,'minha garganta fechou, inchaço');t('urgência sem internet','pronto-socorro agora' in p.inner_text('body') and 'não chegou' in p.inner_text('body'));p.evaluate("fetch('/api/cai',{method:'POST',body:JSON.stringify({a:{v:false},s:{}})})");p.wait_for_timeout(300)
    # atendente
    a=pg('doutora',1280,820);entra(a,'atendente@teste');a.wait_for_timeout(300);a.click('#dt-pacientes');a.locator('.pi:has-text("Ana")').click();a.wait_for_timeout(300);t('atendente não vê rotina','Effaclar' not in a.inner_text('body') and 'CeraVe' not in a.inner_text('body'));a.screenshot(path=T+'a_caixa.png')
    # doutora: rotina, produto, paciente novo, perfil
    d.click('#dt-pacientes');d.locator('.pi:has-text("Júlia")').click();d.click('#ad-n');d.locator('.gr .t').first.click();d.fill('#ro-w','Rosto');d.click('text=Colocar na rotina');d.wait_for_timeout(600);t('rotina','Rotina atualizada' in d.inner_text('#toast'))
    d.fill('#nw','Beto Inventado');d.locator('form[data-f=dnew] button').click();d.wait_for_timeout(700);t('novo paciente','Beto Inventado' in d.inner_text('body') and d.locator('[data-a=dCopy]').count()==1)
    d.click('#dt-produtos');d.fill('#np-b','Marca');d.fill('#np-n','Produto X');d.select_option('#np-s','1');d.locator('form[data-f=dprod] button.p').click();d.wait_for_timeout(600);t('produto','Produto X' in d.inner_text('body'));d.click('#dt-perfil');d.wait_for_timeout(200);d.locator('form[data-f=ddoc] [name=prazo]').fill('até 2 dias úteis');d.locator('form[data-f=ddoc] button.p').click();d.wait_for_timeout(600);t('perfil','Perfil salvo' in d.inner_text('#toast'))
    with p.expect_download() as dl: p.click('[data-a=dados]')
    t('baixar dados','Ana Lopes' in open(dl.value.path()).read());p.click('[data-a=excluir]');p.wait_for_timeout(500);t('exclusão','Pedido enviado' in p.inner_text('#toast'));t('aviso de privacidade',p.request.get(U+'paciente/privacidade.html').ok)
    for q,tabs in((d,['caixa','pacientes','produtos','perfil']),):
      for w,h in((1280,820),(720,900),(390,844)):
        q.set_viewport_size({'width':w,'height':h})
        for k in tabs:
            q.click('#dt-'+k);q.wait_for_timeout(120);sw=q.evaluate('document.documentElement.scrollWidth');t(f'largura {k} {w}',sw<=w)
    for w in(390,720,1280): p.set_viewport_size({'width':w,'height':820});p.wait_for_timeout(100);t(f'largura paciente {w}',p.evaluate('document.documentElement.scrollWidth')<=w)
    p.click('[data-a=logout]');p.wait_for_timeout(400);t('saiu',p.locator('#em').count()==1 and 'Ana' not in p.inner_text('#app'));d.reload();d.wait_for_timeout(700);t('sessão continua',d.locator('#dt-caixa').count()==1)
    print(ok,'passaram | erros na página:',sorted(set(errs)))
finally: sv.kill()
