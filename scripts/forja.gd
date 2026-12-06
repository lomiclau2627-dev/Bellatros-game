extends CanvasLayer
## La Iluminación (antes "Forja"): se llega desde Meditar. El jugador describe una técnica, la IA (o el intérprete local) la traduce a una receta,
## el juego la ajusta a su nivel elemental, le pone coste de Maná y la guarda en una ranura.

const URL_API := "https://api.anthropic.com/v1/messages"

var _fondo: ColorRect
var _caja: PanelContainer
var _elemento: OptionButton
var _ranura: OptionButton
var _texto: TextEdit
var _estado: Label
var _info: Label
var _resultado: RichTextLabel
var _aprender: Button
var _forjar: Button
var _clave: LineEdit
var _http: HTTPRequest
var _receta = null
signal cerrada(aprendida: bool)


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var tema := UI.tema()
	_fondo = ColorRect.new()
	_fondo.color = Color(0.03, 0.01, 0.06, 0.72)
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.theme = tema
	add_child(_fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.add_child(centro)
	_caja = PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.09, 0.06, 0.13, 0.97)
	estilo.border_color = Color(0.95, 0.65, 0.25)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(4)
	estilo.set_content_margin_all(6)
	_caja.add_theme_stylebox_override("panel", estilo)
	_caja.custom_minimum_size = Vector2(390, 0)
	centro.add_child(_caja)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	_caja.add_child(v)

	var titulo := Label.new()
	titulo.text = "Alcanzar la Iluminación"
	titulo.add_theme_font_size_override("font_size", 11)
	titulo.add_theme_color_override("font_color", Color(1, 0.8, 0.4))
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fila := HBoxContainer.new()
	fila.add_child(titulo)
	_elemento = OptionButton.new()
	for e in Datos.ELEMENTOS:
		_elemento.add_item(Datos.nombre(e))
	_elemento.item_selected.connect(func(_i): _actualizar_info())
	_ranura = OptionButton.new()
	for r in ["neutro", "lado", "arriba", "abajo"]:
		_ranura.add_item("Ranura: " + r)
	_ranura.select(2)
	_ranura.item_selected.connect(func(_i): _actualizar_info())
	fila.add_child(_elemento)
	fila.add_child(_ranura)
	v.add_child(fila)

	_info = Label.new()
	_info.add_theme_color_override("font_color", Color(0.8, 0.78, 0.9))
	v.add_child(_info)

	_texto = TextEdit.new()
	_texto.placeholder_text = "Visualiza tu técnica y descríbela. Ejemplo: uso el fuego para crear dos dagas y pego con ellas"
	_texto.custom_minimum_size = Vector2(0, 30)
	_texto.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	v.add_child(_texto)

	var botones := HBoxContainer.new()
	_forjar = Button.new()
	_forjar.text = "Concentrarse"
	_forjar.pressed.connect(_pulsar_forjar)
	var cerrar := Button.new()
	cerrar.text = "Cerrar"
	cerrar.pressed.connect(cerrar_forja.bind(false))
	_estado = Label.new()
	_estado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_estado.add_theme_color_override("font_color", Color(0.7, 0.9, 1))
	botones.add_child(_forjar)
	botones.add_child(_estado)
	_aprender = Button.new()
	_aprender.text = "Aprender (-%d XP)" % Datos.COSTE_FORJA
	_aprender.disabled = true
	_aprender.pressed.connect(_pulsar_aprender)
	botones.add_child(_aprender)
	botones.add_child(cerrar)
	v.add_child(botones)

	_resultado = RichTextLabel.new()
	_resultado.bbcode_enabled = true
	_resultado.fit_content = true
	_resultado.custom_minimum_size = Vector2(0, 30)
	v.add_child(_resultado)

	var nota := Label.new()
	nota.text = "La clave de Claude se pone en Menú > Ajustes. Sin clave se usa el intérprete básico."
	nota.add_theme_color_override("font_color", Color(0.6, 0.58, 0.7))
	nota.add_theme_font_size_override("font_size", 7)
	v.add_child(nota)

	_http = HTTPRequest.new()
	_http.timeout = 60.0
	_http.request_completed.connect(_respuesta)
	add_child(_http)


func abrir() -> void:
	visible = true
	get_tree().paused = true
	_elemento.select(Datos.ELEMENTOS.find(Datos.elemento_activo))
	_receta = null
	_texto.text = ""
	_aprender.disabled = true
	_resultado.text = ""
	_estado.text = ""
	_actualizar_info()
	_texto.grab_focus()


func cerrar_forja(aprendida: bool = false) -> void:
	visible = false
	get_tree().paused = false
	cerrada.emit(aprendida)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		cerrar_forja(false)


func _elem() -> String:
	return Datos.ELEMENTOS[_elemento.selected]


func _ran() -> String:
	return ["neutro", "lado", "arriba", "abajo"][_ranura.selected]


func _actualizar_info() -> void:
	var e := _elem()
	var n := Datos.nivel(e)
	var actual = Datos.tecnica(e, _ran())
	_info.text = "%s Nv %d · %d XP · Poder máximo %d · Ocupa ahora: %s" % [Datos.nombre(e), n, Datos.xp[e], Receta.max_puntos(n), actual["nombre"] if actual else "nada"]


func _pulsar_forjar() -> void:
	var t := _texto.text.strip_edges()
	if t.length() < 4:
		_estado.text = "Escribe qué quieres que haga la técnica."
		return
	_aprender.disabled = true
	if Datos.api_key == "":
		_estado.text = "Intérprete básico (sin IA)"
		_mostrar(Receta.interpretar_local(t, _elem(), _ran()))
		return
	_estado.text = "Buscando la iluminación…"
	_forjar.disabled = true
	var cuerpo := {
		"model": Datos.modelo,
		"max_tokens": 4000,
		"system": Receta.prompt_sistema(),
		"output_config": {"effort": "low", "format": {"type": "json_schema", "schema": Receta.esquema_json()}},
		"fallbacks": "default",
		"messages": [{"role": "user", "content": "Elemento: %s\nRanura: %s\nDescripción del jugador: %s" % [_elem(), _ran(), t]}],
	}
	var cabeceras := PackedStringArray([
		"content-type: application/json",
		"x-api-key: " + Datos.api_key,
		"anthropic-version: 2026-10-21",
		"anthropic-beta: server-side-fallback-2026-07-01",
		"anthropic-dangerous-direct-browser-access: true",
	])
	var err := _http.request(URL_API, cabeceras, HTTPClient.METHOD_POST, JSON.stringify(cuerpo))
	if err != OK:
		_fallo("No se pudo conectar (%d)" % err)


func _respuesta(resultado: int, codigo: int, _cab: PackedStringArray, datos: PackedByteArray) -> void:
	_forjar.disabled = false
	if resultado != HTTPRequest.RESULT_SUCCESS:
		_fallo("Sin conexión con la IA")
		return
	var j = JSON.parse_string(datos.get_string_from_utf8())
	if codigo != 200 or typeof(j) != TYPE_DICTIONARY:
		var msg := ""
		if typeof(j) == TYPE_DICTIONARY and j.get("error") is Dictionary:
			msg = str(j["error"].get("message", ""))
		_fallo("La IA respondió %d %s" % [codigo, msg.substr(0, 60)])
		return
	if j.get("stop_reason") == "refusal":
		_fallo("La IA no quiso forjar esa idea")
		return
	var texto := ""
	for bloque in j.get("content", []):
		if bloque.get("type") == "text":
			texto += str(bloque.get("text", ""))
	var receta = JSON.parse_string(texto)
	if typeof(receta) != TYPE_DICTIONARY:
		_fallo("Respuesta de la IA ilegible")
		return
	receta["ranura"] = _ran()
	_estado.text = "Iluminación alcanzada (IA)"
	_mostrar(receta)


func _fallo(motivo: String) -> void:
	_forjar.disabled = false
	_estado.text = motivo + " · uso el intérprete básico"
	_mostrar(Receta.interpretar_local(_texto.text, _elem(), _ran()))


func _mostrar(bruta: Dictionary) -> void:
	# si la descripción nombra otro elemento, la forja cambia a ese elemento (se paga con su XP)
	var pedido := str(bruta.get("elemento", _elem()))
	if pedido in Datos.ELEMENTOS and pedido != _elem():
		_elemento.select(Datos.ELEMENTOS.find(pedido))
		_actualizar_info()
	bruta["elemento"] = _elem()
	var r = Receta.validar(bruta)
	if r == null:
		_resultado.text = "[color=#ff8080]No se ha podido crear la técnica.[/color]"
		return
	var e: String = r["elemento"]
	var antes := Receta.puntos(r)
	r = Receta.ajustar_a_nivel(r, Datos.nivel(e))
	_receta = r
	var formas := {"proyectil": "Proyectil", "arma_conjurada": "Arma conjurada (%s)" % r["arma"], "zona": "Zona", "muro": "Muro",
		"cortina": "Cortina", "oleada": "Oleada", "embestida": "Embestida"}
	var aviso := ""
	if Receta.puntos(r) < antes:
		aviso = "\n[color=#ffb070]Demasiado poder para tu nivel: se ha rebajado de %d a %d puntos.[/color]" % [antes, Receta.puntos(r)]
	var col: String = Datos.COLORES[e].to_html(false)
	_resultado.text = "[b][color=#%s]%s[/color][/b]  ·  %s de %s · ranura %s\nPotencia %d · Cantidad %d · Tamaño %d · Velocidad %d · Duración %d · Efecto: %s\nCoste: [b]%d Maná[/b] por uso · Poder %d/%d%s" % [
		col, r["nombre"], formas.get(r["forma"], r["forma"]), Datos.nombre(e), r["ranura"], r["potencia"], r["cantidad"], r["tamano"], r["velocidad"], r["duracion"], r["efecto"],
		Receta.coste_mana(r), Receta.puntos(r), Receta.max_puntos(Datos.nivel(e)), aviso]
	if not Datos.puede_forjar(e):
		_aprender.disabled = true
		_aprender.text = "Faltan XP (%d)" % Datos.COSTE_FORJA
	else:
		_aprender.disabled = false
		_aprender.text = "Aprender (-%d XP)" % Datos.COSTE_FORJA


func _pulsar_aprender() -> void:
	if _receta == null:
		return
	Datos.aprender(_receta)
	Datos.elemento_activo = _receta["elemento"]
	Datos.cambio_estado.emit()
	get_tree().call_group("hud", "aviso", "Has aprendido %s" % _receta["nombre"])
	cerrar_forja(true)
