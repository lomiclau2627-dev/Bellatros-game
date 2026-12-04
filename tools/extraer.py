import sys, json
import numpy as np
from PIL import Image
from scipy import ndimage

U='/root/.claude/uploads/5758cf18-b63b-5d58-a2e9-f6d6768cba2c/'
HOJAS={'fuego':U+'100c0fb8-image.png','viento':U+'05b7cf89-image.png'}
# nombre: (hoja, x0,x1,y0,y1, gap mínimo)
REG={
 'fuego_llama':('fuego',0,480,20,128,6),
 'fuego_vortice':('fuego',490,790,20,128,6),
 'fuego_bola':('fuego',800,1190,10,125,6),
 'fuego_bola_loop':('fuego',0,660,180,300,4),
 'fuego_chorro':('fuego',0,580,365,432,8),
 'fuego_chorro_largo':('fuego',600,1190,340,440,200),
 'fuego_impacto':('fuego',0,740,475,600,6),
 'fuego_destello':('fuego',770,960,530,600,6),
 'fuego_pilar':('fuego',15,1000,635,868,4),
 'fuego_anillo':('fuego',995,1195,480,860,300),
 'viento_vortice':('viento',0,610,10,125,6),
 'viento_rafaga':('viento',615,1195,10,125,4),
 'viento_cinta':('viento',0,600,175,305,300),
 'viento_hojas':('viento',615,1195,180,300,6),
 'viento_cuchilla':('viento',0,610,355,480,6),
 'viento_corte':('viento',615,1195,395,450,8),
 'viento_impacto':('viento',0,655,525,650,4),
 'viento_tajo':('viento',660,1195,515,650,6),
 'viento_ciclon':('viento',0,1195,685,858,6),
}
def mascara(a):
    # distancia al blanco
    d=255-a.min(axis=2).astype(int)
    return d
res={}
for nombre,(h,x0,x1,y0,y1,gap) in REG.items():
    a=np.array(Image.open(HOJAS[h]).convert('RGB'))[y0:y1,x0:x1]
    d=mascara(a)
    m=d>40
    # quitar texto: no aplica porque las bandas excluyen etiquetas
    lab,n=ndimage.label(ndimage.binary_dilation(m,iterations=1))
    sizes=ndimage.sum(m,lab,range(1,n+1))
    keep=np.isin(lab,[i+1 for i,s in enumerate(sizes) if s>=6])
    m=m&keep
    col=m.any(axis=0)
    segs=[];start=None;vacio=0
    for x,c in enumerate(col):
        if c:
            if start is None: start=x
            last=x;vacio=0
        elif start is not None:
            vacio+=1
            if vacio>=gap: segs.append((start,last));start=None
    if start is not None: segs.append((start,last))
    segs=[s for s in segs if s[1]-s[0]>=6]
    res[nombre]=[(s[0]+x0,s[1]+x0) for s in segs]
    print(nombre,len(segs),[s[1]-s[0] for s in segs])
json.dump(res,open('tools/segs.json','w'))
