extends CanvasLayer
## Menú de pausa: Mapa, Inventario, Meditar y Ajustes. Desde Meditar se intenta alcanzar la Iluminación
## (la pantalla donde el jugador describe una técnica nueva y la IA la crea).

var juego: Node
var _raiz: Control
var _confirmar_borrado := false


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func abrir(pagina: String = "principal") -> void:
	visible = true
	get_tree().paused = true
	_mostrar(pagina)


func cerrar() -> void:
	_limpiar()
	visible = false
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		cerrar()


func _limpiar() -> void:
	if _raiz:
		_raiz.queue_free()
		_raiz = null


func _mostrar(pagina: String) -> void:
	_limpiar()
	_confirmar_borrado = false
	match pagina:
		"mapa":
			_mapa()
		"inventario":
			_inventario()
		"meditar":
			_meditar()
		"ajustes":
			_ajustes()
		_:
			_principal()


func _cabecera(v: VBoxContainer, titulo: String) -> void:
	var fila := HBoxContainer.new()
	var t := UI.etiqueta(titulo, 12, UI.AMBAR)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(t)
	fila.add_child(UI.boton("Volver", _mostrar.bind("principal")))
	v.add_child(fila)


# --- Principal ----------------------------------------------------------------

func _principal() -> void:
	var p := UI.pantalla(self, 220)
	_raiz = p[0]
	var v: VBoxContainer = p[1]
	var t := UI.etiqueta("Menú", 13, UI.AMBAR)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var rejilla := GridContainer.new()
	rejilla.columns = 2
	rejilla.add_theme_constant_override("h_separation", 6)
	rejilla.add_theme_constant_override("v_separation", 6)
	for op in [["Mapa", "mapa"], ["Inventario", "inventario"], ["Meditar", "meditar"], ["Ajustes", "ajustes"]]:
		var b := UI.boton(op[0], _mostrar.bind(op[1]), 100)
		b.custom_minimum_size.y = 30
		b.add_theme_font_size_override("font_size", 10)
		rejilla.add_child(b)
	v.add_child(rejilla)
	var volver := UI.boton("Volver al juego", cerrar)
	v.add_child(volver)
	rejilla.get_child(0).grab_focus()


# --- Mapa ---------------------------------------------------------------------

func _mapa() -> void:
	var p := UI.pantalla(self, 340)
	_raiz = p[0]
	var v: VBoxContainer = p[1]
	_cabecera(v, "Mapa")
	var lienzo := Control.new()
	lienzo.custom_minimum_size = Vector2(320, 120)
	lienzo.draw.connect(_dibujar_mapa.bind(lienzo))
	v.add_child(lienzo)
	v.add_child(UI.etiqueta("Primer nivel: la ciudadela nevada. Las demás regiones se abrirán al avanzar.", 8, UI.SUAVE))


func _dibujar_mapa(c: Control) -> void:
	var f := ThemeDB.fallback_font
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.12, 0.1, 0.16))
	# tierra y mar dibujados a mano
	c.draw_colored_polygon(PackedVector2Array([Vector2(14, 96), Vector2(40, 30), Vector2(110, 14), Vector2(200, 22), Vector2(290, 18), Vector2(310, 70), Vector2(260, 108), Vector2(120, 112)]), Color(0.32, 0.36, 0.3))
	c.draw_colored_polygon(PackedVector2Array([Vector2(40, 30), Vector2(110, 14), Vector2(150, 40), Vector2(90, 58)]), Color(0.85, 0.9, 0.96))
	var nodos := [[Vector2(78, 40), "Ciudadela nevada", true], [Vector2(150, 76), "???", false], [Vector2(222, 50), "???", false], [Vector2(280, 86), "???", false]]
	for i in nodos.size() - 1:
		var a: Vector2 = nodos[i][0]
		var b: Vector2 = nodos[i + 1][0]
		for k in 10:
			if k % 2 == 0:
				c.draw_line(a.lerp(b, k / 10.0), a.lerp(b, (k + 1) / 10.0), Color(0.9, 0.8, 0.6, 0.7), 1.0)
	for n in nodos:
		var pos: Vector2 = n[0]
		var actual: bool = n[2]
		c.draw_circle(pos, 6, Color(0.06, 0.03, 0.1))
		c.draw_circle(pos, 4, UI.AMBAR if actual else Color(0.4, 0.38, 0.45))
		var negro := Color(0.05, 0.03, 0.08)
		c.draw_string_outline(f, pos + Vector2(-40, 16), n[1], HORIZONTAL_ALIGNMENT_CENTER, 80, 8, 3, negro)
		c.draw_string(f, pos + Vector2(-40, 16), n[1], HORIZONTAL_ALIGNMENT_CENTER, 80, 8, UI.TINTA if actual else UI.SUAVE)
		if actual:
			c.draw_string_outline(f, pos + Vector2(-40, -10), "Estás aquí", HORIZONTAL_ALIGNMENT_CENTER, 80, 8, 3, negro)
			c.draw_string(f, pos + Vector2(-40, -10), "Estás aquí", HORIZONTAL_ALIGNMENT_CENTER, 80, 8, UI.AMBAR)


# --- Inventario ---------------------------------------------------------------

func _inventario() -> void:
	var p := UI.pantalla(self, 300)
	_raiz = p[0]
	var v: VBoxContainer = p[1]
	_cabecera(v, "Inventario")
	var rejilla := GridContainer.new()
	rejilla.columns = 8
	rejilla.add_theme_constant_override("h_separation", 4)
	rejilla.add_theme_constant_override("v_separation", 4)
	for i in 24:
		var hueco := Panel.new()
		hueco.custom_minimum_size = Vector2(28, 28)
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.12, 0.09, 0.17)
		s.border_color = Color(0.3, 0.24, 0.4)
		s.set_border_width_all(1)
		s.set_corner_radius_all(2)
		hueco.add_theme_stylebox_override("panel", s)
		rejilla.add_child(hueco)
	v.add_child(rejilla)
	v.add_child(UI.etiqueta("Aún no llevas nada. Lo que encuentres aparecerá aquí.", 8, UI.SUAVE))


# --- Meditar ------------------------------------------------------------------

func _meditar() -> void:
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.theme = UI.tema()
	add_child(_raiz)
	var img := TextureRect.new()
	img.texture = load("res://assets/ui/meditacion.png")
	img.set_anchors_preset(Control.PRESET_FULL_RECT)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_raiz.add_child(img)
	# estrellas que titilan sobre la imagen
	var estrellas := CPUParticles2D.new()
	estrellas.amount = 24
	estrellas.lifetime = 3.0
	estrellas.preprocess = 3.0
	estrellas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	estrellas.emission_rect_extents = Vector2(220, 60)
	estrellas.position = Vector2(210, 60)
	estrellas.gravity = Vector2.ZERO
	estrellas.initial_velocity_max = 0.0
	estrellas.texture = VFX.brillo()
	estrellas.scale_amount_min = 0.04
	estrellas.scale_amount_max = 0.09
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 0.95, 0.8, 0), Color(1, 0.95, 0.8, 1), Color(1, 0.95, 0.8, 0)])
	g.offsets = PackedFloat32Array([0, 0.5, 1])
	estrellas.color_ramp = g
	estrellas.material = VFX.aditivo()
	_raiz.add_child(estrellas)
	var panel := PanelContainer.new()
	panel.position = Vector2(8, 8)
	panel.custom_minimum_size = Vector2(196, 0)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.03, 0.03, 0.08, 0.78)
	estilo.border_color = Color(0.55, 0.6, 0.9, 0.6)
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(3)
	estilo.set_content_margin_all(6)
	panel.add_theme_stylebox_override("panel", estilo)
	_raiz.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	panel.add_child(v)
	v.add_child(UI.etiqueta("Meditación", 12, Color(0.8, 0.86, 1.0)))
	v.add_child(UI.etiqueta("Bajo el árbol viejo repasas lo aprendido.", 8, UI.SUAVE))
	var nombres := {"neutro": "Neutro", "lado": "Lado", "arriba": "Arriba", "abajo": "Abajo"}
	for e in Datos.ELEMENTOS:
		var afin := "  (afinidad)" if e == Datos.afinidad else ""
		v.add_child(UI.etiqueta("%s  Nv %d · %d XP%s" % [e.capitalize(), Datos.nivel(e), Datos.xp[e], afin], 9, Datos.COLORES[e].lightened(0.3)))
		var partes := []
		for r in Datos.RANURAS:
			var t = Datos.tecnica(e, r)
			partes.append("%s: %s" % [nombres[r], t["nombre"] if t else "—"])
		var l := UI.etiqueta("%s\n%s" % [" · ".join(partes.slice(0, 2)), " · ".join(partes.slice(2, 4))], 7, UI.SUAVE)
		v.add_child(l)
	var ilum := UI.boton("Intentar alcanzar la Iluminación", _iluminacion)
	ilum.add_theme_color_override("font_color", Color(1, 0.92, 0.7))
	v.add_child(ilum)
	v.add_child(UI.boton("Volver", _mostrar.bind("principal")))
	ilum.grab_focus()


func _iluminacion() -> void:
	_limpiar()
	visible = false
	juego.forja.abrir()


## Al cerrar la Iluminación sin aprender nada se vuelve a la Meditación.
func volver_de_iluminacion(aprendida: bool) -> void:
	if aprendida:
		get_tree().paused = false
	else:
		abrir("meditar")


# --- Ajustes ------------------------------------------------------------------

func _ajustes() -> void:
	var p := UI.pantalla(self, 280)
	_raiz = p[0]
	var v: VBoxContainer = p[1]
	_cabecera(v, "Ajustes")
	for op in [["Sacudida de pantalla", "sacudida"], ["Números de daño", "numeros"], ["Controles táctiles", "tactil"]]:
		var c := CheckButton.new()
		c.text = op[0]
		c.button_pressed = Datos.get(op[1])
		c.toggled.connect(func(on): Datos.set(op[1], on); Datos.guardar(); Datos.cambio_estado.emit())
		v.add_child(c)
	var fila := HBoxContainer.new()
	fila.add_child(UI.etiqueta("Clave API de Claude:", 8, UI.SUAVE))
	var clave := LineEdit.new()
	clave.secret = true
	clave.text = Datos.api_key
	clave.placeholder_text = "opcional: sin clave se usa el intérprete básico"
	clave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clave.text_changed.connect(func(t): Datos.api_key = t.strip_edges(); Datos.guardar())
	fila.add_child(clave)
	v.add_child(fila)
	var borrar := UI.boton("Nueva partida", func(): pass)
	borrar.pressed.connect(_nueva_partida.bind(borrar))
	v.add_child(borrar)


func _nueva_partida(b: Button) -> void:
	if not _confirmar_borrado:
		_confirmar_borrado = true
		b.text = "Se borrará todo. Pulsa otra vez para confirmar"
		return
	Datos.borrar_partida()
	get_tree().paused = false
	get_tree().reload_current_scene()
