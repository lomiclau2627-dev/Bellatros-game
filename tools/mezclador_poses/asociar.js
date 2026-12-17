// «Asociar piezas» del Mezclador de poses (17/12/2026, pedido de Lomi).
// Lomi coloca UNA pieza de referencia por capa en cada fotograma del héroe (mover, girar, elegir dibujo; cada brazo
// por separado). El resto de piezas de esa capa se colocan solas: su centro (centroide del dibujo) se alinea con
// el de la referencia, con el mismo giro. Salida: metadatos por capa y fotograma (ver LEEME.md).
(function(){'use strict';
const $=id=>document.getElementById(id);
const M=16,CM=72+2*M,mira=1;
const CAPAS=[["espalda","Espalda",-1],["diseno","Detalle y diseño",0],["cara","Detalle de cara",0],["pantalon","Pantalón",1],["pies","Pies",2],["top","Top interior",3],["pecho","Pecho",3],["cinturon","Cinturón",3],["brazos","Brazos",3],["encima","Sobre encima",3],["pelo","Pelo",4],["casco","Casco",5],["cabeza","Accesorio de cabeza",5]];
const CLAVES=['ajustes','ajustes_b','giros','giros_b','fuente','fuente_b','ajustes_fotograma','fuente_fotograma'];
const A_MANO=['ajustes','ajustes_b','giros','giros_b','fuente','fuente_b'];
let D=null,heroe=null,COL={},cargando=null,db=null,downloads=null;
const hojasListas={},hojas={};
const AS={};// capa -> {ref:{f:pieza}, refDef, fot:{f:[7]}, fuente:{f:[a,b]}, modo, mano, t}
const ui={capa:'brazos',f:null,lado:'entera',gal:true};
const img=src=>new Promise((ok,ko)=>{const i=new Image();i.onload=()=>ok(i);i.onerror=()=>ko(new Error(src));i.src=src});
const aviso=t=>{const a=$('aviso');a.textContent=t;a.classList.add('on');clearTimeout(aviso.t);aviso.t=setTimeout(()=>a.classList.remove('on'),2200)};
const nota=t=>{$('aNota').textContent=t||''};
// suma de ajustes de fotograma [dxA,dyA,dxB,dyB,partir,giroA,giroB]
function sumaF(a,b){if(!a)return b;if(!b)return a;const n=Math.max(a.length,b.length),r=[];for(let i=0;i<n;i++)r.push(i===4?(a[4]||b[4]||0):(a[i]||0)+(b[i]||0));return r}
/*CREADOR_RENDER*/

// ---------- datos ----------
function as(capa){return AS[capa]||(AS[capa]={ref:{},refDef:null,fot:{},fuente:{},modo:'centro',mano:true,t:0})}
function aplicarAs(capa){const c=D.capas[capa],a=as(capa);c.asociar_fotograma=a.fot;c.asociar_fuente=a.fuente;limpiarCaches()}
function limpiarCaches(){}// las cachés del Creador son por imagen de la hoja: no dependen de los ajustes
function mapaDe(c){return D[c.mapa]||(c.cabeza?D.fotogramas_cabeza:D.fotogramas)}
function fotogramas(capa){const c=D.capas[capa];return Object.keys(mapaDe(c)).map(Number).filter(f=>f<132).sort((a,b)=>a-b)}
function refDe(capa,f){const a=as(capa),c=D.capas[capa];const r=a.ref[f]!=null?a.ref[f]:a.refDef;return c.piezas.includes(r)?r:c.piezas[0]}
function asociado(capa,f){return as(capa).ref[f]!=null}
function hojaDe(c){return hojasListas[c.archivo.split('/').pop()]}
function aMano(capa,pieza,t){const o=COL[capa];if(!o)return false;
  return A_MANO.some(k=>{const p=(o[k]||{})[pieza];return p&&(p[t.pose]!==undefined||p[t.pv]!==undefined)})}

// centroide (en el fotograma, sin margen) de un trozo tal y como lo pinta pintarTrozo: [x,y,n]
function sumas(m){if(m._s)return m._s;const p=m.getContext('2d').getImageData(0,0,m.width,m.height).data;let sx=0,sy=0,n=0;
  for(let y=0;y<m.height;y++)for(let x=0;x<m.width;x++)if(p[(y*m.width+x)*4+3]>40){sx+=x;sy+=y;n++}return m._s=[sx,sy,n]}
function centroTrozo(h,c,t){const [cw,ch]=c.celda,[ox,oy]=c.origen;let m,O,P=null;
  if(t.otro||t.esp){m=volteada(h,t,c);O=[t.x-ox-cw,t.y-oy];if(t.rot){const [cx,cy]=centroDe(m);P=[O[0]+cx,O[1]+cy]}}
  else{m=t.li?mediaCacheada(h,t,c):celdaCacheada(h,t,c);O=[t.x-ox,t.y-oy];
    if(t.rot){const rt={...t,sx:t.rx,sy:t.ry},rm=t.li?mediaCacheada(h,rt,c):celdaCacheada(h,rt,c);const [cx,cy]=centroDe(rm,m);P=[O[0]+cx,O[1]+cy]}}
  const [sx,sy,n]=sumas(m);if(!n)return null;let x=O[0]+sx/n,y=O[1]+sy/n;
  if(P){const a=t.rot*Math.PI/180,dx=x-P[0],dy=y-P[1];x=P[0]+dx*Math.cos(a)-dy*Math.sin(a);y=P[1]+dx*Math.sin(a)+dy*Math.cos(a)}
  return[x,y,n]}
function junta(cs){let x=0,y=0,n=0;for(const v of cs)if(v){x+=v[0]*v[2];y+=v[1]*v[2];n+=v[2]}return n?[x/n,y/n,n]:null}
// trozos de una pieza con el centrado aplicado; centrar = [dxA,dyA,dxB,dyB] o null
function trozosAsociados(capa,pieza,f){const c=D.capas[capa],h=hojaDe(c),ts=trozos(capa,pieza,f);
  const a=as(capa),ref=refDe(capa,f);if(!asociado(capa,f)||a.modo!=='centro'||pieza===ref||!ts.length||!h)return{ts,centrar:null,mano:false};
  if(a.mano&&aMano(capa,pieza,ts[0]))return{ts,centrar:null,mano:true};
  const tr=trozos(capa,ref,f);if(!tr.length)return{ts,centrar:null,mano:false};
  const d=[0,0,0,0];
  if(ts.length===2&&tr.length===2){for(const t of ts){const r=tr.find(x=>x.rol===t.rol),cp=centroTrozo(h,c,t),cr=r&&centroTrozo(h,c,r);
      if(cp&&cr){const i=t.rol?2:0;d[i]=Math.round(cr[0]-cp[0]);d[i+1]=Math.round(cr[1]-cp[1])}}}
  else{const cp=junta(ts.map(t=>centroTrozo(h,c,t))),cr=junta(tr.map(t=>centroTrozo(h,c,t)));
    if(cp&&cr){d[0]=d[2]=Math.round(cr[0]-cp[0]);d[1]=d[3]=Math.round(cr[1]-cp[1])}}
  const out=ts.map(t=>{const i=t.rol?2:0;return{...t,x:t.x+d[i],y:t.y+d[i+1]}});
  return{ts:out,centrar:d.some(Boolean)?d:null,mano:false}}

// ---------- pintado ----------
const cv=()=>$('aLienzo');
function pintarCelda(g,f,x,y){g.drawImage(heroe,(f%12)*72,Math.floor(f/12)*72,72,72,x,y,72,72)}
function damero(g,w,h,s){for(let y=0;y<h;y+=s)for(let x=0;x<w;x+=s){g.fillStyle=((x/s+y/s)&1)?'#cfd2da':'#e9ebf0';g.fillRect(x,y,s,s)}}
const selC=document.createElement('canvas');selC.width=CM;selC.height=CM;const selG=selC.getContext('2d');
const bordeC=document.createElement('canvas');bordeC.width=CM;bordeC.height=CM;const bordeG=bordeC.getContext('2d');
function ladoRol(capa,pieza,f,cual){const ts=trozos(capa,pieza,f,true,true,true);if(ts.length<2)return null;const c=D.capas[capa],h=hojaDe(c);
  const cx=ts.map(t=>{const v=centroTrozo(h,c,t);return v?v[0]:1e9});const izqEsB=cx[1]<cx[0];return cual==='izq'?izqEsB:!izqEsB}
function pintar(){if(!D||ui.f==null)return;const capa=ui.capa,c=D.capas[capa],h=hojaDe(c);const g=cv().getContext('2d'),S=4;
  g.setTransform(1,0,0,1,0,0);g.imageSmoothingEnabled=false;damero(g,CM*S,CM*S,S*4);g.setTransform(S,0,0,S,0,0);g.imageSmoothingEnabled=false;
  const z=CAPAS.find(x=>x[0]===capa)[2],f=ui.f,ref=refDe(capa,f);
  const ver=ui.ver!=null&&ui.ver!==ref?ui.ver:null;
  const dib=gg=>{if(!h)return;if(ver!=null){gg.globalAlpha=.45;for(const t of trozosAsociados(capa,ver,f).ts)pintarTrozo(gg,h,c,t,M,M);gg.globalAlpha=1}
    for(const t of trozos(capa,ref,f))pintarTrozo(gg,h,c,t,M,M)};
  if(z<0)dib(g);g.globalAlpha=$('aCuerpo').checked?1:.35;pintarCelda(g,f,M,M);g.globalAlpha=1;if(z>=0)dib(g);
  // contorno del lado elegido
  if(h){let ts=trozos(capa,ref,f,ui.lado!=='entera'&&!!c.corte);if(ui.lado!=='entera'&&ts.length>1){const l=ladoRol(capa,ref,f,ui.lado);ts=ts.filter(x=>x.rol===l)}
    selG.clearRect(0,0,CM,CM);for(const t of ts)pintarTrozo(selG,h,c,t,M,M);
    bordeG.clearRect(0,0,CM,CM);for(const [ax,ay] of[[1,0],[-1,0],[0,1],[0,-1]])bordeG.drawImage(selC,ax,ay);
    bordeG.globalCompositeOperation='source-in';bordeG.fillStyle='#ff7a1a';bordeG.fillRect(0,0,CM,CM);
    bordeG.globalCompositeOperation='destination-out';bordeG.drawImage(selC,0,0);bordeG.globalCompositeOperation='source-over';g.drawImage(bordeC,0,0)}
  // centro de la referencia
  if(h&&$('aCentro').checked){const tr=trozos(capa,ref,f),cs=tr.map(t=>centroTrozo(h,c,t));
    const marca=(v,col)=>{if(!v)return;g.fillStyle=col;g.fillRect(v[0]+M-1.5,v[1]+M-.25,3,.5);g.fillRect(v[0]+M-.25,v[1]+M-1.5,.5,3)};
    if(tr.length===2&&c.corte)cs.forEach(v=>marca(v,'#e0218a'));else marca(junta(cs),'#e0218a')}
  texto();if(ui.gal)galeria()}
function texto(){const capa=ui.capa,c=D.capas[capa],f=ui.f,fs=fotogramas(capa),i=fs.indexOf(f),w=mapaDe(c)[f]||[];
  $('aFoto').textContent=`Fotograma ${f} · pose ${w[0]} de tu hoja (${i+1} de ${fs.length})`;
  const ref=refDe(capa,f),a=as(capa),v=a.fot[f]||[],fu=a.fuente[f]||[];
  $('aRef').textContent='Pieza '+ref;
  const fmt=(x,y,gr)=>`${x||0},${y||0}${gr?' '+gr+'°':''}`;
  $('aInfo').textContent=asociado(capa,f)?(c.corte?`Izq./lado 1: ${fmt(v[0],v[1],v[5])} · Der./lado 2: ${fmt(v[2],v[3],v[6])}`:`Mover ${fmt(v[0],v[1],v[5])}`)+(fu[0]||fu[1]?' · dibujo propio':'')+' · asociado ✓':'Sin asociar: mueve, gira o pulsa «Asociar tal cual».';
  $('aLados').hidden=!c.corte;document.querySelectorAll('#aLados [data-lado]').forEach(b=>b.setAttribute('aria-pressed',b.dataset.lado===ui.lado));
  document.querySelectorAll('[data-modo]').forEach(b=>b.setAttribute('aria-pressed',b.dataset.modo===a.modo));
  $('aMano').checked=a.mano;$('aDibOtro').disabled=!c.corte;pintarDibujos()}
function miniatura(capa,pieza,f,S,res){const c=D.capas[capa],h=hojaDe(c),z=CAPAS.find(x=>x[0]===capa)[2];
  const o=document.createElement('canvas');o.width=CM;o.height=CM;const g=o.getContext('2d');g.imageSmoothingEnabled=false;
  const r=res||trozosAsociados(capa,pieza,f);const dib=()=>{if(h)for(const t of r.ts)pintarTrozo(g,h,c,t,M,M)};
  if(z<0)dib();g.globalAlpha=.4;pintarCelda(g,f,M,M);g.globalAlpha=1;if(z>=0)dib();o.style.width=CM*S+'px';return o}
function galeria(){const capa=ui.capa,c=D.capas[capa],f=ui.f,ref=refDe(capa,f),k=$('aGal');k.innerHTML='';
  for(const p of c.piezas){const r=trozosAsociados(capa,p,f);if(!r.ts.length)continue;
    const b=document.createElement('button');b.dataset.pieza=p;b.setAttribute('aria-pressed',p===ref);
    b.title=p===ref?'Pieza de referencia':'Pulsa para verla encima de la referencia; mantén pulsado o doble clic para hacerla referencia';
    b.appendChild(miniatura(capa,p,f,1.2,r));const s=document.createElement('small');
    s.textContent=p===ref?`${p} · referencia`:r.mano?`${p} · a mano`:r.centrar?`${p} · ${r.centrar[0]},${r.centrar[1]}${c.corte&&(r.centrar[2]!==r.centrar[0]||r.centrar[3]!==r.centrar[1])?' / '+r.centrar[2]+','+r.centrar[3]:''}`:`${p}`;
    if(ui.ver===p)b.classList.add('ver');b.appendChild(s);k.appendChild(b)}}
function pintarDibujos(){const caja=$('aDib'),capa=ui.capa,c=D.capas[capa],h=hojaDe(c),f=ui.f;if(!h){caja.innerHTML='';return}
  const ref=refDe(capa,f),ts=trozos(capa,ref,f,ui.lado!=='entera',true,true);if(!ts.length){caja.innerHTML='';return}
  const act=fuentesDe(c,ref,f,ts[0].pose,ts[0].pv);let rol=false;if(c.corte&&ui.lado!=='entera')rol=!!ladoRol(capa,ref,f,ui.lado);
  const sel=(act[rol?1:0]||[ts[0].k])[0],[cw,ch]=c.celda,sus=(c.sustitutas||{})[ref]||{};caja.innerHTML='';
  for(const k of c.poses){if(sus[k])continue;const b=c._bloque[k],i=b*c.periodo+ref,ir=b*c.periodo+c.referencia;
    const bt=document.createElement('button');bt.dataset.dibujo=k;bt.title='Pose '+k+' de tu hoja';bt.setAttribute('aria-pressed',k===sel);
    const tmp=document.createElement('canvas');tmp.width=cw;tmp.height=ch;const tg=tmp.getContext('2d');
    tg.globalAlpha=.35;tg.drawImage(h,(ir%c.columnas)*cw,Math.floor(ir/c.columnas)*ch,cw,ch,0,0,cw,ch);tg.globalAlpha=1;
    tg.drawImage(h,(i%c.columnas)*cw,Math.floor(i/c.columnas)*ch,cw,ch,0,0,cw,ch);bt.appendChild(tmp);const s=document.createElement('small');s.textContent=k;bt.appendChild(s);caja.appendChild(bt)}
  const v=act[rol?1:0]||[];$('aDibOtro').setAttribute('aria-pressed',!!v[1]);$('aDibEsp').setAttribute('aria-pressed',!!v[2])}

// ---------- acciones (todas sobre la capa entera en este fotograma) ----------
const vacio=a=>[0,1,2,3,5,6].every(i=>!a[i])&&!a[4];
function lados(){const capa=ui.capa,c=D.capas[capa],f=ui.f,ref=refDe(capa,f);
  const mitad=ui.lado!=='entera'&&!!c.corte,ts=trozos(capa,ref,f,mitad);if(!ts.length)return null;
  if(!mitad)return{A:true,B:!!c.corte,partida:false};
  if(ts.length<2){nota('En este fotograma la pieza no se puede partir: muévela entera.');return null}
  const l=ladoRol(capa,ref,f,ui.lado);return{A:!l,B:!!l,partida:!(c.corte.lineas||{})[ts[0].k]}}
function marcar(){const a=as(ui.capa);a.ref[ui.f]=refDe(ui.capa,ui.f);if(a.refDef==null)a.refDef=a.ref[ui.f]}
function mover(dx,dy){if(!dx&&!dy)return;const l=lados();if(!l)return;nota('');const a=as(ui.capa),v=a.fot[ui.f]||[0,0,0,0];
  if(l.A){v[0]+=dx;v[1]+=dy}if(l.B){v[2]+=dx;v[3]+=dy}if(l.partida)v[4]=1;
  if(vacio(v))delete a.fot[ui.f];else a.fot[ui.f]=v;marcar();cambio()}
function girar(d){const l=lados();if(!l)return;nota('');const a=as(ui.capa),v=a.fot[ui.f]||[0,0,0,0];while(v.length<7)v.push(0);
  const c=D.capas[ui.capa],una=ui.lado==='entera'&&c.corte&&trozos(ui.capa,refDe(ui.capa,ui.f),ui.f).length<2;// entera sin partir: un solo giro
  if(l.A)v[5]=(v[5]+d)%360;if(l.B&&!una)v[6]=(v[6]+d)%360;if(l.partida)v[4]=1;
  if(vacio(v))delete a.fot[ui.f];else a.fot[ui.f]=v;marcar();cambio()}
function elegirDibujo(cb){const capa=ui.capa,c=D.capas[capa],f=ui.f,ref=refDe(capa,f),ts=trozos(capa,ref,f,ui.lado!=='entera',true,true);if(!ts.length)return;
  let roles=[false];if(c.corte)roles=ui.lado==='entera'?[false,true]:[ladoRol(capa,ref,f,ui.lado)];
  if(roles[0]===null){nota('En este fotograma la pieza no se puede partir.');return}
  if(cb&&cb.otro!==undefined&&ui.lado==='entera'&&c.corte){nota('Elige primero el lado izquierdo o el derecho.');return}
  nota('');const act=fuentesDe(c,ref,f,ts[0].pose,ts[0].pv),a=as(capa);
  const nuevo=rol=>{if(!cb)return null;const v=[...(act[rol?1:0]||[ts[0].k,0,0])];if(cb.pose!==undefined)v[0]=cb.pose;if(cb.otro!==undefined)v[1]=v[1]?0:1;if(cb.esp!==undefined)v[2]=v[2]?0:1;return v};
  const o=a.fuente[f]||[null,null];for(const rol of roles)o[rol?1:0]=nuevo(rol);if(!o[0]&&!o[1])delete a.fuente[f];else a.fuente[f]=o;
  if(c.corte&&!(c.corte.lineas||{})[ts[0].k]&&roles.includes(true)){const v=a.fot[f]||[0,0,0,0];v[4]=1;a.fot[f]=v}
  marcar();cambio()}
function cambio(){aplicarAs(ui.capa);guardar(ui.capa);pintar()}
function ponerRef(p){const a=as(ui.capa);a.ref[ui.f]=p;a.refDef=p;ui.ver=null;cambio();aviso('Pieza '+p+' de referencia')}
function quitar(){const a=as(ui.capa),f=ui.f;delete a.ref[f];delete a.fot[f];delete a.fuente[f];cambio();aviso('Fotograma '+f+' sin asociar')}
function mismaPose(){const capa=ui.capa,c=D.capas[capa],m=mapaDe(c),k=(m[ui.f]||[])[0],a=as(capa);if(!asociado(capa,ui.f)){nota('Asocia primero este fotograma.');return}
  let n=0;for(const f of fotogramas(capa)){if(f===ui.f||(m[f]||[])[0]!==k)continue;a.ref[f]=a.ref[ui.f];
    if(a.fot[ui.f])a.fot[f]=[...a.fot[ui.f]];else delete a.fot[f];if(a.fuente[ui.f])a.fuente[f]=JSON.parse(JSON.stringify(a.fuente[ui.f]));else delete a.fuente[f];n++}
  cambio();aviso(n?`Copiado a ${n} fotograma(s) con la pose ${k}`:'No hay otros fotogramas con esa pose')}

// ---------- guardar ----------
const pend={};
function guardar(capa){const a=as(capa);a.t=Date.now();try{localStorage.setItem('aso-'+capa,JSON.stringify(a))}catch(e){}
  clearTimeout(pend[capa]);$('aEstado').textContent='Guardando…';
  pend[capa]=setTimeout(async()=>{if(!db){$('aEstado').textContent='Guardado en este dispositivo';return}
    try{await db.doc('asociar/'+capa).set(a);$('aEstado').textContent='Guardado ✓'}catch(e){$('aEstado').textContent='Guardado solo en este dispositivo'}},700)}
const valida=a=>a&&typeof a==='object'&&a.ref&&a.fot&&a.fuente;
async function cargarGuardado(){
  for(const [capa] of CAPAS){try{const l=JSON.parse(localStorage.getItem('aso-'+capa)||'null');if(valida(l))AS[capa]=l}catch(e){}}
  try{if(window.claude&&claude.use){db=await claude.use('db').catch(()=>null);downloads=await claude.use('downloads').catch(()=>null)}}catch(e){}
  if(db){try{const q=await Promise.race([db.collection('asociar').get(),new Promise((ok,ko)=>setTimeout(()=>ko(0),8000))]);
    for(const d of q.docs){const v=d.data();if(!valida(v)||!D.capas[d.id])continue;const l=AS[d.id];if(l&&(l.t||0)>(v.t||0)){guardar(d.id);continue}AS[d.id]=v}
    for(const capa in AS)if(!q.docs.some(d=>d.id===capa))guardar(capa)}catch(e){}}
  for(const [capa] of CAPAS){as(capa);aplicarAs(capa)}}

// ---------- metadatos ----------
function metadatos(){const out={formato:'belatross-asociar',version:1,hecho:new Date().toISOString().slice(0,10),
  nota:'Mezclador de poses › Asociar piezas. Se suma a vestuario.json: asociar_fotograma como encaje_fotograma, asociar_fuente antes que fuente_fotograma, y después centrar_fotograma[f][pieza] = [dxA,dyA,dxB,dyB] por pieza.',capas:{}};
  for(const [capa] of CAPAS){const c=D.capas[capa],a=as(capa),fs=Object.keys(a.ref).map(Number).sort((x,y)=>x-y);if(!fs.length)continue;
    const o={modo:a.modo,respeta_a_mano:a.mano,asociar_ref:{},asociar_fotograma:{},asociar_fuente:{},centrar_fotograma:{}};
    if(hojaDe(c))for(const f of fs){o.asociar_ref[f]=refDe(capa,f);if(a.fot[f])o.asociar_fotograma[f]=a.fot[f];if(a.fuente[f])o.asociar_fuente[f]=a.fuente[f];
      const cf={};for(const p of c.piezas){const r=trozosAsociados(capa,p,f);if(r.centrar)cf[p]=r.centrar}if(Object.keys(cf).length)o.centrar_fotograma[f]=cf}
    out.capas[capa]=o}
  return out}
async function exportar(){$('aEstado').textContent='Calculando…';await Promise.all(CAPAS.filter(([k])=>Object.keys(as(k).ref).length).map(([k])=>hoja(k)));
  const txt=JSON.stringify(metadatos(),null,1);$('aJTxt').value=txt;$('aDlgJ').showModal();$('aEstado').textContent='Listo'}

// ---------- interfaz ----------
async function hoja(capa){const n=D.capas[capa].archivo.split('/').pop();if(!hojas[n])hojas[n]=img('vestuario/'+n).then(i=>hojasListas[n]=i);return hojas[n]}
async function irCapa(capa){ui.capa=capa;ui.ver=null;const fs=fotogramas(capa);if(!fs.includes(ui.f))ui.f=fs.includes(98)?98:fs[0];
  $('aCapa').value=capa;$('aEstado').textContent='Cargando hoja…';try{await hoja(capa)}catch(e){$('aEstado').textContent='No se pudo cargar la hoja';return}
  $('aEstado').textContent='Listo';pintar()}
function irFoto(f){ui.f=f;ui.ver=null;pintar()}
function elegirFoto(){const capa=ui.capa,k=$('aPick');k.innerHTML='';$('aDlgT').textContent='Elige un fotograma del héroe';
  for(const f of fotogramas(capa)){const b=document.createElement('button');b.className=f===ui.f?'cur':'';
    const cvs=document.createElement('canvas');cvs.width=72;cvs.height=72;pintarCelda(cvs.getContext('2d'),f,0,0);b.appendChild(cvs);
    const s=document.createElement('span');s.textContent=f+(asociado(capa,f)?' ✓':'');b.appendChild(s);b.onclick=()=>{$('aDlg').close();irFoto(f)};k.appendChild(b)}
  $('aDlg').showModal()}
let listo=false;
async function abrir(){if(listo)return;if(cargando)return cargando;
  cargando=(async()=>{$('aEstado').textContent='Cargando vestuario…';
    try{[D,heroe,COL]=await Promise.all([fetch('vestuario/vestuario.json').then(r=>r.json()),img('heroe_poses.png'),fetch('colocar_creador.json').then(r=>r.json()).catch(()=>({}))])}
    catch(e){$('aEstado').textContent='No se pudo cargar el vestuario';cargando=null;return}
    // lo que Lomi colocó a mano en el Creador (colocar/<capa>) pisa lo de vestuario.json, igual que allí
    for(const capa in COL){const c=D.capas[capa],d=COL[capa];if(!c||!d)continue;for(const k of CLAVES)if(d[k]&&typeof d[k]==='object')c[k]=JSON.parse(JSON.stringify(d[k]))}
    for(const capa in D.capas){const c=D.capas[capa];c._bloque=Object.fromEntries(c.poses.map((k2,b)=>[k2,b]))}
    $('aCapa').innerHTML=CAPAS.filter(([k])=>D.capas[k]).map(([k,n])=>`<option value="${k}">${n}</option>`).join('');
    await cargarGuardado();listo=true;await irCapa(ui.capa)})();return cargando}
window.asociarAbrir=abrir;
$('aCapa').onchange=e=>irCapa(e.target.value);
$('aAnt').onclick=()=>{const fs=fotogramas(ui.capa);irFoto(fs[(fs.indexOf(ui.f)-1+fs.length)%fs.length])};
$('aSig').onclick=()=>{const fs=fotogramas(ui.capa);irFoto(fs[(fs.indexOf(ui.f)+1)%fs.length])};
$('aElegir').onclick=elegirFoto;$('aDlgX').onclick=()=>$('aDlg').close();
$('aRefAnt').onclick=()=>{const p=D.capas[ui.capa].piezas,i=p.indexOf(refDe(ui.capa,ui.f));ponerRef(p[(i-1+p.length)%p.length])};
$('aRefSig').onclick=()=>{const p=D.capas[ui.capa].piezas,i=p.indexOf(refDe(ui.capa,ui.f));ponerRef(p[(i+1)%p.length])};
$('aLados').onclick=e=>{const b=e.target.closest('[data-lado]');if(!b)return;ui.lado=b.dataset.lado;pintar()};
document.querySelectorAll('[data-amover]').forEach(b=>b.onclick=()=>{const [x,y]=b.dataset.amover.split(',').map(Number);mover(x,y)});
document.querySelectorAll('[data-agirar]').forEach(b=>b.onclick=()=>girar(+b.dataset.agirar));
$('aDib').onclick=e=>{const b=e.target.closest('[data-dibujo]');if(b)elegirDibujo({pose:+b.dataset.dibujo})};
$('aDibSuyo').onclick=()=>elegirDibujo(null);$('aDibOtro').onclick=()=>elegirDibujo({otro:1});$('aDibEsp').onclick=()=>elegirDibujo({esp:1});
$('aTalCual').onclick=()=>{marcar();cambio();aviso('Fotograma '+ui.f+' asociado')};
$('aQuitar').onclick=quitar;$('aMisma').onclick=mismaPose;
document.querySelectorAll('[data-modo]').forEach(b=>b.onclick=()=>{as(ui.capa).modo=b.dataset.modo;cambio()});
$('aMano').onchange=e=>{as(ui.capa).mano=e.target.checked;cambio()};
$('aCuerpo').onchange=pintar;$('aCentro').onchange=pintar;
$('aGal').onclick=e=>{const b=e.target.closest('[data-pieza]');if(!b)return;const p=+b.dataset.pieza;if(p===refDe(ui.capa,ui.f))return;ui.ver=ui.ver===p?null:p;pintar()};
$('aGal').ondblclick=e=>{const b=e.target.closest('[data-pieza]');if(b)ponerRef(+b.dataset.pieza)};
$('aHacerRef').onclick=()=>{if(ui.ver!=null)ponerRef(ui.ver);else nota('Pulsa antes una pieza de la lista de abajo.')};
$('aExportar').onclick=exportar;$('aJX').onclick=()=>$('aDlgJ').close();
$('aJCopiar').onclick=async()=>{try{await navigator.clipboard.writeText($('aJTxt').value);aviso('Copiado')}catch(e){$('aJTxt').select();aviso('Selecciona y copia')}};
$('aJBajar').onclick=async()=>{const data=new Blob([$('aJTxt').value],{type:'application/json'});
  if(downloads){try{await downloads.save({filename:'asociar.json',data});aviso('Descargado')}catch(e){aviso('No se pudo descargar')}}
  else{const u=URL.createObjectURL(data),l=document.createElement('a');l.href=u;l.download='asociar.json';l.click();setTimeout(()=>URL.revokeObjectURL(u),2000)}};
// arrastrar en el lienzo mueve el lado elegido; teclado: flechas mueven, Q/E giran
let arr=null;const L=cv();
L.addEventListener('pointerdown',e=>{if(e.button>0||!listo)return;L.setPointerCapture(e.pointerId);arr={x:e.clientX,y:e.clientY,hx:0,hy:0}});
L.addEventListener('pointermove',e=>{if(!arr)return;const s=L.getBoundingClientRect().width/CM;const gx=Math.round((e.clientX-arr.x)/s),gy=Math.round((e.clientY-arr.y)/s);
  const dx=gx-arr.hx,dy=gy-arr.hy;if(dx||dy){arr.hx=gx;arr.hy=gy;mover(dx,dy)}});
for(const ev of['pointerup','pointercancel'])L.addEventListener(ev,()=>{arr=null});
L.addEventListener('wheel',e=>{if(!listo)return;e.preventDefault();girar((e.deltaY>0?1:-1)*(e.shiftKey?5:1))},{passive:false});
$('vAso').addEventListener('keydown',e=>{if(/INPUT|SELECT|TEXTAREA/.test(e.target.tagName))return;
  const k={ArrowLeft:[-1,0],ArrowRight:[1,0],ArrowUp:[0,-1],ArrowDown:[0,1]}[e.key];if(k){e.preventDefault();mover(...k);return}
  const q={q:-1,e:1}[e.key.toLowerCase()];if(q){e.preventDefault();girar(e.shiftKey?q*5:q)}});
// para pruebas sin interfaz
window.__asociar={metadatos,trozosAsociados,AS,get D(){return D},ui,pintar,irCapa,irFoto,ponerRef,mover,girar,elegirDibujo,mismaPose,hoja};
})();
