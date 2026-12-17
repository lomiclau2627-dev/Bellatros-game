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

## Pendiente
Algunos fotogramas de la patada (golpe2_2) y capas de «Sobre encima» con bufanda siguen algo sueltos.
