# Mezclador de poses (artefacto «Mezclador de poses»)

Fuente del artefacto https://claude.ai/artifact/PyogfFyjnryxxLcRBFbDoh (área A, recursos visuales).
Copia de trabajo también en la carpeta del proyecto `belatross/mezclador/`.

- `app.html`: la página (Mezclar, Recortar partes, Mis poses, Asociar piezas).
- `data_embebida.js`: hoja del héroe (filas 4-11), recortes automáticos y atlas de armas. Se regenera con
  `gen.py`/`seg.py` desde `produccion_anim/ORIGINAL/heroe_poses.png` (no se modifica).
- `asociar.js` + `creador_render.js`: pestaña «Asociar piezas».
- `construir.py`: `python3 -I construir.py` → `index.html` (no va en git: se genera).
- El artefacto sirve además, sin cambios, los archivos del Creador de NPC final: `heroe_poses.png`,
  `vestuario/vestuario.json` y `vestuario/<capa>.png` (hojas de Lomi, no se tocan), y
  `colocar_creador.json` = copia de lo que Lomi colocó a mano en el Creador (su db `colocar/<capa>`, 17/12).

## Asociar piezas (17/12/2026)
Pedido de Lomi: en vez de colocar cada pieza a mano, coloca UNA pieza de referencia por capa en cada
fotograma del héroe y el resto se coloca solo por su centro.

- Por capa y fotograma Lomi elige la pieza de referencia y la mueve, la gira y le elige el dibujo
  (pose de su hoja, «Duplicar el otro», «Espejo»); en capas cortadas (brazos, pies, pecho…) cada lado por separado.
  Arrastrar mueve, la rueda o Q/E giran. «Copiar a los fotogramas con la misma pose» repite lo de este fotograma.
- Centro de una pieza = centroide de sus píxeles (alfa > 40) tal y como se pinta en ese fotograma, después del giro.
  Cada pieza se desplaza lo justo para que su centro (de cada lado si las dos están partidas) caiga en el de la
  referencia; el giro es el mismo porque los ajustes del fotograma valen para toda la capa.
- «Como en la hoja» desactiva el centrado (todas las piezas con el mismo desplazamiento que la referencia).
- «Respetar las piezas que colocaste a mano»: las piezas con algo en `colocar/<capa>` del Creador
  (`ajustes`, `ajustes_b`, `giros`, `giros_b`, `fuente`, `fuente_b`) en esa pose no se centran.
- Se guarda en el dispositivo y en la db del artefacto: `asociar/<capa>` = `{ref:{f:pieza}, refDef, fot:{f:[…7]},
  fuente:{f:[lado1,lado2]}, modo, mano, t}`.

### Metadatos («Metadatos para el juego (JSON)»)
```
{"formato":"belatross-asociar","version":1,"capas":{"<capa>":{
  "modo":"centro","respeta_a_mano":true,
  "asociar_ref":{"<f>":pieza},
  "asociar_fotograma":{"<f>":[dxA,dyA,dxB,dyB,partir,giroA,giroB]},
  "asociar_fuente":{"<f>":[[pose,otro,espejo]|null, [pose,otro,espejo]|null]},
  "centrar_fotograma":{"<f>":{"<pieza>":[dxA,dyA,dxB,dyB]}}}}}
```
Cómo se aplica sobre `vestuario.json` (igual que `trozosBase`/`trozos` del Creador, ver `creador_render.js`):
1. `asociar_fotograma[f]` se suma a `ajustes_fotograma[f]` y `encaje_fotograma[f]` (mismo formato).
2. `asociar_fuente[f]` va antes que `fuente_fotograma[f]` (la `fuente` de la pieza sigue mandando).
3. Después, a cada trozo de la pieza se le suma `centrar_fotograma[f][pieza]` (A = entera o lado 1, B = lado 2).

El Creador de NPC final y el juego (`scripts/vestuario.gd`) aún no leen estas claves: hay que añadirlo al pasarlo
(Creador: área A; juego: área B).

`creador_render.js` es copia del pintado del Creador (`tools/creador_npc_final/index.html`, PR #22) con solo esos
dos cambios; si cambia allí, hay que volver a copiarlo.
