#!/bin/sh
# Ejecuta todas las pruebas de la Fase 1 (Meditar) con Godot 4.5 sin ventana.
# Uso: GODOT=/ruta/a/godot sh tools/probar_fase1.sh
# Criterios de la especificación de Lomi y dónde se comprueban:
#   1-13  tools/prueba_nucleos.tscn      (Meditar, pestañas, EXP, conversión, mejoras, ciclos, evolución, ruleta, fusiones)
#   14-18 tools/prueba_habilidades.tscn  (IA mágica y física, entrenamiento, no cobrar antes de aceptar, modificar)
#   19-20 tools/prueba_reinicio.tscn     (guardar, cerrar el proceso, abrir otro y comprobar)
#   visual tools/prueba_meditar_visual.tscn (núcleo, estrellas, fondo vivo)
G=${GODOT:-godot}
fallos=0
for p in prueba_nucleos prueba_habilidades prueba_meditar_visual; do
	echo "== $p"
	out=$($G --headless --fixed-fps 60 res://tools/$p.tscn 2>&1)
	echo "$out" | grep -E "^ok|FALLO|SCRIPT ERROR" | sed 's/^/  /'
	echo "$out" | grep -q "FALLOS: 0" || fallos=$((fallos + 1))
done
echo "== prueba_reinicio (2 procesos)"
$G --headless --fixed-fps 60 res://tools/prueba_reinicio.tscn -- --fase=1 2>&1 | grep -E "^ok|FALLO" | sed 's/^/  /'
out=$($G --headless --fixed-fps 60 res://tools/prueba_reinicio.tscn -- --fase=2 2>&1)
echo "$out" | grep -E "^ok|FALLO" | sed 's/^/  /'
echo "$out" | grep -q "FALLOS: 0" || fallos=$((fallos + 1))
echo "PRUEBAS CON FALLOS: $fallos"
