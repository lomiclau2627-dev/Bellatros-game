# Belatross: visión general

Una página. Lo que cambia (estado, tareas) vive en otros documentos: ver «Dónde está cada cosa» al final.

## Qué es
Plataformas 2D de acción con progresión RPG, **móvil primero** (controles táctiles), hecho en **Godot 4.5** y
publicado como demo web. Mundo y personajes propios de Lomi. Primer nivel: **Llanura del Orio** (ciudadela
nevada), con el jefe **Fenrak** al final.

## Estilo visual
Chibi-anime en pixel art. La base de todo es la hoja de poses dibujada por Lomi
(`assets/sprites/heroe_poses.png`, celdas de 72 px). Héroe y enemigos comparten cuerpo (los enemigos con piel
violeta sombría). Ropa, pelo, ojos y armas son **capas** encima del cuerpo. Referencias comerciales solo como
inspiración de estilo, **nunca** sus sprites.

## Combate
- **Magia**: combos de 3 golpes y **técnicas por dirección** (neutra = proyectil; arriba = cortina del elemento;
  abajo = oleada a los dos lados; lado = embestida). Las tres quitan el mismo daño base.
- **Destreza**: armas por familias (espada a una y dos manos, espada y escudo, dagas, hacha, lanza, arco), cada
  una con guardia, ataques, bloqueo y carrera con el arma guardada.
- Una barra de **Maná** única con técnica definitiva. **Estamina** para habilidades físicas.

## Elementos y razas
- 15 elementos. Base: Fuego, Agua, Viento, Tierra. Alterados: Rayo, Curación, Sonido, Metal. Fusiones: Vapor,
  Magma, Gravedad, Hielo. Especiales: Luz, Oscuridad, Cósmico.
- Antes de jugar, una **ruleta de afinidad** elige el elemento afín (+50 % de XP en él).
- Razas: humano, elfo, enano.

## Progresión
- **Meditar**: árbol de habilidades y **núcleos** (mágico, por colores de negro a blanco; físico, por estrellas).
  Desde Meditar se llega a la **Iluminación** (antes «Forja»): el jugador describe una habilidad («dagas de
  fuego»), una IA la compone con piezas predefinidas y el juego calcula su coste en PM/PF.
- **RPG**: nivel y 5 atributos (Vigor, Fuerza, Agilidad, Poder, Espíritu), ropa en 6 huecos con rareza, armas
  equipables, mapa por regiones y misiones (diseño aprobado el 06/12; construcción por fases).

## Menú
Solo cuatro entradas: **Mapa, Inventario, Meditar y Ajustes** (la clave de la IA va en Ajustes).

## Dónde está cada cosa
| Documento | Para qué |
|---|---|
| [CURRENT_STATUS.md](CURRENT_STATUS.md) | qué está hecho, probado e integrado, y en qué PR |
| [TASKS.md](TASKS.md) | qué falta, por área |
| [DECISIONS.md](DECISIONS.md) | decisiones definitivas de Lomi, con fecha |
| [ARCHITECTURE.md](ARCHITECTURE.md) | escenas, scripts, datos, pruebas y publicación de la demo |
| [ANIMATION_STANDARDS.md](ANIMATION_STANDARDS.md) | reglas de poses y animaciones, flujo de recursos |
| [ESTRUCTURA_DE_TRABAJO.md](ESTRUCTURA_DE_TRABAJO.md) | áreas, hilos, PR y límites de los hilos |
| [CLASIFICACION_PR.md](CLASIFICACION_PR.md) | cadena de PR y orden de fusión |
| [REGISTRO_RECURSOS.md](REGISTRO_RECURSOS.md) | recursos que faltan, provisionales y entregados |
