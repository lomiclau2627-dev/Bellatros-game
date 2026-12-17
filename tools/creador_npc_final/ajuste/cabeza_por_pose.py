import json,sys,numpy as np
from PIL import Image
from scipy import ndimage as nd
from scipy.signal import fftconvolve
import os
A=os.environ.get('CREADOR','tools/creador_npc_final/')+'/';d=json.load(open(A+'vestuario.json'))
hero=np.array(Image.open(A+'heroe_poses.png').convert('RGBA')).astype(int)
def hcell(f): return hero[(f//12)*72:(f//12)*72+72,(f%12)*72:(f%12)*72+72]
a0=hcell(0)[:,:,3]>100;cx0,cy0=d['cabezas']['0']
T=np.zeros((72,72),bool);T[25:39,29:44]=a0[25:39,29:44];T=nd.binary_fill_holes(T)
ys,xs=np.nonzero(T);rel=np.stack([xs-cx0,ys-cy0],1)
edge=T&~nd.binary_erosion(T)
rim=np.array([(x-cx0,y-cy0) for y,x in zip(*np.nonzero(edge)) if y-cy0<=0])
face=np.array([(x-cx0,y-cy0) for y,x in zip(*np.nonzero(nd.binary_erosion(T,iterations=2))) if y-cy0>=1])
def headok(f):
    a=hcell(f)[:,:,3]>100;cx,cy=d['cabezas'][str(f)];p=(rel+[cx,cy]).astype(int)
    if (p<0).any() or (p>=72).any(): return False
    return a[p[:,1],p[:,0]].mean()>0.97
G=32
def feats(m,cx,cy):
    def frac(R):
        p=(R+[cx+G,cy+G]).astype(int);return m[p[:,1],p[:,0]].mean()
    band=m[int(cy+G-12):int(cy+G+6),:];yy,xx=np.nonzero(band)
    X=(xx.mean()-(cx+G)) if len(xx)>5 else 0
    return frac(rim),frac(face),X
SKIP={4,5,7}
res={};informe=[]
for capa in sys.argv[1:]:
    c=d['capas'][capa];h=np.array(Image.open(A+'vestuario/'+capa+'.png').convert('RGBA'))[:,:,3]>40
    cw,ch=c['celda'];ox,oy=c['origen'];mapa=d[c['mapa']];bloque={k:b for b,k in enumerate(c['poses'])};an=c['anclas']['cabeza']
    def cel(i): x=(i%c['columnas'])*cw;y=(i//c['columnas'])*ch;return h[y:y+ch,x:x+cw]
    frames_de={}
    for f,w in mapa.items():
        f=int(f)
        if str(f) in d['cabezas'] and hcell(f)[:,:,3].sum()>0 and headok(f): frames_de.setdefault(w[0],[]).append(f)
    # desviación respecto a las demás piezas (dibujo trasladado)
    R={}
    for p in c['piezas']:
        base=cel(p).astype(float)
        if base.sum()<15: continue
        for b,k in enumerate(c['poses']):
            m=cel(b*c['periodo']+p).astype(float)
            if m.sum()<15: continue
            cc=fftconvolve(m,base[::-1,::-1],mode='full');iy,ix=np.unravel_index(np.argmax(cc),cc.shape)
            R[(p,k)]=(ix-(cw-1),iy-(ch-1),cc[iy,ix]/np.sqrt(m.sum()*base.sum()))
    med={k:np.median(np.array([(r[0],r[1]) for (p,kk),r in R.items() if kk==k and r[2]>0.9]),0) for k in c['poses'] if any(kk==k and r[2]>0.9 for (p,kk),r in R.items())}
    out={}
    for n,p in enumerate(c['piezas']):
        sus=c.get('sustitutas',{}).get(str(p),{})
        def render(f,sx=0,sy=0):
            w=mapa[str(f)];s=sus.get(str(w[0]));v=[s[0],w[1]+s[1],w[2]+s[2]] if s else list(w)
            if v[0]<0 or v[0] not in bloque: return None,None
            m=np.zeros((72+2*G,72+2*G),bool);cc=cel(bloque[v[0]]*c['periodo']+p)
            X=G+v[1]-ox+sx;Y=G+v[2]-oy+sy
            m[Y:Y+ch,X:X+cw]=cc[:m.shape[0]-Y,:m.shape[1]-X][:ch,:cw]
            return m,v[0]
        m0,_=render(0)
        if m0 is None or m0.sum()<15: continue
        F0=feats(m0,*d['cabezas']['0'])
        if F0[0]<0.3: continue  # no cubre la coronilla: no es pelo/casco que se pueda medir así
        def coste(F): return 2*abs(F[0]-F0[0])+2*abs(F[1]-F0[1])+abs(F[2]-F0[2])/6
        for k in c['poses']:
            if k in SKIP or (p,k) not in R or k not in med or str(k) in sus: continue
            dev=np.array(R[(p,k)][:2])-med[k]
            if np.abs(dev).max()<3: continue
            fs=frames_de.get(k,[])
            if not fs: continue
            best=None
            for sx in range(-10,11):
                for sy in range(-10,11):
                    tot=0
                    for f in fs:
                        m,_=render(f,sx,sy);tot+=coste(feats(m,*d['cabezas'][str(f)]))
                    tot=tot/len(fs)+0.01*(abs(sx)+abs(sy))
                    if best is None or tot<best[0]: best=(tot,sx,sy)
            c0=np.mean([coste(feats(render(f)[0],*d['cabezas'][str(f)])) for f in fs])
            if c0-best[0]>0.2 and abs(best[1])+abs(best[2])>=2:
                out.setdefault(str(p),{})[str(k)]=[best[1],best[2]]
                informe.append((capa,n+1,k,[round(float(x),1) for x in dev],round(c0,2),round(best[0],2),best[1:]))
                print(informe[-1],flush=True)
    res[capa]=out
json.dump(res,open('/tmp/fit2_'+'_'.join(sys.argv[1:])+'.json','w'))
