import json,sys,numpy as np
from PIL import Image
from scipy import ndimage as nd
import os
A=os.environ.get('CREADOR','tools/creador_npc_final/')+'/';d=json.load(open(A+'vestuario.json'))
hero=np.array(Image.open(A+'heroe_poses.png').convert('RGBA')).astype(int)
def oscuro(a): return (a[:,:,3]>100)&(a[:,:,:3].sum(2)<300)
def hcell(f): return hero[(f//12)*72:(f//12)*72+72,(f%12)*72:(f%12)*72+72]
capa=sys.argv[1]
c=d['capas'][capa];h=np.array(Image.open(A+'vestuario/'+capa+'.png').convert('RGBA')).astype(int)
cw,ch=c['celda'];ox,oy=c['origen']
def cel(i): x=(i%c['columnas'])*cw;y=(i//c['columnas'])*ch;return h[y:y+ch,x:x+cw]
lineas=(c.get('corte') or {}).get('lineas',{})
sus=c.get('sustitutas',{})
npz=len(c['piezas'])
yy,xx=np.mgrid[0:ch,0:cw]
REG={};P={};DTP={}
cand=[]
for b,k in enumerate(c['poses']):
    falta=sum(1 for p in c['piezas'] if str(k) in sus.get(str(p),{}))
    ref=oscuro(cel(b*c['periodo']+c['referencia']))
    u=np.zeros((ch,cw),bool)
    for p in c['piezas']: u|=cel(b*c['periodo']+p)[:,:,3]>40
    u=nd.binary_dilation(u,iterations=4)
    li=lineas.get(str(k))
    halves=[u,u]
    if li:
        lado=(li[0]*(xx-ox)+li[1]*(yy-oy))>li[2];halves=[u&~lado,u&lado]
    for hp in (0,1):
        R=halves[hp];Pk=ref&R;REG[(k,hp)]=R;P[(k,hp)]=np.nonzero(Pk);DTP[(k,hp)]=nd.distance_transform_edt(~Pk) if Pk.any() else None
    if falta*2<npz and ref.sum()>50: cand.append(k)
def score(f,k,dx,dy,hp):
    ys,xs=P[(k,hp)]
    if len(xs)<12: return 99
    hx=xs+dx-ox;hy=ys+dy-oy;ok=(hx>=0)&(hx<72)&(hy>=0)&(hy<72)
    if ok.sum()<len(xs)*0.8: return 99
    s1=np.minimum(DT[f][hy[ok],hx[ok]],8).mean()
    ys2,xs2=np.nonzero(REG[(k,hp)]);hx2=xs2+dx-ox;hy2=ys2+dy-oy;o2=(hx2>=0)&(hx2<72)&(hy2>=0)&(hy2<72)
    sel=HE[f][hy2[o2],hx2[o2]]
    if sel.sum()<5: return 99
    s2=np.minimum(DTP[(k,hp)][ys2[o2][sel],xs2[o2][sel]],8).mean()
    return (s1+s2)/2
DT={};HE={}
mapa=d[c['mapa']];mapb=d.get((c.get('corte') or {}).get('mapa_b',''),{})
for f in range(128):
    hc=hcell(f)
    if hc[:,:,3].sum()==0 or str(f) not in mapa: continue
    HE[f]=oscuro(hc);DT[f]=nd.distance_transform_edt(~HE[f])
frames=[int(x) for x in sys.argv[2].split(',')] if len(sys.argv)>2 and sys.argv[2] else sorted(DT)
cambios={};rep=[]
for f in frames:
    a=mapa[str(f)];b=mapb.get(str(f),a) if mapb else a
    def cur(hp,v): return score(f,a[0],v[1],v[2],hp) if v[0]>=0 else None
    ca=cur(0,a);cb=cur(1,b) if b[0]>=0 else 0
    curtot=ca+(cb or 0)
    best=None
    for k in cand:
        bb=[]
        for hp in (0,1):
            bh=(99,0,0)
            for dx in range(-14,22):
                for dy in range(-14,22):
                    s=score(f,k,dx,dy,hp)
                    if s<bh[0]: bh=(s,dx,dy)
            bb.append(bh)
        tot=bb[0][0]+bb[1][0]+(0.15 if k!=a[0] else 0)
        if best is None or tot<best[0]: best=(tot,k,bb)
    rep.append((f,a,b,round(ca,2),round(cb or 0,2),round(best[0],2),best[1],best[2][0][1:],best[2][1][1:]))
    print(rep[-1],flush=True)
json.dump(rep,open('/tmp/brazos_rep.json','w'))
