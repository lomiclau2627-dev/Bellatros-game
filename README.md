# Belatross

Plataformas 2D de acción con progresión RPG, hecho con **Godot 4.5**. Esta primera entrega es un tramo de la **Llanura del Orio** con los 15 elementos del lore y la **Forja de técnicas**: el jugador describe una técnica con sus palabras y el juego la crea.

## Cómo abrirlo

1. Instala **Godot 4.5** (gratis, versión estándar, no la .NET): https://godotengine.org/download
2. Descomprime el .zip en una carpeta.
3. Abre Godot, pulsa **Importar**, elige el archivo `project.godot` de esa carpeta y pulsa **Importar y editar**.
   La primera vez tarda un poco porque importa las imágenes.
4. Pulsa ▶ (F5) para jugar. La escena principal es `escenas/juego.tscn`.

Las hojas PNG que cargues con «Mis hojas» se guardan en tu navegador o en la carpeta de usuario de Godot, no van dentro del proyecto.

## Cómo exportarlo

1. En Godot: **Editor → Gestionar plantillas de exportación → Descargar e instalar** (una vez).
2. **Proyecto → Exportar…**, elige el preajuste **Web** y pulsa **Exportar proyecto**. Sale en `build/web/` (index.html, .wasm, .pck y .js).
3. Para probarlo, sirve esa carpeta con un servidor web (por ejemplo `python3 -m http.server` dentro de `build/web`) y abre `http://localhost:8000`. Abrir el index.html con doble clic no funciona.
4. Para otras plataformas (Windows, Android…) añade un preajuste nuevo en la misma ventana de Exportar.

Desde la terminal: `godot --headless --export-release "Web" build/web/index.html`.

## Pruebas automáticas

```
godot --headless --fixed-fps 60 res://tools/prueba_juego.tscn
godot --headless --fixed-fps 60 res://tools/prueba_golpes.tscn
godot --headless --fixed-fps 60 res://tools/prueba_elementos.tscn
godot --headless --fixed-fps 60 res://tools/prueba_atributos.tscn
godot --headless --fixed-fps 60 res://tools/prueba_pelo.tscn
godot --headless --fixed-fps 60 res://tools/prueba_fluidez.tscn
godot --headless --fixed-fps 60 res://tools/prueba_npc.tscn
```

Cada una termina con `fallos=0` si todo va bien.

## Controles

| Acción | Teclado | Táctil / mando |
|---|---|---|
| Moverse | A / D o flechas | ◀ ▶ |
| Saltar | Espacio | Salto / A |
| Combo 1 (puñetazos) | J o Z | Combo / X |
| Combo 2 (patadas) | abajo + J | ▼ + Combo |
| Combo 3 (puño cargado, gancho, rodillazo) | arriba + J | ▲ + Combo |
| Técnica | K o X (+ dirección: neutro, lado, arriba, abajo) | Técnica / Y |
| Cambiar elemento | L o C | Elem. / B |
| Forja | F o Tab | Forja / Start |

## Cómo funciona la Forja

- Cada técnica es una **receta**: una combinación de piezas programadas a mano (`proyectil`, `arma_conjurada`, `zona`, `muro`) con números (potencia, cantidad, tamaño, velocidad, duración) y un efecto (quemadura, empuje, perforar).
- La IA **no escribe código**: solo traduce la descripción del jugador a una receta con salida JSON estructurada (`scripts/receta.gd`).
- El juego valida y recorta la receta, la ajusta al **nivel elemental** del jugador (si se pasa de poder, baja valores) y calcula el **coste de Maná**.
- Forjar cuesta 30 XP del elemento. Se gana XP derrotando bandidos con ese elemento.
- Sin clave de API funciona un **intérprete básico** por palabras clave, así la Forja sirve sin conexión.
- Con clave de la API de Claude (campo en la Forja), la llamada se hace con el modelo `claude-opus-5-5`. En una versión publicada la clave debe ir en un servidor propio, nunca dentro del juego.

## Editor de sprites (secuencias de animación)

Herramienta web táctil para elegir fotogramas de una hoja y montar secuencias (nombre, fps, bucle) con vista previa: https://claude.ai/artifact/ViiEJ1To5XDV12yyWugu5i

- Cada hoja guarda sus secuencias en `animaciones/<hoja>.json` (fotogramas contados de izquierda a derecha y de arriba abajo, desde 0).
- `scripts/secuencias.gd` lee esos archivos. El héroe y los bandidos usan `animaciones/heroe_poses.json`: una secuencia con el mismo nombre que una del código la sustituye.
- `Secuencias.sprite_frames(ruta)` crea un `SpriteFrames` con todas las secuencias de cualquier hoja.
- **Todos los efectos** (`assets/efectos/todos_efectos.png`): las 13 hojas de efectos de Lomi en una sola (fuego, agua, viento, rayo, curación, sonido, metal, vapor, magma, gravedad, hielo, oscuridad y cósmico). En el editor se toca un efecto para usarlo, o se recorta a mano, y cada fotograma puede llevar varias capas para mezclar efectos. Se guarda en `animaciones/todos_efectos.json` con recortes libres y el juego monta las capas al cargar.
- El editor se construye con `python3 tools/editor_sprites/construir.py`.
- Golpes del héroe: `golpeN_M` es el golpe M del combo N (1 = golpear, 2 = abajo + golpear, 3 = arriba + golpear). `tools/golpes_fluidos.py` añade a la hoja los fotogramas de barrido (120 en adelante) y escribe los 9 golpes. El daño sale en el fotograma de impacto, y el siguiente golpe se encadena en cuanto el anterior entra en su recuperación. Prueba: `godot --headless --fixed-fps 60 res://tools/prueba_golpes.tscn`.

## Estructura

- `scripts/juego.gd`: monta el nivel (fondo por capas, suelo, plataformas, luces, bandidos).
- `scripts/heroe.gd`, `scripts/enemigo.gd`, `scripts/personaje.gd`: personajes y animaciones.
- `scripts/magia.gd`: ejecuta las recetas (las 4 formas).
- `scripts/receta.gd`: piezas, límites, costes, intérprete local y esquema para la IA.
- `scripts/forja.gd`: pantalla de la Forja y llamada a la IA.
- `scripts/hud.gd`, `scripts/vfx.gd`, `scripts/datos.gd`: interfaz, efectos y guardado.
- `tools/vestir_personaje.py`: viste el cuerpo base (`assets/sprites/cuerpo_base.png`) para crear héroe y bandido.
- `tools/generar_fondo.py`: genera las capas de fondo de la Llanura del Orio.

## Efectos de magia

Los efectos de `assets/efectos/` salen de las hojas de efectos dibujadas que pasó Lomi (fuego y viento),
recortadas, limpiadas del fondo blanco y reducidas al tamaño de píxel del juego con `tools/extraer.py`
y `tools/construir.py`. En el juego se animan con `VFX.anim()`, cada elemento con su movimiento propio:
el fuego brota del suelo, arde y se apaga en brasas; el viento corta rápido, gira y arrastra hojas.

Para revisar efectos a cámara lenta en la web: añade `?lento=0.2` a la dirección.

## Los 15 elementos

- **Base**: Fuego, Agua, Viento, Tierra. **Alterados**: Rayo, Curación, Sonido, Metal.
  **Fusiones**: Vapor, Magma, Gravedad, Hielo. **Especiales**: Luz, Oscuridad, Cósmico.
- La ruleta de afinidad tiene los 15; cada casilla es más ancha cuanto más común es su categoría (los especiales son raros).
- Cada elemento tiene sus 4 técnicas por dirección, su rama en el árbol de Meditar y su efecto propio:
  quemadura (fuego, magma, vapor, oscuridad), empuje (viento, agua, tierra, sonido), perforar (metal, luz, cósmico),
  congelar (hielo), aturdir (rayo), atraer (gravedad) y curar (curación: cada golpe te devuelve vida).
- Los efectos salen de las hojas de Lomi (una por elemento) con `tools/recortar_elementos.py`; `scripts/estilos.gd`
  dice qué tira usa cada papel (orbe, tajo, impacto, pilar, suelo, estela, chispa). Fuego y viento siguen con su código propio.
- Tierra y Luz aún no tienen hoja: Tierra usa la roca de la hoja de magma sin la lava y Luz las piezas doradas de la hoja de curación.
- Para revisar un elemento en la web: `?elem=hielo` (se puede juntar con `?lento=0.2`).
- Prueba automática de todas las técnicas: `godot --headless --fixed-fps 60 res://tools/prueba_elementos.tscn`
  (con `xvfb-run` y `-- --capturas=/carpeta` guarda una imagen de cada técnica).
