extends CanvasLayer
## Interfaz: barras de Vida y Maná, elemento activo, experiencia, ranuras de técnica, avisos y controles táctiles.

var heroe: Heroe
var _boton_bloquear: TouchScreenButton
var panel: Control
var _aviso: Label
var _info: Label
var _ranuras: Array = []
var _botones: Array = []
var _tw_aviso: Tween
var _zona_ranuras := Rect2()
var _compacto := false  # pantallas estrechas: ranuras en 2x2 entre los mandos para no taparlos


func _ready() -> void:
	layer = 10
	add_to_group("hud")
	panel = Control.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.draw.connect(_dibujar)
	add_child(panel)
	_info = _etiqueta(Vector2(10, 46), 9)
	panel.add_child(_info)
	_aviso = _etiqueta(Vector2(0, 70), 11)
	_aviso.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.size = Vector2(320, 20)
	_aviso.position = Vector2(-160, 64)
	_aviso.modulate.a = 0
	panel.add_child(_aviso)
	for i in 4:
		var l := _etiqueta(Vector2.ZERO, 8)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(92, 24)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		panel.add_child(l)
		_ranuras.append(l)
	_controles_tactiles()
	Datos.cambio_estado.connect(_refrescar)
	get_viewport().size_changed.connect(func(): _colocar(); _refrescar())
	_colocar()
	_refrescar()


func conectar(h: Heroe) -> void:
	heroe = h
	h.cambio_barras.connect(panel.queue_redraw)


func _etiqueta(pos: Vector2, tam: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.1))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _refrescar() -> void:
	var e := Datos.elemento_activo
	# con 15 elementos solo se muestra el activo; el botón Elem. (L / C) pasa al siguiente
	var txt := ""
	if e == Habilidades.D.POSTURA_FISICA:
		txt = "Postura física · habilidades de cuerpo y armas\nGastan Estamina (barra verde)"
	else:
		txt = "%s · %s  Dominio %d  ·  %d XP%s\n" % [Datos.nombre(e), Datos.categoria(e), Datos.nivel(e), Datos.xp[e], "  (afín)" if e == Datos.afinidad else ""]
		txt += "%d/%d elementos" % [Datos.ELEMENTOS.find(e) + 1, Datos.ELEMENTOS.size()]
	_info.text = txt
	for b in _botones:
		b.visible = Datos.tactil or b.action == "menu"
	_colocar_ranuras_si_cambia()
	var nombres := {"neutro": "Neutro", "lado": "Lado", "arriba": "Arriba", "abajo": "Abajo"}
	var signos := {"neutro": "N", "lado": ">", "arriba": "^", "abajo": "v"}
	for i in 4:
		var ranura: String = Datos.RANURAS[i]
		var r = Datos.tecnica(e, ranura)
		if _compacto:
			_ranuras[i].text = "%s  %s" % [signos[ranura], r["nombre"] if r else "— vacía —"]
		else:
			_ranuras[i].text = "%s\n%s" % [nombres[ranura], r["nombre"] if r else "— vacía —"]
		_ranuras[i].modulate = Datos.COLORES[e].lightened(0.4) if r else Color(1, 1, 1, 0.5)
	panel.queue_redraw()


func _colocar() -> void:
	var vs := panel.get_viewport_rect().size
	# las ranuras van entre la cruceta (izquierda) y los botones de acción (derecha) si los táctiles están a la vista
	var izq := 118.0 if Datos.tactil else 0.0
	var der := 102.0 if Datos.tactil else 0.0
	var libre := vs.x - izq - der
	_compacto = libre < 372.0
	if _compacto:
		var w := floorf(libre / 2.0)
		_zona_ranuras = Rect2(izq, vs.y - 31, w * 2.0, 29)
		for i in 4:
			var l: Label = _ranuras[i]
			l.add_theme_font_size_override("font_size", 7)
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			l.clip_text = true
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			l.size = Vector2(w - 4, 13)
			l.position = Vector2(izq + 3 + (i % 2) * w, vs.y - 30 + (i / 2) * 14)
	else:
		var x0 := izq + (libre - 372.0) / 2.0
		_zona_ranuras = Rect2(x0 - 4, vs.y - 33, 380, 30)
		for i in 4:
			var l: Label = _ranuras[i]
			l.add_theme_font_size_override("font_size", 8)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD
			l.clip_text = false
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.size = Vector2(92, 24)
			l.position = Vector2(x0 + i * 93, vs.y - 30)
	for b in _botones:
		var anclaje: Vector2 = b.get_meta("ancla")
		var desp: Vector2 = b.get_meta("desp")
		b.position = Vector2(anclaje.x * vs.x, anclaje.y * vs.y) + desp
	panel.queue_redraw()


func aviso(texto: String) -> void:
	_aviso.text = texto
	if _tw_aviso:
		_tw_aviso.kill()
	_aviso.modulate.a = 1.0
	_tw_aviso = create_tween()
	_tw_aviso.tween_interval(1.6)
	_tw_aviso.tween_property(_aviso, "modulate:a", 0.0, 0.4)


func _barra(pos: Vector2, ancho: float, valor: float, color: Color, texto: String) -> void:
	var p := panel
	p.draw_rect(Rect2(pos - Vector2(2, 2), Vector2(ancho + 4, 11)), Color(0.06, 0.03, 0.1))
	p.draw_rect(Rect2(pos, Vector2(ancho, 7)), Color(0.18, 0.12, 0.22))
	p.draw_rect(Rect2(pos, Vector2(ancho * clampf(valor, 0, 1), 7)), color)
	p.draw_rect(Rect2(pos, Vector2(ancho * clampf(valor, 0, 1), 2)), color.lightened(0.45))
	p.draw_string(ThemeDB.fallback_font, pos + Vector2(ancho + 6, 7), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1, 0.9))


func _dibujar() -> void:
	if heroe == null:
		return
	if _boton_bloquear != null:
		_boton_bloquear.visible = Datos.tactil and heroe.arma_id != "" and not ArmasAnim.anim_para(heroe.arma_id, "bloqueo").is_empty()
	var e := Datos.elemento_activo
	var c: Color = Datos.COLORES[e]
	# emblema del elemento
	panel.draw_circle(Vector2(18, 18), 12, Color(0.06, 0.03, 0.1))
	panel.draw_circle(Vector2(18, 18), 10, c.darkened(0.3))
	panel.draw_circle(Vector2(18, 16), 6, c.lightened(0.3))
	_barra(Vector2(34, 8), 110, float(heroe.vida) / heroe.vida_max, Color(0.9, 0.25, 0.35), "%d" % heroe.vida)
	_barra(Vector2(34, 21), 110, heroe.mana / heroe.mana_max, Color(0.3, 0.55, 1.0), "%d" % int(heroe.mana))
	# estamina (habilidades físicas): línea fina bajo el maná
	panel.draw_rect(Rect2(Vector2(34, 30), Vector2(110, 2)), Color(0.05, 0.03, 0.08))
	panel.draw_rect(Rect2(Vector2(34, 30), Vector2(110 * heroe.estamina / heroe.estamina_max, 2)), Color(0.4, 0.95, 0.45))
	# experiencia de nivel: barra fina dorada con el nivel y los puntos sin gastar
	var lleno := 1.0 if Datos.nivel_pj >= Datos.NIVEL_MAX else float(Datos.xp_pj) / Datos.xp_siguiente()
	var txt_nv := "Nv %d" % Datos.nivel_pj + ("  +%d pts" % Datos.puntos if Datos.puntos > 0 else "")
	_barra(Vector2(34, 34), 110, lleno, Color(1.0, 0.8, 0.3), txt_nv)
	if heroe.arma_receta != null:
		panel.draw_string(ThemeDB.fallback_font, Vector2(12, 84), "%s  %.0fs" % [heroe.arma_receta["nombre"], heroe.arma_tiempo], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Datos.COLORES[heroe.arma_receta["elemento"]].lightened(0.3))
	panel.draw_rect(_zona_ranuras, Color(0.05, 0.03, 0.09, 0.55))


# --- Controles táctiles (también funcionan con el ratón) ----------------------

func _circulo(radio: int, color: Color) -> ImageTexture:
	var img := Image.create(radio * 2, radio * 2, false, Image.FORMAT_RGBA8)
	for y in radio * 2:
		for x in radio * 2:
			var d := Vector2(x - radio + 0.5, y - radio + 0.5).length()
			if d <= radio:
				var borde := d > radio - 2
				img.set_pixel(x, y, Color(1, 1, 1, 0.55) if borde else color)
	return ImageTexture.create_from_image(img)


func _boton(accion: String, texto: String, ancla: Vector2, desp: Vector2, radio: int = 18, color := Color(0.1, 0.06, 0.16, 0.45)) -> TouchScreenButton:
	var b := TouchScreenButton.new()
	b.texture_normal = _circulo(radio, color)
	b.texture_pressed = _circulo(radio, Color(color.r + 0.3, color.g + 0.25, color.b + 0.3, 0.7))
	b.action = accion
	b.passby_press = true
	b.set_meta("ancla", ancla)
	b.set_meta("desp", desp)
	if texto.length() == 1:
		var flecha := Polygon2D.new()
		var rot: float = {"<": PI, ">": 0.0, "^": -PI / 2.0, "v": PI / 2.0}[texto]
		flecha.polygon = PackedVector2Array([Vector2(6, 0), Vector2(-4, -6), Vector2(-4, 6)])
		flecha.rotation = rot
		flecha.position = Vector2(radio, radio)
		flecha.color = Color(1, 1, 1, 0.85)
		b.add_child(flecha)
		panel.add_child(b)
		_botones.append(b)
		return b
	var l := Label.new()
	l.text = texto
	l.size = Vector2(radio * 2, radio * 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 9 if texto.length() > 2 else 12)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.1))
	l.add_theme_constant_override("outline_size", 3)
	b.add_child(l)
	panel.add_child(b)
	_botones.append(b)
	return b


func _controles_tactiles() -> void:
	_boton("izquierda", "<", Vector2(0, 1), Vector2(8, -78))
	_boton("derecha", ">", Vector2(0, 1), Vector2(76, -78))
	_boton("arriba", "^", Vector2(0, 1), Vector2(42, -112), 16)
	_boton("abajo", "v", Vector2(0, 1), Vector2(42, -44), 16)
	_boton("saltar", "Salto", Vector2(1, 1), Vector2(-50, -54), 20)
	_boton("atacar", "Combo", Vector2(1, 1), Vector2(-96, -88), 20, Color(0.4, 0.1, 0.1, 0.45))
	_boton("tecnica", "Técnica", Vector2(1, 1), Vector2(-50, -122), 20, Color(0.1, 0.2, 0.45, 0.45))
	# bloqueo: solo se ve con un arma que sepa bloquear
	_boton_bloquear = _boton("bloquear", "Bloq.", Vector2(1, 1), Vector2(-100, -138), 16, Color(0.35, 0.35, 0.4, 0.45))
	_boton("elemento", "Elem.", Vector2(1, 0), Vector2(-88, 8), 15)
	_boton("menu", "Menú", Vector2(1, 0), Vector2(-46, 8), 18, Color(0.45, 0.25, 0.05, 0.55))


var _tactil_antes = null


func _colocar_ranuras_si_cambia() -> void:
	if _tactil_antes != Datos.tactil and _ranuras.size() == 4:
		_tactil_antes = Datos.tactil
		_colocar()
