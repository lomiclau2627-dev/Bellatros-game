"""Fondo vivo de Meditar en BUCLE PERFECTO (recurso visual, área A).

Reproduce fuera del juego las mismas capas del fondo vivo (tools/preparar_fondo_meditar.py +
scripts/fondo_meditar.gd, que no se tocan) pero con TODOS los movimientos periódicos sobre un mismo ciclo
de DURACION segundos: cada oscilación da un número entero de vueltas, la niebla se funde consigo misma,
la estrella fugaz y las luciérnagas tienen horario fijo. El fotograma N es exactamente el 0 => sin salto.

Entrada: assets/ui/meditacion_hd.png, assets/ui/meditacion_aura.png, assets/ui/meditacion_capas.json
Salida: el .ogv y el .json en assets/meditar/fondo_bucle/ (lo que usa el juego); GIF, WebM y primer
fotograma en produccion_meditar/ (con .gdignore, no se exportan). Con --fotogramas, además PNG numerados:
  fondo_meditar_bucle.gif     GIF permanente en bucle (ancho GIF_ANCHO)
  fondo_meditar_bucle.ogv     vídeo Theora a resolución completa (1376x768) para Godot (VideoStreamPlayer, loop)
  fondo_meditar_bucle.webm    el mismo bucle en VP9 (web/otros usos)
  assets/ui/meditacion_bucle/f000.png...  fotogramas PNG (688x384, 256 colores) que reproduce FondoMeditar
                              (escalados a 1376x768); mitad de resolución para no disparar memoria ni tamaño
  fondo_meditar_bucle.json    metadatos (id, fotogramas, fps, duración, tamaño, archivos)
Uso: python3 tools/fondo_meditar_bucle.py [--rapido]   (--rapido: solo GIF, para probar)
"""
import json
import math
import os
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image, ImageDraw

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROD = os.path.join(RAIZ, "produccion_meditar")  # con .gdignore: revisión, no entra en el juego
UI = os.path.join(RAIZ, "assets", "ui")
OUT = os.path.join(RAIZ, "assets", "meditar", "fondo_bucle")
ID = "UI-MED-FONDO-01"

DURACION = 10.0  # segundos del ciclo
FPS = 12
N = int(DURACION * FPS)  # 120 fotogramas
GIF_ANCHO = 640
W0 = 2 * math.pi / DURACION  # pulsación base: cualquier sin(k*W0*t) con k entero cierra el bucle

rng = np.random.default_rng(20261214)


def onda(k, t, fase=0.0):
    return math.sin(k * W0 * t + fase)


# ---------------------------------------------------------------- datos
datos = json.load(open(os.path.join(UI, "meditacion_capas.json")))
BASE = np.asarray(Image.open(os.path.join(UI, "meditacion_hd.png")).convert("RGB"), np.float32) / 255.0
H, W = BASE.shape[:2]
AURA = np.asarray(Image.open(os.path.join(UI, "meditacion_aura.png")).convert("RGBA"), np.float32) / 255.0
AX, AY, AW, AH = datos["aura"]

# máscaras fijas del shader base (meditacion.gdshader con escala_px 3.3, suelo 0.74, cielo 0.42)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
uvy = yy / H


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


HIERBA = smooth(0.74, 1.0, uvy[:, 0])  # por fila
LUM = BASE @ np.array([0.3, 0.59, 0.11], np.float32)
ES_CIELO = 1.0 - smooth(0.42 - 0.08, 0.42 + 0.04, uvy)
ESTRELLA_PX = smooth(0.32, 0.6, LUM) * ES_CIELO
# una fase y una velocidad por estrella (celdas de 6.6 px, como el shader); velocidades enteras 2..6
cel = (yy // 6.6) * 1000 + (xx // 6.6)
hashf = np.modf(np.sin(cel * 12.9898 + 78.233) * 43758.5453)[0]
hashf = np.abs(hashf)
FASE_PX = hashf * 2 * math.pi
K_PX = 2 + np.floor(np.abs(np.modf(np.sin(cel * 7.31 + 3.1) * 24634.63)[0]) * 5)  # 2..6
MASCARA_ESTRELLAS = ESTRELLA_PX > 0.001
ys_e, xs_e = np.nonzero(MASCARA_ESTRELLAS)


def capa_base(t):
    # hierba: desplazamiento horizontal por fila y columna (olas), muestreo lineal en x
    img = BASE.copy()
    filas = np.nonzero(HIERBA > 0)[0]
    px = 1.0  # en píxeles de la imagen
    for y in filas:
        h = HIERBA[y]
        ux = xx[y] / W
        d = (np.sin(3 * W0 * t + ux * 24.0 + (y / H) * 9.0) * h * 1.6 * 3.3
             + np.sin(1 * W0 * t + ux * 6.0) * h * 0.9 * 3.3) * px
        src = np.clip(xx[y] - d, 0, W - 1.001)  # uv.x += d -> muestra a la derecha; signo indiferente
        i0 = src.astype(np.int32)
        f = (src - i0)[:, None]
        img[y] = BASE[y, i0] * (1 - f) + BASE[y, i0 + 1] * f
    # estrellas del cielo: cada una parpadea a su ritmo
    parp = 0.55 + 0.45 * np.sin(K_PX[ys_e, xs_e] * W0 * t + FASE_PX[ys_e, xs_e])
    e = ESTRELLA_PX[ys_e, xs_e]
    img[ys_e, xs_e] *= (1 + e * (0.55 + parp * 0.9 - 1))[:, None]
    # la noche respira
    img *= 0.94 + 0.06 * onda(1, t)
    return img


# ---------------------------------------------------------------- niebla (bucle por fundido de dos pasadas)
def ruido_tileable(w, h, escalas=(8, 16, 32), semilla=3):
    r = np.random.default_rng(semilla)
    acc = np.zeros((h, w), np.float32)
    amp, total = 1.0, 0.0
    for s in escalas:
        g = r.random((s * h // w + 1, s)).astype(np.float32)
        im = Image.fromarray((g * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
        # hacerlo cíclico en x mezclando con su desplazamiento
        a = np.asarray(im, np.float32) / 255.0
        acc += a * amp
        total += amp
        amp *= 0.55
    acc /= total
    # tileable en x: fundido de extremos
    k = w // 4
    rampa = np.linspace(0, 1, k, dtype=np.float32)
    acc[:, :k] = acc[:, :k] * rampa + acc[:, -k:] * (1 - rampa)
    acc = acc[:, :w - k]
    return acc


NIEBLA_Y, NIEBLA_H = 470, 230
RUIDO1 = ruido_tileable(1600, 160, semilla=3)
RUIDO2 = ruido_tileable(1600, 160, semilla=7)
BANDA = (smooth(0.0, 0.45, np.linspace(0, 1, NIEBLA_H)) * (1 - smooth(0.65, 1.0, np.linspace(0, 1, NIEBLA_H)))).astype(np.float32)
COLOR_NIEBLA = np.array([0.45, 0.65, 0.75], np.float32)


def muestra_ruido(r, desplaz, escx, escy, offy=0.0):
    hr, wr = r.shape
    xs = (np.arange(W) / W * escx * wr / 1.4 + desplaz * wr) % wr
    ys = ((np.arange(NIEBLA_H) / NIEBLA_H * escy + offy) * hr * 0.6) % hr
    xi = xs.astype(int)
    yi = ys.astype(int)
    return r[yi][:, xi]


def ruido_niebla(t):
    # desplazamiento lineal (0.012 / 0.02 uv por s) que se funde con la pasada anterior => cíclico
    u = t / DURACION
    def n_en(tt):
        n1 = muestra_ruido(RUIDO1, tt * 0.012, 1.4, 0.8)
        n2 = muestra_ruido(RUIDO2, -tt * 0.02, 2.3, 1.3, 0.37)
        return n1 * 0.6 + n2 * 0.4
    return n_en(t) * (1 - u) + n_en(t - DURACION) * u


def capa_niebla(img, t):
    n = ruido_niebla(t)
    a = smooth(0.35, 0.8, n) * BANDA[:, None] * 0.16 * (0.85 + 0.15 * onda(1, t))
    sub = img[NIEBLA_Y:NIEBLA_Y + NIEBLA_H]
    sub[:] = sub * (1 - a[..., None]) + COLOR_NIEBLA * a[..., None]


# ---------------------------------------------------------------- aura (aditiva)
TINTE_AURA = np.array([0.55, 0.8, 1.0], np.float32)


def capa_aura(img, t):
    r, g, b = AURA[..., 0], AURA[..., 1], AURA[..., 2]
    fase = r - t / DURACION  # una vuelta exacta por ciclo
    b1 = (0.5 + 0.5 * np.cos(2 * np.pi * fase)) ** 10
    b2 = (0.5 + 0.5 * np.cos(2 * np.pi * (fase + 0.5))) ** 16 * 0.6
    banda = b1 + b2
    pulso = 0.78 + 0.22 * onda(2, t)
    a = np.clip(g * (0.12 + 0.9 * banda) * pulso + b * (0.08 + 0.5 * banda) * pulso, 0, 1)
    c = TINTE_AURA + (1 - TINTE_AURA) * (g * banda * 0.6)[..., None]
    img[AY:AY + AH, AX:AX + AW] += c * a[..., None]


# ---------------------------------------------------------------- utilidades de dibujo aditivo
def brillo_tex(tam):
    """Como VFX.brillo(): radial 1 -> 0.35 (al 35%) -> 0."""
    r = np.hypot(*np.mgrid[-1:1:tam * 1j, -1:1:tam * 1j])
    return np.interp(r, [0, 0.35, 1.0], [1, 0.35, 0], right=0).astype(np.float32)


def suma_sprite(img, cx, cy, lado, color, alfa):
    lado = max(2, int(round(lado)))
    s = brillo_tex(lado)
    x0, y0 = int(round(cx - lado / 2)), int(round(cy - lado / 2))
    x1, y1 = x0 + lado, y0 + lado
    sx0, sy0 = max(0, -x0), max(0, -y0)
    x0c, y0c, x1c, y1c = max(0, x0), max(0, y0), min(W, x1), min(H, y1)
    if x1c <= x0c or y1c <= y0c:
        return
    s = s[sy0:sy0 + (y1c - y0c), sx0:sx0 + (x1c - x0c)]
    img[y0c:y1c, x0c:x1c] += np.asarray(color, np.float32) * (s * alfa)[..., None]


def suma_linea(img, p0, p1, color, alfa, ancho=1.2, c0=None):
    """Línea antialias aditiva; si c0 se da, el alfa va de c0 (en p0) a alfa (en p1)."""
    x0, y0 = p0
    x1, y1 = p1
    xa, xb = int(max(0, min(x0, x1) - 3)), int(min(W, max(x0, x1) + 4))
    ya, yb = int(max(0, min(y0, y1) - 3)), int(min(H, max(y0, y1) + 4))
    if xb <= xa or yb <= ya:
        return
    gy, gx = np.mgrid[ya:yb, xa:xb].astype(np.float32)
    dx, dy = x1 - x0, y1 - y0
    l2 = dx * dx + dy * dy + 1e-6
    u = np.clip(((gx - x0) * dx + (gy - y0) * dy) / l2, 0, 1)
    d = np.hypot(gx - (x0 + u * dx), gy - (y0 + u * dy))
    cob = np.clip(ancho / 2 + 0.5 - d, 0, 1)
    al = alfa if c0 is None else c0 + (alfa - c0) * u
    img[ya:yb, xa:xb] += np.asarray(color, np.float32) * (cob * al)[..., None]


# ---------------------------------------------------------------- destellos de las estrellas brillantes
ESTRELLAS = [(e[0], e[1], e[2], rng.random() * 2 * math.pi, int(rng.integers(3, 9))) for e in datos["estrellas"]]
COL_EST = (0.85, 0.92, 1.0)


def capa_destellos(img, t):
    for x, y, b, fase, k in ESTRELLAS:
        tit = 0.5 + 0.5 * onda(k, t, fase)  # titileo: k vueltas por ciclo
        flash = max(0.0, onda(1, t, fase * 1.7)) ** 24  # un destello por ciclo, cada una en su momento
        a = (0.12 + 0.25 * tit + 0.8 * flash) * b
        largo = (3.0 + 3.0 * tit + 11.0 * flash) * (0.7 + b * 0.5)
        suma_sprite(img, x, y, largo * 1.2, COL_EST, a * 0.6)
        suma_linea(img, (x - largo, y), (x + largo, y), COL_EST, a * 0.7)
        suma_linea(img, (x, y - largo), (x, y + largo), COL_EST, a * 0.7)


# ---------------------------------------------------------------- estrella fugaz (horario fijo dentro del ciclo)
FUGACES = [  # (inicio s, duración s, desde, ángulo rad, distancia px)
    (2.2, 0.9, (190, 60), 0.42, 330),
    (7.4, 0.9, (520, 110), 0.33, 280),
]


def capa_fugaz(img, t):
    for t0, dur, desde, ang, dist in FUGACES:
        p = (t - t0) / dur
        if not 0 <= p < 1:
            continue
        d = np.array([math.cos(ang), math.sin(ang)]) * dist
        cabeza = np.array(desde) + d * p
        vida = math.sin(p * math.pi)
        cola = d / np.linalg.norm(d) * 70 * vida
        suma_linea(img, tuple(cabeza - cola), tuple(cabeza), (0.95, 0.98, 1.0), 0.9 * vida, 1.6, c0=0.0)
        suma_sprite(img, cabeza[0], cabeza[1], 12, (0.9, 0.95, 1.0), vida)


# ---------------------------------------------------------------- luciérnagas (cada una vive un divisor del ciclo)
LUCI = []
for i in range(16):
    vidas = int(rng.choice([2, 2, 1]))  # nace 1 o 2 veces por ciclo
    LUCI.append(dict(
        vidas=vidas, desfase=rng.random(),
        pos=[(690 + rng.uniform(-690, 690), 600 + rng.uniform(-90, 90)) for _ in range(vidas)],
        vel=[(rng.uniform(-1, 1) * rng.uniform(4, 14), rng.uniform(-1, 1) * rng.uniform(4, 14)) for _ in range(vidas)],
        esc=[rng.uniform(0.06, 0.13) for _ in range(vidas)],
    ))
COL_LUCI = (0.8, 1.0, 0.65)


def capa_luciernagas(img, t):
    for l in LUCI:
        ciclo = DURACION / l["vidas"]
        u = (t / ciclo + l["desfase"])
        j = int(u) % l["vidas"]
        p = u % 1.0
        edad = p * ciclo
        x0, y0 = l["pos"][j]
        vx, vy = l["vel"][j]
        x = x0 + vx * edad
        y = y0 + vy * edad - 0.5 * 6 * edad * edad / 2  # gravedad -6 suave
        a = 0.9 * (1 - abs(p - 0.5) * 2)
        suma_sprite(img, x, y, 64 * l["esc"][j] * 2.2, COL_LUCI, a)


# ---------------------------------------------------------------- hierba de primer plano (alfa normal)
BRIZNAS = []
x = -10.0
while x < W + 10:
    borde = abs(x / W - 0.5) * 2
    alto = rng.uniform(20, 46) * (0.45 + (1.6 - 0.45) * borde * borde)
    BRIZNAS.append((x, alto, rng.uniform(3, 6), rng.random() * 2 * math.pi, rng.random()))
    x += rng.uniform(5, 11) * (1.8 + (0.8 - 1.8) * borde)
SS = 3  # superposición para antialias
FRANJA = 80  # alto de la franja inferior que ocupa la hierba


def capa_hierba(img, t):
    lienzo = Image.new("RGBA", (W * SS, FRANJA * SS), (0, 0, 0, 0))
    dr = ImageDraw.Draw(lienzo)
    y_pie = FRANJA + 2
    for xb, alto, w, fase, tono in BRIZNAS:
        racha = 0.5 + 0.5 * math.sin(1 * W0 * t - xb * 0.006)
        curva = (0.18 + 0.5 * racha) * alto * 0.5 + onda(3, t, fase) * alto * 0.06
        pie = np.array([xb, y_pie])
        medio = pie + np.array([curva * 0.35, -alto * 0.55])
        punta = pie + np.array([curva, -alto])
        c0, c1 = np.array([0.012, 0.035, 0.045]), np.array([0.03, 0.08, 0.09])
        c = c0 + (c1 - c0) * tono
        poli = [pie - (w, 0), medio - (w * 0.45, 0), punta, medio + (w * 0.45, 0), pie + (w, 0)]
        dr.polygon([(float(px * SS), float(py * SS)) for px, py in poli], fill=tuple(int(v * 255) for v in c) + (255,))
    capa = np.asarray(lienzo.resize((W, FRANJA), Image.BOX), np.float32) / 255.0
    sub = img[H - FRANJA:]
    a = capa[..., 3:4]
    sub[:] = sub * (1 - a) + capa[..., :3] * a
    # brillo de la punta (línea clara fina), aditivo y tenue
    for xb, alto, w, fase, tono in BRIZNAS[::2]:
        racha = 0.5 + 0.5 * math.sin(1 * W0 * t - xb * 0.006)
        curva = (0.18 + 0.5 * racha) * alto * 0.5 + onda(3, t, fase) * alto * 0.06
        pie = np.array([xb, H + 2.0])
        medio = pie + np.array([curva * 0.35, -alto * 0.55])
        punta = pie + np.array([curva, -alto])
        suma_linea(img, tuple(medio), tuple(punta), (0.25, 0.5, 0.5), 0.35 * tono, 0.8)


# ---------------------------------------------------------------- fotograma completo
def fotograma(i):
    t = i / FPS
    img = capa_base(t)
    capa_niebla(img, t)
    capa_aura(img, t)
    capa_destellos(img, t)
    capa_fugaz(img, t)
    capa_luciernagas(img, t)
    capa_hierba(img, t)
    return (np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)


def main():
    rapido = "--rapido" in sys.argv
    os.makedirs(OUT, exist_ok=True)
    tmp = tempfile.mkdtemp(prefix="fondo_bucle_")
    for i in range(N):
        Image.fromarray(fotograma(i)).save(os.path.join(tmp, "f%03d.png" % i))
        if i % 20 == 0:
            print("fotograma", i, "/", N, flush=True)
    # comprobación de bucle: el fotograma N (t = DURACION) debe ser igual al 0
    dif = np.abs(fotograma(N).astype(int) - np.asarray(Image.open(os.path.join(tmp, "f000.png"))).astype(int))
    print("diferencia fotograma N vs 0: max", dif.max(), "media", round(float(dif.mean()), 4))
    patron = os.path.join(tmp, "f%03d.png")
    gif = os.path.join(PROD, "fondo_meditar_bucle.gif")
    alto_gif = int(round(GIF_ANCHO * H / W / 2)) * 2
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-framerate", str(FPS), "-i", patron, "-vf",
                    f"scale={GIF_ANCHO}:{alto_gif}:flags=lanczos,split[a][b];[a]palettegen=max_colors=256:stats_mode=full[p];"
                    "[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle",
                    "-loop", "0", gif], check=True)
    archivos = {}
    if "--fotogramas" in sys.argv:  # opcional: el juego usa el .ogv; los PNG pesan ~20 MB en el pck
        marcos = os.path.join(UI, "meditacion_bucle")
        os.makedirs(marcos, exist_ok=True)
        for f in os.listdir(marcos):
          if f.endswith(".png"):
              os.remove(os.path.join(marcos, f))
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-framerate", str(FPS), "-i", patron, "-vf",
                      f"scale={W // 2}:{H // 2}:flags=lanczos,split[a][b];[a]palettegen=max_colors=256:stats_mode=full[p];"
                      "[b][p]paletteuse=dither=bayer:bayer_scale=4", "-start_number", "0",
                      os.path.join(marcos, "f%03d.png")], check=True)
        archivos["fotogramas"] = "res://assets/ui/meditacion_bucle/f000.png ... f%03d.png" % (N - 1)
    archivos["gif"] = "produccion_meditar/fondo_meditar_bucle.gif (fuera del juego)"
    if not rapido:
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-framerate", str(FPS), "-i", patron, "-c:v", "libtheora",
                        "-q:v", "8", "-pix_fmt", "yuv420p", os.path.join(OUT, "fondo_meditar_bucle.ogv")], check=True)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-framerate", str(FPS), "-i", patron, "-c:v", "libvpx-vp9",
                        "-b:v", "0", "-crf", "28", "-pix_fmt", "yuv420p", "-row-mt", "1",
                        os.path.join(PROD, "fondo_meditar_bucle.webm")], check=True)
        archivos["ogv"] = "res://assets/meditar/fondo_bucle/fondo_meditar_bucle.ogv"
        archivos["webm"] = "produccion_meditar/fondo_meditar_bucle.webm (fuera del juego)"
        Image.open(os.path.join(tmp, "f000.png")).save(os.path.join(PROD, "fondo_meditar_bucle_f000.png"))
        archivos["primer_fotograma"] = "produccion_meditar/fondo_meditar_bucle_f000.png (fuera del juego)"
    meta = {
        "id": ID,
        "nombre": "Fondo vivo de Meditar en bucle",
        "tipo": "fondo_animado",
        "uso": "fondo de la pantalla de Meditar (árbol de habilidades y núcleos)",
        "fotogramas": N, "fps": FPS, "duracion_s": DURACION, "bucle": True,
        "bucle_perfecto": "el fotograma siguiente al último es el primero; todos los movimientos cierran el ciclo",
        "tamano": [W, H], "tamano_fotogramas": [W // 2, H // 2], "tamano_gif": [GIF_ANCHO, alto_gif],
        "capas_incluidas": ["base (luz que respira, hierba que se mece, estrellas que titilan)", "niebla", "aura",
                            "destellos", "2 estrellas fugaces (s 2.2 y 7.4)", "luciernagas", "hierba delantera"],
        "tinte_aura": [0.55, 0.8, 1.0],
        "velo": "no incluido: el sistema lo pone encima (ColorRect) como ahora",
        "archivos": archivos,
        "origen": "tools/fondo_meditar_bucle.py a partir de assets/ui/meditacion_hd.png (imagen de Lomi, sin modificar)",
        "estado": "aprobada",  # Lomi 14/12
    }
    with open(os.path.join(OUT, "fondo_meditar_bucle.json"), "w") as f:
        json.dump(meta, f, ensure_ascii=False, indent=1)
    print(json.dumps(meta["archivos"]), "tmp", tmp)


if __name__ == "__main__":
    main()
