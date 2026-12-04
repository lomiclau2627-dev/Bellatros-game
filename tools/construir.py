import json
import numpy as np
from PIL import Image
from scipy import ndimage

U='/root/.claude/uploads/5758cf18-b63b-5d58-a2e9-f6d6768cba2c/'
HOJAS={'fuego':U+'100c0fb8-image.png','viento':U+'05b7cf89-image.png'}
exec(open('tools/extraer.py').read().split('def mascara')[0].split("HOJAS=")[0])
REG={}
src=open('tools/extraer.py').read()
exec(src[src.index('REG='):src.index('def mascara')])
segs=json.load(open('tools/segs.json'))
segs['fuego_impacto']=[[0,200],[205,392],[452,595],[600,722]]
OUT='/home/user/bellatros-game/assets/efectos/'
import os; os.makedirs(OUT,exist_ok=True)

def mascara(a,fuego=False):
    a=a.astype(int)
    d=255-a.min(axis=2)
    chroma=a.max(axis=2)-a.min(axis=2)
    m=(d>=10)|(chroma>=7)
    if fuego: m=(chroma>=40)|(d>=90)
    lab,n=ndimage.label(m)
    sizes=ndimage.sum(m,lab,range(1,n+1))
    return np.isin(lab,[i+1 for i,s in enumerate(sizes) if s>=10])

def por_componentes(a,m,k):
    lab,n=ndimage.label(ndimage.binary_dilation(m,iterations=2))
    objs=ndimage.find_objects(lab)
    sizes=ndimage.sum(m,lab,range(1,n+1))
    grandes=sorted(range(n),key=lambda i:-sizes[i])[:k]
    out=[]
    for i in sorted(grandes,key=lambda i:objs[i][1].start):
        sl=objs[i]
        mm=(lab[sl]==i+1)&m[sl]
        out.append((sl[1].start,sl[1].stop,mm,a[sl],sl[0].start))
    return out

def reducir(rgb,m,f=4):
    h,w=m.shape
    H,W=(h+f-1)//f,(w+f-1)//f
    pad=lambda x:np.pad(x,((0,H*f-h),(0,W*f-w))+((0,0),)*(x.ndim-2))
    r=pad(rgb).reshape(H,f,W,f,3).transpose(0,2,1,3,4).reshape(H,W,f*f,3)
    mm=pad(m).reshape(H,f,W,f).transpose(0,2,1,3).reshape(H,W,f*f)
    out=np.zeros((H,W,4),np.uint8)
    cov=mm.mean(axis=2)
    for y in range(H):
        for x in range(W):
            if cov[y,x]>=0.4:
                px=r[y,x][mm[y,x]]
                # color "oscuro dominante": mediana
                out[y,x,:3]=np.median(px,axis=0)
                out[y,x,3]=255
    return out

def construir(nombre,ancla='centro',f=4):
    h,x0,x1,y0,y1,gap=REG[nombre]
    a=np.array(Image.open(HOJAS[h]).convert('RGB'))[y0:y1]
    frames=[]
    if nombre=='viento_tajo':
        m=mascara(a[:,x0:x1])
        for (s,e,mm,rgb,ys) in por_componentes(a[:,x0:x1],m,4):
            frames.append(reducir(rgb,mm,f))
    else:
        for (s,e) in segs[nombre]:
            sub=a[:,max(0,s-1):e+2]
            m=mascara(sub,h=='fuego')
            if h=='fuego' and nombre not in ('fuego_anillo','fuego_vortice'): m=ndimage.binary_fill_holes(m)
            ys=np.where(m.any(axis=1))[0]
            sub=sub[ys[0]:ys[-1]+1];m=m[ys[0]:ys[-1]+1]
            frames.append((reducir(sub,m,f),ys[-1]))
        # alinear base para anclas inferiores
        base=max(b for _,b in frames)
        frames2=[]
        for fr,b in frames:
            if ancla=='abajo':
                extra=(base-b)//f
                fr=np.pad(fr,((0,extra),(0,0),(0,0)))
            frames2.append(fr)
        frames=frames2
    W=max(fr.shape[1] for fr in frames)+2
    H=max(fr.shape[0] for fr in frames)+2
    hoja=np.zeros((H,W*len(frames),4),np.uint8)
    for i,fr in enumerate(frames):
        h_,w_=fr.shape[:2]
        ox=i*W+(W-w_)//2
        oy=H-1-h_ if ancla=='abajo' else (H-h_)//2
        hoja[oy:oy+h_,ox:ox+w_]=fr
    Image.fromarray(hoja).save(OUT+nombre+'.png')
    return nombre,len(frames),W,H

info={}
for n in REG:
    ancla='abajo' if n in ('fuego_pilar','fuego_llama','fuego_impacto','viento_impacto','fuego_destello','viento_vortice') else 'centro'
    nm,k,W,H=construir(n,ancla,2 if n=='viento_vortice' else 4)
    info[nm]={'frames':k,'w':W,'h':H}
    print(nm,k,W,H)
json.dump(info,open(OUT+'info.json','w'),indent=1)
