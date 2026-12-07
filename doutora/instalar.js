// Botão "Instalar no celular": transforma o site em app, com ícone na tela inicial.
(()=>{
let convite=null;
const iOS=/iPad|iPhone|iPod/.test(navigator.userAgent)||(navigator.platform==='MacIntel'&&navigator.maxTouchPoints>1);
const jaEhApp=()=>matchMedia('(display-mode: standalone)').matches||navigator.standalone===true;
const celular=()=>matchMedia('(pointer: coarse)').matches;
const mostrar=()=>document.querySelectorAll('[data-a="instalar"]').forEach(b=>b.hidden=jaEhApp()||!(celular()||convite));
addEventListener('beforeinstallprompt',e=>{e.preventDefault();convite=e;mostrar()});
addEventListener('appinstalled',()=>{convite=null;document.querySelectorAll('[data-a="instalar"]').forEach(b=>b.hidden=true)});
new MutationObserver(mostrar).observe(document.documentElement,{childList:true,subtree:true});
window.INST={abrir:async()=>{
  if(convite){const c=convite;convite=null;c.prompt();await c.userChoice;mostrar();return}
  let d=document.getElementById('comoinstalar');
  if(!d){d=document.createElement('dialog');d.id='comoinstalar';d.setAttribute('aria-labelledby','cit');d.style.cssText='border:0;border-radius:24px;padding:26px;max-width:min(420px,calc(100vw - 32px));background:var(--bg);color:var(--ink)';
    const passos=iOS?['Abra esta página no Safari.','Toque em Compartilhar, o quadrado com a seta para cima.','Escolha Adicionar à Tela de Início.','Toque em Adicionar.']:['Abra esta página no Chrome.','Toque nos três pontinhos, no alto da tela.','Escolha Adicionar à tela inicial ou Instalar app.','Confirme em Instalar.'];
    d.innerHTML='<h2 id="cit" style="font-size:28px;margin:0 0 12px">Instalar no celular</h2><ol style="margin:0 0 18px;padding-left:22px;line-height:1.7">'+passos.map(p=>'<li>'+p+'</li>').join('')+'</ol><button class="b p" type="button">Entendi</button>';
    d.querySelector('button').addEventListener('click',()=>d.close());document.body.append(d)}
  d.showModal()}};
mostrar();
if('serviceWorker'in navigator)addEventListener('load',()=>navigator.serviceWorker.register('sw.js').catch(()=>{}));
})();
