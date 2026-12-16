class_name ArmasAnim
extends RefCounted
## Animaciones de armas por familias (generadas por tools/anim, catálogo en animaciones/armas/catalogo.json).
##
## Cada animación de arma tiene dos partes:
## - cuerpo: celdas de heroe_poses.png (se añaden a la tabla de animaciones del personaje, así la ropa, el pelo
##   y los ojos siguen sus fotogramas igual que en el resto de animaciones);
## - capa del arma: una hoja por arma (assets/sprites/armas/<anim>__<arma>.png) que va encima o debajo del
##   cuerpo según el fotograma.
## Las armas de una familia comparten movimiento: se elige la animación por familia, empuñadura y acción.
## El juego solo usa animaciones «aprobada»; la escena de pruebas activa también las «validada».

const RUTA := "res://animaciones/armas/catalogo.json"
const Z_DELANTE := 40
const Z_DETRAS := -1

static var permitir_validadas := false
static var _cat: Dictionary = {}


static func catalogo() -> Dictionary:
	if _cat.is_empty() and FileAccess.file_exists(RUTA):
		var d = JSON.parse_string(FileAccess.get_file_as_string(RUTA))
		if typeof(d) == TYPE_DICTIONARY:
			_cat = d
			# JSON da números decimales: los índices de fotograma pasan a enteros (si no, 6 in [6.0] es false)
			for a in _cat.get("animaciones", {}).values():
				for k in ["cuerpo", "impacto"]:
					var ints: Array = []
					for v in a.get(k, []):
						ints.append(int(v))
					a[k] = ints
				a["cancelable_desde"] = int(a.get("cancelable_desde", 999))
	return _cat


static func recargar() -> void:
	_cat = {}
	catalogo()


static func arma(id: String) -> Dictionary:
	return catalogo().get("armas", {}).get(id, {})


static func usable(a: Dictionary) -> bool:
	var e := str(a.get("estado", ""))
	return e == "aprobada" or (permitir_validadas and e == "validada")


## Animaciones que puede usar un arma (de su familia, su empuñadura y con hoja dibujada para ella).
static func anims_de_arma(arma_id: String) -> Array:
	var res: Array = []
	var ar := arma(arma_id)
	if ar.is_empty():
		return res
	var anims: Dictionary = catalogo().get("animaciones", {})
	for nombre in anims:
		var a: Dictionary = anims[nombre]
		if a.get("familia") == ar.get("familia") and a.get("empunadura") == ar.get("empunadura") \
				and a.get("hojas_arma", {}).has(arma_id) and usable(a):
			res.append(nombre)
	return res


## Datos de la animación del arma para una acción (ataque_1, guardia, bloqueo...), o {} si no hay.
static func anim_para(arma_id: String, accion: String) -> Dictionary:
	for nombre in anims_de_arma(arma_id):
		var a: Dictionary = catalogo()["animaciones"][nombre]
		if a.get("accion") == accion:
			var r := a.duplicate()
			r["anim"] = nombre
			return r
	return {}


## Tabla del cuerpo para Personaje.anims: nombre -> [celdas, fps, bucle]. Incluye todas las del catálogo
## (aunque no estén aprobadas) para que las capas tengan siempre las mismas animaciones que el cuerpo.
static func tabla_cuerpo() -> Dictionary:
	var t := {}
	var anims: Dictionary = catalogo().get("animaciones", {})
	for nombre in anims:
		var a: Dictionary = anims[nombre]
		var celdas: Array = []
		for c in a.get("cuerpo", []):
			celdas.append(int(c))
		t[nombre] = [celdas, float(a.get("fps", 24)), bool(a.get("bucle", false))]
	return t


## SpriteFrames de la capa del arma: una animación por cada animación usable del arma.
static func frames_arma(arma_id: String) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	var anims: Dictionary = catalogo().get("animaciones", {})
	for nombre in anims_de_arma(arma_id):
		var a: Dictionary = anims[nombre]
		var tex: Texture2D = load(a["hojas_arma"][arma_id])
		if tex == null:
			push_warning("ArmasAnim: falta la hoja de %s" % arma_id)
			continue
		var w := int(a["lienzo"][0])
		var h := int(a["lienzo"][1])
		var cols := int(a["columnas"])
		sf.add_animation(nombre)
		sf.set_animation_speed(nombre, float(a["fps"]))
		sf.set_animation_loop(nombre, bool(a["bucle"]))
		for i in a["cuerpo"].size():
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2((i % cols) * w, (i / cols) * h, w, h)
			sf.add_frame(nombre, at)
	return sf


## Hitbox del fotograma (relativa a los pies, en px) volteada según hacia dónde mira. Rect2() si no golpea.
static func hitbox(a: Dictionary, fotograma: int, mirando: int) -> Rect2:
	var hb = a.get("hitbox", {}).get(str(fotograma))
	if hb == null:
		return Rect2()
	var r := Rect2(float(hb[0]), float(hb[1]), float(hb[2]), float(hb[3]))
	if mirando < 0:
		r.position.x = -r.position.x - r.size.x
	return r


## Píxeles que se mueve de verdad el personaje en ese fotograma (no el dibujo).
static func desplazamiento(a: Dictionary, fotograma: int) -> float:
	return float(a.get("desplazamiento_real_px", {}).get(str(fotograma), 0.0))


## Celda de una pose nueva (índice >= 1000). Para el cuerpo, de la hoja cuerpo_armas.png; para una capa (pelo,
## ojos, ropa), su celda base con la caja del brazo borrada y la misma inclinación: así las capas siguen al cuerpo.
static var _cache_capas := {}

static func textura_pose(hoja: Texture2D, i: int, es_cuerpo: bool) -> Texture2D:
	var pn: Dictionary = catalogo().get("poses_nuevas", {})
	var d: Dictionary = pn.get("poses", {}).get(str(i), {})
	if d.is_empty():
		return null
	const C := 72
	if es_cuerpo:
		var at := AtlasTexture.new()
		at.atlas = load(pn["hoja"])
		var k := i - int(pn.get("primera", 1000))
		var cols := int(pn.get("columnas", 12))
		at.region = Rect2((k % cols) * C, (k / cols) * C, C, C)
		return at
	var clave := "%s:%d" % [hoja.get_rid(), i]
	if _cache_capas.has(clave):
		return _cache_capas[clave]
	var b := int(d["base"])
	var img := hoja.get_image()
	if img == null:
		return null
	if img.is_compressed():
		img.decompress()
	var cel := img.get_region(Rect2i((b % 12) * C, (b / 12) * C, C, C))
	cel.convert(Image.FORMAT_RGBA8)
	if d.get("tipo", "") == "mezcla":
		# pose de Lomi hecha con el Mezclador (tools/anim/mezclador.py): el mapa dice, parte a parte y en orden de
		# pintado, de qué píxel de qué celda sale cada píxel; la capa coge ese píxel de su propia celda.
		var mi: Image = load(d["mapas"]).get_image()
		if mi.is_compressed():
			mi.decompress()
		var fila := int(d["fila"])
		var nueva := Image.create(C, C, false, Image.FORMAT_RGBA8)
		var celdas := {}
		for bl in int(d["bloques"]):
			for y in C:
				for x in C:
					var m := mi.get_pixel(bl * C + x, fila * C + y)
					if m.a <= 0.0:
						continue
					var pc := m.b8
					if not celdas.has(pc):
						var r := img.get_region(Rect2i((pc % 12) * C, (pc / 12) * C, C, C))
						r.convert(Image.FORMAT_RGBA8)
						celdas[pc] = r
					var px: Color = celdas[pc].get_pixel(m.r8, m.g8)
					if px.a > 0.0:
						nueva.set_pixel(x, y, px)
		var tm := ImageTexture.create_from_image(nueva)
		_cache_capas[clave] = tm
		return tm
	if d.get("tipo", "") == "partes":
		# pose por partes (tools/anim/trasplante.py empalmar): de la cintura para arriba la celda «arriba»
		# desplazada, de la cintura para abajo la celda «piernas». La capa hace lo mismo con sus dos celdas.
		var pb := int(d["piernas"])
		var abajo := img.get_region(Rect2i((pb % 12) * C, (pb / 12) * C, C, C))
		abajo.convert(Image.FORMAT_RGBA8)
		var ya := int(d["cintura"][0])
		var yb := int(d["cintura"][1])
		var ddx := int(d["desfase"][0])
		var ddy := int(d["desfase"][1])
		var nueva := Image.create(C, C, false, Image.FORMAT_RGBA8)
		for y in range(yb + 1, C):
			for x in C:
				nueva.set_pixel(x, y, abajo.get_pixel(x, y))
		for y in range(0, ya + 1):
			var ty := y + ddy
			if ty < 0 or ty >= C:
				continue
			for x in C:
				var sx := x - ddx
				if sx >= 0 and sx < C:
					var px := cel.get_pixel(sx, y)
					if px.a > 0.0:
						nueva.set_pixel(x, ty, px)
		cel = nueva
		# piezas de otras celdas (cabeza, brazos...; tools/anim/trasplante.py, Lomi 15/12): la capa copia
		# los mismos tramos de su propia celda, así el pelo y los ojos siguen a la cabeza que se pega.
		for pz in d.get("piezas", []):
			for t in pz["quitar"]:
				for x in range(int(t[1]), int(t[2]) + 1):
					cel.set_pixel(x, int(t[0]), Color(0, 0, 0, 0))
			var pc := int(pz["celda"])
			var src := img.get_region(Rect2i((pc % 12) * C, (pc / 12) * C, C, C))
			src.convert(Image.FORMAT_RGBA8)
			var mx := int(pz["mover"][0])
			var my := int(pz["mover"][1])
			var debajo: bool = pz.get("debajo", false)
			for t in pz["copiar"]:
				var y := int(t[0])
				var ty := y + my
				if ty < 0 or ty >= C:
					continue
				for x in range(int(t[1]), int(t[2]) + 1):
					var tx := x + mx
					if tx < 0 or tx >= C:
						continue
					var px := src.get_pixel(x, y)
					if px.a <= 0.0:
						continue
					if debajo and cel.get_pixel(tx, ty).a > 0.0:
						continue
					cel.set_pixel(tx, ty, px)
	var bo: Array = d["borrar"]
	if not bo.is_empty() and typeof(bo[0]) != TYPE_ARRAY:
		bo = [bo]  # formato antiguo: una sola caja
	for cj in bo:  # brazo delantero (y el trasero en las poses a dos manos)
		cel.fill_rect(Rect2i(int(cj[0]), int(cj[1]), int(cj[2]), int(cj[3])), Color(0, 0, 0, 0))
	var dx := int(d.get("inclinar", 0))
	if dx != 0:  # mismas filas desplazadas que en tools/anim/poses.py inclinar()
		var orig := cel.duplicate()
		for y in range(int(d.get("inclinar_desde", 28)), 54):
			var dd := dx if y <= 50 else int(round(dx * (53 - y) / 3.0))
			if dd == 0:
				continue
			for x in C:
				var sx := x - dd
				cel.set_pixel(x, y, orig.get_pixel(sx, y) if sx >= 0 and sx < C else Color(0, 0, 0, 0))
	var tex := ImageTexture.create_from_image(cel)
	_cache_capas[clave] = tex
	return tex
