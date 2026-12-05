class_name UI
extends RefCounted
## Piezas de interfaz compartidas (menú, personalización, ruleta): tema, paneles y botones.

const AMBAR := Color(0.96, 0.68, 0.26)
const TINTA := Color(0.95, 0.92, 1.0)
const SUAVE := Color(0.72, 0.68, 0.84)
const FONDO := Color(0.07, 0.05, 0.11, 0.96)

static var _tema: Theme


static func tema() -> Theme:
	if _tema:
		return _tema
	_tema = Theme.new()
	_tema.default_font_size = 8
	var normal := _caja(Color(0.14, 0.1, 0.2), Color(0.36, 0.28, 0.48))
	var encima := _caja(Color(0.2, 0.14, 0.28), AMBAR)
	var pulsado := _caja(Color(0.3, 0.2, 0.1), AMBAR)
	var apagado := _caja(Color(0.1, 0.08, 0.13), Color(0.22, 0.18, 0.28))
	for t in ["Button", "OptionButton"]:
		_tema.set_stylebox("normal", t, normal)
		_tema.set_stylebox("hover", t, encima)
		_tema.set_stylebox("pressed", t, pulsado)
		_tema.set_stylebox("focus", t, _caja(Color(0, 0, 0, 0), AMBAR))
		_tema.set_stylebox("disabled", t, apagado)
		_tema.set_color("font_color", t, TINTA)
		_tema.set_color("font_hover_color", t, Color(1, 0.9, 0.7))
		_tema.set_color("font_pressed_color", t, Color(1, 0.85, 0.6))
		_tema.set_color("font_disabled_color", t, Color(0.5, 0.46, 0.58))
	_tema.set_stylebox("panel", "PanelContainer", _caja(FONDO, AMBAR, 2))
	_tema.set_color("font_color", "Label", TINTA)
	_tema.set_color("font_outline_color", "Label", Color(0.05, 0.03, 0.08))
	_tema.set_constant("outline_size", "Label", 3)
	_tema.set_stylebox("normal", "LineEdit", _caja(Color(0.1, 0.07, 0.14), Color(0.36, 0.28, 0.48)))
	_tema.set_stylebox("normal", "TextEdit", _caja(Color(0.1, 0.07, 0.14), Color(0.36, 0.28, 0.48)))
	return _tema


static func _caja(fondo: Color, borde: Color, grosor: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = borde
	s.set_border_width_all(grosor)
	s.set_corner_radius_all(3)
	s.content_margin_left = 6
	s.content_margin_right = 6
	s.content_margin_top = 3
	s.content_margin_bottom = 3
	return s


static func boton(texto: String, accion: Callable, ancho: float = 0.0) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_ALL
	if ancho > 0.0:
		b.custom_minimum_size.x = ancho
	b.pressed.connect(accion)
	return b


static func etiqueta(texto: String, tam: int = 8, color: Color = TINTA) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	return l


## Capa a pantalla completa con fondo oscuro y un panel centrado. Devuelve [capa_raiz, caja_vertical].
static func pantalla(padre: Node, ancho: float, oscuro: float = 0.75) -> Array:
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.theme = tema()
	var fondo := ColorRect.new()
	fondo.color = Color(0.03, 0.01, 0.06, oscuro)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(centro)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = ancho
	centro.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	panel.add_child(v)
	padre.add_child(raiz)
	return [raiz, v]
