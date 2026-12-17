// Copia del pintado de piezas del Creador de NPC final (tools/creador_npc_final/index.html, PR #22),
// sacada por construir.py. Cambios: suma «asociar_fotograma» (como encaje_fotograma) y usa «asociar_fuente».
// Necesita: D, hojasListas, M, CM, mira, sumaF.
// media celda maestra: los píxeles con nx·x+ny·y>c (x, y desde el cuerpo de la celda) si lado, el resto si no
function mediaCelda(h,sx,sy,cw,ch,ox,oy,[nx,ny,c],lado){
  const o=document.createElement('canvas');o.width=cw;o.height=ch;const g=o.getContext('2d');
  g.drawImage(h,sx,sy,cw,ch,0,0,cw,ch);const d=g.getImageData(0,0,cw,ch),p=d.data;
  for(let y=0;y<ch;y++)for(let x=0;x<cw;x++)if((nx*(x-ox)+ny*(y-oy)>c)!==lado)p[(y*cw+x)*4+3]=0;
  g.putImageData(d,0,0);return o}
// trozos de una pieza en el fotograma f: [{sx,sy,x,y,li,lado,k}] (lado null = entera; false/true = cada mitad)
// x, y = desplazamiento final; k = pose maestra. Aplica sustitutas, mantos y los ajustes de Lomi.
const mitades=new Map();
function lineaAuto(c,k2){// capas cortadas sin línea en esa pose: corte vertical por el centro de la figura de referencia
  const key=c.archivo+':'+k2;if(mitades.has(key))return mitades.get(key);
  const h=hojasListas[c.archivo.split('/').pop()],[cw,ch]=c.celda,[ox]=c.origen,b=c.poses.indexOf(k2);let li=null;
  if(h&&b>=0){const i=b*c.periodo+c.referencia,o=document.createElement('canvas');o.width=cw;o.height=ch;const g=o.getContext('2d');
    g.drawImage(h,(i%c.columnas)*cw,Math.floor(i/c.columnas)*ch,cw,ch,0,0,cw,ch);const p=g.getImageData(0,0,cw,ch).data;let s=0,n=0;
    for(let y=0;y<ch;y++)for(let x=0;x<cw;x++)if(p[(y*cw+x)*4+3]>40){s+=x;n++}
    if(n)li=[1,0,s/n-ox]}
  mitades.set(key,li);return li}
function trozosBase(capa,pieza,f,partir,forzarB){
  const c=D.capas[capa],[cw,ch]=c.celda,bloque=c._bloque||(c._bloque=Object.fromEntries(c.poses.map((k2,b)=>[k2,b])));
  const mapa=D[c.mapa]||(c.cabeza?D.fotogramas_cabeza:D.fotogramas);
  // capas cortadas en dos (pies, manos, abrigos por la cintura): cada mitad con su mapa, igual que scripts/vestuario.gd
  const corte=c.corte||{},mapaB=D[corte.mapa_b]||{},lineas=corte.lineas||{};
  // poses en las que Lomi no dibujó esta pieza: pose sustituta más parecida y su desplazamiento (vestuario.py)
  const sus=(c.sustitutas||{})[pieza]||{};
  // ajustes por pieza y pose («ajustes» = pieza entera o primera mitad, «ajustes_b» = segunda mitad):
  // [dx,dy] mueve la pieza; [pose,dx,dy] usa su dibujo de otra pose bien colocada
  const ajp=(c.ajustes||{})[pieza]||{},ajb=(c.ajustes_b||{})[pieza]||{};
  // ajustes de toda la capa en un fotograma: [dxA,dyA,dxB,dyB]
  // giros (grados, alrededor del centro de la pieza o de la mitad): «giros» = entera o primera mitad, «giros_b» = segunda
  const gp=(c.giros||{})[pieza]||{},gb=(c.giros_b||{})[pieza]||{};
  // ajustes de toda la capa en un fotograma: [dxA,dyA,dxB,dyB,partir,giroA,giroB]
  // + «encaje_fotograma»: lo mismo, calculado por Claude (no lo toca «Colocar piezas»)
  const fa=sumaF(sumaF((c.ajustes_fotograma||{})[f],(c.encaje_fotograma||{})[f]),(c.asociar_fotograma||{})[f])||[0,0,0,0];/* + «asociar_fotograma» (Mezclador) */
  // mantos grandes: en los fotogramas en que la pose del cuerpo encaja mal, enteros y en la pose del manto
  const mt=c.mantos||{},mf=((mt.piezas||{})[pieza]||[]).some(x=>x==f)?mt.fotogramas[f]:null;
  const w=mf||mapa[f];if(!w)return[];
  const s=sus[w[0]],v0=s?[s[0],w[1]+s[1],w[2]+s[2]]:w;
  // clave = pose del cuerpo (antes de sustituir), para que arreglar una pose sustituida no mueva otras;
  // lo guardado antes con la pose sustituta sigue valiendo mientras no haya nada en la pose del cuerpo
  const kp=w[0],kv=v0[0],de=o=>o[kp]!==undefined?o[kp]:(kv!==kp?o[kv]:undefined),aj=de(ajp);
  const v=!aj?v0:aj.length>2?[aj[0],v0[1]+aj[1],v0[2]+aj[2]]:[v0[0],v0[1]+aj[0],v0[2]+aj[1]],[k2,dx,dy]=v,b=bloque[k2];
  if(b===undefined)return[];
  const i=b*c.periodo+pieza,sx=(i%c.columnas)*cw,sy=Math.floor(i/c.columnas)*ch,ir=b*c.periodo+c.referencia,rx=(ir%c.columnas)*cw,ry=Math.floor(ir/c.columnas)*ch;
  let li=s||mf?null:lineas[k2],vb=li?(mapaB[f]||v):v;
  const bb=de(ajb),gA=(de(gp)||0)+(fa[5]||0),gbp=de(gb),gB=(gbp||0)+(fa[6]||0);
  if(!li&&c.corte&&!mf&&(partir||bb||gbp||fa[4]||fa[6])){li=lineas[k2]||lineaAuto(c,k2);vb=aj&&aj.length<3?v0:v}
  if(!li)return[{sx,sy,x:dx+fa[0],y:dy+fa[1],li:null,lado:null,rol:null,rx,ry,k:k2,pose:kp,pv:kv,rot:gA}];
  const r=[{sx,sy,x:dx+fa[0],y:dy+fa[1],li,lado:false,rol:false,rx,ry,k:k2,pose:kp,pv:kv,rot:gA}];
  if(vb[0]<0&&forzarB)vb=v;// brazo escondido: aparece si Lomi le pone un dibujo
  if(vb[0]>=0)r.push({sx,sy,x:vb[1]+(bb&&bb.length<3?bb[0]:0)+fa[2],y:vb[2]+(bb&&bb.length<3?bb[1]:0)+fa[3],li,lado:true,rol:true,rx,ry,k:k2,pose:kp,pv:kv,rot:gB});// si no: mano de atrás escondida tras la cabeza
  return r}
// dibujo elegido por Lomi para cada lado: «fuente»[pieza][pose] (entera o lado 1), «fuente_b» (lado 2),
// «fuente_fotograma»[f] = [lado1, lado2] para toda la capa. Cada uno = [pose de la hoja, otro, espejo]:
// otro = 1 copia el otro brazo, reflejado al otro lado del cuerpo (duplicar); espejo = 1 lo voltea en su sitio
function fuentesDe(c,pieza,f,pose,pv){const de=k=>{const p=(c[k]||{})[pieza]||{};return p[pose]!==undefined?p[pose]:(pv!==pose?p[pv]:undefined)};
  const f0=(c.fuente_fotograma||{})[f]||[],fx=(c.asociar_fuente||{})[f]||[],ff=[fx[0]||f0[0],fx[1]||f0[1]];/* «asociar_fuente» (Mezclador) antes que «fuente_fotograma» */return[de('fuente')||ff[0]||null,de('fuente_b')||ff[1]||null]}
function trozos(capa,pieza,f,partir,crudo,forzarB){
  const c=D.capas[capa];let r=trozosBase(capa,pieza,f,partir,forzarB);if(crudo||!r.length)return r;
  let [fA,fB]=fuentesDe(c,pieza,f,r[0].pose,r[0].pv);if(!fA&&!fB)return r;
  if(r.length<2&&c.corte&&(fB||(fA&&fA[1]))){const r2=trozosBase(capa,pieza,f,true,!!fB);if(r2.length>1)r=r2}
  const [cw,ch]=c.celda,bloque=c._bloque,lineas=(c.corte||{}).lineas||{},sus=(c.sustitutas||{})[pieza]||{};
  return r.map(t=>{const fu=t.rol===true?fB:fA;if(!fu||bloque[fu[0]]===undefined)return t;
    const P=sus[fu[0]]&&bloque[sus[fu[0]][0]]!==undefined?sus[fu[0]][0]:fu[0],b=bloque[P];
    const i=b*c.periodo+pieza,ir=b*c.periodo+c.referencia;
    const n={...t,sx:(i%c.columnas)*cw,sy:Math.floor(i/c.columnas)*ch,rx:(ir%c.columnas)*cw,ry:Math.floor(ir/c.columnas)*ch,
      ks:P,otro:!!fu[1],esp:!!fu[2],fuente:fu};
    if(t.li){n.li=lineas[P]||lineaAuto(c,P);n.lado=fu[1]?!t.lado:t.lado}
    return n})}
function mediaCacheada(h,t,c){const key=c.archivo+':'+t.sx+':'+t.sy+':'+t.li.join(',')+':'+t.lado;let m=mitades.get(key);
  if(!m){m=mediaCelda(h,t.sx,t.sy,c.celda[0],c.celda[1],c.origen[0],c.origen[1],t.li,t.lado);mitades.set(key,m)}return m}
const celdas=new Map();
function celdaCacheada(h,t,c){const key=c.archivo+':'+t.sx+':'+t.sy;let m=celdas.get(key);
  if(!m){const [cw,ch]=c.celda;m=document.createElement('canvas');m.width=cw;m.height=ch;m.getContext('2d').drawImage(h,t.sx,t.sy,cw,ch,0,0,cw,ch);celdas.set(key,m)}return m}
function centroDe(m,otra){if(m._c)return m._c;const p=m.getContext('2d').getImageData(0,0,m.width,m.height).data;let sx=0,sy=0,n=0;
  for(let y=0;y<m.height;y++)for(let x=0;x<m.width;x++)if(p[(y*m.width+x)*4+3]>40){sx+=x;sy+=y;n++}
  if(!n&&otra)return centroDe(otra);return m._c=n?[sx/n,sy/n]:[m.width/2,m.height/2]}
const volteadas=new Map();
// copia del otro brazo (reflejada por el eje del cuerpo de referencia) y/o espejo en su sitio: lienzo 3 celdas de ancho
function volteada(h,t,c){const [cw,ch]=c.celda,key=c.archivo+':'+t.sx+':'+t.sy+':'+(t.li||[]).join(',')+':'+t.lado+':'+t.otro+':'+t.esp;
  let m=volteadas.get(key);if(m)return m;
  const m0=t.li?mediaCacheada(h,t,c):celdaCacheada(h,t,c),p=m0.getContext('2d').getImageData(0,0,cw,ch).data;
  let mn=cw,mx=-1;for(let y=0;y<ch;y++)for(let x=0;x<cw;x++)if(p[(y*cw+x)*4+3]>40){if(x<mn)mn=x;if(x>mx)mx=x}
  const A1=Math.round(2*centroDe(celdaCacheada(h,{sx:t.rx,sy:t.ry},c))[0]),S=mn+mx;
  // x → A1−x (otro), S−x (espejo), x+A1−S (los dos)
  const flip=t.otro!==t.esp,sh=t.otro&&t.esp?A1-S:t.otro?A1:S;
  m=document.createElement('canvas');m.width=3*cw;m.height=ch;const g=m.getContext('2d');
  if(flip){g.translate(cw+sh+1,0);g.scale(-1,1);g.drawImage(m0,0,0)}else g.drawImage(m0,cw+sh,0);
  volteadas.set(key,m);return m}
function pintarTrozo(g,h,c,t,fx,fy){const [cw,ch]=c.celda,[ox,oy]=c.origen;
  g.save();g.beginPath();g.rect(fx-M,fy-M,CM,CM);g.clip();
  if(t.otro||t.esp){const m=volteada(h,t,c);g.imageSmoothingEnabled=false;
    if(t.rot){const [cx,cy]=centroDe(m);g.translate(fx+t.x-ox-cw+cx,fy+t.y-oy+cy);g.rotate(t.rot*Math.PI/180);g.drawImage(m,-cx,-cy)}
    else g.drawImage(m,fx+t.x-ox-cw,fy+t.y-oy)}
  else if(t.rot){// giro de Lomi: vecino más próximo, sin suavizar (no crea colores nuevos)
    // centro del giro = centro del cuerpo de referencia de la hoja en esa pose (o de su mitad): igual para todas las piezas
    const m=t.li?mediaCacheada(h,t,c):celdaCacheada(h,t,c),rt={...t,sx:t.rx,sy:t.ry},rm=t.li?mediaCacheada(h,rt,c):celdaCacheada(h,rt,c);
    const [cx,cy]=centroDe(rm,m);g.imageSmoothingEnabled=false;
    g.translate(fx+t.x-ox+cx,fy+t.y-oy+cy);g.rotate(t.rot*Math.PI/180);g.drawImage(m,-cx,-cy)}
  else if(t.li)g.drawImage(mediaCacheada(h,t,c),fx+t.x-ox,fy+t.y-oy);else g.drawImage(h,t.sx,t.sy,cw,ch,fx+t.x-ox,fy+t.y-oy,cw,ch);
  g.restore()}
