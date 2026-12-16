extends CanvasLayer
## La Iluminación (antes "Forja"): se llega desde Meditar. El jugador elige naturaleza (mágica o física) y
## describe una habilidad; el proveedor de IA (scripts/proveedor_ia.gd) la traduce a una configuración de piezas
## existentes; Habilidades (scripts/habilidades.gd) la valida, calcula su coste en PM/PF, la compara con las
## existentes y, solo al aceptar, cobra y la guarda. Antes se puede probar en la zona de entrenamiento.

var _fondo: ColorRect
var _caja: PanelContainer
var _naturaleza: OptionButton
var _elemento: OptionButton
var _ranura: OptionButton
var _afin: OptionButton
var _lista_afin: Array = []
var _texto: TextEdit
var _estado: Label
var _info: Label
var _resultado: RichTextLabel
var _aprender: Button
var _forjar: Button
var _probar: Button
var _ia: ProveedorIA
var _receta = null
var _entrenando = null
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
	_naturaleza = OptionButton.new()
	for n in Habilidades.D.NATURALEZAS:
		_naturaleza.add_item(Habilidades.D.NOMBRE_NATURALEZA[n])
	_naturaleza.item_selected.connect(func(_i): _elemento.visible = _nat() == "magica"; _limpiar_resultado(); _actualizar_info())
	fila.add_child(_naturaleza)
	_elemento = OptionButton.new()
	for e in Datos.ELEMENTOS:
		_elemento.add_item(Datos.nombre(e))
	_elemento.item_selected.connect(func(_i): _limpiar_resultado(); _actualizar_info())
	_ranura = OptionButton.new()
	for r in ["neutro", "lado", "arriba", "abajo"]:
		_ranura.add_item("Ranura: " + r)
	_ranura.select(2)
	_ranura.item_selected.connect(func(_i): _limpiar_resultado(); _actualizar_info())
	fila.add_child(_elemento)
	fila.add_child(_ranura)
	v.add_child(fila)

	_info = Label.new()
	_info.add_theme_color_override("font_color", Color(0.8, 0.78, 0.9))
	v.add_child(_info)

	# Técnicas extra que abren tus afinidades (HabilidadesDatos.DE_AFINIDAD): se prueban y se pagan igual
	_afin = OptionButton.new()
	_afin.item_selected.connect(_elegir_afinidad)
	v.add_child(_afin)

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
	_probar = Button.new()
	_probar.text = "Probar"
	_probar.disabled = true
	_probar.pressed.connect(_pulsar_probar)
	botones.add_child(_probar)
	_aprender = Button.new()
	_aprender.text = "Aceptar"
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
	nota.text = "Sin clave de Claude (Menú > Ajustes) se usa el intérprete local, provisional. No se cobra nada hasta Aceptar."
	nota.add_theme_color_override("font_color", Color(0.6, 0.58, 0.7))
	nota.add_theme_font_size_override("font_size", 7)
	v.add_child(nota)

	_ia = ProveedorIA.new()
	_ia.respondio.connect(_respuesta)
	add_child(_ia)


func abrir() -> void:
	visible = true
	get_tree().paused = true
	if Datos.elemento_activo == Habilidades.D.POSTURA_FISICA:
		_naturaleza.select(1)
	else:
		_naturaleza.select(0)
		_elemento.select(Datos.ELEMENTOS.find(Datos.elemento_activo))
	_elemento.visible = _nat() == "magica"
	_texto.text = ""
	_limpiar_resultado()
	_estado.text = ""
	_actualizar_info()
	_llenar_afinidad()
	_texto.grab_focus()


func cerrar_forja(aprendida: bool = false) -> void:
	visible = false
	get_tree().paused = false
	cerrada.emit(aprendida)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		cerrar_forja(false)


func _nat() -> String:
	return Habilidades.D.NATURALEZAS[_naturaleza.selected]


func _elem() -> String:
	return Habilidades.D.POSTURA_FISICA if _nat() == "fisica" else Datos.ELEMENTOS[_elemento.selected]


func _limpiar_resultado() -> void:
	_receta = null
	_aprender.disabled = true
	_probar.disabled = true
	_resultado.text = ""


func _ran() -> String:
	return ["neutro", "lado", "arriba", "abajo"][_ranura.selected]


func _actualizar_info() -> void:
	var e := _elem()
	var nat := _nat()
	var actual = Datos.tecnica(e, _ran())
	var pts: int = Datos.nucleos.puntos[Habilidades.nucleo_de(nat)]
	var tope := Habilidades.tope({"elemento": e, "naturaleza": nat})
	_info.text = "%s · %d %s · Poder máximo %d · Ranura: %s%s\nIA: %s" % [Datos.nombre(e), pts, Habilidades.punto_de(nat), tope,
		actual["nombre"] if actual else "vacía", " (se modificaría)" if actual and actual.get("aprendida", false) else "", ProveedorIA.nombre_proveedor()]


func _llenar_afinidad() -> void:
	_lista_afin = Habilidades.de_afinidad()
	_afin.clear()
	_afin.add_item("De tu afinidad: %d técnicas (elige una para verla)" % _lista_afin.size() if _lista_afin else "Sin técnicas de afinidad todavía")
	for t in _lista_afin:
		var hecha := Habilidades.afinidad_aprendida(t["afinidad_id"])
		_afin.add_item("%s · %s · %s%s" % [Datos.nombre(t["elemento"]), t["nombre"], t["ranura"], " ✓" if hecha else ""])
	_afin.select(0)
	_afin.disabled = _lista_afin.is_empty()


## Carga una técnica de afinidad en la vista previa (misma validación, coste en PM y zona de entrenamiento).
func elegir_afinidad(id: String) -> bool:
	for i in _lista_afin.size():
		if _lista_afin[i]["afinidad_id"] == id:
			_afin.select(i + 1)
			_elegir_afinidad(i + 1)
			return true
	return false


func _elegir_afinidad(i: int) -> void:
	if i <= 0 or i > _lista_afin.size():
		return
	var t: Dictionary = _lista_afin[i - 1].duplicate()
	_naturaleza.select(0)
	_elemento.visible = true
	_elemento.select(Datos.ELEMENTOS.find(t["elemento"]))
	_ranura.select(["neutro", "lado", "arriba", "abajo"].find(t["ranura"]))
	_actualizar_info()
	_limpiar_resultado()
	_texto.text = t["descripcion"]
	_estado.text = "Técnica de afinidad: %s" % Datos.nombre(t["elemento"])
	_mostrar(t)


func _pulsar_forjar() -> void:
	var t := _texto.text.strip_edges()
	if t.length() < 4:
		_estado.text = "Escribe qué quieres que haga la habilidad."
		return
	_limpiar_resultado()
	_forjar.disabled = true
	_estado.text = "Buscando la iluminación…"
	var actual = Habilidades.actual({"elemento": _elem(), "ranura": _ran()})
	_ia.pedir(t, _nat(), _elem(), _ran(), actual if actual != null else {})


func _respuesta(bruta: Dictionary, origen: String, aviso: String) -> void:
	_forjar.disabled = false
	if origen == "ia":
		_estado.text = "Iluminación alcanzada (IA)"
	else:
		_estado.text = (aviso + " · " if aviso != "" else "") + "intérprete local (provisional)"
	_mostrar(bruta)


## Vista previa: valida, ajusta y compara. No cobra nada.
func _mostrar(bruta: Dictionary) -> void:
	if _nat() == "magica":
		# si la descripción nombra otro elemento, la habilidad cambia a ese elemento
		var pedido := str(bruta.get("elemento", _elem()))
		if pedido in Datos.ELEMENTOS and pedido != _elem():
			_elemento.select(Datos.ELEMENTOS.find(pedido))
			_actualizar_info()
	bruta["elemento"] = _elem()
	bruta["ranura"] = _ran()
	var sin_tope = Habilidades.validar(bruta, _nat(), false)
	var antes_pts := Receta.puntos(sin_tope) if sin_tope != null else -1
	var r = Habilidades.validar(bruta, _nat())
	if r == null:
		_resultado.text = "[color=#ff8080]No se ha podido crear la habilidad.[/color]"
		return
	_receta = r
	_resultado.text = texto_vista_previa(r, antes_pts)
	_probar.disabled = false
	var c := Habilidades.coste_aceptar(r)
	var p := Habilidades.punto_de(_nat())
	var modifica := Habilidades.actual(r) != null
	_aprender.text = "%s (-%d %s)" % ["Modificar" if modifica else "Aceptar", c, p]
	_aprender.disabled = not Habilidades.puede_pagar(r)
	if _aprender.disabled:
		_aprender.text = "Faltan %s (%d)" % [p, c]


static func texto_vista_previa(r: Dictionary, antes_pts: int = -1) -> String:
	var formas := {"proyectil": "Proyectil", "arma_conjurada": "Arma (%s)" % r["arma"], "zona": "Zona", "muro": "Muro",
		"cortina": "Cortina", "oleada": "Oleada", "embestida": "Embestida"}
	var nat := Habilidades.naturaleza(r)
	var col: String = Datos.COLORES[r["elemento"]].to_html(false)
	var cmp := Habilidades.comparar(r)
	var t := "[b][color=#%s]%s[/color][/b] · %s %s · ranura %s\n" % [col, r["nombre"], formas.get(r["forma"], r["forma"]),
		Datos.nombre(r["elemento"]) if nat == "magica" else "física", r["ranura"]]
	t += "Potencia %d · Cantidad %d · Tamaño %d · Velocidad %d · Duración %d · Efecto: %s\n" % [r["potencia"], r["cantidad"], r["tamano"], r["velocidad"], r["duracion"], r["efecto"]]
	t += "Uso: [b]%d %s[/b] · Poder %d/%d" % [Habilidades.coste_uso(r), "Estamina" if nat == "fisica" else "Maná", Receta.puntos(r), Habilidades.tope(r)]
	if antes_pts > Receta.puntos(r):
		t += " [color=#ffb070](rebajada de %d por tu nivel)[/color]" % antes_pts
	if int(r.get("recargo", 0)) > 0:
		t += " [color=#ffb070](+%d de coste por ser muy eficaz)[/color]" % r["recargo"]
	var a = Habilidades.actual(r)
	if a != null:
		t += "\nModifica [b]%s[/b]: coste de modificación %d %s" % [a["nombre"], Habilidades.coste_aceptar(r), Habilidades.punto_de(nat)]
	var partes := []
	for l in cmp["lineas"]:
		var flecha := "="
		if l[1] > l[2] * 1.05:
			flecha = "▲"
		elif l[1] < l[2] * 0.95:
			flecha = "▼"
		partes.append("%s %s" % [l[0], flecha])
	t += "\n[color=#b8b0d0]Frente a tus %d técnicas: %s · %s (%.0f%%)[/color]" % [cmp["referencias"], ", ".join(partes), cmp["veredicto"], cmp["ratio"] * 100.0]
	return t


func _pulsar_probar() -> void:
	if _receta == null:
		return
	visible = false
	var ent = preload("res://scripts/entrenamiento.gd").new()
	ent.empezar(get_parent(), _receta)
	ent.terminada.connect(_fin_prueba)
	get_parent().add_child(ent)
	_entrenando = ent


func _fin_prueba(aceptar: bool) -> void:
	_entrenando = null
	if aceptar:
		_pulsar_aprender()
		return
	visible = true
	get_tree().paused = true


func _pulsar_aprender() -> void:
	if _receta == null:
		return
	var nombre: String = _receta["nombre"]
	if not Habilidades.aceptar(_receta):
		visible = true
		get_tree().paused = true
		_estado.text = "No tienes puntos suficientes."
		return
	Datos.elemento_activo = _receta["elemento"]
	Datos.cambio_estado.emit()
	get_tree().call_group("hud", "aviso", "Has aprendido %s" % nombre)
	cerrar_forja(true)
