extends Control
## «Mis hojas»: el jugador carga sus propias hojas PNG desde el dispositivo, una por categoría del
## Creador de personajes. Se guardan en el navegador (user://) y se dibujan en el héroe en todas las
## animaciones. Cada hoja se puede teñir (con el color elegido) o dejar con sus colores, y quitar.

signal cerrar

var _lista: VBoxContainer
var _aviso: Label
var _cb_js = null  # el callback de JavaScript tiene que seguir vivo mientras se elige el archivo
var _dialogo: FileDialog


func _ready() -> void:
	var p := UI.pantalla(self, 380, 0.9)
	var v: VBoxContainer = p[1]
	v.add_child(UI.etiqueta("Mis hojas", 13, UI.AMBAR))
	v.add_child(UI.etiqueta("Carga un PNG por categoría: rejilla de 72 o 64 px con las poses del héroe.", 7, UI.SUAVE))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(370, 120)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 3)
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_lista)
	_aviso = UI.etiqueta("", 8, UI.SUAVE)
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_aviso)
	var listo := UI.boton("Listo", func(): cerrar.emit())
	v.add_child(listo)
	_pintar()
	listo.grab_focus()


func _pintar() -> void:
	for h in _lista.get_children():
		h.queue_free()
	for c in Datos.CAPAS_HOJA:
		var capa: String = c[0]
		var h: Dictionary = Datos.hojas.get(capa, {})
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 3)
		var nom := UI.etiqueta(c[1] + (" *" if not h.is_empty() else ""), 8, UI.TINTA if not h.is_empty() else UI.SUAVE)
		nom.custom_minimum_size.x = 92
		fila.add_child(nom)
		fila.add_child(UI.boton("Cargar", _pedir.bind(capa)))
		if not h.is_empty():
			var tenir := bool(h.get("tenir", false))
			fila.add_child(UI.boton(("Piel: " if capa == "cuerpo" else "Teñir: ") + ("sí" if tenir else "no"), _cambiar_tenir.bind(capa)))
			if capa != "cuerpo":
				var col := Button.new()
				col.custom_minimum_size = Vector2(22, 22)
				var st := StyleBoxFlat.new()
				st.bg_color = Color.html(str(h.get("color", "c44628")))
				st.set_corner_radius_all(11)
				st.set_border_width_all(2)
				st.border_color = Color(0.06, 0.03, 0.1)
				for e in ["normal", "hover", "pressed", "focus"]:
					col.add_theme_stylebox_override(e, st)
				col.tooltip_text = "Cambiar color"
				col.pressed.connect(_siguiente_color.bind(capa))
				fila.add_child(col)
			fila.add_child(UI.boton("Quitar", _quitar.bind(capa)))
		_lista.add_child(fila)


func _pedir(capa: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("""window.btCargarHoja = function (cb) {
			var i = document.createElement('input');
			i.type = 'file'; i.accept = 'image/png';
			i.style.position = 'fixed'; i.style.left = '-1000px';
			document.body.appendChild(i);
			i.onchange = function () {
				i.remove();
				var f = i.files[0]; if (!f) { cb(''); return; }
				var r = new FileReader();
				r.onload = function () { cb(String(r.result).split(',')[1] || ''); };
				r.onerror = function () { cb(''); };
				r.readAsDataURL(f);
			};
			i.click();
		};""", true)
		_cb_js = JavaScriptBridge.create_callback(_al_elegir_web.bind(capa))
		JavaScriptBridge.get_interface("window").btCargarHoja(_cb_js)
		_aviso.text = "Elige el PNG de «%s»…" % _nombre(capa)
	else:
		if _dialogo:
			_dialogo.queue_free()
		_dialogo = FileDialog.new()
		_dialogo.access = FileDialog.ACCESS_FILESYSTEM
		_dialogo.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_dialogo.filters = PackedStringArray(["*.png ; PNG"])
		_dialogo.use_native_dialog = true
		_dialogo.file_selected.connect(func(ruta): cargar_bytes(capa, FileAccess.get_file_as_bytes(ruta)))
		add_child(_dialogo)
		_dialogo.popup_centered_ratio(0.8)


func _al_elegir_web(args: Array, capa: String) -> void:
	var b64 := str(args[0]) if args.size() > 0 else ""
	if b64 == "":
		_aviso.text = ""
		return
	cargar_bytes(capa, Marshalls.base64_to_raw(b64))


## También la usan las pruebas.
func cargar_bytes(capa: String, bytes: PackedByteArray) -> void:
	var error := Datos.guardar_hoja(capa, bytes)
	_aviso.text = error if error != "" else "«%s» cargada y guardada en este dispositivo." % _nombre(capa)
	_pintar()


func _cambiar_tenir(capa: String) -> void:
	Datos.ajustar_hoja(capa, "tenir", not bool(Datos.hojas[capa].get("tenir", false)))
	_pintar()


func _siguiente_color(capa: String) -> void:
	var lista: Array = Datos.COLORES_PELO
	var actual := Color.html(str(Datos.hojas[capa].get("color", "c44628")))
	var i := 0
	for k in lista.size():
		if lista[k].to_html(false) == actual.to_html(false):
			i = k + 1
	Datos.ajustar_hoja(capa, "color", lista[i % lista.size()].to_html(false))
	if not bool(Datos.hojas[capa].get("tenir", false)):
		Datos.ajustar_hoja(capa, "tenir", true)
	_pintar()


func _quitar(capa: String) -> void:
	Datos.quitar_hoja(capa)
	_aviso.text = "«%s» quitada." % _nombre(capa)
	_pintar()


func _nombre(capa: String) -> String:
	for c in Datos.CAPAS_HOJA:
		if c[0] == capa:
			return c[1]
	return capa
