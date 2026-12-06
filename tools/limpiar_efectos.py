# Limpia las 13 hojas de efectos de Lomi (fondo blanco y rótulos fuera, tamaño del juego) y calcula los recuadros de cada efecto.
# Salida en /tmp/fx/out; luego se juntan en assets/efectos/todos_efectos.png (4 columnas de 300x224).
import os,json
import numpy as np
from PIL import Image
from scipy import ndimage
D='/mnt/project-files/uploads/hearth/'
full={f[:8]:f for f in os.listdir(D)}
EL=[('fuego','100c0fb8','Fuego'),('agua','6b5a8e51','Agua'),('viento','05b7cf89','Viento'),('rayo','a40f2c92','Rayo'),('curacion','b92c4cf1','Curación'),('sonido','300a1aff','Sonido'),('metal','1a069a6c','Metal'),('vapor','088404a1','Vapor'),('magma','9a243559','Magma'),('gravedad','0a434247','Gravedad'),('hielo','732d8793','Hielo'),('oscuridad','924573a5','Oscuridad'),('cosmico','170df067','Cósmico')]
OUT='/tmp/fx/out/'
F=4
def mask(a,fuego=False):
    a=a.astype(int);d=255-a.min(axis=2);ch=a.max(axis=2)-a.min(axis=2)
    m=(d>=24)|(ch>=16)
    if fuego: m=(ch>=40)|(d>=90)
    lab,n=ndimage.label(m);s=ndimage.sum(m,lab,range(1,n+1))
    return np.isin(lab,[i+1 for i,v in enumerate(s) if v>=10])
def quitar_texto(a,m):
    ai=a.astype(int);ch=ai.max(axis=2)-ai.min(axis=2)
    cand=m&(ch<35)&(ai.max(axis=2)<170)
    glab,gn=ndimage.label(cand)
    dd=ndimage.binary_dilation(cand,structure=np.ones((3,11)))
    lab,n=ndimage.label(dd)
    for i,sl in enumerate(ndimage.find_objects(lab)):
        h=sl[0].stop-sl[0].start;w=sl[1].stop-sl[1].start
        if h>30 or w<14: continue
        ids=np.unique(glab[sl][(lab[sl]==i+1)&cand[sl]]);ids=ids[ids>0]
        if len(ids)<3: continue
        y0=max(0,sl[0].start-2);x0=max(0,sl[1].start-2);y1=sl[0].stop+2;x1=sl[1].stop+2
        zona=m[y0:y1,x0:x1]
        zona&=~((ch[y0:y1,x0:x1]<45))
    lab2,n2=ndimage.label(m);s2=ndimage.sum(m,lab2,range(1,n2+1))
    return np.isin(lab2,[i+1 for i,v in enumerate(s2) if v>=10])
def reducir(rgb,m):
    h,w=m.shape;H,W=h//F,w//F
    r=rgb[:H*F,:W*F].reshape(H,F,W,F,3).transpose(0,2,1,3,4).reshape(H,W,F*F,3).astype(float)
    mm=m[:H*F,:W*F].reshape(H,F,W,F).transpose(0,2,1,3).reshape(H,W,F*F)
    r[~mm]=np.nan
    with np.errstate(all='ignore'):
        import warnings;warnings.simplefilter('ignore')
        med=np.nanmedian(r,axis=2)
    cov=mm.mean(axis=2)
    out=np.zeros((H,W,4),np.uint8)
    ok=cov>=0.4
    out[ok,:3]=np.nan_to_num(med[ok]).astype(np.uint8);out[ok,3]=255
    return out
def cortar_cajas(al):
    lab,n=ndimage.label(ndimage.binary_dilation(al,iterations=2))
    cajas=[]
    for k,sl in enumerate(ndimage.find_objects(lab)):
        sub=al[sl]&(lab[sl]==k+1)
        if sub.sum()<12: continue
        # partir por columnas vacías (fotogramas juntos en una fila)
        col=sub.any(axis=0);trozos=[];st=None
        for x,c in enumerate(list(col)+[False]):
            if c and st is None: st=x
            if not c and st is not None: trozos.append((st,x));st=None
        for a,b in trozos:
            t=sub[:,a:b]
            if t.sum()<6: continue
            ys=np.where(t.any(axis=1))[0]
            cajas.append([int(sl[1].start+a),int(sl[0].start+ys[0]),int(b-a),int(ys[-1]-ys[0]+1)])
    return cajas
info={}
for el,i,nombre in EL:
    a=np.array(Image.open(D+full[i]).convert('RGB'))
    m=mask(a,el=='fuego')
    m=quitar_texto(a,m)
    if el=='fuego': m=ndimage.binary_fill_holes(m)
    o=reducir(a,m)
    Image.fromarray(o).save(OUT+el+'.png',optimize=True)
    al=o[...,3]>0
    cajas=cortar_cajas(al)
    info[el]={'nombre':nombre,'cajas':cajas,'tam':o.shape[:2]}
    print(el,o.shape[:2],len(cajas),os.path.getsize(OUT+el+'.png')//1000,'KB')
json.dump(info,open(OUT+'cajas.json','w'))
