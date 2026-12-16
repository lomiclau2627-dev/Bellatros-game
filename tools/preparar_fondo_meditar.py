"""Prepara las capas del fondo vivo de Meditar a partir de la imagen de Lomi (no la modifica).

Entrada: referencias/meditar/arbol_noche.png (1376x768, persona meditando bajo el árbol de noche).
Salida (assets/ui/):
  meditacion_hd.png       la imagen tal cual (capa base; el shader hace respirar la luz y mece la hierba).
  meditacion_aura.png     capa del aura de la silueta. Canales: R = posición a lo largo del contorno (0..1),
                          G = trazo del contorno, B = resplandor. El shader hace circular la luz por R.
  meditacion_capas.json   posiciones de las estrellas brillantes del cielo (para destellos independientes),
                          rectángulo del aura y línea del suelo. Todo en píxeles de la imagen original.
Uso: python3 tools/preparar_fondo_meditar.py
"""
import json
import os
import shutil

import numpy as np
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REF = os.path.join(RAIZ, "referencias", "meditar", "arbol_noche.png")
OUT = os.path.join(RAIZ, "assets", "ui")

# Contorno de la silueta (trazado a mano sobre la imagen original, sentido horario desde la cabeza).
SILUETA = [(760, 296), (790, 296), (805, 305), (813, 325), (814, 350), (808, 366), (800, 374), (820, 390),
           (845, 402), (862, 425), (870, 460), (876, 500), (882, 540), (884, 580), (878, 608), (800, 616),
           (700, 614), (605, 606), (594, 590), (590, 565), (598, 545), (620, 532), (650, 520), (680, 505), (690, 480),
           (698, 445), (705, 420), (718, 402), (740, 392), (760, 384), (752, 370), (745, 350), (744, 325),
           (748, 306)]
MARGEN = 34  # px de resplandor alrededor del contorno


def suavizar(puntos, veces=3):
    """Chaikin: redondea las esquinas del contorno trazado a mano."""
    p = np.array(puntos, float)
    for _ in range(veces):
        q = np.roll(p, -1, axis=0)
        p = np.stack([0.75 * p + 0.25 * q, 0.25 * p + 0.75 * q], 1).reshape(-1, 2)
    return p


def aura():
    lisa = suavizar(SILUETA)
    pts = np.vstack([lisa, lisa[:1]])
    seg = np.diff(pts, axis=0)
    largo = np.hypot(seg[:, 0], seg[:, 1])
    total = largo.sum()
    muestras, ts = [], []
    acum = 0.0
    for p, s, l in zip(pts[:-1], seg, largo):
        n = max(2, int(l * 2))
        for k in range(n):
            muestras.append(p + s * k / n)
            ts.append((acum + l * k / n) / total)
        acum += l
    arbol = cKDTree(np.array(muestras))
    x0, y0 = int(pts[:, 0].min()) - MARGEN, int(pts[:, 1].min()) - MARGEN
    x1, y1 = int(pts[:, 0].max()) + MARGEN, int(pts[:, 1].max()) + MARGEN
    yy, xx = np.mgrid[y0:y1, x0:x1]
    d, idx = arbol.query(np.stack([xx.ravel(), yy.ravel()], 1))
    d = d.reshape(xx.shape)
    t = np.array(ts)[idx].reshape(xx.shape)
    trazo = np.clip(1.3 - d, 0, 1) * 0.7  # línea fina como el contorno original
    brillo = np.exp(-d / 12.0) * 0.9
    # el resplandor sale hacia fuera; dentro de la silueta se atenúa para no aclarar el cuerpo
    dentro = np.zeros(xx.shape, bool)
    from PIL import ImageDraw
    m = Image.new("L", (x1 - x0, y1 - y0), 0)
    ImageDraw.Draw(m).polygon([(x - x0, y - y0) for x, y in lisa], fill=255)
    dentro = np.array(m) > 0
    brillo[dentro] *= 0.35
    img = np.stack([t * 255, trazo * 255, brillo * 255, np.full(t.shape, 255)], -1).astype(np.uint8)
    Image.fromarray(img, "RGBA").save(os.path.join(OUT, "meditacion_aura.png"))
    return [x0, y0, x1 - x0, y1 - y0]


def estrellas(im):
    a = im.astype(int)
    lum = (a[..., 0] * 3 + a[..., 1] * 6 + a[..., 2]) / 10
    cielo = np.zeros(lum.shape, bool)
    cielo[:330] = True
    # el árbol (marrón: rojo >= azul) y su entorno no cuentan como cielo
    # (las estrellas doradas también son "marrones", pero son manchas pequeñas: solo cuentan las grandes)
    marron = (a[..., 0] >= a[..., 2]) & (lum > 30)
    lab, n = ndimage.label(marron)
    tam = ndimage.sum(marron, lab, range(1, n + 1))
    arbol = np.isin(lab, np.nonzero(tam > 800)[0] + 1)
    cielo &= ~ndimage.binary_dilation(arbol, iterations=5)
    maximo = ndimage.maximum_filter(lum, size=15)
    cand = (lum == maximo) & (lum > 120) & cielo
    ys, xs = np.nonzero(cand)
    orden = np.argsort(-lum[ys, xs])[:46]
    return [[int(xs[i]), int(ys[i]), round(float(lum[ys[i], xs[i]]) / 255, 2)] for i in orden]


def main():
    os.makedirs(OUT, exist_ok=True)
    shutil.copyfile(REF, os.path.join(OUT, "meditacion_hd.png"))
    im = np.array(Image.open(REF).convert("RGB"))
    datos = {
        "tamano": [im.shape[1], im.shape[0]],
        "aura": aura(),
        "silueta_centro": [770, 470],
        "estrellas": estrellas(im),
        "suelo": 600,  # desde aquí hacia abajo, hierba delantera
    }
    with open(os.path.join(OUT, "meditacion_capas.json"), "w") as f:
        json.dump(datos, f)
    print("aura", datos["aura"], "estrellas", len(datos["estrellas"]))


if __name__ == "__main__":
    main()
