"""Estrellas del árbol de habilidades como constelaciones (recurso visual, área A).

Diseño propio y distinto de las estrellas de los núcleos (assets/meditar/estrella_poses.png: destello de 4 puntas
con estela en media luna y mucho detalle). Aquí: un punto de luz REDONDO, pequeño, con halo suave y un anillo fino;
sin puntas, sin estela, sin chispas. Pensadas para verse a 1x en un mapa de constelación.

Son claras (casi blancas): el sistema puede teñirlas con modulate (p. ej. color del elemento).
Salida (assets/meditar/constelacion/):
  estrellas_constelacion.png    hoja: celdas de CELDA px; una fila por animación, una columna por fotograma
  hilos_constelacion.png        tira para unir estrellas (2 filas: apagado, encendido), repetible en horizontal
  estrellas_constelacion.json   id, celdas, animaciones (fila, fotogramas, fps, bucle), ancla
  produccion_meditar/vista_previa_x4.png  muestra ampliada sobre fondo oscuro (solo para revisar; no la usa el juego)
Uso: python3 tools/estrellas_constelacion.py
"""
import json
import math
import os

import numpy as np
from PIL import Image, ImageDraw

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(RAIZ, "assets", "meditar", "constelacion")
ID = "UI-MED-CONST-01"
CELDA = 32
SS = 8  # superposición para dibujar suave y reducir
FOTOGRAMAS = 6

BLANCO = np.array([0.93, 0.96, 1.0])
GRIS = np.array([0.55, 0.6, 0.7])


def lienzo():
    n = CELDA * SS
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    c = (n - 1) / 2
    return np.hypot(xx - c, yy - c) / SS  # distancia al centro en px finales


D = lienzo()


def disco(r):
    return np.clip(r - D + 0.5, 0, 1)


def anillo(r, grosor):
    return np.clip(grosor / 2 + 0.5 - np.abs(D - r), 0, 1)


def halo(sigma):
    return np.exp(-(D / sigma) ** 2)


def celda(capas):
    """capas: lista de (alfa_array, color, intensidad). Mezcla 'sobre' y reduce a CELDA."""
    rgb = np.zeros(D.shape + (3,), np.float32)
    a = np.zeros(D.shape, np.float32)
    for al, col, k in capas:
        al = np.clip(al * k, 0, 1)
        rgb = rgb * (1 - al[..., None]) + np.asarray(col, np.float32) * al[..., None]
        a = a + al * (1 - a)
    img = np.dstack([rgb, a])
    im = Image.fromarray((np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")
    return im.resize((CELDA, CELDA), Image.BOX)


def estado(nombre, f, mayor, escala=1.0):
    """Un fotograma (f de 0..FOTOGRAMAS-1) de un estado. mayor = nodo importante (raíz/hito): algo más grande."""
    s = (1.35 if mayor else 1.0) * escala
    u = f / FOTOGRAMAS
    ciclo = 0.5 - 0.5 * math.cos(2 * math.pi * u)  # 0 -> 1 -> 0, cierra el bucle
    if nombre == "bloqueada":  # apagada: punto gris tenue y anillo hueco
        capas = [(anillo(4.2 * s, 0.9), GRIS, 0.55), (disco(1.4 * s), GRIS, 0.75)]
        if mayor:
            capas.insert(0, (anillo(6.6 * s, 0.7), GRIS, 0.3))
        return capas
    if nombre == "disponible":  # se puede desbloquear: el halo late despacio
        capas = [(halo(4.5 * s), BLANCO, 0.18 + 0.22 * ciclo),
                 (anillo((4.0 + 0.8 * ciclo) * s, 0.9), BLANCO, 0.5 + 0.3 * ciclo),
                 (disco(1.7 * s), BLANCO, 0.9)]
        if mayor:
            capas.insert(1, (anillo(6.6 * s, 0.7), BLANCO, 0.3 + 0.2 * ciclo))
        return capas
    if nombre == "desbloqueada":  # encendida: luz plena que titila suave
        capas = [(halo((5.0 + 0.7 * ciclo) * s), BLANCO, 0.45 + 0.15 * ciclo),
                 (anillo(4.6 * s, 0.8), BLANCO, 0.45),
                 (halo(2.4 * s), BLANCO, 0.85),
                 (disco((2.1 + 0.25 * ciclo) * s), BLANCO, 1.0)]
        if mayor:
            capas.insert(1, (anillo(6.8 * s, 0.7), BLANCO, 0.4 + 0.15 * ciclo))
        return capas
    if nombre == "desbloquear":  # transición de disponible a desbloqueada: onda de luz que se abre (sin bucle)
        p = f / (FOTOGRAMAS - 1)
        r_onda = (3.0 + 10.0 * p) * s
        capas = [(halo((3.5 + 3.0 * (1 - p)) * s), BLANCO, 0.9 * (1 - p) + 0.45 * p),
                 (anillo(r_onda, 1.4 * (1 - p) + 0.5), BLANCO, 0.9 * (1 - p)),
                 (anillo(4.6 * s, 0.8), BLANCO, 0.45 * p),
                 (halo(2.4 * s), BLANCO, 0.85),
                 (disco((2.1 + 1.2 * (1 - p)) * s), BLANCO, 1.0)]
        return capas
    raise ValueError(nombre)


ANIMS = [  # (nombre, fotogramas, fps, bucle)
    ("bloqueada", 1, 1, True),
    ("disponible", FOTOGRAMAS, 6, True),
    ("desbloqueada", FOTOGRAMAS, 5, True),
    ("desbloquear", FOTOGRAMAS, 14, False),
]


def hilos():
    """Tira 32x8 repetible en x: fila 0 hilo apagado (punteado tenue), fila 1 hilo encendido (línea con brillo)."""
    w, h = 32, 8
    im = Image.new("RGBA", (w * SS, h * 2 * SS), (0, 0, 0, 0))
    yy = (np.arange(h * SS) + 0.5) / SS - h / 2
    perfil_on = np.clip(0.35 - np.abs(yy) + 0.5, 0, 1) * 0.7 + np.exp(-(yy / 1.5) ** 2) * 0.18
    perfil_off = np.clip(0.6 - np.abs(yy) + 0.5, 0, 1) * 0.45
    arr = np.zeros((h * 2 * SS, w * SS, 4), np.float32)
    xs = (np.arange(w * SS) + 0.5) / SS
    puntos = ((xs % 8) < 4).astype(np.float32)  # trazos de 4 px cada 8 px (32 = 4 periodos: repetible)
    arr[:h * SS, :, :3] = GRIS
    arr[:h * SS, :, 3] = perfil_off[:, None] * puntos[None, :]
    arr[h * SS:, :, :3] = BLANCO
    arr[h * SS:, :, 3] = np.clip(perfil_on, 0, 1)[:, None]
    im = Image.fromarray((arr * 255 + 0.5).astype(np.uint8), "RGBA").resize((w, h * 2), Image.BOX)
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    filas = []
    for mayor in (False, True):
        for nombre, nf, fps, bucle in ANIMS:
            filas.append((nombre + ("_mayor" if mayor else ""), nombre, nf, fps, bucle, mayor))
    hoja = Image.new("RGBA", (CELDA * FOTOGRAMAS, CELDA * len(filas)), (0, 0, 0, 0))
    anims = {}
    for fila, (clave, nombre, nf, fps, bucle, mayor) in enumerate(filas):
        for f in range(nf):
            hoja.paste(celda(estado(nombre, f, mayor)), (f * CELDA, fila * CELDA))
        anims[clave] = {"fila": fila, "fotogramas": nf, "fps": fps, "bucle": bucle,
                        "duracion_s": round(nf / fps, 3)}
    hoja.save(os.path.join(OUT, "estrellas_constelacion.png"))
    hil = hilos()
    hil.save(os.path.join(OUT, "hilos_constelacion.png"))

    meta = {
        "id": ID,
        "nombre": "Estrellas del árbol de habilidades (constelaciones)",
        "tipo": "spritesheet_ui",
        "uso": "nodos del árbol de habilidades de Meditar dibujado como constelaciones",
        "png": "res://assets/meditar/constelacion/estrellas_constelacion.png",
        "celda": [CELDA, CELDA], "columnas": FOTOGRAMAS, "filas": len(filas),
        "ancla": [CELDA // 2, CELDA // 2],
        "animaciones": anims,
        "notas": {
            "bloqueada": "habilidad aún no alcanzable",
            "disponible": "se puede desbloquear ahora (halo que late)",
            "desbloqueada": "habilidad conseguida (luz plena que titila)",
            "desbloquear": "transición de un solo uso al desbloquear; al acabar pasar a 'desbloqueada'",
            "_mayor": "misma serie algo más grande con anillo exterior: nodos raíz o hitos de etapa",
            "tinte": "las estrellas son casi blancas: se pueden teñir con modulate (color del elemento o del núcleo)",
            "diferencia_con_nucleos": "sin puntas, sin estela ni chispas; redondas, pequeñas y con poco detalle",
        },
        "hilos": {
            "png": "res://assets/meditar/constelacion/hilos_constelacion.png",
            "tamano": [32, 16], "filas": {"apagado": 0, "encendido": 1}, "alto_fila": 8,
            "repetible": "horizontal (texture_repeat); estirar a lo largo entre dos estrellas, centro en y=4",
        },
        "origen": "tools/estrellas_constelacion.py (diseño nuevo, no deriva de ninguna hoja)",
        "estado": "aprobada",  # Lomi 14/12
    }
    with open(os.path.join(OUT, "estrellas_constelacion.json"), "w") as f:
        json.dump(meta, f, ensure_ascii=False, indent=1)
    vista_previa(hoja, hil, filas)
    estrella_suelta()
    print("hoja", hoja.size, "filas", len(filas))


def estrella_suelta(lado=128):
    """PNG cuadrado y centrado de la estrella encendida, a más resolución, para dibujarla grande
    (ruta que lee el sistema: res://assets/meditar/estrella_constelacion.png)."""
    global D, CELDA
    guarda = (D, CELDA)
    CELDA = lado
    D = lienzo() * (32 / lado)  # misma forma que la celda de 32 px, con más píxeles
    im = celda(estado("desbloqueada", 0, False))
    D, CELDA = guarda
    im.save(os.path.join(RAIZ, "assets", "meditar", "estrella_constelacion.png"))


def vista_previa(hoja, hil, filas):
    """Hoja x4 sobre fondo noche + una constelación de ejemplo a 1x y 2x + comparación con estrella de núcleo."""
    from PIL import ImageFont
    esc = 4
    ancho = hoja.width * esc + 200
    alto = hoja.height * esc + 340
    im = Image.new("RGBA", (ancho, alto), (8, 11, 22, 255))
    dr = ImageDraw.Draw(im)
    grande = hoja.resize((hoja.width * esc, hoja.height * esc), Image.NEAREST)
    im.alpha_composite(grande, (200, 10))
    for fila, (clave, *_r) in enumerate(filas):
        dr.text((8, 10 + fila * CELDA * esc + CELDA * esc // 2 - 6), clave, fill=(200, 210, 230, 255))
    # constelación de ejemplo a 2x
    y0 = hoja.height * esc + 30
    dr.text((8, y0), "ejemplo de constelacion (x2)", fill=(200, 210, 230, 255))
    nodos = [(40, 120, "desbloqueada_mayor"), (110, 70, "desbloqueada"), (190, 100, "desbloqueada"),
             (250, 40, "disponible"), (260, 140, "disponible"), (340, 90, "bloqueada"), (330, 180, "bloqueada")]
    enlaces = [(0, 1, 1), (1, 2, 1), (2, 3, 1), (2, 4, 1), (3, 5, 0), (4, 6, 0)]
    ej = Image.new("RGBA", (400, 220), (0, 0, 0, 0))
    for a, b, on in enlaces:
        xa, ya = nodos[a][:2]
        xb, yb = nodos[b][:2]
        largo = int(math.hypot(xb - xa, yb - ya))
        tira = Image.new("RGBA", (largo, 8))
        fila_h = hil.crop((0, on * 8, 32, on * 8 + 8))
        for x in range(0, largo, 32):
            tira.paste(fila_h, (x, 0))
        tira = tira.rotate(-math.degrees(math.atan2(yb - ya, xb - xa)), expand=True, resample=Image.BICUBIC)
        cx, cy = (xa + xb) / 2, (ya + yb) / 2
        ej.alpha_composite(tira, (int(cx - tira.width / 2), int(cy - tira.height / 2)))
    idx = {c[0]: i for i, c in enumerate(filas)}
    for x, y, clave in nodos:
        fr = 2 if "desbloqueada" in clave or "disponible" in clave else 0
        c = hoja.crop((fr * CELDA, idx[clave] * CELDA, (fr + 1) * CELDA, (idx[clave] + 1) * CELDA))
        ej.alpha_composite(c, (x - CELDA // 2, y - CELDA // 2))
    ej2 = ej.resize((800, 440), Image.LANCZOS)
    im2 = Image.new("RGBA", (max(ancho, 1000), alto + 320), (8, 11, 22, 255))
    im2.alpha_composite(im, (0, 0))
    im2.alpha_composite(ej2, (10, y0 + 20))
    nucleo = os.path.join(RAIZ, "assets", "meditar", "estrella_poses.png")
    if os.path.exists(nucleo):
        n = Image.open(nucleo).convert("RGBA")
        celda_n = n.crop((0, 0, n.width // 8, n.height)).resize((160, 160), Image.LANCZOS)
        d2 = ImageDraw.Draw(im2)
        d2.text((830, y0), "nucleos (no usar aqui)", fill=(200, 210, 230, 255))
        im2.alpha_composite(celda_n, (830, y0 + 30))
        d2.text((830, y0 + 220), "arbol (x4)", fill=(200, 210, 230, 255))
        s = hoja.crop((2 * CELDA, 2 * CELDA, 3 * CELDA, 3 * CELDA)).resize((128, 128), Image.NEAREST)
        im2.alpha_composite(s, (846, y0 + 240))
    im2.convert("RGB").save(os.path.join(RAIZ, "produccion_meditar", "vista_previa_x4.png"))


if __name__ == "__main__":
    main()
