class_name NucleoMeditar
extends Control
## Representación visual de los núcleos de Meditar, fiel a las referencias de Lomi.
##   "presentacion": composición completa (núcleo + estrellas en órbita + anillos + partículas), con el grado
##                   mágico y las estrellas reales del personaje (NucleoVisualDatos.PRESENTACION).
##   "magico": solo el núcleo; su color sale del grado mágico real (NucleoVisualDatos.tinte_magico).
##   "fisico": solo las estrellas; una por grado físico real (NucleoVisualDatos.estrellas_fisico).
## Todo lo configurable está en scripts/nucleo_visual_datos.gd. Uso:
##   var v := NucleoMeditar.new(); v.modo = "magico"; padre.add_child(v)  # lee Datos.nucleos
##   v.animar_evolucion()  # justo después de evolucionar: transición de color o estrella nueva

const D := preload("res://scripts/nucleo_visual_datos.gd")

var modo := "presentacion"
## Grados que se muestran. -1 = leer el grado real de Datos.nucleos al entrar en el árbol.
var etapa_magica := -1  # grado visual: color * 3 + subetapa (Nucleos.grado_magico)
var etapa_fisica := -1
var tipo: String:  # compatibilidad con el nombre antiguo
	get:
		return modo

static var _tex_nucleo: Texture2D
static var _tex_estrella: Texture2D
static var _shader: Shader
static var _tex_constelacion: Texture2D  # null = provisional (se usan las estrellas de la presentación)

var _t := 0.0
var _detras: Control
var _nucleo: Control
var _delante: Control
var _particulas: CPUParticles2D
var _mat: ShaderMaterial
var _tinte := {}
var _tinte_desde := {}
var _mezcla := 1.0
var _evo := 0.0  # 1 -> 0 tras evolucionar
var _evo_pos := Vector2.ZERO  # dónde nace el destello (centro o estrella nueva), relativo al centro / R
var _estrellas: Array[Dictionary] = []
var _polvo := []
var _giro := 0.0  # ángulo acumulado del remolino del núcleo mágico


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_cargar_recursos()
	if etapa_magica < 0:
		etapa_magica = Datos.nucleos.grado_magico()
	if etapa_fisica < 0:
		etapa_fisica = Datos.nucleos.etapa["fisico"]
	for nombre in ["detras", "nucleo", "delante"]:
		var capa := Control.new()
		capa.name = nombre
		capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		capa.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(capa)
		set("_" + nombre, capa)
	_detras.draw.connect(_dibujar_capa.bind(true))
	_delante.draw.connect(_dibujar_capa.bind(false))
	_nucleo.draw.connect(_dibujar_nucleo)
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	_nucleo.material = _mat
	_particulas = CPUParticles2D.new()
	_particulas.name = "particulas"
	add_child(_particulas)
	move_child(_particulas, 1)  # entre el halo y el núcleo
	for anillo in D.ANILLOS.size():
		for i in 26:
			_polvo.append([anillo, randf() * TAU, randf_range(0.93, 1.08), randf_range(0.4, 1.0), randf() * TAU])
	_preparar()


static func _cargar_recursos() -> void:
	if _tex_nucleo:
		return
	_tex_nucleo = _con_mipmaps(D.TEXTURA_NUCLEO)
	_tex_estrella = _con_mipmaps(D.TEXTURA_ESTRELLA)
	_shader = load(D.SHADER_TINTE)
	if ResourceLoader.exists(D.TEXTURA_ESTRELLA_CONSTELACION):
		_tex_constelacion = _con_mipmaps(D.TEXTURA_ESTRELLA_CONSTELACION)


## El proyecto usa filtro "nearest" (pixel art); estas texturas se reducen mucho, así que llevan mipmaps.
static func _con_mipmaps(ruta: String) -> Texture2D:
	var img: Image = (load(ruta) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Monta la escena según el modo y los grados actuales (sin animación).
func _preparar() -> void:
	_tinte = D.tinte_original() if modo == "presentacion" and D.PRESENTACION["tinte"] == "original" else D.tinte_magico(etapa_magica)
	_mezcla = 1.0
	_estrellas.clear()
	var n := num_estrellas()
	for i in n:
		_estrellas.append(_nueva_estrella(i * TAU / n, 1.0))
	_nucleo.visible = modo != "fisico"
	_configurar_particulas()


func num_estrellas() -> int:
	match modo:
		"presentacion":
			var e = D.PRESENTACION["estrellas"]
			return D.estrellas_fisico(etapa_fisica) if str(e) == "actual" else int(e)
		"fisico":
			return D.estrellas_fisico(etapa_fisica)
	return 0


func _nueva_estrella(angulo: float, aparicion: float) -> Dictionary:
	return {"ang": angulo, "obj": angulo, "frec": randf_range(0.8, 1.35), "fase": randf() * TAU, "aparicion": aparicion}


## Transición de evolución: el mágico pasa del color del grado anterior al nuevo con un destello;
## el físico recoloca las estrellas y hace aparecer la nueva en el hueco.
func animar_evolucion() -> void:
	_evo = 1.0
	_evo_pos = Vector2.ZERO
	if modo == "magico":
		# Lomi (14/12): el núcleo pasa directamente al color nuevo, sin fundido; solo queda el destello
		_tinte = D.tinte_magico(etapa_magica)
		_tinte_desde = {}
		_mezcla = 1.0
	elif modo == "fisico":
		var antes := D.estrellas_fisico(maxi(etapa_fisica - 1, 0))
		var n := num_estrellas()
		_estrellas.clear()
		for i in antes:
			_estrellas.append(_nueva_estrella(i * TAU / antes, 1.0))
		for i in range(antes, n):
			_estrellas.append(_nueva_estrella(TAU - TAU / (2.0 * n), 0.0))
		_repartir()


## Fija grados a mano (pruebas o vista previa) y recoloca con animación.
func mostrar_grados(magica: int, fisica: int, animar: bool = true) -> void:
	var subio_m := magica > etapa_magica
	var subio_f := fisica > etapa_fisica
	etapa_magica = magica
	etapa_fisica = fisica
	if animar and ((modo == "magico" and subio_m) or (modo == "fisico" and subio_f)):
		animar_evolucion()
	else:
		_preparar()


## Reparto equilibrado: cada estrella va hacia i * 360°/n, conservando el orden actual.
func _repartir() -> void:
	var n := _estrellas.size()
	if n == 0:
		return
	var base: float = _estrellas[0]["ang"]
	for i in n:
		_estrellas[i]["obj"] = base + i * TAU / n


func _configurar_particulas() -> void:
	var p := _particulas
	var col: Color = Color(0.75, 0.88, 1.0)
	if modo == "magico":
		col = (_tinte["color"] as Color).lerp(Color.WHITE, 0.35) if _tinte["fuerza"] > 0.0 else Color(0.92, 0.95, 1.0)
	p.amount = D.PARTICULAS + (14 if _tinte.get("destellos", false) and modo == "magico" else 0)
	p.lifetime = 2.6
	p.preprocess = 2.6
	p.local_coords = true
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE if modo == "fisico" else CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.gravity = Vector2(0, -4)
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 5.0
	p.spread = 180.0
	p.texture = VFX.brillo()
	p.material = VFX.aditivo()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(col, 0), Color(col, 1), Color(col, 0)])
	g.offsets = PackedFloat32Array([0, 0.4, 1])
	p.color_ramp = g


func _radio() -> float:
	return minf(size.x / 3.6, size.y / 2.95)


func _process(delta: float) -> void:
	_t += delta
	_giro += delta * TAU * float(D.GIRO_NUCLEO["velocidad"]) * (1.0 + 4.0 * _evo)
	_evo = maxf(0.0, _evo - delta * 0.7)
	if _mezcla < 1.0:
		_mezcla = minf(1.0, _mezcla + delta / 1.3)
	var vel: float = D.ORBITA["velocidad"]
	for e in _estrellas:
		e["obj"] += vel * delta
		e["ang"] += vel * delta + (e["obj"] - e["ang"]) * minf(1.0, delta * 1.8)
		if e["aparicion"] < 1.0:
			e["aparicion"] = minf(1.0, e["aparicion"] + delta / 0.9)
	var r := _radio()
	_particulas.position = size / 2.0
	_particulas.emission_sphere_radius = r * {"presentacion": 1.5, "magico": 1.15, "fisico": 1.3}[modo]
	_particulas.scale_amount_min = r * 0.0006
	_particulas.scale_amount_max = r * 0.0016
	_detras.queue_redraw()
	_nucleo.queue_redraw()
	_delante.queue_redraw()


func _tinte_actual() -> Dictionary:
	if _mezcla >= 1.0 or _tinte_desde.is_empty():
		return _tinte
	var f := smoothstep(0.0, 1.0, _mezcla)
	var t := _tinte.duplicate()
	t["color"] = (_tinte_desde["color"] as Color).lerp(_tinte["color"], f)
	for k in ["fuerza", "brillo", "halo"]:
		t[k] = lerpf(_tinte_desde[k], _tinte[k], f)
	return t


# --- Dibujo ---------------------------------------------------------------------------------

func _dibujar_nucleo() -> void:
	var t := _tinte_actual()
	_mat.set_shader_parameter("tinte", t["color"])
	_mat.set_shader_parameter("fuerza", t["fuerza"])
	_mat.set_shader_parameter("brillo", t["brillo"])
	_mat.set_shader_parameter("destello", _evo * 0.6 if modo == "magico" else 0.0)
	# la energía gira (más deprisa justo después de evolucionar)
	_mat.set_shader_parameter("giro", _giro)
	_mat.set_shader_parameter("torsion", float(D.GIRO_NUCLEO["torsion"]))
	var r := _radio()
	var resp := 1.0 + 0.012 * sin(_t * 1.3)  # respiración suave, sin deformar
	var lado := 2.0 * r * 171.0 / 166.0 * resp  # el cuerpo del orbe ocupa 166 px de radio en la textura
	_nucleo.draw_set_transform(size / 2.0, 0.0, Vector2.ONE)
	_nucleo.draw_texture_rect(_tex_nucleo, Rect2(-Vector2(lado, lado) / 2.0, Vector2(lado, lado)), false)


## Capa de detrás (true): fondo, halo, mitad trasera de anillos y estrellas que pasan por detrás.
## Capa de delante (false): mitad delantera, estrellas delante y destello de evolución.
func _dibujar_capa(detras: bool) -> void:
	var capa := _detras if detras else _delante
	var c := size / 2.0
	var r := _radio()
	if detras and modo != "fisico":
		var t := _tinte_actual()
		var col: Color = (t["color"] as Color).lerp(Color(0.85, 0.92, 1.0), 1.0 - t["fuerza"])
		var pulso := 0.9 + 0.1 * sin(_t * 1.7)
		var h: float = r * 3.1 * pulso
		capa.draw_texture_rect(VFX.brillo(), Rect2(c - Vector2(h, h) / 2.0, Vector2(h, h)), false, Color(col, t["halo"] * (0.55 + _evo * 0.6)))
	if modo != "magico":
		_dibujar_anillos(capa, c, r, detras)
		if modo == "fisico" and not detras:
			_dibujar_conexiones(capa, c, r)
		_dibujar_estrellas(capa, c, r, detras)
	if not detras and _evo > 0.0:
		var e := 1.0 - _evo
		var p := c + _evo_pos * r
		var col := Color(0.8, 0.92, 1.0) if modo != "magico" else (_tinte["color"] as Color).lerp(Color.WHITE, 0.5)
		var k := 1.0 if modo == "magico" else 0.35  # en el físico el destello es de la estrella nueva
		capa.draw_arc(p, r * k * (0.9 + e * 1.4), 0, TAU, 64, Color(col, _evo * 0.8), 1.0 + 2.0 * _evo, true)
		capa.draw_texture_rect(VFX.brillo(), Rect2(p - Vector2.ONE * r * k * 1.6, Vector2.ONE * r * k * 3.2), false, Color(col, _evo * 0.45))


func _dibujar_anillos(capa: Control, c: Vector2, r: float, detras: bool) -> void:
	var n := 72
	var anillos: Array = D.ANILLOS if modo == "presentacion" else [D.ANILLOS[0]]
	var atenuar: float = 1.0 if modo == "presentacion" else D.OPACIDAD_ANILLO_FISICO
	for a in anillos.size():
		var an: Array = anillos[a]
		# cada mitad del anillo va en un solo trazo (polilínea con color por punto): pocas órdenes de dibujo
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var glow := PackedColorArray()
		for j in n + 1:
			var phi := j * TAU / n
			var atras := sin(phi) < 0.0
			var dentro := atras == detras or modo == "fisico"
			if dentro:
				var estela := pow(0.5 + 0.5 * cos(phi - _t * an[3]), 3.0)
				var alfa: float = an[4] * atenuar * (0.12 + 0.88 * estela) * (0.55 if atras else 1.0)
				if pts.is_empty() and j > 0:  # empalme con la otra mitad, sin hueco
					var ant := phi - TAU / n
					pts.append(c + Vector2(cos(ant) * an[0], sin(ant) * an[1]).rotated(an[2]) * r)
					cols.append(Color(D.COLOR_ANILLO.lightened(0.25), alfa))
					glow.append(Color(D.COLOR_ANILLO, alfa * 0.25))
				pts.append(c + Vector2(cos(phi) * an[0], sin(phi) * an[1]).rotated(an[2]) * r)
				cols.append(Color(D.COLOR_ANILLO.lightened(0.25), alfa))
				glow.append(Color(D.COLOR_ANILLO, alfa * 0.25))
			if (not dentro or j == n) and pts.size() > 1:
				capa.draw_polyline_colors(pts, glow, 3.2, true)
				capa.draw_polyline_colors(pts, cols, 1.0, true)
			if not dentro:
				pts.clear()
				cols.clear()
				glow.clear()
		for m in _polvo:  # polvo de estrellas a lo largo del anillo
			if m[0] != a:
				continue
			var phi: float = m[1] + _t * an[3] * 0.4
			var atras := sin(phi) < 0.0
			if atras != detras and modo != "fisico":
				continue
			var p: Vector2 = c + Vector2(cos(phi) * an[0], sin(phi) * an[1]).rotated(an[2]) * r * m[2]
			var b: float = m[3] * (0.5 + 0.5 * sin(_t * 3.0 + m[4])) * atenuar * (0.5 if atras else 1.0)
			capa.draw_rect(Rect2(p, Vector2.ONE * 0.8), Color(0.75, 0.88, 1.0, b))


## Estrella propia de la constelación física (sprite del área visual): una sola imagen, que titila y aparece.
func _dibujar_estrellas_constelacion(capa: Control, c: Vector2, r: float, orden: Array) -> void:
	for e in orden:
		var pos := _pos_estrella(e, c, r)
		var ap: float = e["aparicion"]
		var tam: float = D.TAM_ESTRELLA_CONSTELACION * r * (1.0 + 0.08 * sin(_t * 2.3 * e["frec"] + e["fase"])) * ease(ap, 0.4)
		var luz := 0.85 + 0.2 * sin(_t * 3.1 * e["frec"] + e["fase"] * 2.0)
		capa.draw_texture_rect(_tex_constelacion, Rect2(pos - Vector2(tam, tam) / 2.0, Vector2(tam, tam)), false, Color(luz, luz, luz, minf(1.0, ap * 2.0)))
		if ap < 1.0:
			_evo_pos = (pos - c) / r


## Posición en pantalla de una estrella (misma fórmula que _dibujar_estrellas).
func _pos_estrella(e: Dictionary, c: Vector2, r: float) -> Vector2:
	var o: Dictionary = D.ORBITA
	var ang: float = e["ang"] + o["vaiven"] * sin(_t * 0.7 * e["frec"] + e["fase"])
	return c + Vector2(cos(ang) * o["radio_x"], sin(ang) * o["radio_y"]).rotated(o["inclinacion"]) * r


## Núcleo físico: las estrellas se unen en constelación con hilos de energía; por cada hilo viaja un pulso
## de luz de una estrella a la siguiente, y una estrella nueva se conecta al aparecer. Con 1 estrella no hay hilos.
func _dibujar_conexiones(capa: Control, c: Vector2, r: float) -> void:
	var cfg: Dictionary = D.CONEXIONES
	var n := _estrellas.size()
	if not cfg["activas"] or n < 2:
		return
	var col: Color = cfg["color"]
	var orden := _estrellas.duplicate()
	orden.sort_custom(func(a, b): return fposmod(a["ang"], TAU) < fposmod(b["ang"], TAU))
	var pares := []
	for i in n:
		if n == 2 and i == 1:
			break  # con dos estrellas, un solo hilo
		pares.append([orden[i], orden[(i + 1) % n]])
	if n >= 5:  # a partir de 5 estrellas, hilos interiores (estrella de varias puntas)
		for i in n:
			pares.append([orden[i], orden[(i + 2) % n]])
	for k in pares.size():
		var a: Dictionary = pares[k][0]
		var b: Dictionary = pares[k][1]
		var vis: float = minf(a["aparicion"], b["aparicion"])
		if vis <= 0.0:
			continue
		var pa := _pos_estrella(a, c, r)
		var pb := _pos_estrella(b, c, r)
		var interior := k >= n
		var alfa: float = cfg["opacidad"] * vis * (0.45 if interior else 1.0) * (0.8 + 0.2 * sin(_t * 1.9 + k))
		capa.draw_line(pa, pb, Color(col, alfa * 0.35), cfg["ancho"] * 3.0, true)
		capa.draw_line(pa, pb, Color(col.lightened(0.3), alfa), cfg["ancho"], true)
		var f := fposmod(_t * float(cfg["pulsos_por_seg"]) + k * 0.37, 1.0)
		var p := pa.lerp(pb, f)
		var g := r * 0.22
		capa.draw_texture_rect(VFX.brillo(), Rect2(p - Vector2(g, g) / 2.0, Vector2(g, g)), false, Color(col.lightened(0.4), alfa * 1.6 * sin(f * PI)))


func _dibujar_estrellas(capa: Control, c: Vector2, r: float, detras: bool) -> void:
	var o: Dictionary = D.ORBITA
	var celda := float(_tex_estrella.get_height())
	var orden := _estrellas.duplicate()
	orden.sort_custom(func(a, b): return sin(a["ang"]) < sin(b["ang"]))  # las de detrás primero
	if modo == "fisico" and _tex_constelacion != null:
		_dibujar_estrellas_constelacion(capa, c, r, orden)
		return
	for e in orden:
		# cada estrella titila y se adelanta/atrasa a su ritmo: ninguna es copia exacta de otra
		var ang: float = e["ang"] + o["vaiven"] * sin(_t * 0.7 * e["frec"] + e["fase"])
		var atras := sin(ang) < 0.0
		if modo == "presentacion" and atras != detras:
			continue
		if modo == "fisico" and detras:
			continue
		var pos := c + Vector2(cos(ang) * o["radio_x"], sin(ang) * o["radio_y"]).rotated(o["inclinacion"]) * r
		var ap: float = e["aparicion"]
		var crece := ease(ap, 0.4) * (1.0 + 0.5 * sin(ap * PI))
		var tam: float = D.TAM_ESTRELLA * r * (1.0 + 0.07 * sin(_t * 2.3 * e["frec"] + e["fase"])) * crece
		var luz := 0.88 + 0.18 * sin(_t * 3.1 * e["frec"] + e["fase"] * 2.0)
		# pose según el punto de la órbita (0 = abajo), con fundido corto entre poses vecinas
		var p: float = fposmod((ang + o["inclinacion"] - PI / 2.0) / (TAU / D.POSES_ESTRELLA), D.POSES_ESTRELLA)
		var k0 := int(p) % D.POSES_ESTRELLA
		var k1 := (k0 + 1) % D.POSES_ESTRELLA
		var w := smoothstep(0.38, 0.62, p - floorf(p))
		var persp: float = D.PERSPECTIVA.get(modo, 0.0)
		var g: float = tam * 0.5
		var rc: Color = D.RESPLANDOR_ESTRELLA
		capa.draw_texture_rect(VFX.brillo(), Rect2(pos - Vector2(g, g) / 2.0, Vector2(g, g)), false, Color(rc, rc.a * luz * minf(1.0, ap * 2.0)))
		# fundido sin bajón de brillo: la pose que entra sube antes de que baje la que sale
		for par in [[k0, minf(1.0, 2.0 * (1.0 - w))], [k1, minf(1.0, 2.0 * w)]]:
			if par[1] > 0.01:
				var comp: Array = D.COMPENSAR_POSE[par[0]]
				var lado: float = tam * lerpf(comp[0], 1.0, persp)
				var l: float = luz * lerpf(comp[1], 1.0, persp)
				var src := Rect2(par[0] * celda, 0, celda, celda)
				var rect := Rect2(pos - Vector2(lado, lado) / 2.0, Vector2(lado, lado))
				capa.draw_texture_rect_region(_tex_estrella, rect, src, Color(l, l, l, par[1] * minf(1.0, ap * 2.0)))
		if ap < 1.0:  # destello de la estrella nueva
			var f := 1.0 - ap
			capa.draw_texture_rect(VFX.brillo(), Rect2(pos - Vector2.ONE * r * 0.9, Vector2.ONE * r * 1.8), false, Color(0.8, 0.93, 1.0, f * 0.9))
			_evo_pos = (pos - c) / r
