"""Genera las recetas a dos manos (produccion_anim/recetas/ESP-0x-2M.json). Ejecutar desde la raíz del repo."""
import json
def N(ag, arma, inc=0, capa=None, desde=None, recta=None, nota=None, f=None, **kw):
    c={"base":98,"dos_manos":True,"agarre":ag,**kw}
    if inc: c["inclinar"]=inc
    k={"f":f,"cuerpo":c,"arma":arma}
    if capa: k["capa"]=capa
    if desde: k["barrido_desde"]=desde
    if recta: k["estela_recta"]=recta
    if nota: k["nota"]=nota
    return k
def keys(lst):
    return [dict(k, f=f) for f,k in lst]
G=([44,47],{"angulo":35})
comun=dict(familia="espada",empunadura="dos_manos",arma_piloto="mandoble",fps=24,_version=3,
  _poses="Espada a dos manos (Lomi, 13/12, según su hoja de referencias a lápiz). Cuerpo = guardia 98 sin sus dos brazos; los dos se redibujan por partes con las dos manos en el mango (el lejano sale de detrás del torso). Solo filas 5+.")
R={}
R["ESP-01-2M"]=dict(id="ESP-01-2M",base_id="ESP-01",accion="guardia",anim="esp2m_guardia",nombre="Guardia a dos manos",bucle=True,
 claves=keys([(0,N(*G,nota="guardia: espada al frente, las dos manos en el mango")),
  (4,N([44,48],{"angulo":31},nota="respira: baja un poco")),
  (8,N(*G,nota="vuelve"))]),fps=8,impacto=[],cancelable_desde=0,efectos=[],desplazamiento_real_px={},dano_mult=0,empuje=0)
R["ESP-03-2M"]=dict(id="ESP-03-2M",base_id="ESP-03",accion="ataque_1",anim="esp2m_corte_h",nombre="Corte horizontal a dos manos",bucle=False,
 estela_ancho=1.0,estela_extra=4.0,
 claves=keys([(0,N(*G,nota="guardia")),
  (1,N([42,42],{"angulo":110},desde={"angulo":40},nota="sube la espada")),
  (2,N([34,46],{"angulo":160},inc=-2,capa="detras",desde={"angulo":110},nota="armado: sobre el hombro de atrás")),
  (4,N([34,46],{"angulo":166},inc=-2,capa="detras",nota="carga")),
  (5,N([44,42],{"plano":130},desde={"plano":175},nota="tajo: viene hacia la cámara")),
  (6,N([46,43],{"plano":60},desde={"plano":130})),
  (7,N([47,44],{"plano":0},inc=1,desde={"plano":60},nota="impacto: brazos extendidos")),
  (8,N([47,44],{"plano":-20},inc=1,desde={"plano":10})),
  (9,N([46,45],{"plano":-50},inc=1,capa="detras",desde={"plano":-20},nota="seguimiento: la hoja se va atrás")),
  (11,N([46,45],{"plano":-70},inc=1,capa="detras")),
  (12,N([45,46],{"angulo":10},nota="recupera")),
  (14,N(*G,nota="guardia"))]),
 impacto=[6,7,8],cancelable_desde=12,desplazamiento_real_px={"5":3,"6":5,"7":3},
 efectos=[{"f":5,"tipo":"sonido_corte"},{"f":7,"tipo":"chispas_acero"}],dano_mult=1.25,empuje=90)
R["ESP-04-2M"]=dict(id="ESP-04-2M",base_id="ESP-04",accion="ataque_2",anim="esp2m_corte_v",nombre="Corte vertical a dos manos",bucle=False,
 estela_ancho=0.95,estela_extra=4.0,
 claves=keys([(0,N(*G,nota="guardia")),
  (1,N([44,40],{"angulo":80},desde={"angulo":35})),
  (2,N([42,37],{"angulo":115},inc=-1,nota="por encima de la cabeza")),
  (4,N([42,37],{"angulo":122},inc=-1,nota="carga")),
  (5,N([46,40],{"angulo":40},desde={"angulo":120},nota="baja")),
  (6,N([47,48],{"angulo":-10},inc=2,desde={"angulo":40},nota="impacto: las manos bajan")),
  (7,N([46,55],{"angulo":-15},inc=2,desde={"angulo":-10},nota="al suelo: manos a la altura de las rodillas",sep=4)),
  (9,N([46,55],{"angulo":-17},inc=2,sep=4)),
  (11,N([45,47],{"angulo":10},inc=1,nota="recupera")),
  (13,N(*G))]),
 impacto=[6,7],cancelable_desde=11,desplazamiento_real_px={"5":2,"6":4},
 efectos=[{"f":5,"tipo":"sonido_corte"},{"f":7,"tipo":"chispas_acero"}],dano_mult=1.4,empuje=60)
R["ESP-05-2M"]=dict(id="ESP-05-2M",base_id="ESP-05",accion="ataque_3",anim="esp2m_estocada",nombre="Estocada a dos manos",bucle=False,
 claves=keys([(0,N(*G,nota="guardia")),
  (2,N([31,49],{"angulo":0},inc=-3,capa="detras",nota="recoge la espada muy dentro del cuerpo, codos atrás")),
  (4,N([30,49],{"angulo":0},inc=-3,capa="detras",nota="carga")),
  (5,N([42,46],{"angulo":0},recta=16,nota="sale del cuerpo")),
  (6,N([49,44],{"angulo":0},inc=5,recta=18,nota="estocada: brazos y espada muy fuera del cuerpo")),
  (7,N([49,44],{"angulo":0},inc=5,recta=10)),
  (9,N([49,44],{"angulo":0},inc=5)),
  (10,N([45,46],{"angulo":15},nota="recupera")),
  (12,N(*G))]),
 impacto=[6,7,8],cancelable_desde=10,desplazamiento_real_px={"5":6,"6":10,"7":4},estela_recta_ancho=1,
 efectos=[{"f":5,"tipo":"sonido_corte"},{"f":7,"tipo":"chispas_acero"}],dano_mult=1.15,empuje=110)
R["ESP-06-2M"]=dict(id="ESP-06-2M",base_id="ESP-06",accion="bloqueo",anim="esp2m_bloqueo",nombre="Bloqueo a dos manos",bucle=False,
 claves=keys([(0,N(*G)),
  (2,N([46,44],{"angulo":95},desde={"angulo":35},nota="hoja vertical delante: para el golpe")),
  (7,N([46,44],{"angulo":95},nota="mantiene")),
  (8,N([45,45],{"angulo":70})),
  (10,N(*G))]),
 impacto=[2,3,4,5,6,7],cancelable_desde=8,desplazamiento_real_px={},
 efectos=[{"f":2,"tipo":"parada"}],dano_mult=0,empuje=40,
 _impacto="en el bloqueo la ventana de impacto es la de parada: no hace daño, desvía.")
for rid,r in R.items():
    r={**{k:v for k,v in comun.items() if k not in r}, **r}
    json.dump(r,open(f"produccion_anim/recetas/{rid}.json","w"),ensure_ascii=False,indent=1)
print("ok")
