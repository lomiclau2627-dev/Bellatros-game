"""Capa de ojos coloreables para el héroe, alineada con assets/sprites/heroe_poses.png (celdas 72x72).
El diseño base de Lomi solo marca el ojo con su contorno; esta capa pinta el iris dentro de él, en
grises (medio y sombra) para que el juego y el Creador lo tiñan con el color de ojos elegido.
El iris se coloca respecto al centro de la cabeza, con el mismo desplazamiento que en la pose quieta
(celda 0), y solo sobre píxeles de piel, para no tapar nunca el contorno.

Uso: python3 tools/ojos_propios.py  ->  assets/sprites/ojos.png
"""
import os, sys
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pelos_propios import cabeza, C, R, MEDIO, SOMBRA, LUZ

# Iris en la celda 0: (x, y, gris). Debajo del arco del párpado.
IRIS_0 = [(36, 36, LUZ), (37, 36, MEDIO), (37, 37, MEDIO), (38, 37, SOMBRA)]


def es_piel(p):
    if p[3] > 0 and tuple(p[:3]) == (255, 185, 0):  # el píxel de ojo que Lomi pintó en la pose quieta
        return True
    return p[3] > 0 and int(p[:3].max()) - int(p[:3].min()) < 40 and p[0] >= 190


def main():
    hoja = np.array(Image.open(os.path.join(R, 'assets/sprites/heroe_poses.png')).convert('RGBA'))
    filas, cols = hoja.shape[0] // C, hoja.shape[1] // C
    cx0, cy0, _ = cabeza(hoja[0:C, 0:C])
    b0x, b0y = int(round(cx0)), int(round(cy0))
    offs = [(x - b0x, y - b0y, g) for x, y, g in IRIS_0]
    c0 = hoja[0:C, 0:C]
    plantilla = [((x - b0x, y - b0y), bool(c0[y, x, 3] > 0 and c0[y, x, :3].max() < 60))
                 for y in range(33, 39) for x in range(33, 41)]
    capa = np.zeros_like(hoja)
    for i in range(filas * cols):
        fy, fx = divmod(i, cols)
        celda = hoja[fy * C:(fy + 1) * C, fx * C:(fx + 1) * C]
        c = cabeza(celda)
        if c is None:
            continue
        bx, by = int(round(c[0])), int(round(c[1]))
        # Ajuste fino: se busca cerca el arco del párpado, igual que en la pose quieta.
        mejor = (-1, 0, 0)
        for ay in range(-4, 5):
            for ax in range(-4, 5):
                n = 0
                for (px, py), oscuro in plantilla:
                    x, y = bx + px + ax, by + py + ay
                    if 0 <= x < C and 0 <= y < C:
                        n += (celda[y, x, 3] > 0 and celda[y, x, :3].max() < 60) == oscuro
                n -= 0.15 * (abs(ax) + abs(ay))
                if n > mejor[0]:
                    mejor = (n, ax, ay)
        if mejor[0] < len(plantilla) * 0.75:
            mejor = (0, 0, 0)
        for dx, dy, g in offs:
            x, y = int(round(bx + dx + mejor[1])), int(round(by + dy + mejor[2]))
            if 0 <= x < C and 0 <= y < C and es_piel(celda[y, x]):
                capa[fy * C + y, fx * C + x] = g
    Image.fromarray(capa).save(os.path.join(R, 'assets/sprites/ojos.png'), optimize=True)


if __name__ == '__main__':
    main()
