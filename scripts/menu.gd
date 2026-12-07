extends CanvasLayer
## Menú de pausa: Mapa, Inventario, Meditar y Ajustes. Desde Meditar se intenta alcanzar la Iluminación
## (la pantalla donde el jugador describe una técnica nueva y la IA la crea).

var juego: Node
var _raiz: Control
var _confirmar_borrado := false
var _pagina := "principal"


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


## Menú / Tab / M abre y cierra el menú; Esc vuelve atrás (de una página al menú principal y de ahí al juego).
## Todo se gestiona aquí para que la misma pulsación no cierre y vuelva a abrir el menú.
func _unhandled_input(event: InputEvent) -> void:
	var menu_pulsado := event.is_action_pressed("menu")
	var atras := event.is_action_pressed("ui_cancel")
	if not (menu_pulsado or atras):
		return
	if not visible:
		if get_tree().paused or (juego and juego.forja.visible):
			return
		get_viewport().set_input_as_handled()
		abrir()
		return
	get_viewport().set_input_as_handled()
	if atras and _pagina != "principal":
		_mostrar("principal")
	else:
		cerrar()


func _limpiar() -> void:
	if _raiz:
		_raiz.queue_free()
		_raiz = null


func _mostrar(pagina: String) -> void:
	_limpiar()
	_confirmar_borrado = false
	_pagina = pagina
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

var _pestana := "personaje"
const NADA := -100
var _sel := NADA  # objeto elegido: índice de la mochila, o -1 - índice del hueco si es uno puesto


func _inventario() -> void:
	var p := UI.pantalla(self, 330)
	_raiz = p[0]
	var v: VBoxContainer = p[1]
	_cabecera(v, "Inventario")
	var pestanas := HBoxContainer.new()
	for par in [["Personaje", "personaje"], ["Equipo", "equipo"]]:
		var b := UI.boton(par[0], _cambiar_pestana.bind(par[1]), 80)
		b.toggle_mode = true
		b.button_pressed = _pestana == par[1]
		pestanas.add_child(b)
	v.add_child(pestanas)
	if _pestana == "equipo":
		v.add_child(_panel_equipo())
	else:
		v.add_child(_panel_personaje())


func _cambiar_pestana(p: String) -> void:
	_pestana = p
	_sel = NADA
	_mostrar("inventario")


func _casilla(texto: String, color: Color, accion: Callable, elegida: bool, ancho: float = 24) -> Button:
	var b := UI.boton(texto, accion)
	b.custom_minimum_size = Vector2(ancho, 24)
	b.add_theme_font_size_override("font_size", 7)
	b.add_theme_color_override("font_color", color)
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.12, 0.09, 0.17) if not elegida else Color(0.26, 0.18, 0.1)
	s.border_color = color.darkened(0.2) if texto != "" else Color(0.3, 0.24, 0.4)
	s.set_border_width_all(2 if elegida else 1)
	s.set_corner_radius_all(2)
	b.add_theme_stylebox_override("normal", s)
	b.add_theme_stylebox_override("hover", s)
	b.add_theme_stylebox_override("pressed", s)
	return b


## Dos letras para el icono provisional (hasta que lleguen los dibujos de la ropa).
func _abrev(id: String) -> String:
	var n: String = Datos.OBJETOS[id]["nombre"]
	var palabras := n.split(" ")
	var ultima: String = palabras[palabras.size() - 1]
	return (palabras[0].substr(0, 1) + ultima.substr(0, 1)).to_upper()


func _panel_equipo() -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	var izq := VBoxContainer.new()
	izq.add_theme_constant_override("separation", 3)
	fila.add_child(izq)
	izq.add_child(UI.etiqueta("Puesto  ·  Defensa %d" % Datos.defensa(), 8, UI.AMBAR))
	var puesto := GridContainer.new()
	puesto.columns = 3
	puesto.add_theme_constant_override("h_separation", 3)
	puesto.add_theme_constant_override("v_separation", 3)
	for i in Datos.HUECOS.size():
		var h: String = Datos.HUECOS[i]
		if Datos.equipo.has(h):
			var id: String = Datos.equipo[h]
			puesto.add_child(_casilla(_abrev(id), Datos.RAREZAS[Datos.OBJETOS[id]["rareza"]][1], _elegir.bind(-1 - i), _sel == -1 - i, 52))
		else:
			puesto.add_child(_casilla(Datos.NOMBRE_HUECO[h], UI.SUAVE * Color(1, 1, 1, 0.6), func(): pass, false, 52))
	izq.add_child(puesto)
	izq.add_child(UI.etiqueta("Mochila  %d/%d" % [Datos.mochila.size(), Datos.MOCHILA_MAX], 8, UI.AMBAR))
	var rejilla := GridContainer.new()
	rejilla.columns = 8
	rejilla.add_theme_constant_override("h_separation", 3)
	rejilla.add_theme_constant_override("v_separation", 3)
	for i in Datos.MOCHILA_MAX:
		if i < Datos.mochila.size():
			var id: String = Datos.mochila[i]
			rejilla.add_child(_casilla(_abrev(id), Datos.RAREZAS[Datos.OBJETOS[id]["rareza"]][1], _elegir.bind(i), _sel == i))
		else:
			rejilla.add_child(_casilla("", UI.SUAVE, func(): pass, false))
	izq.add_child(rejilla)
	# ficha del objeto elegido
	var der := VBoxContainer.new()
	der.add_theme_constant_override("separation", 3)
	der.custom_minimum_size.x = 96
	fila.add_child(der)
	var id_sel := _id_elegido()
	if id_sel == "":
		var t := UI.etiqueta("Toca un objeto para verlo. Los bandidos sueltan ropa al caer.", 7, UI.SUAVE)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD
		t.custom_minimum_size.x = 96
		der.add_child(t)
		return fila
	var o: Dictionary = Datos.OBJETOS[id_sel]
	var rar: Array = Datos.RAREZAS[o["rareza"]]
	var nombre := UI.etiqueta(o["nombre"], 8, rar[1])
	nombre.autowrap_mode = TextServer.AUTOWRAP_WORD
	nombre.custom_minimum_size.x = 96
	der.add_child(nombre)
	der.add_child(UI.etiqueta("%s · %s" % [rar[0], Datos.NOMBRE_HUECO[o["hueco"]]], 7, UI.SUAVE))
	var bonos := UI.etiqueta(Datos.texto_bonos(id_sel).replace(", ", "\n"), 7)
	der.add_child(bonos)
	if _sel >= 0:
		der.add_child(UI.boton("Equipar", _equipar_sel))
	else:
		var q := UI.boton("Quitar", _quitar_sel)
		q.disabled = Datos.mochila.size() >= Datos.MOCHILA_MAX
		der.add_child(q)
	return fila


func _id_elegido() -> String:
	if _sel >= 0 and _sel < Datos.mochila.size():
		return Datos.mochila[_sel]
	if _sel < 0 and _sel > NADA:
		var h: String = Datos.HUECOS[clampi(-1 - _sel, 0, Datos.HUECOS.size() - 1)]
		return Datos.equipo.get(h, "")
	return ""


func _elegir(i: int) -> void:
	_sel = i
	_mostrar("inventario")


func _equipar_sel() -> void:
	var hueco: String = Datos.OBJETOS[Datos.mochila[_sel]]["hueco"]
	if Datos.equipar(_sel):
		_sel = -1 - Datos.HUECOS.find(hueco)
	_mostrar("inventario")


func _quitar_sel() -> void:
	if Datos.quitar(Datos.HUECOS[-1 - _sel]):
		_sel = Datos.mochila.size() - 1
	else:
		_sel = NADA
	_mostrar("inventario")


## Ficha del personaje: nivel, experiencia y los 5 atributos con su botón para gastar puntos.
func _panel_personaje() -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 2)
	c.custom_minimum_size.x = 196
	var tope := Datos.nivel_pj >= Datos.NIVEL_MAX
	var xp_txt := "nivel máximo" if tope else "%d / %d XP" % [Datos.xp_pj, Datos.xp_siguiente()]
	c.add_child(UI.etiqueta("Nivel %d  ·  %s" % [Datos.nivel_pj, xp_txt], 9, UI.AMBAR))
	c.add_child(UI.etiqueta("Vida %d  ·  Maná %d  ·  Crítico %d%%" % [Datos.vida_max_pj(), int(Datos.mana_max_pj()), int(round(Datos.prob_critico() * 100))], 7, UI.SUAVE))
	var pts := UI.etiqueta("Puntos libres: %d" % Datos.puntos, 8, UI.TINTA if Datos.puntos > 0 else UI.SUAVE)
	c.add_child(pts)
	for a in Datos.ATRIBUTOS:
		var info: Array = Datos.INFO_ATRIBUTO[a]
		var f := HBoxContainer.new()
		f.add_theme_constant_override("separation", 4)
		var nombre := UI.etiqueta(info[0], 8)
		nombre.custom_minimum_size.x = 46
		f.add_child(nombre)
		var extra := Datos.bono_equipo(a)
		var valor := UI.etiqueta(str(Datos.atributo(a)) + ("*" if extra > 0 else ""), 8, UI.AMBAR)
		valor.custom_minimum_size.x = 14
		f.add_child(valor)
		var b := UI.boton("+", _asignar.bind(a), 20)
		b.disabled = Datos.puntos <= 0
		f.add_child(b)
		var efecto := UI.etiqueta(info[1], 7, UI.SUAVE)
		f.add_child(efecto)
		c.add_child(f)
	var gastados := 0
	for a in Datos.ATRIBUTOS:
		gastados += int(Datos.atributos[a])
	c.add_child(UI.etiqueta("* incluye lo que da el equipo", 7, UI.SUAVE))
	var r := UI.boton("Reiniciar puntos", _reiniciar_atributos)
	r.disabled = gastados == 0
	c.add_child(r)
	return c


func _asignar(a: String) -> void:
	if Datos.asignar(a):
		_mostrar("inventario")


func _reiniciar_atributos() -> void:
	Datos.reiniciar_atributos()
	_mostrar("inventario")


# --- Meditar: árbol de habilidades ----------------------------------------------

## Nodos del árbol (por elemento). Para ampliarlo basta con añadir entradas: id, nombre, padre, posición
## en el lienzo y tipo ("mejora" sube un nivel de Datos.mejoras; "iluminacion" abre la creación de técnicas).
const NODOS := [
	{"id": "elemento", "nombre": "Dominio de %s", "padre": "", "pos": Vector2(90, 18), "tipo": "mejora",
		"texto": "Todo lo que hagas con este elemento quita más daño."},
	{"id": "iluminacion", "nombre": "Iluminación", "padre": "elemento", "pos": Vector2(30, 76), "tipo": "iluminacion", "libre": true,
		"texto": "Describe una técnica nueva y la IA la crea."},
	{"id": "neutro", "nombre": "Técnica neutra", "padre": "elemento", "pos": Vector2(126, 68), "tipo": "mejora",
		"texto": "Más daño en la técnica neutra."},
	{"id": "arriba", "nombre": "Técnica arriba", "padre": "neutro", "pos": Vector2(166, 26), "tipo": "mejora",
		"texto": "Más daño en la técnica hacia arriba."},
	{"id": "abajo", "nombre": "Técnica abajo", "padre": "neutro", "pos": Vector2(104, 124), "tipo": "mejora",
		"texto": "Más daño en la técnica hacia abajo."},
	{"id": "lado", "nombre": "Técnica lado", "padre": "neutro", "pos": Vector2(162, 120), "tipo": "mejora",
		"texto": "Más daño en la técnica hacia los lados."},
]

var _elem_arbol := ""
var _nodo_sel := "elemento"


func _nodo(id: String) -> Dictionary:
	for n in NODOS:
		if n["id"] == id:
			return n
	return {}


func _desbloqueado(n: Dictionary) -> bool:
	if n.get("libre", false):
		return true
	return n["padre"] == "" or Datos.mejora(_elem_arbol, n["padre"]) >= 1 or _nodo(n["padre"])["tipo"] != "mejora"


func _nombre_nodo(n: Dictionary) -> String:
	var t: String = n["nombre"]
	return t % Datos.nombre(_elem_arbol) if "%s" in t else t


func _meditar() -> void:
	if _elem_arbol == "":
		_elem_arbol = Datos.elemento_activo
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

	# panel izquierdo: elemento, experiencia y detalle del nodo elegido
	var panel := PanelContainer.new()
	panel.position = Vector2(6, 6)
	panel.custom_minimum_size = Vector2(176, 0)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.03, 0.03, 0.08, 0.8)
	estilo.border_color = Color(0.55, 0.6, 0.9, 0.6)
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(3)
	estilo.set_content_margin_all(5)
	panel.add_theme_stylebox_override("panel", estilo)
	_raiz.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	panel.add_child(v)
	v.add_child(UI.etiqueta("Meditación", 12, Color(0.8, 0.86, 1.0)))
	# 15 elementos: una fila por categoría (base, alterados, fusiones y especiales)
	var pestanas := GridContainer.new()
	pestanas.columns = 4
	pestanas.add_theme_constant_override("h_separation", 2)
	pestanas.add_theme_constant_override("v_separation", 2)
	for e in Datos.ELEMENTOS:
		var b := UI.boton(Datos.nombre(e), func(): _elem_arbol = e; _mostrar("meditar"))
		b.add_theme_font_size_override("font_size", 7)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for estado in ["normal", "hover", "pressed", "focus", "disabled"]:
			var sb: StyleBox = UI.tema().get_stylebox(estado, "Button").duplicate()
			sb.content_margin_left = 2
			sb.content_margin_right = 2
			sb.content_margin_top = 1
			sb.content_margin_bottom = 1
			b.add_theme_stylebox_override(estado, sb)
		b.toggle_mode = true
		b.button_pressed = e == _elem_arbol
		b.add_theme_color_override("font_color", Datos.COLORES[e].lightened(0.2))
		pestanas.add_child(b)
	v.add_child(pestanas)
	var afin := "  (afinidad)" if _elem_arbol == Datos.afinidad else ""
	v.add_child(UI.etiqueta("%s Nv %d · %d XP para gastar%s" % [Datos.nombre(_elem_arbol), Datos.nivel(_elem_arbol), Datos.xp[_elem_arbol], afin], 8, Datos.COLORES[_elem_arbol].lightened(0.3)))
	var sep := HSeparator.new()
	v.add_child(sep)
	var n := _nodo(_nodo_sel)
	v.add_child(UI.etiqueta(_nombre_nodo(n), 10, UI.AMBAR))
	var desc := UI.etiqueta(n["texto"], 8, UI.SUAVE)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	desc.custom_minimum_size.x = 166
	v.add_child(desc)
	if n["tipo"] == "mejora":
		var nv := Datos.mejora(_elem_arbol, n["id"])
		var tec = Datos.tecnica(_elem_arbol, n["id"]) if n["id"] != "elemento" else null
		var linea := "Nivel %d/%d · +%d%% de daño" % [nv, Datos.MEJORA_MAX, int(nv * Datos.MEJORA_POR_NIVEL * 100)]
		if tec:
			linea += "\nAhora: " + tec["nombre"]
		var l := UI.etiqueta(linea, 8)
		v.add_child(l)
		var b: Button
		if nv >= Datos.MEJORA_MAX:
			b = UI.boton("Nivel máximo", func(): pass)
			b.disabled = true
		elif not _desbloqueado(n):
			b = UI.boton("Mejora antes: " + _nombre_nodo(_nodo(n["padre"])), func(): pass)
			b.disabled = true
		else:
			var c := Datos.coste_mejora(_elem_arbol, n["id"])
			b = UI.boton("Mejorar (-%d XP)" % c, _mejorar.bind(n["id"]))
			b.disabled = Datos.xp[_elem_arbol] < c
		v.add_child(b)
	else:
		var ilum := UI.boton("Intentar alcanzar la Iluminación", _iluminacion)
		ilum.add_theme_color_override("font_color", Color(1, 0.92, 0.7))
		v.add_child(ilum)
	v.add_child(UI.boton("Volver", _mostrar.bind("principal")))

	# árbol a la derecha, alrededor de la figura que medita
	var lienzo := Control.new()
	lienzo.position = Vector2(222, 30)
	lienzo.size = Vector2(196, 150)
	lienzo.draw.connect(_dibujar_ramas.bind(lienzo))
	_raiz.add_child(lienzo)
	for nodo in NODOS:
		lienzo.add_child(_boton_nodo(nodo))


func _boton_nodo(n: Dictionary) -> Control:
	var col: Color = Datos.COLORES[_elem_arbol]
	var nv := Datos.mejora(_elem_arbol, n["id"]) if n["tipo"] == "mejora" else 0
	var abierto := _desbloqueado(n)
	var b := Button.new()
	b.size = Vector2(26, 26)
	b.position = n["pos"] - Vector2(13, 13)
	b.focus_mode = Control.FOCUS_ALL
	b.tooltip_text = _nombre_nodo(n)
	var relleno := col.darkened(0.55)
	if n["tipo"] == "iluminacion":
		relleno = Color(0.35, 0.3, 0.6)
	elif nv > 0:
		relleno = col.darkened(0.45 - nv * 0.12)
	elif not abierto:
		relleno = Color(0.15, 0.13, 0.18)
	for estado in ["normal", "hover", "pressed", "focus"]:
		var st := StyleBoxFlat.new()
		st.bg_color = relleno.lightened(0.15) if estado == "hover" else relleno
		st.border_color = UI.AMBAR if (n["id"] == _nodo_sel or estado == "hover") else (col if abierto else Color(0.35, 0.32, 0.4))
		st.set_border_width_all(2)
		st.set_corner_radius_all(13)
		b.add_theme_stylebox_override(estado, st)
	var simbolo := {"elemento": "E", "iluminacion": "?", "neutro": "N", "arriba": "^", "abajo": "v", "lado": ">"}
	b.text = simbolo.get(n["id"], "+")
	b.add_theme_font_size_override("font_size", 10)
	b.pressed.connect(func(): _nodo_sel = n["id"]; _mostrar("meditar"))
	if n["tipo"] == "mejora":
		var pips := Label.new()
		pips.text = "%d/%d" % [nv, Datos.MEJORA_MAX]
		pips.add_theme_font_size_override("font_size", 7)
		pips.add_theme_color_override("font_color", UI.AMBAR if nv > 0 else UI.SUAVE)
		pips.position = Vector2(4, 26)
		b.add_child(pips)
	if n["id"] == _nodo_sel:
		b.call_deferred("grab_focus")
	return b


func _dibujar_ramas(c: Control) -> void:
	var col: Color = Datos.COLORES[_elem_arbol]
	for n in NODOS:
		if n["padre"] == "":
			continue
		var a: Vector2 = _nodo(n["padre"])["pos"]
		var b: Vector2 = n["pos"]
		var activa := _desbloqueado(n)
		c.draw_line(a, b, Color(0.03, 0.02, 0.06, 0.8), 4.0)
		c.draw_line(a, b, Color(col, 0.9) if activa else Color(0.45, 0.42, 0.5, 0.7), 2.0)


func _mejorar(id: String) -> void:
	if Datos.mejorar(_elem_arbol, id):
		_mostrar("meditar")
		var hud = get_tree().get_first_node_in_group("hud")
		if hud:
			hud.aviso("%s sube a nivel %d" % [_nombre_nodo(_nodo(id)), Datos.mejora(_elem_arbol, id)])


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
	_npcs_ajustes(v)
	var borrar := UI.boton("Nueva partida", func(): pass)
	borrar.pressed.connect(_nueva_partida.bind(borrar))
	v.add_child(borrar)


## NPC del Creador de NPC: pegar su código para añadirlo al nivel, y lista para quitarlos.
func _npcs_ajustes(v: VBoxContainer) -> void:
	v.add_child(UI.etiqueta("NPC (Creador de NPC)", 9, UI.AMBAR))
	var fila := HBoxContainer.new()
	var campo := LineEdit.new()
	campo.placeholder_text = "Pega aquí el código BTN1… (varios, separados por comas)"
	campo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(campo)
	var aviso := UI.etiqueta("", 7, UI.SUAVE)
	fila.add_child(UI.boton("Añadir", func():
		var ok := 0
		var mal := 0
		for c in campo.text.split(",", false):
			if Datos.agregar_npc(c):
				ok += 1
			else:
				mal += 1
		Datos.guardar()
		if ok > 0:
			_mostrar("ajustes")
		else:
			aviso.text = "Código no válido" if mal > 0 else "Pega un código primero"))
	v.add_child(fila)
	v.add_child(aviso)
	for i in Datos.npcs.size():
		var n: Dictionary = Datos.npcs[i]
		var f := HBoxContainer.new()
		var l := UI.etiqueta("%s · %s · %d líneas" % [n["nombre"], Npc.NOMBRE_ROL.get(n["rol"], n["rol"]), n["dialogo"].size()], 8)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		f.add_child(l)
		f.add_child(UI.boton("Quitar", func():
			Datos.quitar_npc(i)
			Datos.guardar()
			_mostrar("ajustes")))
		v.add_child(f)


func _nueva_partida(b: Button) -> void:
	if not _confirmar_borrado:
		_confirmar_borrado = true
		b.text = "Se borrará todo. Pulsa otra vez para confirmar"
		return
	Datos.borrar_partida()
	get_tree().paused = false
	get_tree().reload_current_scene()
