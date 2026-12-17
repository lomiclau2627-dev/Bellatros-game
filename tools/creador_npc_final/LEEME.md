# Creador de NPC final (artefacto «Belatross · Creador de NPC final»)

Fuente del artefacto https://claude.ai/artifact/GsjU4DS5pXBfC8oMTnaeXR . Las hojas PNG de Lomi
(`vestuario/*.png`, `heroe_poses.png`, `ojos.png`) están en el artefacto y en `E:\CLAUDE\belatross_demo\vestuario`;
no van aquí y **no se modifican**.

## Ajustes por pieza (16/12/2026)
El encaje se corrige solo con metadatos en `vestuario.json`:

- `capas.<capa>.ajustes[pieza][pose]`: `[dx, dy]` mueve esa pieza en esa pose maestra;
  `[pose_buena, dx, dy]` usa el dibujo de la pieza en otra pose bien colocada (con el desplazamiento
  entre las anclas de cabeza). Lo aplica `capaDe()` en `index.html`, después de `sustitutas`.
  Hoy: 31 piezas de pelo, casco y detalle de cara que Lomi dibujó movidas en algunas poses
  (quedaban por encima de la cabeza al correr, en guardia o en técnica).
- `fotogramas_brazos` / `fotogramas_brazos_b`: 39 fotogramas cambiados a la pose maestra que mejor
  encaja con los brazos del héroe (antes los guantes flotaban lejos de las manos en guardia, puñetazo y técnica).
- `anclas.correcciones` (antiguo) no se usa: probado, empeora el encaje.

Scripts de medida en `ajuste/` (Python, numpy/scipy/PIL; `CREADOR=<carpeta con las hojas>`):
`cabeza_por_pose.py pelo casco cabeza cara`, `cabeza_sustituir.py`, `brazos_por_fotograma.py brazos`.
Comparan, en el espacio del héroe, la cobertura de la coronilla/cara frente a «Quieto» y, en los brazos,
la silueta de la referencia de cada pose maestra con la del héroe (chamfer).

## Colocar piezas a mano (17/12/2026)
Botón «Colocar piezas» bajo el escenario: Lomi elige la pieza y el fotograma y la mueve 1 px con flechas,
teclado o arrastrando (vista x1,6, contorno naranja). En capas cortadas (brazos, pies, pecho...) mueve
el lado izquierdo o el derecho por separado. Dos alcances:
- «Esta pieza (su pose)» → `ajustes` / `ajustes_b` (segunda mitad) de esa pieza y pose maestra.
- «Toda la capa, solo este fotograma» → `ajustes_fotograma[f] = [dxA,dyA,dxB,dyB(,1 = partir por el centro)]`.
Si la pose no tiene línea de corte, se parte por el centro de la figura de referencia.
Se guarda en el navegador y en la base de datos del artefacto (`colocar/<capa>`), que pisa lo de
`vestuario.json` al cargar. Para pasarlo al juego: leer `colocar/*` (db_list) y copiarlo a `vestuario.json`.

## Girar piezas y Patada (17/12/2026)
- «Colocar piezas» también gira (⟲ ⟳ de 1° y 5°, teclas Q/E): `giros[pieza][pose]` y `giros_b` (grados),
  y en un fotograma los índices 5 y 6 de `ajustes_fotograma`. Centro del giro = centro del cuerpo de
  referencia de la hoja en esa pose (o de su mitad), igual para todas las piezas. Vecino más próximo.
- Las claves por pose son ahora la pose del CUERPO (antes de sustituir): arreglar una pose sustituida
  (p. ej. 17 → 19 en pantalones) ya no mueve los fotogramas que usan la 19 de verdad. Lo guardado antes
  con la pose sustituta sigue valiendo y se copia a la nueva clave al tocarlo.
- `encaje_fotograma` (por capa, mismo formato que `ajustes_fotograma`) = ajuste calculado por Claude, que
  «Colocar piezas» no toca y se suma a lo de Lomi. Patada: f80/f123 cuerpo inclinado −12° (IoU con el
  héroe, `ajuste/global.py`, `ajuste/aplicar_patada.py`); brazos de f80/f123 de la pose 7 (tumbado) a la
  9 (patada) con cada mano en su sitio, y en f124 la mano de atrás bajada 7 px.
- Pantalón con `corte: {lineas: {}}`: entero como siempre, pero en «Colocar piezas» se puede mover o girar
  una pierna sola (pierna levantada de la patada, que falta en muchas piezas de la hoja).
- El juego (scripts/vestuario.gd) aún no lee giros ni `encaje_fotograma`: hay que añadirlo al pasarlo.

## Elegir el dibujo de cada brazo (17/12/2026)
En «Colocar piezas», fila «Dibujo»: miniaturas de la pieza en cada pose de la hoja (con el cuerpo de
referencia en tenue). Con «Entera» cambia los dos lados; con un lado, solo ese. «Duplicar el otro brazo»
copia el otro lado reflejado por el eje del cuerpo; «Espejo» lo voltea en su sitio. Un brazo escondido en
ese fotograma aparece al ponerle dibujo.
- `fuente[pieza][pose]` (entera o lado 1), `fuente_b` (lado 2) = [pose de la hoja, otro 0/1, espejo 0/1].
- `fuente_fotograma[f]` = [lado1, lado2] para toda la capa en ese fotograma (lo de la pieza manda).
- El juego aún no lo lee (igual que los giros).

## Ratón (17/12/2026)
En «Colocar piezas»: pinchar una pieza en el escenario la elige (en capas cortadas, el lado pinchado;
el pantalón, entero), arrastrar la mueve (movimientos en cola, sin saltos) y la rueda la gira 1° (5° con
Mayúsculas). Detección por píxel en `piezaEn` (la pieza elegida primero, luego de arriba abajo).

## Fin de «Colocar piezas» (17/12/2026, 17:10)
Lomi pidió quitar el modo: lo que colocó (db del artefacto, docs colocar/brazos v569 y colocar/casco v34)
está copiado en `vestuario.json` (ajustes, ajustes_b, giros, giros_b, fuente, fuente_b), con el mismo
resultado píxel a píxel. El botón está oculto y la página ya no lee la db ni el navegador: lo que manda es
`vestuario.json`. La asociación de piezas por centro se hará en el Mezclador de poses.
Ojos: como en el juego (Personaje.SHADER_OJOS), el color solo tiñe el iris y el blanco del ojo queda blanco.

## Pendiente
Mangas largas en la patada (la hoja no tiene brazos abiertos en cruz): las gira Lomi a mano.
Capas de «Sobre encima» con bufanda.
