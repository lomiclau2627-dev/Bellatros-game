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
	_confirmar_tirar = _confirmar_tirar and _mantener_tirar
	_mantener_tirar = false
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
		var b := UI.boton(op[0], _entrar.bind(op[1]), 100)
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
## Disposición de la referencia que pasó Lomi (16/12): cabecera con nombre, técnicas activas arriba, huecos de
## equipo en anillo alrededor del personaje (con su versión «social»), estadísticas, pestañas de la mochila,
## papelera y, a la derecha, la cuadrícula de objetos con el botón Ordenar. Los iconos son provisionales
## (letras y colores): los dibujos los pide docs/REGISTRO_RECURSOS.md.

var _pestana := "equipo"  # equipo (inventario) o personaje (atributos)
var _sel := ""  # "m<i>" objeto de la mochila, "e<hueco>" objeto puesto, "t<ranura>" técnica
var _categoria := "items"
var _ver_social := false  # el anillo enseña los huecos sociales
var _confirmar_tirar := false
var _mantener_tirar := false
const NADA := ""
const PANEL_OSCURO := Color(0.09, 0.07, 0.13)
const BORDE_SUAVE := Color(0.3, 0.24, 0.4)
## Posición de cada hueco en el anillo (centro 0,0; radio 1) y su etiqueta.
const ANILLO := {"casco": Vector2(0, -1), "pechera": Vector2(-0.9, -0.42), "pantalones": Vector2(0.86, -0.42),
	"guantes": Vector2(-0.9, 0.5), "botas": Vector2(0.86, 0.5), "accesorio": Vector2(0, 1)}
const SIGNO_RANURA := {"neutro": "o", "lado": ">", "arriba": "^", "abajo": "v"}


func _inventario() -> void:
	if _pestana == "personaje":
		var pp := UI.pantalla(self, 330)
		_raiz = pp[0]
		_cabecera(pp[1], "Atributos")
		var volver: Button = pp[1].get_child(0).get_child(1)
		volver.text = "Inventario"
		volver.pressed.disconnect(_mostrar)
		volver.pressed.connect(_cambiar_pestana.bind("equipo"))
		pp[1].add_child(_panel_personaje())
		return
	var p := UI.pantalla(self, 404)
	_raiz = p[0]
	var v: VBoxContainer = p[1]
	v.add_theme_constant_override("separation", 3)
	v.add_child(_inv_cabecera())
	var cuerpo := HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 4)
	v.add_child(cuerpo)
	cuerpo.add_child(_inv_izquierda())
	cuerpo.add_child(_inv_centro())
	cuerpo.add_child(_inv_mochila())
	v.add_child(_inv_pie())


func _cambiar_pestana(p: String) -> void:
	_pestana = p
	_sel = NADA
	_mostrar("inventario")


func _subpanel(hijo: Control, margen: int = 3) -> PanelContainer:
	var pc := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = PANEL_OSCURO
	s.border_color = BORDE_SUAVE
	s.set_border_width_all(1)
	s.set_corner_radius_all(3)
	s.set_content_margin_all(margen)
	pc.add_theme_stylebox_override("panel", s)
	pc.add_child(hijo)
	return pc


func _casilla(texto: String, color: Color, accion: Callable, elegida: bool, ancho: float = 20, alto: float = 20) -> Button:
	var b := UI.boton(texto, accion)
	b.custom_minimum_size = Vector2(ancho, alto)
	b.add_theme_font_size_override("font_size", 7)
	b.add_theme_color_override("font_color", color)
	b.add_theme_color_override("font_hover_color", color.lightened(0.3))
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.16, 0.13, 0.22) if not elegida else Color(0.3, 0.2, 0.1)
	s.border_color = color.darkened(0.15) if texto != "" else Color(0.24, 0.2, 0.32)
	s.set_border_width_all(2 if elegida else 1)
	s.set_corner_radius_all(3)
	s.set_content_margin_all(0)
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, s)
	return b


## Dos letras para el icono provisional (hasta que lleguen los dibujos de la ropa).
func _abrev(id: String) -> String:
	var n: String = Datos.OBJETOS[id]["nombre"]
	var palabras := n.split(" ")
	var ultima: String = palabras[palabras.size() - 1]
	return (palabras[0].substr(0, 1) + ultima.substr(0, 1)).to_upper()


func _color_rareza(id: String) -> Color:
	return Datos.RAREZAS[Datos.OBJETOS[id]["rareza"]][1]


func _inv_cabecera() -> HBoxContainer:
	var f := HBoxContainer.new()
	f.add_theme_constant_override("separation", 5)
	var retrato := _subpanel(_figura(16), 1)
	f.add_child(retrato)
	var nombres := VBoxContainer.new()
	nombres.add_theme_constant_override("separation", -2)
	nombres.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nombres.add_child(UI.etiqueta("%s  ·  Nivel %d" % [Datos.nombre_pj, Datos.nivel_pj], 9, UI.AMBAR))
	nombres.add_child(UI.etiqueta("Inventario y equipo", 7, UI.SUAVE))
	f.add_child(nombres)
	f.add_child(UI.boton("Atributos", _cambiar_pestana.bind("personaje")))
	var x := UI.boton("X", _mostrar.bind("principal"), 20)
	f.add_child(x)
	return f


## Columna izquierda: técnicas activas arriba y el anillo de huecos alrededor del personaje.
func _inv_izquierda() -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 3)
	var tec := HBoxContainer.new()
	tec.add_theme_constant_override("separation", 4)
	tec.alignment = BoxContainer.ALIGNMENT_CENTER
	var e: String = Datos.elemento_activo
	for ranura in Datos.RANURAS:
		var r = Datos.tecnica(e, ranura)
		var col: Color = Datos.COLORES.get(e, UI.SUAVE).lightened(0.35) if r else UI.SUAVE * Color(1, 1, 1, 0.5)
		var b := _casilla(SIGNO_RANURA[ranura], col, _elegir.bind("t" + ranura), _sel == "t" + ranura, 24, 15)
		b.add_theme_font_size_override("font_size", 8)
		tec.add_child(b)
	c.add_child(_subpanel(tec))
	c.add_child(_subpanel(_anillo(), 2))
	return c


func _anillo() -> Control:
	var lienzo := Control.new()
	lienzo.name = "Anillo"
	lienzo.custom_minimum_size = Vector2(156, 128)
	var centro := Vector2(78, 64)
	var radio := Vector2(54, 46)
	lienzo.draw.connect(func():
		lienzo.draw_arc(centro, 42.0, 0, TAU, 48, Color(0.36, 0.3, 0.48, 0.7), 1.0))
	var fig := _figura(60)
	fig.position = centro - Vector2(30, 31)
	lienzo.add_child(fig)
	for h in Datos.HUECOS:
		var clave: String = (Datos.SOCIAL if _ver_social else "") + h
		var pos: Vector2 = centro + ANILLO[h] * radio
		var et := UI.etiqueta(Datos.NOMBRE_HUECO[h].to_upper(), 5, UI.SUAVE)
		et.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		et.size = Vector2(48, 7)
		et.position = pos - Vector2(24, 18)
		lienzo.add_child(et)
		var b: Button
		if Datos.equipo.has(clave):
			var id: String = Datos.equipo[clave]
			b = _casilla(_abrev(id), _color_rareza(id), _elegir.bind("e" + clave), _sel == "e" + clave)
		else:
			b = _casilla("", UI.SUAVE, _elegir.bind("e" + clave), _sel == "e" + clave)
			b.modulate.a = 0.55 if _ver_social else 1.0
		b.name = "Hueco_" + clave
		b.position = pos - Vector2(10, 10)
		lienzo.add_child(b)
	var modo := _casilla("Social" if not _ver_social else "Combate", UI.TINTA, _cambiar_social, false, 40, 13)
	modo.name = "VerSocial"
	modo.add_theme_font_size_override("font_size", 6)
	modo.position = Vector2(1, 114)
	lienzo.add_child(modo)
	if _ver_social:
		var aviso := UI.etiqueta("SOCIAL: solo aspecto", 5, UI.AMBAR)
		aviso.position = Vector2(100, 118)
		lienzo.add_child(aviso)
	return lienzo


func _cambiar_social() -> void:
	_ver_social = not _ver_social
	_sel = NADA
	_mostrar("inventario")


## El personaje tal como se ve en el juego (cuerpo, ojos, ropa y pelo) en su fotograma actual.
func _figura(tam: float) -> Control:
	var raiz := Control.new()
	raiz.custom_minimum_size = Vector2(tam, tam)
	raiz.size = raiz.custom_minimum_size
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h = juego.heroe if juego else null
	if h == null or h.cuerpo == null or h.cuerpo.sprite_frames == null:
		return raiz
	var sprites: Array = [h.cuerpo]
	var capas: Array = h.capas.values().filter(func(c): return is_instance_valid(c) and not c.is_queued_for_deletion() and c.visible)
	capas.sort_custom(func(a, b): return a.z_index < b.z_index)
	sprites.append_array(capas)
	# en el retrato pequeño solo la cabeza; en el anillo el cuerpo entero
	var zona := Rect2(22, 6, 30, 30) if tam < 32 else Rect2(14, 8, 44, 62)
	for s in sprites:
		var fr: SpriteFrames = s.sprite_frames
		var anim: StringName = s.animation if fr.has_animation(s.animation) else &"default"
		if not fr.has_animation(anim) or fr.get_frame_count(anim) == 0:
			continue
		var tex = fr.get_frame_texture(anim, clampi(s.frame, 0, fr.get_frame_count(anim) - 1))
		if tex == null:
			continue
		var at := AtlasTexture.new()
		if tex is AtlasTexture:
			at.atlas = tex.atlas
			at.region = Rect2(tex.region.position + zona.position, zona.size)
		else:
			at.atlas = tex
			at.region = zona
		var tr := TextureRect.new()
		tr.texture = at
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.size = raiz.size
		tr.material = s.material
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		raiz.add_child(tr)
	return raiz


## Columna central: estadísticas, pestañas de la mochila y papelera.
func _inv_centro() -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 3)
	c.custom_minimum_size.x = 92
	var st := VBoxContainer.new()
	st.add_theme_constant_override("separation", 1)
	for fila in [["V", "Vida", str(Datos.vida_max_pj()), Color(0.9, 0.3, 0.35)],
			["E", "Energía", str(int(Datos.mana_max_pj())), Color(0.55, 0.85, 0.35)],
			["D", "Daño", "%d%%" % int(round(Datos.mult_fuerza() * 100.0)), Color(0.75, 0.78, 0.9)],
			["F", "Defensa", str(Datos.defensa()), Color(0.6, 0.7, 0.85)]]:
		var f := HBoxContainer.new()
		f.add_theme_constant_override("separation", 3)
		var ic := _casilla(fila[0], fila[3], func(): pass, false, 12, 12)
		ic.add_theme_font_size_override("font_size", 6)
		ic.focus_mode = Control.FOCUS_NONE
		ic.tooltip_text = fila[1]
		f.add_child(ic)
		var n := UI.etiqueta(fila[1], 6, UI.SUAVE)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		f.add_child(n)
		var val := UI.etiqueta(fila[2], 8)
		val.name = "Stat_" + fila[1]
		f.add_child(val)
		st.add_child(f)
	c.add_child(_subpanel(st))
	var cats := VBoxContainer.new()
	cats.add_theme_constant_override("separation", 2)
	for cat in Datos.PESTANAS_MOCHILA:
		var n := 0
		for id in Datos.mochila:
			n += 1 if Datos.categoria_de(id) == cat[0] else 0
		var b := UI.boton("%s%s" % [cat[1], "  %d" % n if n > 0 else ""], _cambiar_categoria.bind(cat[0]))
		b.name = "Cat_" + cat[0]
		b.toggle_mode = true
		b.button_pressed = _categoria == cat[0]
		b.custom_minimum_size.y = 12
		b.add_theme_font_size_override("font_size", 7)
		for estado in ["normal", "hover", "pressed", "disabled", "focus"]:
			var caja := (UI.tema().get_stylebox(estado, "Button") as StyleBoxFlat).duplicate()
			caja.content_margin_top = 0
			caja.content_margin_bottom = 0
			b.add_theme_stylebox_override(estado, caja)
		cats.add_child(b)
	c.add_child(_subpanel(cats))
	var papelera := HBoxContainer.new()
	papelera.alignment = BoxContainer.ALIGNMENT_CENTER
	var tirable := _sel.begins_with("m")
	var t := UI.boton("¿Tirar?" if _confirmar_tirar else "Papelera", _papelera, 64)
	t.name = "Papelera"
	t.disabled = not tirable
	t.add_theme_font_size_override("font_size", 7)
	if _confirmar_tirar:
		t.add_theme_color_override("font_color", Color(1, 0.45, 0.4))
	papelera.add_child(t)
	c.add_child(papelera)
	return c


func _cambiar_categoria(cat: String) -> void:
	_categoria = cat
	_sel = NADA
	_mostrar("inventario")


## Columna derecha: cuadrícula de la mochila (solo la pestaña elegida) y Ordenar.
func _inv_mochila() -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 2)
	var rejilla := GridContainer.new()
	rejilla.name = "Mochila"
	rejilla.columns = 4
	rejilla.add_theme_constant_override("h_separation", 2)
	rejilla.add_theme_constant_override("v_separation", 2)
	var indices := []
	for i in Datos.mochila.size():
		if Datos.categoria_de(Datos.mochila[i]) == _categoria:
			indices.append(i)
	for k in Datos.MOCHILA_MAX:
		if k < indices.size():
			var i: int = indices[k]
			var id: String = Datos.mochila[i]
			rejilla.add_child(_casilla(_abrev(id), _color_rareza(id), _elegir.bind("m%d" % i), _sel == "m%d" % i))
		else:
			var vacia := _casilla("", UI.SUAVE, func(): pass, false)
			vacia.focus_mode = Control.FOCUS_NONE
			rejilla.add_child(vacia)
	c.add_child(_subpanel(rejilla))
	var f := HBoxContainer.new()
	var cuenta := UI.etiqueta("%d/%d" % [Datos.mochila.size(), Datos.MOCHILA_MAX], 7, UI.SUAVE)
	cuenta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.add_child(cuenta)
	var ord := UI.boton("Ordenar", _ordenar)
	ord.name = "Ordenar"
	ord.add_theme_font_size_override("font_size", 7)
	f.add_child(ord)
	c.add_child(f)
	return c


## Pie: ficha de lo elegido y sus acciones (equipar, equipar social, quitar).
func _inv_pie() -> PanelContainer:
	var f := HBoxContainer.new()
	f.add_theme_constant_override("separation", 4)
	var txt := UI.etiqueta("Toca un objeto o un hueco. Los bandidos sueltan ropa al caer.", 7, UI.SUAVE)
	txt.name = "Ficha"
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt.clip_text = true
	f.add_child(txt)
	if _sel.begins_with("t"):
		var ranura := _sel.substr(1)
		var r = Datos.tecnica(Datos.elemento_activo, ranura)
		txt.text = "Técnica %s (%s): %s" % [ranura, Datos.nombre(Datos.elemento_activo), r["nombre"] if r else "vacía"]
		txt.add_theme_color_override("font_color", UI.TINTA)
	var id := _id_elegido()
	if id != "":
		var o: Dictionary = Datos.OBJETOS[id]
		txt.text = "%s · %s · %s · %s" % [o["nombre"], Datos.RAREZAS[o["rareza"]][0], Datos.NOMBRE_HUECO[o["hueco"]], Datos.texto_bonos(id)]
		txt.add_theme_color_override("font_color", _color_rareza(id))
		if _sel.begins_with("m"):
			f.add_child(UI.boton("Equipar", _equipar_sel))
			f.add_child(UI.boton("Social", _equipar_sel.bind(true)))
		else:
			var q := UI.boton("Quitar", _quitar_sel)
			q.disabled = Datos.mochila.size() >= Datos.MOCHILA_MAX
			f.add_child(q)
	for b in f.get_children():
		if b is Button:
			b.add_theme_font_size_override("font_size", 7)
	return _subpanel(f, 2)


func _id_elegido() -> String:
	if _sel.begins_with("m"):
		var i := int(_sel.substr(1))
		return Datos.mochila[i] if i >= 0 and i < Datos.mochila.size() else ""
	if _sel.begins_with("e"):
		return str(Datos.equipo.get(_sel.substr(1), ""))
	return ""


func _elegir(s: String) -> void:
	_sel = s
	_mostrar("inventario")


func _equipar_sel(social: bool = false) -> void:
	var i := int(_sel.substr(1))
	var hueco: String = (Datos.SOCIAL if social else "") + str(Datos.OBJETOS[Datos.mochila[i]]["hueco"])
	if Datos.equipar(i, social):
		_sel = "e" + hueco
		_ver_social = social
	_mostrar("inventario")


func _quitar_sel() -> void:
	if Datos.quitar(_sel.substr(1)):
		var id: String = Datos.mochila[Datos.mochila.size() - 1]
		_categoria = Datos.categoria_de(id)
		_sel = "m%d" % (Datos.mochila.size() - 1)
	else:
		_sel = NADA
	_mostrar("inventario")


## Papelera: el primer toque pregunta, el segundo tira el objeto elegido de la mochila.
func _papelera() -> void:
	if not _sel.begins_with("m"):
		return
	if not _confirmar_tirar:
		_confirmar_tirar = true
		_mantener_tirar = true
		_mostrar("inventario")
		return
	Datos.tirar(int(_sel.substr(1)))
	_sel = NADA
	_mostrar("inventario")


func _ordenar() -> void:
	Datos.ordenar_mochila()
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
