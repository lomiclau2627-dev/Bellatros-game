# Piloto ESP-03 · Corte horizontal · espada corta (una mano) · versión 3

Estado: **validada, pendiente de tu aprobación**. Hasta que la apruebes no entra en la partida.

## Qué cambia respecto a la versión anterior
- Solo se usan poses desde la **fila 5** de tu hoja; las 4 primeras filas no se usan para nada.
- **Poses de cuerpo nuevas**, editadas píxel a píxel sobre tu guardia de combate (celda 98, la de los combos): se borra el brazo delantero y se redibuja por partes (hombro → codo → puño) con el grosor, el contorno de 1 px y los 6 tonos de tu personaje. Cabeza, torso, piernas y brazo trasero son tuyos, sin tocar (el validador lo comprueba píxel a píxel).
- 7 poses nuevas: preparación, armado (2), tajo, brazo extendido, seguimiento y recuperación. En el armado el tronco se inclina 1 px hacia atrás y en el impacto 1 px hacia delante (filas desplazadas, sin reescalar).
- El pelo, los ojos y la piel del juego siguen también a las poses nuevas.

## Datos
- 16 fotogramas a 24 fps = 0.667 s. Lienzo 128 × 96 (la espada sale de la celda de 72).
- Ventana de impacto: fotogramas [7, 8, 9]. Se puede encadenar desde el 13.
- Desplazamiento real: 10 px en los fotogramas 6-8 (el dibujo no mueve al personaje).
- Izquierda: la misma hoja volteada; la hitbox se voltea con ella.

| f | tipo | cuerpo | espada | estela | | avance px |
|---|---|---|---|---|---|---|
| 0 | clave | celda 98 de Lomi | ángulo 62° |  |  |  |
| 1 | clave | nueva 1000 | ángulo 128° | sí |  |  |
| 2 | clave | nueva 1001 | plano 150° |  |  |  |
| 3 | clave | nueva 1002 | plano 170° |  |  |  |
| 4 | intermedio | nueva 1002 | plano 174.0° |  |  |  |
| 5 | clave | nueva 1002 | plano 178° |  |  |  |
| 6 | clave | nueva 1003 | plano 88° | sí |  | 3 |
| 7 | clave | nueva 1004 | plano 8° | sí | IMPACTO | 5 |
| 8 | clave | nueva 1004 | plano -6° | sí | IMPACTO | 2 |
| 9 | clave | nueva 1004 | plano -16° |  | IMPACTO |  |
| 10 | clave | nueva 1005 | plano -42° | sí |  |  |
| 11 | intermedio | nueva 1005 | plano -50.0° |  |  |  |
| 12 | clave | nueva 1005 | plano -58° |  |  |  |
| 13 | clave | nueva 1006 | ángulo 72° |  |  |  |
| 14 | intermedio | nueva 1006 | ángulo 72° |  |  |  |
| 15 | clave | celda 98 de Lomi | ángulo 62° |  |  |  |

## Pruebas hechas
- Validador: 25/25 (informe_validacion.md), incluida «poses nuevas: cuerpo de Lomi intacto fuera del brazo y anatomía dentro de rango». En el primer intento detectó un salto de la espada de 35 px entre la preparación y el armado; se corrigió el ángulo y pasó.
- probar_sistema.py: el validador detecta 10 tipos de error inyectados (también una pose de las 4 primeras filas y una cabeza retocada).
- Godot 4.5 (prueba_espadas.tscn): 16/16 fotogramas a los dos lados, capa de espada, pelo y ojos sincronizados; en partida real golpea en el fotograma 7 una sola vez, avanza 10,7 px (declarado 10) y vuelve a quieto. Las pruebas de golpes, juego, pelo, NPC y fluidez siguen pasando.

## Qué decides
- **Aprobar**: paso ESP-03 al juego y sigo con ESP-01, 02, 04, 05 y 06 con este mismo método.
- **Cambios**: dime qué (pose, ritmo, estela, espada...) y lo rehago.
