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


## Desde el menú principal: al entrar en Meditar se ve primero la presentación de los núcleos.
func _entrar(pagina: String) -> void:
	if pagina == "meditar":
		_tab_med = "inicio"
	_mostrar(pagina)


func _cabecera(v: VBoxContainer, titulo: String) -> void:
	var fila := HBoxContainer.new()
	var t := UI.etiqueta(titulo, 12, UI.AMBAR)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(t)
	fila.add_child(UI.boton("Volver", _mostrar.bind("principal")))
	v.add_child(fila)


# --- Principal ----------------------------------------------------------------
## Menú en forma de pergamino (diseño de Lomi, 17/12): rollos arriba y abajo, papel con adornos en las esquinas,
## las cuatro entradas separadas por filetes y una espada que señala la elegida. Sin fondo propio (Lomi pidió
## omitirlo): se ve el juego oscurecido detrás. Dibujado por código como provisional (UI-MENU-PERGAMINO en
## docs/REGISTRO_RECURSOS.md).

const PAPEL := Color(0.92, 0.84, 0.66)
const PAPEL_SOMBRA := Color(0.78, 0.66, 0.47)
const TINTA_PERGAMINO := Color(0.3, 0.17, 0.11)
const ADORNO := Color(0.55, 0.41, 0.28)
const PERGAMINO_PNG := "res://assets/ui/menu/pergamino.png"  # tools/preparar_pergamino.py
const ENTRADAS := [["Mapa", "mapa"], ["Ajustes", "ajustes"], ["Meditar", "meditar"], ["Inventario", "inventario"]]
var _espada: Control
static var _fuente_pergamino: FontVariation


## Letra de las entradas: Cinzel (OFL, assets/fuentes) en negrita, sin suavizado y sin sobremuestreo, para que
## se vea en píxeles como la serif del diseño de Lomi.
static func fuente_pergamino() -> FontVariation:
	if _fuente_pergamino:
		return _fuente_pergamino
	var base := (load("res://assets/fuentes/Cinzel.ttf") as FontFile).duplicate() as FontFile
	base.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	base.hinting = TextServer.HINTING_NONE
	base.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	base.oversampling = 1.0
	_fuente_pergamino = FontVariation.new()
	_fuente_pergamino.base_font = base
	_fuente_pergamino.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 900}
	return _fuente_pergamino


func _principal() -> void:
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.theme = UI.tema()
	var fondo := ColorRect.new()
	fondo.color = Color(0.03, 0.01, 0.06, 0.6)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(centro)
	var perg := Control.new()
	perg.name = "Pergamino"
	var tex: Texture2D = load(PERGAMINO_PNG) if ResourceLoader.exists(PERGAMINO_PNG) else null
	if tex:
		# el pergamino de Lomi (UI-MENU-PERGAMINO): sus rollos y adornos ya vienen dibujados
		perg.custom_minimum_size = Vector2(round(206.0 * tex.get_width() / tex.get_height()), 206)
		var tr := TextureRect.new()
		tr.name = "Papel"
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		tr.size = perg.custom_minimum_size
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		perg.add_child(tr)
	else:
		perg.custom_minimum_size = Vector2(236, 206)
		perg.draw.connect(_dibujar_pergamino.bind(perg))
	centro.add_child(perg)
	add_child(raiz)
	_raiz = raiz
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 0)
	lista.size = Vector2(180, 112)
	lista.position = Vector2(round((perg.custom_minimum_size.x - 180) / 2.0), 50 if tex else 40)
	perg.add_child(lista)
	_espada = Control.new()
	_espada.name = "Espada"
	_espada.custom_minimum_size = Vector2(22, 8)
	_espada.size = _espada.custom_minimum_size
	_espada.draw.connect(_dibujar_espada)
	_espada.mouse_filter = Control.MOUSE_FILTER_IGNORE
	perg.add_child(_espada)
	var primero: Button = null
	for i in ENTRADAS.size():
		if i > 0:
			var filete := Control.new()
			filete.custom_minimum_size = Vector2(180, 6)
			filete.draw.connect(_dibujar_filete.bind(filete, 34.0))
			lista.add_child(filete)
		var b := Button.new()
		b.name = "Entrada_" + ENTRADAS[i][1]
		b.text = ENTRADAS[i][0].to_upper()
		b.focus_mode = Control.FOCUS_ALL
		b.custom_minimum_size = Vector2(180, 20)
		b.add_theme_font_override("font", fuente_pergamino())
		b.add_theme_font_size_override("font_size", 13)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, TINTA_PERGAMINO if c == "font_color" else Color(0.55, 0.12, 0.08))
		b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
		var vacia := StyleBoxEmpty.new()
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, vacia)
		b.pressed.connect(_entrar.bind(ENTRADAS[i][1]))
		b.focus_entered.connect(_senalar.bind(b))
		b.mouse_entered.connect(b.grab_focus)
		lista.add_child(b)
		if primero == null:
			primero = b
	var cerrar_b := UI.boton("X", cerrar, 16)
	cerrar_b.name = "Cerrar"
	cerrar_b.tooltip_text = "Volver al juego"
	cerrar_b.add_theme_font_size_override("font_size", 8)
	cerrar_b.add_theme_color_override("font_color", TINTA_PERGAMINO)
	var caja := StyleBoxFlat.new()
	caja.bg_color = PAPEL_SOMBRA
	caja.border_color = ADORNO
	caja.set_border_width_all(1)
	caja.set_corner_radius_all(8)
	caja.set_content_margin_all(0)
	for st in ["normal", "hover", "pressed", "focus"]:
		cerrar_b.add_theme_stylebox_override(st, caja)
	cerrar_b.custom_minimum_size = Vector2(15, 15)
	cerrar_b.position = Vector2(perg.custom_minimum_size.x - 62, 13) if tex else Vector2(196, 26)
	cerrar_b.size = Vector2(15, 15)
	perg.add_child(cerrar_b)
	primero.grab_focus()
	_senalar.call_deferred(primero)


## Coloca la espada a la izquierda del texto de la entrada elegida.
func _senalar(b: Button) -> void:
	if not is_instance_valid(_espada) or not is_instance_valid(b):
		return
	var fuente := b.get_theme_font("font")
	var ancho := fuente.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var lista := b.get_parent() as Control
	_espada.position = lista.position + b.position + Vector2((b.size.x - ancho) / 2.0 - 26, b.size.y / 2.0 - 4)


func _dibujar_espada() -> void:
	var c := _espada
	c.draw_rect(Rect2(10, 3, 12, 2), Color(0.85, 0.87, 0.92))  # hoja
	c.draw_rect(Rect2(10, 5, 12, 1), Color(0.55, 0.58, 0.66))
	c.draw_colored_polygon(PackedVector2Array([Vector2(22, 3), Vector2(24, 4), Vector2(22, 6)]), Color(0.85, 0.87, 0.92))  # punta
	c.draw_rect(Rect2(8, 0, 2, 8), Color(0.78, 0.6, 0.22))  # guarda
	c.draw_rect(Rect2(3, 3, 5, 2), Color(0.55, 0.16, 0.14))  # empuñadura
	c.draw_circle(Vector2(2, 4), 1.6, Color(0.78, 0.6, 0.22))  # pomo


## Filete con un rombo en el centro, como en el diseño.
func _dibujar_filete(c: Control, medio: float) -> void:
	var y := c.size.y / 2.0
	var cx := c.size.x / 2.0
	c.draw_line(Vector2(cx - medio, y), Vector2(cx - 4, y), ADORNO, 1.0)
	c.draw_line(Vector2(cx + 4, y), Vector2(cx + medio, y), ADORNO, 1.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(cx, y - 2.5), Vector2(cx + 3, y), Vector2(cx, y + 2.5), Vector2(cx - 3, y)]), ADORNO)
	c.draw_circle(Vector2(cx - medio, y), 1.0, ADORNO)
	c.draw_circle(Vector2(cx + medio, y), 1.0, ADORNO)


func _dibujar_pergamino(c: Control) -> void:
	var w := c.size.x
	var h := c.size.y
	# papel con los bordes laterales rasgados
	var papel := Rect2(18, 16, w - 36, h - 32)
	var borde := PackedVector2Array()
	var paso := 7.0
	var y := papel.position.y
	var i := 0
	while y <= papel.end.y:
		borde.append(Vector2(papel.position.x + (1.5 if i % 3 == 1 else (-1.0 if i % 3 == 2 else 0.0)), y))
		y += paso
		i += 1
	y = papel.end.y
	i = 0
	while y >= papel.position.y:
		borde.append(Vector2(papel.end.x + (-1.5 if i % 3 == 1 else (1.0 if i % 3 == 2 else 0.0)), y))
		y -= paso
		i += 1
	c.draw_colored_polygon(borde, PAPEL_SOMBRA)
	c.draw_rect(papel.grow(-3), PAPEL)
	c.draw_rect(papel.grow(-3), Color(PAPEL_SOMBRA, 0.35), false, 2.0)
	# adornos de las esquinas
	var r := papel.grow(-9)
	for esq in [[r.position, Vector2(1, 1)], [Vector2(r.end.x, r.position.y), Vector2(-1, 1)], [Vector2(r.position.x, r.end.y), Vector2(1, -1)], [r.end, Vector2(-1, -1)]]:
		var p: Vector2 = esq[0]
		var d: Vector2 = esq[1]
		c.draw_line(p, p + Vector2(18 * d.x, 0), ADORNO, 1.0)
		c.draw_line(p, p + Vector2(0, 18 * d.y), ADORNO, 1.0)
		c.draw_arc(p + Vector2(5 * d.x, 5 * d.y), 3.0, 0, TAU, 10, ADORNO, 1.0)
		c.draw_circle(p + Vector2(18 * d.x, 0), 1.0, ADORNO)
		c.draw_circle(p + Vector2(0, 18 * d.y), 1.0, ADORNO)
	# filetes grandes arriba y abajo de la lista
	for fy in [34.0, h - 38.0]:
		c.draw_set_transform(Vector2(0, fy - 4))
		var cx := w / 2.0
		c.draw_line(Vector2(cx - 56, 4), Vector2(cx - 5, 4), ADORNO, 1.0)
		c.draw_line(Vector2(cx + 5, 4), Vector2(cx + 56, 4), ADORNO, 1.0)
		c.draw_colored_polygon(PackedVector2Array([Vector2(cx, 1), Vector2(cx + 4, 4), Vector2(cx, 7), Vector2(cx - 4, 4)]), ADORNO)
		c.draw_set_transform(Vector2.ZERO)
	# rollos arriba y abajo
	for ry in [6.0, h - 22.0]:
		var rollo := Rect2(14, ry, w - 28, 16)
		c.draw_rect(rollo, PAPEL_SOMBRA)
		c.draw_rect(Rect2(rollo.position + Vector2(0, 2), Vector2(rollo.size.x, 6)), PAPEL)
		c.draw_line(Vector2(rollo.position.x, rollo.end.y), Vector2(rollo.end.x, rollo.end.y), ADORNO, 1.0)
		for lado in [-1, 1]:
			var x: float = rollo.position.x - 2 if lado < 0 else rollo.end.x + 2
			c.draw_rect(Rect2(x - 3, ry + 1, 6, 14), Color(0.6, 0.62, 0.66))  # aro de metal
			c.draw_rect(Rect2(x + 3 * lado - (6 if lado < 0 else 0), ry + 3, 6, 10), Color(0.5, 0.3, 0.16))  # varilla
			c.draw_circle(Vector2(x + 11 * lado, ry + 8), 4.0, Color(0.62, 0.4, 0.22))  # pomo
			c.draw_circle(Vector2(x + 11 * lado - 1, ry + 7), 1.5, Color(0.8, 0.6, 0.38))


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
	# fondo vivo: la imagen de Lomi en capas (cielo, niebla, aura de la silueta, estrellas, hierba)
	var fondo := FondoMeditar.new()
	fondo.name = "fondo_meditar"
	fondo.velo = NucleoVisualDatos.VELO_FONDO.get(_tab_med, 0.0)
	if _tab_med == "magico":
		fondo.tinte_aura = Datos.nucleos.tono_magico().lerp(Color.WHITE, 0.35)
	_raiz.add_child(fondo)
	if _tab_med != "elementos":  # núcleos: el fondo se vela para que destaquen
		if _tab_med == "inicio":
			_presentacion_meditar()
		else:
			_pestanas_meditar()
			_panel_nucleo(_tab_med)
		return
	_pestanas_meditar()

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


# --- Meditar: núcleos mágico y físico ----------------------------------------------

var _tab_med := "inicio"  # inicio (presentación), magico, fisico o elementos
var _animar_evo := ""


## Presentación al entrar en Meditar: la composición completa (núcleo, estrellas, órbitas y destellos)
## y los accesos a cada rama.
func _presentacion_meditar() -> void:
	var nu: Nucleos = Datos.nucleos
	var vis := NucleoMeditar.new()
	vis.modo = "presentacion"
	vis.position = Vector2(0, 10)
	vis.size = Vector2(420, 186)
	vis.name = "nucleo_visual"
	_raiz.add_child(vis)
	var titulo := UI.etiqueta("Meditación", 12, Color(0.8, 0.86, 1.0))
	titulo.position = Vector2(8, 6)
	_raiz.add_child(titulo)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 6)
	fila.position = Vector2(8, 206)
	_raiz.add_child(fila)
	for op in [["Núcleo mágico", "magico", nu.nombre_etapa("magico")], ["Núcleo físico", "fisico", nu.nombre_etapa("fisico")], ["Elementos", "elementos", "Árbol e Iluminación"]]:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		var b := UI.boton(op[0], func(): _tab_med = op[1]; _mostrar("meditar"), 92)
		b.add_theme_font_size_override("font_size", 8)
		b.name = "tab_" + op[1]
		col.add_child(b)
		fila.add_child(col)
		var et := UI.etiqueta(op[2], 6, UI.SUAVE)
		et.position = Vector2(0, -9)
		et.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		et.custom_minimum_size.x = 92
		b.add_child(et)
	var diario := UI.boton("Diario", _diario_meditar)
	diario.add_theme_font_size_override("font_size", 8)
	diario.position = Vector2(364, 182)
	diario.name = "diario"
	_raiz.add_child(diario)
	var volver := UI.boton("Volver", _mostrar.bind("principal"))
	volver.add_theme_font_size_override("font_size", 8)
	volver.position = Vector2(364, 206)
	_raiz.add_child(volver)


func _pestanas_meditar() -> void:
	var fila := HBoxContainer.new()
	fila.position = Vector2(196, 4)
	fila.add_theme_constant_override("separation", 2)
	_raiz.add_child(fila)
	for op in [["Núcleo mágico", "magico"], ["Núcleo físico", "fisico"], ["Elementos", "elementos"]]:
		var b := UI.boton(op[0], func(): _tab_med = op[1]; _mostrar("meditar"))
		b.add_theme_font_size_override("font_size", 8)
		b.toggle_mode = true
		b.button_pressed = _tab_med == op[1]
		b.name = "tab_" + op[1]
		fila.add_child(b)


func _panel_nucleo(n: String) -> void:
	var nu: Nucleos = Datos.nucleos
	var magico := n == "magico"
	var pt := Nucleos.nombre_punto(n)
	var col := nu.tono_magico() if magico else Color(0.72, 0.84, 1.0)
	var panel := PanelContainer.new()
	panel.position = Vector2(6, 6)
	panel.custom_minimum_size = Vector2(186, 222)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.03, 0.03, 0.08, 0.82)
	estilo.border_color = Color(col, 0.7)
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(3)
	estilo.set_content_margin_all(5)
	panel.add_theme_stylebox_override("panel", estilo)
	_raiz.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	panel.add_child(v)
	v.add_child(UI.etiqueta(nu.nombre_etapa(n), 11, col.lightened(0.3)))
	v.add_child(UI.etiqueta("EXP: %d   ·   %s: %d" % [nu.experiencia, pt, nu.puntos[n]], 8))
	var conv := HBoxContainer.new()
	conv.add_theme_constant_override("separation", 2)
	conv.add_child(UI.etiqueta("1 %s = %d EXP" % [pt, nu.exp_por_punto(n)], 7, UI.SUAVE))
	var c1 := UI.boton("Convertir 1", _convertir.bind(n, 1))
	c1.disabled = not nu.puede_convertir(n)
	c1.name = "convertir_1"
	var ct := UI.boton("Todo", _convertir.bind(n, 9999))
	ct.disabled = c1.disabled
	for b in [c1, ct]:
		b.add_theme_font_size_override("font_size", 7)
		conv.add_child(b)
	v.add_child(conv)
	v.add_child(UI.etiqueta("Ciclo %d · mejoras %d/%d" % [nu.ciclo[n] + 1, nu.mejoras_ciclo[n], nu.mejoras_necesarias(n)], 8, UI.AMBAR))
	if magico and nu.subetapa() < NucleosDatos.SUBETAPAS.size() - 1:
		var sig := nu.subetapa() + 1
		var nota := UI.etiqueta("Pasa a %s con %d mejoras" % [NucleosDatos.SUBETAPAS[sig], nu.mejoras_para_subetapa(sig)], 7, UI.SUAVE)
		nota.name = "nota_subetapa"
		v.add_child(nota)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(176, 72 if magico and nu.tiradas > 0 else 88)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 1)
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(lista)
	for m in nu.mejoras_de(n):
		var fila := HBoxContainer.new()
		var nv := nu.nivel_mejora(m["id"])
		var et := UI.etiqueta("%s %d/%d  +%d%% %s" % [m["nombre"], nv, m["max"], int(round(m["valor"] * 100)), NucleosDatos.ATRIBUTOS[m["atributo"]]["nombre"].to_lower()], 7)
		et.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		et.clip_text = true
		fila.add_child(et)
		var motivo := nu.motivo_no_mejora(m["id"])
		var b := UI.boton("+%d" % nu.coste_mejora(m["id"]) if nv < int(m["max"]) else "Máx", _comprar_mejora.bind(m["id"]))
		b.add_theme_font_size_override("font_size", 7)
		b.disabled = motivo != ""
		b.tooltip_text = motivo
		b.name = "mejora_" + m["id"]
		fila.add_child(b)
		lista.add_child(fila)
	var motivo_evo := nu.motivo_no_evolucion(n)
	var evo: Button
	if nu.etapa[n] < nu.etapa_max(n):
		evo = UI.boton("Evolucionar a %s (-%d %s)" % [nu.nombre_etapa(n, nu.etapa[n] + 1), nu.coste_evolucion(n), pt], _vista_evolucion.bind(n))
	else:
		evo = UI.boton(motivo_evo, func(): pass)
	evo.add_theme_font_size_override("font_size", 7)
	evo.disabled = motivo_evo != ""
	evo.name = "evolucionar"
	v.add_child(evo)
	if motivo_evo != "" and nu.etapa[n] < nu.etapa_max(n):
		v.add_child(UI.etiqueta(motivo_evo, 7, UI.SUAVE))
	if magico and nu.tiradas > 0:
		var rb := UI.boton("Girar la ruleta de afinidad (%d)" % nu.tiradas, _ruleta_nucleo)
		rb.add_theme_font_size_override("font_size", 7)
		rb.add_theme_color_override("font_color", Color(1, 0.92, 0.7))
		rb.name = "ruleta"
		v.add_child(rb)
	v.add_child(UI.boton("Volver", _mostrar.bind("principal")))

	# núcleo a la derecha: solo el núcleo (mágico) o solo las estrellas (físico), según el grado real
	var vis := NucleoMeditar.new()
	vis.modo = n
	vis.position = Vector2(198, 22)
	vis.size = Vector2(218, 144)
	vis.name = "nucleo_visual"
	_raiz.add_child(vis)
	if _animar_evo == n:
		_animar_evo = ""
		vis.animar_evolucion()
	var bonos := []
	for a in NucleosDatos.ATRIBUTOS:
		if NucleosDatos.ATRIBUTOS[a]["nucleo"] == n and not is_equal_approx(nu.bono(a), 1.0):
			bonos.append("%s %+d%%" % [NucleosDatos.ATRIBUTOS[a]["nombre"], int(round((nu.bono(a) - 1.0) * 100))])
	var txt := ", ".join(bonos) if bonos else "Sin bonos todavía"
	if magico:
		txt += "\nAfinidades: " + (", ".join(nu.afinidades.map(func(e): return Datos.nombre(e))) if nu.afinidades else "ninguna")
		txt += " · %d técnicas de afinidad en la Iluminación" % Habilidades.de_afinidad().size()
	var res := UI.etiqueta(txt, 7, UI.TINTA)
	res.autowrap_mode = TextServer.AUTOWRAP_WORD
	res.position = Vector2(200, 168)
	res.size = Vector2(214, 60)
	_raiz.add_child(res)


func _convertir(n: String, cuantos: int) -> void:
	if Datos.nucleos.convertir(n, cuantos) > 0:
		_mostrar("meditar")


func _comprar_mejora(id: String) -> void:
	var grado := Datos.nucleos.grado_magico()
	if Datos.nucleos.comprar_mejora(id):
		_mostrar("meditar")
		if Datos.nucleos.grado_magico() != grado:  # oscuro -> medio -> claro: cambio de tono directo
			var hud = get_tree().get_first_node_in_group("hud")
			if hud:
				hud.aviso("¡%s!" % Datos.nucleos.nombre_etapa("magico"))


## Ventana previa a evolucionar: qué etapa viene, cuánto cuesta, qué bonos suben, qué mejoras se abren
## y qué pedirá el ciclo siguiente. Solo «Evolucionar» de esta ventana gasta los puntos.
func _vista_evolucion(n: String) -> void:
	var v: Dictionary = Datos.nucleos.vista_evolucion(n)
	var pt := Nucleos.nombre_punto(n)
	var capa := ColorRect.new()
	capa.color = Color(0.01, 0.01, 0.04, 0.88)
	capa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa.name = "capa_evolucion"
	_raiz.add_child(capa)
	var panel := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	var col := Datos.nucleos.tono_magico((Datos.nucleos.etapa["magico"] + 1) * NucleosDatos.SUBETAPAS.size()).lerp(Color.WHITE, 0.55) if n == "magico" else Color(0.72, 0.84, 1.0)
	estilo.bg_color = Color(0.03, 0.03, 0.09, 0.95)
	estilo.border_color = col
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(4)
	estilo.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", estilo)
	panel.position = Vector2(90, 24)
	panel.custom_minimum_size = Vector2(240, 0)
	capa.add_child(panel)
	var col_v := VBoxContainer.new()
	col_v.add_theme_constant_override("separation", 3)
	panel.add_child(col_v)
	col_v.add_child(UI.etiqueta("Evolución", 11, col))
	col_v.add_child(UI.etiqueta("%s  →  %s" % [v["desde"], v["hasta"]], 9, UI.TINTA))
	col_v.add_child(UI.etiqueta("Coste: %d %s (tienes %d)" % [v["coste"], pt, v["puntos"]], 8, UI.AMBAR if v["puntos"] >= v["coste"] else Color(1, 0.5, 0.45)))
	for b in v["bonos"]:
		col_v.add_child(UI.etiqueta("%s: %+d%% → %+d%%" % [b["nombre"], int(round((b["antes"] - 1.0) * 100)), int(round((b["despues"] - 1.0) * 100))], 7))
	if v["mejoras_nuevas"]:
		col_v.add_child(UI.etiqueta("Se abren: " + ", ".join(v["mejoras_nuevas"]), 7, Color(0.75, 1, 0.8)))
	col_v.add_child(UI.etiqueta("El ciclo siguiente pedirá %d mejoras." % v["mejoras_siguiente_ciclo"], 7, UI.SUAVE))
	if v["tirada"]:
		col_v.add_child(UI.etiqueta("Ganas una tirada de la ruleta de afinidad.", 7, Color(1, 0.92, 0.7)))
	if not v["posible"]:
		col_v.add_child(UI.etiqueta(v["motivo"], 7, Color(1, 0.5, 0.45)))
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 6)
	col_v.add_child(fila)
	var si := UI.boton("Evolucionar", func(): capa.queue_free(); _evolucionar(n))
	si.disabled = not v["posible"]
	si.name = "confirmar_evolucion"
	fila.add_child(si)
	var no := UI.boton("Cancelar", capa.queue_free)
	no.name = "cancelar_evolucion"
	fila.add_child(no)


## Diario de meditación: habilidades creadas, modificadas y exclusivas (Datos.creadas) y sucesos de los núcleos.
func _diario_meditar() -> void:
	var capa := ColorRect.new()
	capa.color = Color(0.01, 0.01, 0.04, 0.9)
	capa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa.name = "capa_diario"
	_raiz.add_child(capa)
	var v := VBoxContainer.new()
	v.position = Vector2(10, 6)
	v.custom_minimum_size = Vector2(400, 0)
	capa.add_child(v)
	v.add_child(UI.etiqueta("Diario de meditación", 11, Color(0.8, 0.86, 1.0)))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(400, 176)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 1)
	scroll.add_child(lista)
	lista.add_child(UI.etiqueta("Habilidades", 8, UI.AMBAR))
	if Datos.creadas.is_empty():
		lista.add_child(UI.etiqueta("Aún no has creado ninguna (Elementos › Iluminación).", 7, UI.SUAVE))
	for i in range(Datos.creadas.size() - 1, -1, -1):
		var c: Dictionary = Datos.creadas[i]
		var t := "%s · %s" % [str(c.get("accion", "")).capitalize(), c.get("nombre", "")]
		if str(c.get("antes", "")) != "":
			t += " (antes %s)" % c["antes"]
		if int(c.get("coste", 0)) > 0:
			t += " · -%d %s" % [int(c["coste"]), c.get("punto", "PM" if c.get("naturaleza") == "magica" else "PF")]
		var et := UI.etiqueta(t, 7)
		et.autowrap_mode = TextServer.AUTOWRAP_WORD
		et.custom_minimum_size.x = 390
		lista.add_child(et)
	lista.add_child(UI.etiqueta("Núcleos", 8, UI.AMBAR))
	for i in range(Datos.nucleos.historial.size() - 1, -1, -1):
		var et := UI.etiqueta(Datos.nucleos.historial[i], 7, UI.SUAVE)
		et.autowrap_mode = TextServer.AUTOWRAP_WORD
		et.custom_minimum_size.x = 390
		lista.add_child(et)
	var cerrar := UI.boton("Cerrar", capa.queue_free)
	cerrar.name = "cerrar_diario"
	v.add_child(cerrar)


func _evolucionar(n: String) -> void:
	if Datos.nucleos.evolucionar(n):
		_animar_evo = n
		_mostrar("meditar")
		var hud = get_tree().get_first_node_in_group("hud")
		if hud:
			hud.aviso("¡%s!" % Datos.nucleos.nombre_etapa(n))


## Ruleta de afinidad del núcleo mágico: cuatro sectores (nada, básica, evolucionada/fusión, especial)
## del tamaño de su probabilidad; gira, se para en el resultado y explica lo conseguido.
func _ruleta_nucleo() -> void:
	var probs: Array = Datos.nucleos.probabilidades()
	var res: Dictionary = Datos.nucleos.tirar_ruleta()
	if res.is_empty():
		return
	var capa := ColorRect.new()
	capa.color = Color(0.01, 0.01, 0.04, 0.9)
	capa.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.name = "capa_ruleta"
	_raiz.add_child(capa)
	var colores := [Color(0.3, 0.3, 0.38), Color(0.35, 0.65, 1.0), Color(0.75, 0.45, 1.0), Color(1.0, 0.85, 0.3)]
	var rueda := Control.new()
	rueda.position = Vector2(150, 40)
	rueda.size = Vector2(120, 120)
	rueda.pivot_offset = rueda.size / 2.0
	rueda.draw.connect(func():
		var a := 0.0
		for k in 4:
			var b := a + TAU * float(probs[k]) / 100.0
			var pts := PackedVector2Array([Vector2(60, 60)])
			for i in 17:
				pts.append(Vector2(60, 60) + Vector2.from_angle(lerpf(a, b, i / 16.0)) * 56.0)
			if b - a > 0.01:
				rueda.draw_colored_polygon(pts, colores[k])
			a = b
		rueda.draw_arc(Vector2(60, 60), 56, 0, TAU, 48, Color(1, 1, 1, 0.8), 1.5))
	capa.add_child(rueda)
	var flecha := UI.etiqueta("▼", 12, UI.AMBAR)
	flecha.position = Vector2(205, 26)
	capa.add_child(flecha)
	var texto := UI.etiqueta("", 9, UI.TINTA)
	texto.position = Vector2(60, 166)
	texto.size = Vector2(300, 40)
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD
	capa.add_child(texto)
	# ángulo del centro del sector ganador; la flecha está arriba (-90°)
	var ini := 0.0
	for k in res["categoria"]:
		ini += TAU * float(probs[k]) / 100.0
	var mitad := ini + TAU * float(probs[res["categoria"]]) / 200.0
	var final := -PI / 2.0 - mitad + TAU * 5.0
	var tw := rueda.create_tween()
	tw.tween_property(rueda, "rotation", final, 2.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		texto.text = "%s\n%s" % [NucleosDatos.CATEGORIAS_RULETA[res["categoria"]], " ".join(res["mensajes"])]
		if res["elemento"] != "":
			VFX.estallido(capa, rueda.position + rueda.size / 2.0, Datos.COLORES[res["elemento"]], 30, 90.0)
		var ok := UI.boton("Aceptar", _mostrar.bind("meditar"))
		ok.position = Vector2(185, 206)
		ok.name = "aceptar_ruleta"
		capa.add_child(ok))
