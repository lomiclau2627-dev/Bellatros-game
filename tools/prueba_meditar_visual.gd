extends Node
## Prueba visual de Meditar (núcleo mágico y físico según las referencias de Lomi):
## 1 presentación con núcleo y estrellas, 2 rama mágica solo núcleo, 3 rama física solo estrellas,
## 4 cambio de color al evolucionar el mágico, 5 estrella nueva al evolucionar el físico, y la tabla de colores.
## Uso: xvfb-run godot --resolution 1440x810 res://tools/prueba_meditar_visual.tscn -- --capturas=dir [--gif]

var fallos := 0
var capturas := ""
var gif := false


func _ok(cond: bool, texto: String) -> void:
	if cond:
		print("ok   ", texto)
	else:
		fallos += 1
		printerr("FALLO ", texto)


func _capturar(nombre: String) -> void:
	if capturas != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [capturas, nombre])


func _esperar(seg: float) -> void:
	var t := 0.0
	while t < seg:
		await get_tree().process_frame
		t += 1.0 / 60.0


## Serie de fotogramas para montar un GIF del movimiento (tools: python, ver README de capturas).
func _serie(nombre: String, n: int, cada: float) -> void:
	if not gif or capturas == "":
		return
	for i in n:
		await _capturar("%s_%02d" % [nombre, i])
		await _esperar(cada)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capturas="):
			capturas = a.split("=")[1]
		if a == "--gif":
			gif = true
	Datos.borrar_partida()
	Datos.afinidad = "fuego"
	add_child(load("res://escenas/juego.tscn").instantiate())
	_probar.call_deferred()


func _vis(juego) -> NucleoMeditar:
	return juego.menu.find_child("nucleo_visual", true, false)


func _probar() -> void:
	await _esperar(0.3)
	var juego = get_child(0)
	for c in juego.get_children():
		if c.get_script() == preload("res://scripts/inicio.gd"):
			c._empezar_juego()
	get_tree().paused = false
	await _esperar(0.3)
	var nu: Nucleos = Datos.nucleos
	nu.etapa["magico"] = 0  # negro; con 2 de 3 mejoras del ciclo = negro claro (la evolución pasa a azul)
	nu.mejoras_ciclo["magico"] = 2
	nu.etapa["fisico"] = 2  # tercera estrella
	nu.ciclo["magico"] = 0
	nu.ciclo["fisico"] = 2

	# 1. presentación al entrar en Meditar desde el menú
	juego.menu.abrir("principal")
	juego.menu._entrar("meditar")
	await _esperar(1.2)
	var v := _vis(juego)
	_ok(v != null and v.modo == "presentacion", "al entrar en Meditar se ve la presentación")
	_ok(v.num_estrellas() == nu.etapa["fisico"] + 1 and v._estrellas.size() == 3 and v._nucleo.visible, "presentación: tu núcleo y tus %d estrellas reales (%s)" % [v.num_estrellas(), nu.nombre_etapa("fisico")])
	_ok(v._tinte["color"] == NucleoVisualDatos.tinte_magico(nu.grado_magico())["color"], "presentación: el núcleo con tu color real (%s)" % nu.nombre_etapa("magico"))
	# coste por fotograma de la presentación (proceso + dibujo de las tres capas)
	var t0 := Time.get_ticks_usec()
	for i in 200:
		v._process(1.0 / 60.0)
		v._detras.queue_redraw()
	await get_tree().process_frame
	var us := (Time.get_ticks_usec() - t0) / 200.0
	print("presentación: %.0f µs de proceso por fotograma" % us)
	_ok(us < 1500.0, "rendimiento: la animación cuesta menos de 1,5 ms por fotograma")
	await _capturar("1_presentacion")
	await _serie("gif_presentacion", 40, 0.1)

	# 2. rama mágica: solo el núcleo
	juego.menu.find_child("tab_magico", true, false).pressed.emit()
	await _esperar(0.8)
	v = _vis(juego)
	_ok(v.modo == "magico" and v.num_estrellas() == 0 and v._estrellas.is_empty() and v._nucleo.visible, "rama mágica: solo el núcleo, sin estrellas")
	var g0: float = v._giro
	await _esperar(0.5)
	_ok(v._giro > g0 and v._mat.get_shader_parameter("giro") > g0, "rama mágica: la energía del núcleo gira")
	_ok(v.etapa_magica == nu.grado_magico() and nu.nombre_etapa("magico") == "Núcleo negro claro", "rama mágica: lee el grado real (%s)" % nu.nombre_etapa("magico"))
	await _capturar("2_rama_magica")

	# 3. rama física: solo las estrellas, una por grado
	juego.menu.find_child("tab_fisico", true, false).pressed.emit()
	await _esperar(0.8)
	v = _vis(juego)
	_ok(v.modo == "fisico" and not v._nucleo.visible, "rama física: sin núcleo")
	_ok(v._estrellas.size() == nu.etapa["fisico"] + 1, "rama física: %d estrellas en la %s" % [v._estrellas.size(), nu.nombre_etapa("fisico")])
	await _capturar("3_rama_fisica")
	# conexiones de energía entre estrellas (constelación)
	_ok(v._estrellas.size() >= 2 and NucleoVisualDatos.CONEXIONES["activas"], "rama física: las estrellas se unen con hilos de energía")
	if ResourceLoader.exists(NucleoVisualDatos.TEXTURA_ESTRELLA_CONSTELACION):
		_ok(NucleoMeditar._tex_constelacion != null, "la constelación usa su propia estrella, distinta de la del núcleo")

	# 3b. fondo vivo del árbol, en capas, en todas las pestañas
	var fondo = juego.menu.find_child("fondo_meditar", true, false)
	_ok(fondo != null and fondo.size.x > 0 and fondo._lienzo.scale.x > 0.0, "el fondo del árbol cubre la pantalla")
	var bucle = fondo._lienzo.get_node_or_null("bucle")
	if bucle != null:  # el área visual entregó el bucle perfecto (vídeo o fotogramas)
		var en_marcha: bool = (bucle is VideoStreamPlayer and bucle.is_playing() and bucle.loop) or (bucle is AnimatedSprite2D and bucle.is_playing())
		_ok(en_marcha, "fondo en bucle perfecto del área visual, reproduciéndose en bucle (%s)" % bucle.get_class())
		_ok(fondo.velo > 0.3 and fondo.velo < 0.9, "en los núcleos el fondo se vela pero se sigue viendo (velo %.2f)" % fondo.velo)
	else:  # provisional: capas animadas por código
		var capas_ok := true
		for nombre in ["base", "niebla", "aura", "destellos", "fugaz", "luciernagas", "hierba"]:
			capas_ok = capas_ok and fondo._lienzo.get_node_or_null(nombre) != null
		_ok(capas_ok, "fondo en capas independientes (cielo, niebla, aura, destellos, fugaz, luciérnagas, hierba)")
		_ok(fondo._estrellas.size() >= 30, "destellos propios para %d estrellas del cielo" % fondo._estrellas.size())
		_ok(fondo.velo > 0.3 and fondo.velo < 0.9, "en los núcleos el fondo se vela pero se sigue viendo (velo %.2f)" % fondo.velo)
		var hierba0: float = fondo._t
		await _esperar(0.5)
		_ok(fondo._t > hierba0, "el fondo se anima solo")
		var vio_fugaz := false
		for i in 900:  # hasta 15 s: debe cruzar al menos una estrella fugaz
			fondo._process(1.0 / 60.0)
			if fondo._fugaz_t >= 0.0:
				vio_fugaz = true
				break
		_ok(vio_fugaz, "cruza una estrella fugaz de vez en cuando")
	await _serie("gif_fisica", 30, 0.1)

	# 4. evolución mágica: cambia el color, no la forma
	juego.menu.find_child("tab_magico", true, false).pressed.emit()
	await _esperar(0.3)
	nu.puntos["magico"] = 100
	nu.mejoras_ciclo["magico"] = nu.mejoras_necesarias("magico")
	juego.menu._mostrar("meditar")
	await _esperar(0.3)
	var antes: Color = NucleoVisualDatos.tinte_magico(nu.grado_magico())["color"]
	await _capturar("4a_magico_antes")
	juego.menu.find_child("evolucionar", true, false).pressed.emit()  # abre la ventana previa
	await _esperar(0.1)
	juego.menu.find_child("confirmar_evolucion", true, false).pressed.emit()
	await _esperar(0.1)
	v = _vis(juego)
	var al_momento: Color = v._mat.get_shader_parameter("tinte")
	_ok(al_momento.is_equal_approx(NucleoVisualDatos.tinte_magico(3)["color"]), "la evolución pasa directamente al color nuevo, sin fundido")
	await _esperar(0.4)
	await _capturar("4b_magico_evolucionando")
	await _serie("gif_evolucion_magica", 20, 0.08)
	await _esperar(1.5)
	var ahora: Color = v._mat.get_shader_parameter("tinte")
	_ok(nu.etapa["magico"] == 1 and nu.grado_magico() == 3 and ahora.is_equal_approx(NucleoVisualDatos.tinte_magico(3)["color"]) and not ahora.is_equal_approx(antes), "evolución mágica: %s con su color" % nu.nombre_etapa("magico"))
	_ok(v._tex_nucleo == NucleoMeditar._tex_nucleo, "la forma es la misma textura base en todos los grados")
	await _capturar("4c_magico_despues")

	# 5. evolución física: una estrella más
	juego.menu.find_child("tab_fisico", true, false).pressed.emit()
	await _esperar(0.3)
	nu.puntos["fisico"] = 500
	nu.mejoras_ciclo["fisico"] = nu.mejoras_necesarias("fisico")
	juego.menu._mostrar("meditar")
	await _esperar(0.5)
	var n0 := _vis(juego)._estrellas.size()
	await _capturar("5a_fisico_antes")
	juego.menu.find_child("evolucionar", true, false).pressed.emit()  # abre la ventana previa
	await _esperar(0.1)
	juego.menu.find_child("confirmar_evolucion", true, false).pressed.emit()
	await _esperar(0.35)
	v = _vis(juego)
	await _capturar("5b_fisico_estrella_nueva")
	await _serie("gif_evolucion_fisica", 24, 0.08)
	await _esperar(2.0)
	_ok(v._estrellas.size() == n0 + 1, "evolución física: de %d a %d estrellas" % [n0, v._estrellas.size()])
	var angs := []
	for e in v._estrellas:
		angs.append(fposmod(e["ang"] - v._estrellas[0]["ang"], TAU))
	var equilibrado := true
	for i in angs.size():
		equilibrado = equilibrado and absf(angs[i] - i * TAU / angs.size()) < 0.05
	_ok(equilibrado, "evolución física: estrellas repartidas por igual")
	await _capturar("5c_fisico_despues")

	# 6. tabla: los 7 colores (subetapa media) y de 1 a 7 estrellas, todo desde los datos
	juego.menu.cerrar()
	var tabla := ColorRect.new()
	tabla.color = Color(0.01, 0.01, 0.03)
	tabla.set_anchors_preset(Control.PRESET_FULL_RECT)
	var capa := CanvasLayer.new()
	capa.layer = 50
	add_child(capa)
	capa.add_child(tabla)
	for i in NucleosDatos.COLORES_MAGICO.size():
		var m := NucleoMeditar.new()
		m.modo = "magico"
		m.etapa_magica = i * 3 + 1
		m.etapa_fisica = 0
		m.position = Vector2(4 + i * 59, 6)
		m.size = Vector2(58, 100)
		tabla.add_child(m)
		var et := UI.etiqueta(NucleosDatos.COLORES_MAGICO[i][1], 7, UI.TINTA)
		et.position = Vector2(4 + i * 59, 100)
		et.size = Vector2(58, 10)
		et.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tabla.add_child(et)
	for i in 7:
		var f := NucleoMeditar.new()
		f.modo = "fisico"
		f.etapa_magica = 0
		f.etapa_fisica = i
		f.position = Vector2(4 + i * 59, 118)
		f.size = Vector2(58, 100)
		tabla.add_child(f)
		var et := UI.etiqueta("%d★" % (i + 1), 7, UI.TINTA)
		et.position = Vector2(4 + i * 59, 216)
		et.size = Vector2(58, 10)
		et.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tabla.add_child(et)
	await _esperar(1.0)
	var cuentas := []
	for f in tabla.get_children():
		if f is NucleoMeditar and f.modo == "fisico":
			cuentas.append(f._estrellas.size())
	_ok(cuentas == [1, 2, 3, 4, 5, 6, 7], "de la 1ª a la 7ª estrella: %s estrellas" % str(cuentas))
	await _capturar("6_tabla_grados")
	print("tiempo de proceso medio (ms): ", Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	print("FALLOS: %d" % fallos)
	get_tree().quit(1 if fallos else 0)
