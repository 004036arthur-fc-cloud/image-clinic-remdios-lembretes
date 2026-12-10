// Música de fundo suave, criada na hora pelo navegador (sem arquivo e sem direitos autorais).
// Começa desligada: o navegador só deixa tocar som depois de um toque da pessoa.
(()=>{
const AC=window.AudioContext||window.webkitAudioContext;if(!AC)return;
let ctx,mestre,eco,filtro,tocando=false,timer,prox=0,acorde=0,ultimaNota=0;
const hz=m=>440*2**((m-69)/12);
// Acordes calmos (Ré maior): D, Bm, G, A sus, em notas MIDI
const ACORDES=[[50,57,62,66,69],[47,54,59,62,66],[43,50,55,59,62],[45,52,57,59,64]],MELO=[74,76,78,81,83,86];
const impulso=()=>{const s=4,n=ctx.sampleRate*s,b=ctx.createBuffer(2,n,ctx.sampleRate);for(let c=0;c<2;c++){const d=b.getChannelData(c);for(let i=0;i<n;i++)d[i]=(Math.random()*2-1)*Math.pow(1-i/n,3)}return b};
const montar=()=>{ctx=new AC();mestre=ctx.createGain();mestre.gain.value=0;filtro=ctx.createBiquadFilter();filtro.type='lowpass';filtro.frequency.value=1600;eco=ctx.createConvolver();eco.buffer=impulso();
 const seco=ctx.createGain(),molhado=ctx.createGain();seco.gain.value=.55;molhado.gain.value=.6;filtro.connect(seco);filtro.connect(eco);eco.connect(molhado);seco.connect(mestre);molhado.connect(mestre);mestre.connect(ctx.destination)};
const voz=(f,t,dur,vol,tipo)=>{const g=ctx.createGain();g.gain.setValueAtTime(0,t);g.gain.linearRampToValueAtTime(vol,t+dur*.35);g.gain.linearRampToValueAtTime(vol*.8,t+dur*.7);g.gain.linearRampToValueAtTime(0,t+dur);g.connect(filtro);
 for(const d of[-4,4]){const o=ctx.createOscillator();o.type=tipo;o.frequency.value=f;o.detune.value=d;o.connect(g);o.start(t);o.stop(t+dur+.1)}};
const sino=(f,t)=>{const g=ctx.createGain(),o=ctx.createOscillator();o.type='sine';o.frequency.value=f;g.gain.setValueAtTime(0,t);g.gain.linearRampToValueAtTime(.05,t+.04);g.gain.exponentialRampToValueAtTime(.0001,t+3.5);o.connect(g);g.connect(filtro);o.start(t);o.stop(t+3.6)};
const agenda=()=>{while(prox<ctx.currentTime+2){const t=prox,a=ACORDES[acorde++%ACORDES.length];for(const m of a)voz(hz(m),t,11,.035,m<55?'sine':'triangle');
  // algumas notas soltas por cima, sem pressa
  for(let k=0;k<3;k++)if(Math.random()<.7){let n;do n=MELO[Math.floor(Math.random()*MELO.length)];while(n===ultimaNota);ultimaNota=n;sino(hz(n),t+1+k*2.6+Math.random()*.8)}
  prox+=9}timer=setTimeout(agenda,500)};
const ligar=async()=>{if(!ctx)montar();await ctx.resume();prox=Math.max(prox,ctx.currentTime+.1);mestre.gain.cancelScheduledValues(ctx.currentTime);mestre.gain.setValueAtTime(mestre.gain.value,ctx.currentTime);mestre.gain.linearRampToValueAtTime(.6,ctx.currentTime+3);clearTimeout(timer);agenda();tocando=true;pinta()};
const desligar=()=>{if(!ctx)return;clearTimeout(timer);const t=ctx.currentTime;mestre.gain.cancelScheduledValues(t);mestre.gain.setValueAtTime(mestre.gain.value,t);mestre.gain.linearRampToValueAtTime(0,t+1.5);setTimeout(()=>{if(!tocando)ctx.suspend()},1700);tocando=false;pinta()};
// Botão flutuante
const st=document.createElement('style');st.textContent='#musica{position:fixed;left:16px;bottom:16px;z-index:25;display:flex;align-items:center;gap:8px;min-height:44px;padding:0 16px 0 12px;border-radius:999px;border:1px solid #6a153744;background:#fffffff2;color:#6a1537;font:600 15px Figtree,system-ui,sans-serif;cursor:pointer;box-shadow:0 4px 16px #3a0b1f22}#musica:focus-visible{outline:3px solid #6a1537;outline-offset:2px}#musica svg{width:20px;height:20px;fill:none;stroke:currentColor;stroke-width:2;stroke-linecap:round;stroke-linejoin:round}#musica[aria-pressed=true] .ond{animation:ond 1.6s ease-in-out infinite alternate}@keyframes ond{to{opacity:.35}}@media(prefers-reduced-motion:reduce){#musica .ond{animation:none!important}}@media print{#musica{display:none}}@media(max-width:700px){#musica{width:48px;height:48px;padding:0;justify-content:center;left:12px}#musica .ond{position:absolute;width:1px;height:1px;overflow:hidden;clip:rect(0 0 0 0)}}';document.head.append(st);
const b=document.createElement('button');b.id='musica';b.type='button';
const pinta=()=>{b.setAttribute('aria-pressed',tocando);b.innerHTML='<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M9 18V5l12-2v13"/><circle cx="6" cy="18" r="3"/><circle cx="18" cy="16" r="3"/></svg><span class="ond">'+(tocando?'Música ligada':'Música suave')+'</span>';b.title=tocando?'Desligar a música':'Ligar a música de fundo'};
b.addEventListener('click',()=>{tocando?desligar():ligar().catch(()=>{tocando=false;pinta()})});pinta();
// Fica acima da barra de abas do celular, quando ela existe
const sobe=()=>{let h=0;for(const n of document.querySelectorAll('nav')){const s=getComputedStyle(n),r=n.getBoundingClientRect();if(s.position==='fixed'&&r.height&&innerHeight-r.bottom<4)h=Math.max(h,r.height)}b.style.bottom=(h?h+12:16)+'px'};
const pronto=()=>{document.body.append(b);sobe();new MutationObserver(sobe).observe(document.body,{childList:true,subtree:true});addEventListener('resize',sobe)};document.body?pronto():addEventListener('DOMContentLoaded',pronto);
})();
