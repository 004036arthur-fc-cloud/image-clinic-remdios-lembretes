// Lê o PDF da receita dentro do próprio navegador (o PDF não sai do computador nem fica guardado)
// e monta uma PROPOSTA de rotina. Nunca inventa: o que não está escrito fica vazio para a doutora preencher.
(g=>{
const nfc=s=>String(s??'').normalize('NFC'),sem=s=>nfc(s).replace(/./gsu,c=>c.normalize('NFD')[0]).toLowerCase(),limpa=s=>nfc(s).replace(/\s+/g,' ').trim(),cap=s=>s?s[0].toUpperCase()+s.slice(1):'';
const VERBO='aplicar|aplique|tomar|tome|usar|use|passar|passe|lavar|lave|massagear|massageie|ingerir|ingira|pingar|pingue|espalhar|espalhe|higienizar|higienize|limpar|limpe|reaplicar|reaplique|colocar|coloque|mastigar|mastigue|dissolver|dissolva|engolir|administrar|administre|umedecer|hidratar|hidrate|borrifar|borrife|instilar|deixar agir';
const R=(s,f='')=>new RegExp(s,f),NUM='(?:\\d+(?:[.,]\\d+)?(?:\\/\\d+)?|um|uma|meio|meia|dois|duas|tres|quatro|cinco|seis|sete|oito|nove|dez)';
const LUGAR='(?:todo o |toda a |tod[oa]s? [oa]s? )?(?:rosto(?: todo| inteiro)?|face(?: toda)?|couro cabeludo|cabelos?|corpo(?: todo)?|pescoco|colo|maos?|pes|pe|unhas?|axilas?|costas|tronco|bracos?|pernas?|lesao|lesoes|manchas?|placas?|areas? \\w+|regia(?:o|oes) \\w+|olhos?|palpebras?|labios|virilhas?|pele|cotovelos?|joelhos?|local|locais? \\w+|nariz|narinas?|ouvidos?)\\b';
const LUGARES=LUGAR+'(?:(?:,| e|, e) (?:n?[oa]s? )?'+LUGAR+')*';
const pega=(txt,re)=>{const s=sem(txt),o=[];for(const m of s.matchAll(re)){const k=m[1]??m[0],i=m.index+m[0].lastIndexOf(k);o.push(txt.slice(i,i+k.length))}return[...new Map(o.map(x=>[sem(x),x])).values()]};

// ---------- 1. Tirar o texto do PDF ----------
let lib;const pdfjs=async()=>{if(!lib){lib=await import(new URL('pdf/pdf.js',g.document.baseURI));lib.GlobalWorkerOptions.workerSrc=new URL('pdf/leitor.js',g.document.baseURI).href}return lib};
const linhasDaPagina=itens=>{const l=[];for(const i of itens){const t=nfc(i.str);if(!t.trim())continue;const y=i.transform[5],x=i.transform[4];let r=l.find(a=>Math.abs(a.y-y)<=3);if(!r)l.push(r={y,p:[]});r.p.push({x,f:x+i.width,t})}
 return l.sort((a,b)=>b.y-a.y).map(r=>{r.p.sort((a,b)=>a.x-b.x);let s='',f=null;for(const q of r.p){if(f!==null)s+=q.x-f>28?' ---- ':q.x-f>.8?' ':'';s+=q.t;f=q.f}return limpa(s)})};
const ler=async arq=>{if(arq.size>10*1024*1024)throw Error('grande');const b=new Uint8Array(await arq.arrayBuffer());if(String.fromCharCode(...b.slice(0,1024)).indexOf('%PDF')<0)throw Error('naopdf');
 const L=await pdfjs();let d;const tarefa=L.getDocument({data:b,isEvalSupported:false,disableFontFace:true,useSystemFonts:false});try{d=await tarefa.promise}catch(e){throw Error(e?.name==='PasswordException'?'senha':'quebrado')}
 try{if(d.numPages>12)throw Error('grande');const o=[];for(let n=1;n<=d.numPages;n++){const pg=await d.getPage(n);o.push(...linhasDaPagina((await pg.getTextContent()).items))}if(o.join('').replace(/\W/g,'').length<15)throw Error('foto');return o}finally{tarefa.destroy()}};

// ---------- 2. Achar cada remédio ----------
const separar=linhas=>{const l=linhas.map(limpa).filter(Boolean),NUMERO=/^\d{1,2}\s*[).°º:]+\s*[-–]?\s*(?=[^\d\s])|^\d{1,2}\s*[-–]\s+(?=[^\d\s])/,numerada=l.some(x=>NUMERO.test(x));let paciente='',via='',per='',cur=null;const it=[],sobras=[];
 const ini=R('^(?:'+VERBO+')\\b'),novo=t=>it.push(cur={p:[t],via,per});
 l.forEach((x,k)=>{const s=sem(x);let m;
  if(m=s.match(/^(?:nome do paciente|nome da paciente|paciente|nome|para:|sr\(a\)\.?|sra?\.)\s*[:.]?\s*(?:----)?\s*(?=[a-z])/)){if(!it.length&&!paciente)paciente=limpa(x.slice(m[0].length).split(/ ----|,|;|\bcpf\b|\bidade\b|\bdata\b|\bnasc/i)[0]);return}
  if(/^(assinatura|carimbo|_{4,}|-{6,}|dra?\b|crm\b|data\b ?[:/]|emitid[oa]|documento assinado|assinado|valid[oa]|retorno\b|modelo\b|receita inventada|exemplo\b)|^[a-z ]+, \d{1,2} de [a-z]+ de \d{4}/.test(s)){if(it.length)sobras.push(x);cur=null;return}
  if(/receituario|^receitas?( medica| simples| especial)?$|^prescricao( medica)?:?$|\bcpf\b|\brg\b ?:|\bcep\b|telefone|^tel\b|www\.|https?:|@|^rua |^av(\.|enida)|^endereco|^pagina|^pag\.|^\d ?.? ?via\b|^clinica|^image clinic/.test(s)&&!NUMERO.test(x)){return}
  if(m=s.match(/^\W*(?:uso|via)(?: de uso)?\s+(oral|intern[oa]|topic[oa]|extern[oa]|capilar|nasal|ocular|oftalmic[oa])\b\W*$/)){via=/oral|intern/.test(m[1])?'oral':'topico';cur=null;return}
  if(m=s.match(/^\W*(?:pela |de |a |na |rotina da |rotina de )?(manha e noite|manha|noite)\W*$/)){per=m[1].includes(' e ')?'mn':m[1][0];cur=null;return}
  if(NUMERO.test(x)){novo(x.replace(NUMERO,''));return}
  if(numerada){if(cur)cur.p.push(x);else sobras.push(x);return}
  const verbo=ini.test(s),prox=l[k+1]?ini.test(sem(l[k+1])):false,trac=/-{3,}|_{3,}|\.{4,}/.test(x);
  if(verbo&&cur){cur.p.push(x);return}if(verbo||trac||prox||R('\\s[-–:]\\s*(?:'+VERBO+')\\b').test(s)){novo(x);return}if(cur)cur.p.push(x);else sobras.push(x)});
 return{paciente,itens:it,sobras}};
const partes=it=>{let a=it.p[0],resto=it.p.slice(1).join(' ');const s=sem(a),v=s.match(R('(?:^|[\\s:.,;–-])(?:'+VERBO+')\\b')),i=v?v.index+(/^[\s:.,;–-]/.test(v[0])?1:0):-1;let nome=a,como=resto;
 if(i===0){como=limpa(a+' '+resto);const fim='(?=\\s+(?:no|na|nos|nas|em|pela|de manha|a noite|todos?|por|durante|antes|depois|apos|\\d+ ?x|duas|uma vez)\\b|[,.;]|$)';const m=s.match(R('\\bcom (?:o |a |os |as )?(.+?)'+fim))||s.match(R('^(?:'+VERBO+')\\s+(?:(?:uma |1 )?(?:fina camada|camada fina|pequena quantidade|'+NUM+' \\w+) (?:de |do |da ))?(?:o |a |os |as )?(.+?)'+fim));nome=m?a.slice(m.index+m[0].indexOf(m[1]),m.index+m[0].indexOf(m[1])+m[1].length):a}
 else if(i>0){nome=a.slice(0,i);como=limpa(a.slice(i)+' '+resto)}
 nome=limpa(nome.split(/-{2,}|_{2,}|\.{3,}|—|·/)[0]).replace(/\s+[-–]\s*\d+\s*(?:tubos?|frascos?|caixas?|cx|bisnagas?|comprimidos?|c[áa]psulas?|unidades?|un|potes?)\b.*$/i,'').replace(/\s*\(\s*\d+\s*(?:tubos?|frascos?|caixas?|cx|bisnagas?|comprimidos?|c[áa]psulas?|unidades?|un|potes?)[^)]*\)/i,'').replace(/[\s:;,.–-]+$/,'');
 return{nome:cap(nome),como:limpa(como.replace(/ ?-{4,} ?/g,' '))}};

// ---------- 3. Entender como usar ----------
const entender=(nome,como,via,perSec)=>{const frases=como.split(/(?<=[a-zà-ú)\d])[.;]\s+|;\s*/i).map(x=>limpa(x).replace(/[.;,]+$/,'')).filter(Boolean),NEG=/^(?:nao|evitar|evite|nunca|suspender|suspenda|parar|interromper|se |caso )|\bnao\b/,uteis=frases.filter(f=>!NEG.test(sem(f))),t=uteis.join('. '),s=sem(t),o={m:false,n:false,qty:'',where:'',until:'',note:'',avisos:[]};
 const oral=via==='oral'||/comprimid|capsul|drage|via oral|\btom(ar|e)\b|\bing(erir|ira)\b|\bengolir\b/.test(s);
 const extra=pega(t,/(?:3|4|5|6|tres|quatro|cinco|seis) ?(?:x|vezes) ?(?:ao|por|\/) ?dia|(?:de )?\b[2-8] ?(?:\/|em) ?[2-8] ?(?:h\b|hs\b|horas)?|a cada [2-8] ?(?:h\b|horas)|\b(?:a|de|pela|e) tarde|almoco|meio[- ]dia/g);
 const duas=/\b(?:2|duas) ?(?:x|vezes) ?(?:ao|por|\/) ?dia|12 ?\/ ?12|a cada 12|12 em 12|manha e (?:a |de |pela )?noite/.test(s);
 const freq=pega(t,R('dias alternados|dia sim,? (?:e )?(?:outro|dia) nao|'+NUM+' ?(?:x|vez|vezes) ?(?:por|na|ao|\\/) ?(?:semana|mes)|semanalmente|quinzenal\\w*|mensal\\w*|(?:segundas?|tercas?|quartas?|quintas?|sextas?)(?:-feiras?)?,? (?:e )?(?:segundas?|tercas?|quartas?|quintas?|sextas?|sabados?|domingos?)(?:-feiras?)?|se necessario|se precisar|se (?:houver )?(?:coceira|dor|crise)|em caso de [\\w ]+|\\bsos\\b|nas crises','g'));
 const cond=frases.map(f=>sem(f)).some(f=>/^(?:se|caso) /.test(f)&&R('\\b(?:'+VERBO+')\\b').test(f));
 if(!extra.length){o.m=duas||/\bmanha\b|ao acordar|matinal|em jejum/.test(s);o.n=duas||/\bnoite\b|ao deitar|antes de dormir|noturno/.test(s);if(!o.m&&!o.n&&perSec&&!/ao dia/.test(s)){o.m=perSec.includes('m');o.n=perSec.includes('n')}}
 else o.avisos.push(`A receita diz “${extra[0]}”, e o app só tem manhã e noite. Escolha os horários e confira a Atenção.`);
 if(freq.length)o.avisos.push(`A receita diz “${freq[0]}”, e o app mostra o produto todo dia. Confira a Atenção.`);
 const qs=pega(t,R('\\b('+NUM+'(?: (?:a|ou) '+NUM+'| e mei[oa])? (?:comprimidos?|capsulas?|drageas?|gotas?|ml|jatos?|bombadas?|pumps?|borrifadas?|ampolas?|saches?|dedos?|pontas? d[eo] dedo|polpas? digita(?:l|is)|colher(?:es)?(?: de \\w+)?|medidas?|graos? de ervilha|ervilhas?))\\b','g')),qc=pega(t,/fina camada|camada fina|camada generosa|pequena quantidade|pouca quantidade|quantidade (?:suficiente|generosa)/g),q=[...qs,...qc];
 const du=pega(t,R('\\b((?:por|durante) (?:ate )?'+NUM+' (?:dias?|semanas?|mes(?:es)?|anos?))\\b|\\b(uso continuo|continuamente|ate (?:o |a )?(?:retorno|proxima consulta|consulta|nova avaliacao|melhora\\w*))','g'));
 const muda=/\b(?:depois|em seguida|apos isso|e entao|reduzir|reduza|diminuir|diminua|aumentar|aumente|passar para)\b[^.]*(?:\d|\bum\b|\buma\b|\bmei[oa]\b)/.test(s);
 if(muda||qs.length>1||du.length>1)o.avisos.push('A receita muda a dose ou o tempo no meio. Preencha com cuidado.');
 else{o.qty=cap(q[0]||'');o.until=cap((du[0]||'').replace(/^continuamente$/i,'Uso contínuo'))}
 if(cond)o.avisos.push('A receita tem uma condição (“se…” ou “caso…”). Confira.');
 const tl=t.replace(/(?:evitando|longe d|exceto|menos |sem (?:passar|encostar)|com cuidado)[^,.;]*/gi,' ');let lg=pega(tl,R('\\b(?:no|na|nos|nas|em|sobre (?:o|a|os|as)|ao redor d[oa]s?) ('+LUGARES+')','g'));
 if(!lg.length)lg=pega(uteis[0]||'',R('^(?:lavar|lave|limpar|limpe|higienizar|higienize|hidratar|hidrate) (?:o|a|os|as) ('+LUGARES+')','g'));
 o.where=oral?'Pela boca':cap(lg.join(', '));
 const resto=frases.slice(1).filter(f=>!R('^(?:(?:por|durante) (?:ate )?'+NUM+' (?:dias?|semanas?|mes(?:es)?)|uso continuo)$').test(sem(f))),nota=[...extra,...freq].filter(x=>!resto.some(f=>sem(f).includes(sem(x)))).map(cap).concat(NEG.test(sem(frases[0]||''))?[frases[0]]:[],resto);
 // Pedaços da primeira frase que são cuidado (depois do café, com a pele seca...)
 const sabido=R('manha|noite|\\bdia\\b|\\bhoras?\\b|\\d ?x\\b|\\bvez(?:es)?\\b|^(?:por|durante) |continu|^ate |'+LUGAR+'$'),cuidado=[...(uteis[0]||'').split(/,\s*/).slice(1).filter(c=>!sabido.test(sem(c))&&!q.some(k=>sem(c)===sem(k))),...pega(uteis[0]||'',/\b((?:com a pele (?:limpa|seca|umida)|(?:depois|apos|antes) (?:d[oae]s?|[oa]s?) [\w ]+|em jejum|longe d[oa]s? [\w ]+|evitando [\w ]+))/g).map(c=>limpa(c.split(/,| (?:por|durante) \d| (?:pela|a|de) (?:manh|noite)| \d ?x /i)[0]))];
 for(const c of cuidado.reverse())if(c&&!nota.some(f=>sem(f).includes(sem(c))))nota.unshift(cap(limpa(c)));
 o.note=nota.map(x=>cap(x).replace(/[.;]+$/,'')).join('. ');if(o.note)o.note+='.';if(o.note.length>300){o.note='';o.avisos.push('As orientações são longas demais. Escreva um resumo na Atenção.')}
 if(!muda&&qs.length<2&&du.length<2&&como){o.qty||='Conforme a receita';o.until||='Conforme a receita'}if(como)o.where||='Conforme a receita';if(o.qty.length>80)o.qty='';if(o.where.length>80)o.where='';if(o.until.length>60)o.until='';if(!como)o.avisos.push('A receita não diz como usar.');return o};

// ---------- 4. Reconhecer o produto já cadastrado ----------
const SOLTAS=new Set('de da do das dos com e para a o em'.split(' ')),COMUM=new Set('locao hidratante gel limpeza creme serum protetor solar sabonete facial corporal deep clean liquido agua pomada shampoo fps mg ml g espuma tonico'.split(' '));
const tk=s=>(sem(s).replace(/(\d)\s*(mg|mcg|ui|ml|g|%)/g,'$1 $2').match(/[a-z]+|\d+(?:[.,]\d+)?|%/g)||[]).filter(x=>!SOLTAS.has(x));
const dose=s=>[...sem(s).matchAll(/(\d+(?:[.,]\d+)?)\s*(mg|mcg|ui|%)/g)].map(m=>m[1].replace(',','.')+m[2]);
const reconhecer=(nome,produtos)=>{const t=new Set(tk(nome)),d=dose(nome);let melhor=null,pts=0,empate=false;for(const p of produtos){const a=tk(p.name),b=/generico/.test(sem(p.brand))?[]:tk(p.brand),pd=dose(p.name);if(!a.length||!a.every(x=>t.has(x)))continue;if(a.every(x=>COMUM.has(x))&&(!b.length||!b.every(x=>t.has(x))))continue;if(d.length!==pd.length||!d.every(x=>pd.includes(x)))continue;const n=a.length+b.filter(x=>t.has(x)).length;if(n>pts){pts=n;melhor=p;empate=false}else if(n===pts)empate=true}return empate?null:melhor};

const interpretar=(linhas,produtos=[])=>{const r=separar(linhas),ja=new Set,itens=[];for(const i of r.itens){const{nome,como}=partes(i);if(!/[a-zà-ú]{3}/i.test(nome))continue;const k=sem(nome+'|'+como);if(ja.has(k))continue;ja.add(k);const p=reconhecer(nome,produtos);itens.push({nome:nome.slice(0,60),cortado:nome.length>60,texto:limpa(i.p.join(' ').replace(/ ?-{4,} ?/g,' ')),pid:p?.id||'',...entender(nome,como,i.via,i.per)})}return{paciente:r.paciente,itens:itens.slice(0,30),demais:itens.length>30,sobras:r.sobras}};
const mesmoNome=(a,b)=>{const x=tk(a),y=tk(b);if(!x.length||!y.length)return false;const[c,l]=x.length<=y.length?[x,y]:[y,x];return c[0]===l[0]&&c.every(w=>l.includes(w))&&(c.length>1||l.length===1)};
const FALHAS={senha:'Este PDF tem senha. Salve uma cópia sem senha e tente de novo.',foto:'Este PDF é uma foto da receita, e o app só lê texto. Baixe o PDF direto do programa que faz a receita.',naopdf:'Este arquivo não é um PDF.',grande:'Este PDF é grande demais para uma receita.',quebrado:'Não consegui abrir este PDF. Ele pode estar com defeito.'};
g.RECEITA={ler,interpretar,mesmoNome,falha:e=>FALHAS[e?.message]||'Não consegui ler este PDF. Monte a rotina à mão.'};
})(globalThis);
