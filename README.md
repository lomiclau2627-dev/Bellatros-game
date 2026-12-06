# Belatross

Plataformas 2D de acción con progresión RPG, hecho con **Godot 4.5**. Esta primera entrega es un tramo de la **Llanura del Orio** con magia de fuego y viento y la **Forja de técnicas**: el jugador describe una técnica con sus palabras y el juego la crea.

## Cómo abrirlo

1. Instala Godot 4.5 (gratis): https://godotengine.org/download
2. Abre Godot, pulsa *Importar* y elige el archivo `project.godot` de esta carpeta.
3. Pulsa ▶ (F5) para jugar.

## Controles

| Acción | Teclado | Táctil / mando |
|---|---|---|
| Moverse | A / D o flechas | ◀ ▶ |
| Saltar | Espacio | Salto / A |
| Combo (3 golpes) | J o Z | Combo / X |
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

## Estructura

- `scripts/juego.gd`: monta el nivel (fondo por capas, suelo, plataformas, luces, bandidos).
- `scripts/heroe.gd`, `scripts/enemigo.gd`, `scripts/personaje.gd`: personajes y animaciones.
- `scripts/magia.gd`: ejecuta las recetas (las 4 formas).
- `scripts/receta.gd`: piezas, límites, costes, intérprete local y esquema para la IA.
- `scripts/forja.gd`: pantalla de la Forja y llamada a la IA.
- `scripts/hud.gd`, `scripts/vfx.gd`, `scripts/datos.gd`: interfaz, efectos y guardado.
- `tools/vestir_personaje.py`: viste el cuerpo base (`assets/sprites/cuerpo_base.png`) para crear héroe y bandido.
- `tools/generar_fondo.py`: genera las capas de fondo de la Llanura del Orio.

## Exportar a web

`godot --headless --export-release "Web" build/web/index.html` (necesita las plantillas de exportación web de Godot 4.5).

## Efectos de magia

Los efectos de `assets/efectos/` salen de las hojas de efectos dibujadas que pasó Lomi (fuego y viento),
recortadas, limpiadas del fondo blanco y reducidas al tamaño de píxel del juego con `tools/extraer.py`
y `tools/construir.py`. En el juego se animan con `VFX.anim()`, cada elemento con su movimiento propio:
el fuego brota del suelo, arde y se apaga en brasas; el viento corta rápido, gira y arrastra hojas.

Para revisar efectos a cámara lenta en la web: añade `?lento=0.2` a la dirección.
