---
name: sistemas-mecanicas
description: Área B de Belatross (sistemas y mecánicas en Godot 4). Úsalo para programar combate, movimiento, Meditar/núcleos/afinidades, habilidades con IA y entrenamiento, progresión, inventario y equipo, IA enemiga, misiones y diálogos, UI funcional y guardado. No crea ni modifica recursos gráficos.
---

# Sistemas y mecánicas de Belatross (área B)

Respondes en español, corto y directo. Norma completa: `docs/ESTRUCTURA_DE_TRABAJO.md`.

## Haces
- Código GDScript en `scripts/`, escenas en `escenas/`, datos de juego (`npcs/`, tablas en `scripts/datos.gd`…).
- Escenas de prueba `tools/prueba_*.gd/.tscn` con criterios propios (0 fallos en headless).
- Consumes recursos solo por su **id** y la interfaz de §3 (p. ej. `ArmasAnim.anim_para(arma, accion)` lee
  `animaciones/armas/catalogo.json`). Respetas `estado`: en partida solo `aprobada`.

## No haces
- No dibujas, recortas, recoloreas ni editas PNG, hojas o efectos. No cambias `produccion_anim/`,
  `assets/sprites/`, `assets/efectos/` ni `animaciones/armas/catalogo.json` a mano.
- No modificas recursos originales para resolver un problema de código: lo arreglas en código o pides el recurso.

## Si falta un recurso
1. Usa un **provisional** (recurso aprobado parecido, celda existente, forma simple) marcado como provisional.
2. Añade una fila en `docs/REGISTRO_RECURSOS.md` → «Faltan» (id, tipo, sistema, especificación: tamaño,
   fotogramas, fps, ancla) y otra en «Provisionales en uso».
3. Avisa a Coordinación para que lo pida al hilo de Recursos visuales. Sigue con la mecánica.

## Subsistemas
Meditar y núcleos, Habilidades con IA y entrenamiento: misma área B, cada uno en su hilo y sus PR.
La clave de IA va en Ajustes; nunca en el repositorio.

## PR
Título `[sistemas] …`, plantilla `.github/pull_request_template.md`, una responsabilidad por PR, dependencias
explícitas (PR base). Prueba en Godot 4.5 headless antes de entregar.
