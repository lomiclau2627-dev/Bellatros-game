class_name Secuencias
extends RefCounted
## Lee las secuencias hechas en el Editor de sprites (web) y las convierte para el juego.
##
## Cada hoja tiene su archivo en res://animaciones/<hoja>.json:
## {
##   "version": 1, "hoja": "heroe_poses", "imagen": "res://assets/sprites/heroe_poses.png",
##   "columnas": 12, "filas": 10,
##   "animaciones": {"quieto": {"fotogramas": [0], "fps": 1, "bucle": true}, ...}
## }
## Los fotogramas se cuentan de izquierda a derecha y de arriba abajo, empezando en 0.


## Devuelve el contenido del archivo, o {} si no existe o está mal escrito.
static func leer(ruta: String) -> Dictionary:
	if not FileAccess.file_exists(ruta):
		return {}
	var datos = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	if typeof(datos) != TYPE_DICTIONARY or typeof(datos.get("animaciones")) != TYPE_DICTIONARY:
		push_warning("Secuencias: %s no tiene un formato válido" % ruta)
		return {}
	return datos


## Pasa las animaciones del archivo al formato de las tablas del juego: nombre -> [fotogramas, fps, bucle].
## Se descartan las vacías y los fotogramas que se salen de la hoja.
static func a_tabla(datos: Dictionary) -> Dictionary:
	var tabla := {}
	if datos.is_empty():
		return tabla
	var total := int(datos.get("columnas", 1)) * int(datos.get("filas", 1))
	var anims: Dictionary = datos["animaciones"]
	for nombre in anims:
		var a = anims[nombre]
		if typeof(a) != TYPE_DICTIONARY or typeof(a.get("fotogramas")) != TYPE_ARRAY:
			continue
		var fotos: Array = []
		for f in a["fotogramas"]:
			var i := int(f)
			if i >= 0 and i < total:
				fotos.append(i)
		if fotos.is_empty():
			continue
		tabla[String(nombre)] = [fotos, clampf(float(a.get("fps", 10.0)), 0.1, 120.0), bool(a.get("bucle", false))]
	return tabla


## Tabla base del código con las secuencias del archivo encima (las del archivo ganan si se llaman igual).
static func mezclar(base: Dictionary, ruta: String) -> Dictionary:
	var tabla := base.duplicate(true)
	tabla.merge(a_tabla(leer(ruta)), true)
	return tabla


## SpriteFrames listo para un AnimatedSprite2D con todas las secuencias del archivo (sirve para cualquier hoja).
static func sprite_frames(ruta: String) -> SpriteFrames:
	var datos := leer(ruta)
	var sf := SpriteFrames.new()
	if datos.is_empty():
		return sf
	var tex: Texture2D = load(String(datos.get("imagen", "")))
	if tex == null:
		push_warning("Secuencias: no se encuentra la imagen de %s" % ruta)
		return sf
	var cols := maxi(int(datos.get("columnas", 1)), 1)
	var filas := maxi(int(datos.get("filas", 1)), 1)
	var w := tex.get_width() / cols
	var h := tex.get_height() / filas
	var tabla := a_tabla(datos)
	if not tabla.is_empty():
		sf.remove_animation("default")
	for nombre in tabla:
		sf.add_animation(nombre)
		sf.set_animation_speed(nombre, tabla[nombre][1])
		sf.set_animation_loop(nombre, tabla[nombre][2])
		for i in tabla[nombre][0]:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2((i % cols) * w, (i / cols) * h, w, h)
			sf.add_frame(nombre, at)
	return sf
