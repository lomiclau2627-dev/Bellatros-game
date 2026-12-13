# Piloto ESP-03 · Corte horizontal · espada corta (una mano)

Estado: **validada, pendiente de tu aprobación**. Hasta que la apruebes no entra en la partida.

## Qué es
- 16 fotogramas a 24 fps = 0.667 s, sin bucle. Lienzo 128 × 96 (la espada sale de la celda de 72); pies en (64, 93).
- Cuerpo: tus celdas de la hoja maestra sin tocar (31 guardia, 41 brazo atrás, 42 barrido, 43 brazo extendido, 45 guardia alta). Solo se añade la espada y las estelas.
- Espada: dibujada por el sistema con el contorno y el grosor de píxel del personaje (no había sprites de armas).
- Corte en plano horizontal visto de lado: la hoja va atrás, viene hacia la cámara (se acorta y deja estela) y corta delante.
- Ventana de impacto: fotogramas [6, 7, 8]. Se puede encadenar desde el 12.
- Desplazamiento real (el personaje avanza en el escenario): 10 px en los fotogramas 5-7. El dibujo no mueve al personaje.
- Izquierda: la misma hoja volteada (personaje y espada simétricos); la hitbox se voltea con ella.

| f | tipo | celda | espada | estela | | avance px |
|---|---|---|---|---|---|---|
| 0 | clave | 31 | ángulo 55° |  |  |  |
| 1 | clave | 41 | ángulo 122° | sí |  |  |
| 2 | clave | 41 | plano 158° |  |  |  |
| 3 | intermedio | 41 | plano 168.0° |  |  |  |
| 4 | clave | 41 | plano 178° |  |  |  |
| 5 | clave | 42 | plano 68° | sí |  | 3 |
| 6 | clave | 43 | plano 8° | sí | IMPACTO | 5 |
| 7 | clave | 43 | plano -6° | sí | IMPACTO | 2 |
| 8 | intermedio | 43 | plano -11.0° |  | IMPACTO |  |
| 9 | clave | 43 | plano -16° |  |  |  |
| 10 | intermedio | 43 | plano -27.0° |  |  |  |
| 11 | clave | 43 | plano -38° |  |  |  |
| 12 | clave | 45 | ángulo 80° |  |  |  |
| 13 | intermedio | 45 | ángulo 74.0° |  |  |  |
| 14 | clave | 45 | ángulo 68° |  |  |  |
| 15 | clave | 31 | ángulo 55° |  |  |  |

## Pruebas hechas
- Validador: 24/24 (informe_validacion.md). El primer intento falló: la espada saltaba 56 px entre la guardia y la anticipación; se añadió una pose con estela y pasó.
- El validador detecta errores inyectados (alfa, colores, cuerpo retocado, fotograma vacío, tamaño, PNG roto, arma fuera de la mano, impacto mal escrito): probar_sistema.py.
- Godot 4.5 (prueba_espadas.tscn): reproduce los 16 fotogramas a los dos lados con la capa de la espada sincronizada; en partida real el héroe golpea en el fotograma 6 una sola vez, avanza 10,7 px (declarado 10) y vuelve a quieto, mirando a derecha e izquierda. Las pruebas de golpes, juego, pelo, NPC y fluidez siguen pasando.
- Familia: con la misma receta el sistema produjo y validó también una espada larga (JSON) y una katana dada como PNG, sin tocar nada más.

## Para dos manos (siguiente)
Reutilizable: tiempos, ventanas, desplazamientos y las poses 31/43/45 (los dos puños quedan cerca en 44 y 42). Hace falta: agarre con dos puños y largo hasta 44 px. ESP-05 (estocada) a dos manos pedirá poses nuevas.

## Qué decides
- **Aprobar**: paso ESP-03 a APPROVED y sigo con ESP-01, 02, 04, 05 y 06 con este mismo estándar.
- **Cambios**: dime qué (ritmo, más estela, otra pose de anticipación, forma de la espada...) y lo rehago.
