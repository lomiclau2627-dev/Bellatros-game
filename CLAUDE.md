# Belatross: reglas para Claude

Juego de plataformas 2D con RPG en Godot 4.5 (móvil primero). Responde en español, corto.

## Norma permanente (Lomi, 14/12/2026)
Lee `docs/ESTRUCTURA_DE_TRABAJO.md` antes de trabajar. Resumen:

- **Dos áreas separadas.** A = recursos visuales y animaciones (agente `recursos-visuales`).
  B = sistemas y mecánicas (agente `sistemas-mecanicas`). Revisión independiente de animaciones: agente
  `auditor-animaciones`.
- **Nunca mezclar en un PR** gráficos y mecánicas, salvo necesidad técnica documentada en el PR.
- El área B no crea ni modifica gráficos: usa provisionales y registra lo que falta en
  `docs/REGISTRO_RECURSOS.md`. El área A no implementa mecánicas.
- Intercambio solo por la interfaz de datos (id, fotogramas, fps/duración, metadatos): §3 de la norma.
- No modificar recursos originales (hojas de Lomi, `produccion_anim/ORIGINAL/`) para resolver código.
- Un PR = una responsabilidad, con la plantilla `.github/pull_request_template.md`.
- No cerrar PR ni borrar trabajo sin revisar su contenido.

## Arte
Referencia: `assets/sprites/heroe_poses.png`, solo desde la fila 5 (celda 48+). Poses nuevas = partes de sus
celdas. Nunca usar sprites de juegos comerciales.

## Pruebas
Godot headless: `godot --headless --fixed-fps 60 res://tools/prueba_<sistema>.tscn`. Animaciones:
`tools/anim/LEEME.md`.
