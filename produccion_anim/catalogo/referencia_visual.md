# Referencia visual del personaje base (Belatross)

Generada por `tools/anim/auditar.py` a partir de `assets/sprites/heroe_poses.png` (hoja maestra del juego).
Imagen: `referencia_anatomica.png`. Datos medidos: `anatomia.json`.

## Formato
- Celda **72 × 72 px** (comprobado: ninguna figura cruza las líneas de 72; con 36 o 48 sí se cortan).
- Hoja de 12 × 12 celdas (864 × 864). Celda con pies hacia **y ≈ 66-69** (la 2.ª hoja apoya en 66), eje del cuerpo en **x ≈ 36**.
- Transparencia binaria (alfa 0 o 255), sin semitransparencias ni antialias.
- Vista lateral, mirando a la **derecha**. La izquierda se obtiene volteando en horizontal (el diseño es simétrico: desnudo, sin accesorios).

Solo se usan las poses desde la fila 5 de la hoja (celda 48 en adelante): las 4 primeras filas no se usan (Lomi, 13/12).

## Proporciones (pose de pie #48)
- Alto total **44 px**, ancho 25 px.
- Cabeza **14 × 17 px** → el cuerpo mide **3.14 cabezas** (chibi).
- Poses de pie de la hoja: alto entre 32 y 49 px (mediana 41.0); ancho de cabeza entre 7 y 35 px (mediana 17.0).
- Contorno de 1 px en el color `#16141e`; ~17 % de los píxeles de la figura son contorno.

## Paleta (6 tonos)
| papel | color |
|---|---|
| luz | `#f5f5fb` |
| medio | `#c8c8ce` |
| sombra | `#96969c` |
| sombra_honda | `#5f5f65` |
| linea | `#28282e` |
| contorno | `#16141e` |

El cuerpo es gris claro para que el juego cambie el tono de piel con un shader (`personaje.gd`, SHADER_DESTELLO):
cualquier tono nuevo en el cuerpo rompería ese recoloreado. Por eso **las armas van en otra capa** y el cuerpo
solo usa estos 6 colores.

## Reglas para producir
1. El cuerpo sale siempre de una celda existente de la hoja (o de una copia adaptada que pase el validador).
2. Nada de escalar ni rotar el cuerpo: cambia la silueta y el grosor de los píxeles.
3. El arma se dibuja con 1 px de contorno `#16141e` y tonos de la misma familia (acero) más un mango.
4. La mano que empuña tapa la empuñadura: el arma se recorta bajo el puño.
5. Las poses nuevas (IA o a mano) pasan por cuantización a esta paleta y por el validador antes de usarse.
