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
##
## Hojas libres ("tipo": "libre", como la de todos los efectos): cada fotograma es una lista de capas
## [{"x", "y", "w", "h", "dx", "dy"}, ...]: un recorte de la hoja y dónde va su centro respecto al
## centro del efecto. Las capas se pintan en orden (la primera, debajo), así se mezclan efectos.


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
	if datos.is_empty() or datos.get("tipo", "") == "libre":
		return tabla
	var total := int(datos.get("columnas", 1)) * int(datos.get("filas", 1))
	var anims: Dictionary = datos["animaciones"]
	for nombre in anims:
		var a = anims[nombre]
		if typeof(a) != TYPE_DICTIONARY or typeof(a.get("fotogramas")) != TYPE_ARRAY:
			continue
		var fotos: Array = []
		for f in a["fotogramas"]:
			if typeof(f) != TYPE_INT and typeof(f) != TYPE_FLOAT:
				continue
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
	if datos.get("tipo", "") == "libre":
		return _frames_libres(datos, tex)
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


## Capas válidas de un fotograma libre, recortadas a los bordes de la hoja.
static func _capas(f, tam: Vector2i) -> Array:
	var capas: Array = []
	if typeof(f) != TYPE_ARRAY:
		return capas
	for c in f:
		if typeof(c) != TYPE_DICTIONARY:
			continue
		var r := Rect2i(int(c.get("x", 0)), int(c.get("y", 0)), int(c.get("w", 0)), int(c.get("h", 0)))
		r = r.intersection(Rect2i(Vector2i.ZERO, tam))
		if r.size.x <= 0 or r.size.y <= 0:
			continue
		capas.append({"r": r, "d": Vector2i(int(c.get("dx", 0)), int(c.get("dy", 0)))})
	return capas


## Monta cada fotograma pintando sus capas. Todos los fotogramas de una animación tienen el mismo
## tamaño y el centro del efecto queda en el centro de la imagen, así no baila al animarse.
static func _frames_libres(datos: Dictionary, tex: Texture2D) -> SpriteFrames:
	var sf := SpriteFrames.new()
	var img := tex.get_image()
	if img == null:
		return sf
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var tam := img.get_size()
	var anims: Dictionary = datos["animaciones"]
	var hay := false
	for nombre in anims:
		var a = anims[nombre]
		if typeof(a) != TYPE_DICTIONARY or typeof(a.get("fotogramas")) != TYPE_ARRAY:
			continue
		var fotos: Array = []
		var mx := 1
		var my := 1
		for f in a["fotogramas"]:
			var capas := _capas(f, tam)
			if capas.is_empty():
				continue
			fotos.append(capas)
			for c in capas:
				var r: Rect2i = c["r"]
				var d: Vector2i = c["d"]
				var x0 := d.x - r.size.x / 2
				var y0 := d.y - r.size.y / 2
				mx = maxi(mx, maxi(-x0, x0 + r.size.x))
				my = maxi(my, maxi(-y0, y0 + r.size.y))
		if fotos.is_empty():
			continue
		if not hay:
			sf.remove_animation("default")
			hay = true
		sf.add_animation(nombre)
		sf.set_animation_speed(nombre, clampf(float(a.get("fps", 10.0)), 0.1, 120.0))
		sf.set_animation_loop(nombre, bool(a.get("bucle", false)))
		for capas in fotos:
			var lienzo := Image.create_empty(mx * 2, my * 2, false, Image.FORMAT_RGBA8)
			for c in capas:
				var r: Rect2i = c["r"]
				var d: Vector2i = c["d"]
				lienzo.blend_rect(img, r, Vector2i(mx + d.x - r.size.x / 2, my + d.y - r.size.y / 2))
			sf.add_frame(nombre, ImageTexture.create_from_image(lienzo))
	return sf
