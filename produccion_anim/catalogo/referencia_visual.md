# Referencia visual del personaje base (Belatross)

Generada por `tools/anim/auditar.py` a partir de `assets/sprites/heroe_poses.png` (hoja maestra del juego).
Imagen: `referencia_anatomica.png`. Datos medidos: `anatomia.json`.

## Formato
- Celda **72 × 72 px** (comprobado: ninguna figura cruza las líneas de 72; con 36 o 48 sí se cortan).
- Hoja de 12 × 12 celdas (864 × 864). Pies apoyados en **y = 69**, eje del cuerpo en **x ≈ 36**.
- Transparencia binaria (alfa 0 o 255), sin semitransparencias ni antialias.
- Vista lateral, mirando a la **derecha**. La izquierda se obtiene volteando en horizontal (el diseño es simétrico: desnudo, sin accesorios).

## Proporciones (pose estática #0)
- Alto total **43 px**, ancho 24 px.
- Cabeza **14 × 15 px** → el cuerpo mide **3.07 cabezas** (chibi).
- Poses de pie de la hoja: alto entre 32 y 49 px (mediana 42.0); ancho de cabeza entre 7 y 35 px (mediana 16.0).
- Contorno de 1 px en el color `#16141e`; ~29 % de los píxeles de la figura son contorno.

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
