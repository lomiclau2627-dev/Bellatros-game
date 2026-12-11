"""Prepara los recursos del Meditar a partir de las referencias de Lomi (no las modifica).

Entrada (referencias/meditar/, originales intactos):
  nucleos_hoja.png         2048x512 RGBA: 6 versiones del núcleo (celdas de ~341 px).
  estrellas_movimiento.png 1408x704 RGBA: 8 poses de una estrella en órbita (colocación libre).
Salida (assets/meditar/):
  nucleo_base.png     celda 0 de la hoja de núcleos, recortada y centrada (diseño base del núcleo mágico).
  estrella_poses.png  las 8 poses en una tira, cada una centrada en el punto brillante de la estrella,
                      en orden de órbita: abajo, abajo-izq, izq, arriba-izq, arriba (detrás), arriba-der, der, abajo-der.

Análisis (11/12):
- Las 6 celdas del núcleo no son una animación: no hay un giro que lleve de una a otra (mejor giro = 0°)
  y forman dos familias de redibujos (0,1,5 y 2,3,4) con saltos grandes entre ellas. La 0 es la que más
  se parece a la composición de referencia, así que es el diseño base.
- Las estrellas tienen alfa real y halo azul semitransparente: se separan limpias asignando cada píxel a la
  estrella más cercana (los restos ajenos tienen alfa <= 2/255). Las 8 poses son la misma estrella en 8
  puntos de la órbita (la del arriba es pequeña y tenue porque pasa por detrás).
Uso: python3 tools/preparar_meditar.py
"""
import json
import os

import numpy as np
from PIL import Image
from scipy import ndimage

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REF = os.path.join(RAIZ, "referencias", "meditar")
OUT = os.path.join(RAIZ, "assets", "meditar")
# Centro aproximado de cada pose en la hoja original -> posición en la órbita (0 = abajo, sentido horario).
ORDEN = [(177, 282), (442, 241), (776, 194), (1158, 111), (175, 430), (596, 454), (984, 521), (1315, 603)]


def nucleo() -> None:
    """Celda 0 recortada en círculo. El halo blanco de la hoja se corta en el borde de la celda y se mezcla
    con el de la vecina, así que se recorta con un borde suave justo fuera del cuerpo del orbe; el halo
    lo pone el juego (color según el grado)."""
    hoja = Image.open(os.path.join(REF, "nucleos_hoja.png")).convert("RGBA")
    celda = np.array(hoja.crop((0, 0, 341, 512))).astype(np.float32)
    cx, cy, r_in, r_out = 170.0, 255.5, 162.0, 170.0
    yy, xx = np.mgrid[0:512, 0:341]
    d = np.hypot(xx - cx, yy - cy)
    f = np.clip((r_out - d) / (r_out - r_in), 0, 1)
    celda[..., 3] *= f * f * (3 - 2 * f)
    lado = 2 * int(r_out) + 2
    x0, y0 = int(cx) - lado // 2, int(cy) - lado // 2
    out = Image.fromarray(celda.round().astype(np.uint8)).crop((x0, y0, x0 + lado, y0 + lado))
    out.save(os.path.join(OUT, "nucleo_base.png"))
    print("nucleo_base.png", out.size)


def estrellas() -> None:
    im = np.array(Image.open(os.path.join(REF, "estrellas_movimiento.png")).convert("RGBA"))
    a = im[..., 3]
    lab, n = ndimage.label(a > 8)
    tam = ndimage.sum(np.ones_like(a), lab, range(1, n + 1))
    semillas = np.zeros_like(lab)
    grandes = [i + 1 for i, s in enumerate(tam) if s > 2000]
    assert len(grandes) == 8, len(grandes)
    for k, i in enumerate(grandes):
        semillas[lab == i] = k + 1
    _, (iy, ix) = ndimage.distance_transform_edt(semillas == 0, return_indices=True)
    dueno = semillas[iy, ix]
    dueno[a == 0] = 0
    poses = []
    for k in range(1, 9):
        m = dueno == k
        ys, xs = np.nonzero(m)
        lum = im[..., :3].mean(-1) * (a / 255.0) * m
        pico = np.where(lum > lum.max() * 0.85, lum, 0)
        py, px = np.nonzero(pico)
        w = pico[py, px]
        poses.append({"k": k, "cx": (px * w).sum() / w.sum(), "cy": (py * w).sum() / w.sum(), "m": m})
    # ordenar según ORDEN (pose más cercana a cada centro aproximado)
    orden = [min(poses, key=lambda p: (p["cx"] - x) ** 2 + (p["cy"] - y) ** 2) for x, y in ORDEN]
    assert len({p["k"] for p in orden}) == 8
    # tamaño de celda común: el mayor alcance desde el centro de la estrella (descartando motas sueltas)
    alcance = 0
    for p in orden:
        ys, xs = np.nonzero(p["m"] & (a > 6))
        alcance = max(alcance, int(np.ceil(max(abs(xs - p["cx"]).max(), abs(ys - p["cy"]).max()))))
    lado = 2 * (alcance + 2)
    tira = Image.new("RGBA", (lado * 8, lado), (0, 0, 0, 0))
    datos = []
    for i, p in enumerate(orden):
        limpia = im.copy()
        limpia[~p["m"]] = 0
        x0, y0 = int(round(p["cx"])) - lado // 2, int(round(p["cy"])) - lado // 2
        recorte = Image.fromarray(limpia).crop((x0, y0, x0 + lado, y0 + lado))
        tira.paste(recorte, (i * lado, 0))
        datos.append({"pose": i, "origen": [round(p["cx"], 1), round(p["cy"], 1)]})
    tira.save(os.path.join(OUT, "estrella_poses.png"))
    print("estrella_poses.png", tira.size, "celda", lado)
    print(json.dumps(datos))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    nucleo()
    estrellas()
