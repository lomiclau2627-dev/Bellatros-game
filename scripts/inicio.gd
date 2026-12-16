extends CanvasLayer
## Antes de jugar: personalización (tono de piel, peinado y color de pelo) y ruleta de afinidad elemental.

signal empezar

## La ruleta tiene los 15 elementos del lore; cada casilla es más ancha cuanto más común es su categoría.

var _raiz: Control
var _vista: TextureRect
var _mat: ShaderMaterial
var _nombre_piel: Label
var _vista_pelo: TextureRect
var _mat_pelo: ShaderMaterial
var _nombre_pelo: Label
var _mat_ojos: ShaderMaterial
var _codigo: LineEdit
var _rueda: Control
var _resultado: Label
var _girar: Button
var _empezar: Button
var _girando := false


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_personaje()


func _limpiar() -> void:
	if _raiz:
		_raiz.queue_free()


# --- Personalización ------------------------------------------------------------

func _personaje() -> void:
	var p := UI.pantalla(self, 330, 0.82)
	_raiz = p[0]
	var v: VBoxContainer = p[1]
	v.add_child(UI.etiqueta("Crea tu personaje", 13, UI.AMBAR))
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	v.add_child(fila)
	# vista previa grande con la pose de pie
	var marco := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.16, 0.2, 0.3)
	s.set_corner_radius_all(3)
	marco.add_theme_stylebox_override("panel", s)
	_vista = TextureRect.new()
	var at := AtlasTexture.new()
	at.atlas = load("res://assets/sprites/heroe_poses.png")
	at.region = Rect2(14, 10, 44, 60)  # solo el cuerpo, para verlo grande
	_vista.texture = at
	_vista.custom_minimum_size = Vector2(130, 130)
	_vista.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vista.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var sh := Shader.new()
	sh.code = Personaje.SHADER_DESTELLO
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_vista.material = _mat
	marco.add_child(_vista)
	# el pelo, encima, con la misma región de la hoja y teñido del color elegido
	_vista_pelo = TextureRect.new()
	_vista_pelo.custom_minimum_size = _vista.custom_minimum_size
	_vista_pelo.expand_mode = _vista.expand_mode
	_vista_pelo.stretch_mode = _vista.stretch_mode
	var shp := Shader.new()
	shp.code = Personaje.SHADER_TINTE
	_mat_pelo = ShaderMaterial.new()
	_mat_pelo.shader = shp
	_vista_pelo.material = _mat_pelo
	# los ojos, debajo del pelo, teñidos del color elegido
	var vo := TextureRect.new()
	vo.custom_minimum_size = _vista.custom_minimum_size
	vo.expand_mode = _vista.expand_mode
	vo.stretch_mode = _vista.stretch_mode
	var ato := AtlasTexture.new()
	ato.atlas = load("res://assets/sprites/ojos.png")
	ato.region = at.region
	vo.texture = ato
	_mat_ojos = ShaderMaterial.new()
	var sho := Shader.new()
	sho.code = Personaje.SHADER_OJOS  # solo el iris toma el color; el blanco del ojo sigue blanco
	_mat_ojos.shader = sho
	vo.material = _mat_ojos
	marco.add_child(vo)
	marco.move_child(vo, 1)
	marco.add_child(_vista_pelo)
	fila.add_child(marco)
	var der := VBoxContainer.new()
	der.add_theme_constant_override("separation", 5)
	der.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(der)
	der.add_child(UI.etiqueta("Tono de piel", 10))
	var tonos := HBoxContainer.new()
	tonos.add_theme_constant_override("separation", 4)
	for i in Datos.PIELES.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(24, 24)
		b.focus_mode = Control.FOCUS_ALL
		var col: Color = Datos.PIELES[i][1][1]
		for estado in ["normal", "hover", "pressed", "focus"]:
			var st := StyleBoxFlat.new()
			st.bg_color = col
			st.border_color = UI.AMBAR if estado != "normal" else Color(0.06, 0.03, 0.1)
			st.set_border_width_all(2)
			st.set_corner_radius_all(12)
			b.add_theme_stylebox_override(estado, st)
		b.pressed.connect(_elegir_piel.bind(i))
		tonos.add_child(b)
	der.add_child(tonos)
	_nombre_piel = UI.etiqueta("", 9, UI.SUAVE)
	der.add_child(_nombre_piel)
	# peinado: flechas para pasar de uno a otro (cómodo en el móvil)
	var fp := HBoxContainer.new()
	fp.add_theme_constant_override("separation", 4)
	fp.add_child(UI.boton("<", _pasar_pelo.bind(-1)))
	_nombre_pelo = UI.etiqueta("", 9)
	_nombre_pelo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nombre_pelo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fp.add_child(_nombre_pelo)
	fp.add_child(UI.boton(">", _pasar_pelo.bind(1)))
	der.add_child(fp)
	var colores := HBoxContainer.new()
	colores.add_theme_constant_override("separation", 3)
	for col in Datos.COLORES_PELO:
		var b := Button.new()
		b.custom_minimum_size = Vector2(18, 18)
		for estado in ["normal", "hover", "pressed", "focus"]:
			var st := StyleBoxFlat.new()
			st.bg_color = col
			st.border_color = UI.AMBAR if estado != "normal" else Color(0.06, 0.03, 0.1)
			st.set_border_width_all(2)
			st.set_corner_radius_all(9)
			b.add_theme_stylebox_override(estado, st)
		b.pressed.connect(_elegir_color_pelo.bind(col))
		colores.add_child(b)
	der.add_child(colores)
	der.add_child(UI.etiqueta("Ojos", 9))
	var ojos := HBoxContainer.new()
	ojos.add_theme_constant_override("separation", 3)
	for col in Datos.COLORES_OJOS:
		ojos.add_child(_muestra(col, _elegir_ojos.bind(col)))
	der.add_child(ojos)
	# código del Creador de personajes (web)
	var fc := HBoxContainer.new()
	fc.add_theme_constant_override("separation", 4)
	_codigo = LineEdit.new()
	_codigo.placeholder_text = "Código del Creador"
	_codigo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_codigo.add_theme_font_size_override("font_size", 8)
	_codigo.text_submitted.connect(func(_t): _cargar_codigo())
	fc.add_child(_codigo)
	fc.add_child(UI.boton("Cargar", _cargar_codigo))
	der.add_child(fc)
	var fs := HBoxContainer.new()
	fs.add_theme_constant_override("separation", 4)
	var mh := UI.boton("Mis hojas", _mis_hojas)
	mh.add_theme_font_size_override("font_size", 10)
	fs.add_child(mh)
	var sig := UI.boton("Siguiente", _ruleta)
	sig.add_theme_font_size_override("font_size", 10)
	sig.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fs.add_child(sig)
	der.add_child(fs)
	_ver_piel()
	_ver_pelo()
	_elegir_ojos(Datos.color_ojos)
	sig.grab_focus()


var mis_hojas: Control


func _mis_hojas() -> void:
	mis_hojas = preload("res://scripts/mis_hojas.gd").new()
	mis_hojas.set_anchors_preset(Control.PRESET_FULL_RECT)
	mis_hojas.cerrar.connect(func():
		mis_hojas.queue_free()
		mis_hojas = null)
	add_child(mis_hojas)


func _muestra(col: Color, al_pulsar: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(18, 18)
	for estado in ["normal", "hover", "pressed", "focus"]:
		var st := StyleBoxFlat.new()
		st.bg_color = col
		st.border_color = UI.AMBAR if estado != "normal" else Color(0.06, 0.03, 0.1)
		st.set_border_width_all(2)
		st.set_corner_radius_all(9)
		b.add_theme_stylebox_override(estado, st)
	b.pressed.connect(al_pulsar)
	return b


func _elegir_ojos(col: Color) -> void:
	Datos.color_ojos = col
	_mat_ojos.set_shader_parameter("tinte", col)


func _elegir_piel(i: int) -> void:
	Datos.piel = i
	Datos.piel_libre = ""
	_ver_piel()


func _ver_piel() -> void:
	var tonos: Array = Datos.tonos_piel()
	_mat.set_shader_parameter("usar_piel", true)
	_mat.set_shader_parameter("piel_luz", tonos[0])
	_mat.set_shader_parameter("piel_media", tonos[1])
	_mat.set_shader_parameter("piel_sombra", tonos[2])
	_nombre_piel.text = "Piel: " + ("a tu gusto" if Datos.piel_libre != "" else Datos.PIELES[Datos.piel][0])


func _cargar_codigo() -> void:
	if Datos.aplicar_codigo(_codigo.text):
		_ver_piel()
		_ver_pelo()
		_elegir_ojos(Datos.color_ojos)
		_codigo.text = ""
		_codigo.placeholder_text = "Personaje cargado"
	else:
		_codigo.text = ""
		_codigo.placeholder_text = "Código no válido"


func _pasar_pelo(paso: int) -> void:
	var i := 0
	for k in Datos.PELOS.size():
		if Datos.PELOS[k][0] == Datos.pelo:
			i = k
	Datos.pelo = Datos.PELOS[posmod(i + paso, Datos.PELOS.size())][0]
	_ver_pelo()


func _elegir_color_pelo(col: Color) -> void:
	Datos.color_pelo = col
	if Datos.pelo == "":
		Datos.pelo = Datos.PELOS[1][0]  # elegir un color sin pelo pone el primer peinado
	_ver_pelo()


func _ver_pelo() -> void:
	var nombre := "Sin pelo"
	for x in Datos.PELOS:
		if x[0] == Datos.pelo:
			nombre = x[1]
	_nombre_pelo.text = "Pelo: " + nombre
	_mat_pelo.set_shader_parameter("tinte", Datos.color_pelo)
	if Datos.pelo == "":
		_vista_pelo.texture = null
		return
	var at := AtlasTexture.new()
	at.atlas = load("res://assets/sprites/pelos/%s.png" % Datos.pelo)
	at.region = (_vista.texture as AtlasTexture).region
	_vista_pelo.texture = at


# --- Ruleta de afinidad ---------------------------------------------------------

func _ruleta() -> void:
	Datos.guardar()
	_limpiar()
	var p := UI.pantalla(self, 350, 0.82)
	_raiz = p[0]
	var v: VBoxContainer = p[1]
	v.add_child(UI.etiqueta("Ruleta de afinidad", 13, UI.AMBAR))
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	v.add_child(fila)
	var zona := Control.new()
	zona.custom_minimum_size = Vector2(150, 150)
	fila.add_child(zona)
	_rueda = Control.new()
	_rueda.size = Vector2(144, 144)
	_rueda.position = Vector2(3, 5)
	_rueda.pivot_offset = _rueda.size / 2.0
	_rueda.draw.connect(_dibujar_rueda)
	zona.add_child(_rueda)
	var flecha := Control.new()
	flecha.size = Vector2(150, 150)
	flecha.draw.connect(func():
		flecha.draw_colored_polygon(PackedVector2Array([Vector2(68, 0), Vector2(82, 0), Vector2(75, 14)]), UI.AMBAR)
		flecha.draw_polyline(PackedVector2Array([Vector2(68, 0), Vector2(82, 0), Vector2(75, 14), Vector2(68, 0)]), Color(0.06, 0.03, 0.1), 1.0))
	zona.add_child(flecha)
	var der := VBoxContainer.new()
	der.add_theme_constant_override("separation", 5)
	der.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(der)
	var info := UI.etiqueta("La ruleta decide tu elemento afín entre los 15 de Belatross. Empiezas con él y ganas un 50% más de experiencia de ese elemento. Los base salen más; los especiales (Luz, Oscuridad, Cósmico) son raros.", 8, UI.SUAVE)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD
	info.custom_minimum_size.x = 170
	der.add_child(info)
	_resultado = UI.etiqueta("", 10, UI.AMBAR)
	_resultado.autowrap_mode = TextServer.AUTOWRAP_WORD
	_resultado.custom_minimum_size.x = 170
	der.add_child(_resultado)
	_girar = UI.boton("Girar la ruleta", _girar_ruleta)
	_girar.add_theme_font_size_override("font_size", 10)
	der.add_child(_girar)
	_empezar = UI.boton("Empezar la aventura", _empezar_juego)
	_empezar.add_theme_font_size_override("font_size", 10)
	der.add_child(_empezar)
	if Datos.afinidad != "":
		# ya giró en esta partida: la ruleta queda donde cayó
		_rueda.rotation = _angulo_para(Datos.ELEMENTOS.find(Datos.afinidad), 0.0)
		_resultado.text = "Tu afinidad: %s (%s)" % [Datos.nombre(Datos.afinidad), Datos.categoria(Datos.afinidad)]
		_girar.visible = false
		_empezar.grab_focus()
	else:
		_empezar.visible = false
		_girar.grab_focus()


func _elem_segmento(i: int) -> String:
	return Datos.ELEMENTOS[i % Datos.ELEMENTOS.size()]


func _peso(i: int) -> float:
	return Datos.PESO_CATEGORIA[Datos.categoria(_elem_segmento(i))]


func _peso_total() -> float:
	var t := 0.0
	for i in Datos.ELEMENTOS.size():
		t += _peso(i)
	return t


## Ángulo (desde arriba, en radianes) donde empieza la casilla i y cuánto mide.
func _casilla(i: int) -> Vector2:
	var total := _peso_total()
	var ini := 0.0
	for k in i:
		ini += _peso(k)
	return Vector2(ini / total * TAU, _peso(i) / total * TAU)


func _dibujar_rueda() -> void:
	var c := _rueda.size / 2.0
	var r := c.x - 2
	var oscuro := Color(0.06, 0.03, 0.1)
	_rueda.draw_circle(c, r + 2, oscuro)
	for i in Datos.ELEMENTOS.size():
		var cas := _casilla(i)
		var a0 := -PI / 2.0 + cas.x
		var pts := PackedVector2Array([c])
		for k in 9:
			pts.append(c + Vector2.from_angle(a0 + cas.y * k / 8.0) * r)
		var col: Color = Datos.COLORES[_elem_segmento(i)]
		_rueda.draw_colored_polygon(pts, col.darkened(0.12 if i % 2 else 0.0))
		_rueda.draw_line(c, c + Vector2.from_angle(a0) * r, oscuro, 1.0)
		# el nombre va a lo largo del radio, así cabe también en las casillas estrechas
		var medio := a0 + cas.y / 2.0
		var izquierda := cos(medio) < 0.0
		# en la mitad izquierda se gira media vuelta para que el texto no quede del revés
		_rueda.draw_set_transform(c + Vector2.from_angle(medio) * r * (0.94 if izquierda else 0.3), medio + (PI if izquierda else 0.0))
		_rueda.draw_string(ThemeDB.fallback_font, Vector2(0, 2), Datos.nombre(_elem_segmento(i)), HORIZONTAL_ALIGNMENT_LEFT if not izquierda else HORIZONTAL_ALIGNMENT_RIGHT, r * 0.64, 6, oscuro)
		_rueda.draw_set_transform(Vector2.ZERO, 0.0)
	_rueda.draw_circle(c, 9, oscuro)
	_rueda.draw_circle(c, 6, UI.AMBAR)


## Rotación que deja el centro de la casilla i bajo la flecha de arriba (+ un desvío dentro de la casilla).
func _angulo_para(i: int, vueltas: float, desvio: float = 0.0) -> float:
	var cas := _casilla(i)
	return -(cas.x + cas.y * (0.5 + desvio)) + vueltas * TAU


func _girar_ruleta() -> void:
	if _girando:
		return
	_girando = true
	_girar.disabled = true
	# sorteo con peso: las casillas anchas (elementos base) salen más que las estrechas (especiales)
	var tirada := randf() * _peso_total()
	var seg := 0
	while seg < Datos.ELEMENTOS.size() - 1 and tirada >= _peso(seg):
		tirada -= _peso(seg)
		seg += 1
	var final := _angulo_para(seg, 6.0, randf_range(-0.32, 0.32))
	var tw := create_tween()
	tw.tween_property(_rueda, "rotation", final, 3.6).from(0.0).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_fin_giro.bind(_elem_segmento(seg)))


func _fin_giro(elem: String) -> void:
	_girando = false
	Datos.afinidad = elem
	Datos.elemento_activo = elem
	Datos.guardar()
	Datos.cambio_estado.emit()
	_resultado.text = "Tu afinidad: %s (%s)" % [Datos.nombre(elem), Datos.categoria(elem)]
	_resultado.add_theme_color_override("font_color", Datos.COLORES[elem].lightened(0.3))
	_girar.visible = false
	_empezar.visible = true
	_empezar.grab_focus()
	var tw := _rueda.create_tween()
	tw.tween_property(_rueda, "scale", Vector2.ONE * 1.08, 0.08)
	tw.tween_property(_rueda, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)


func _empezar_juego() -> void:
	Datos.guardar()
	empezar.emit()
	get_tree().paused = false
	queue_free()
