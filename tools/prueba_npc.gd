extends Node
## Prueba de los NPC del Creador de NPC: código hecho en la web, NPC fijos, aparecer en el nivel, hablar con ▲,
## pasar líneas, callarse al alejarse, quitar y códigos no válidos.
## Uso: godot --headless --fixed-fps 60 res://tools/prueba_npc.tscn  (con xvfb-run y -- --capturas=dir saca imágenes)

## Código generado por el Creador de NPC web (con ñ, tildes, ¿? y puntos suspensivos).
const CODIGO_WEB := "BTN1.eyJub21icmUiOiLDkWFuZMO6IGVsIFZpZWpvIiwicm9sIjoiYWxkZWFubyIsInBpZWwiOjEsInBlbG8iOiIiLCJjb2xvcl9wZWxvIjoiZTI2YWFhIiwib2pvcyI6IjNjNmVjOCIsInJvcGEiOnsicGllcyI6WyJwaWVzIiwiYThhY2I4Il19LCJwYXNlYXIiOnRydWUsIngiOjMwMCwiZGlhbG9nbyI6WyLCv0hhcyB2aXN0byBlbCBodW1vIGRlbCBub3J0ZT8iLCJMb3MgYmFuZGlkb3MgbGxlZ2FuIGFsIGFub2NoZWNlcuKApiDCoWNvcnJlISJdfQ"

## Código con prendas del juego, arma y una capa de «Mis hojas» (cinturón).
const CODIGO_CAPAS := "BTN1.eyJub21icmUiOiJCcmFtIGVsIGhlcnJlcm8iLCJyb2wiOiJhbGRlYW5vIiwicGllbCI6MSwicGVsbyI6InB1bnRhIiwiY29sb3JfcGVsbyI6ImUyYmE2MCIsIm9qb3MiOiIzYzZlYzgiLCJvam9zX29uIjp0cnVlLCJyb3BhIjp7ImNhYmV6YSI6WyJjYXB1Y2hhIiwiOTY3ODU0Il0sInRvcnNvIjpbInRvcnNvIiwiN2E0ZTJjIl0sInBpZXJuYXMiOlsicGllcm5hcyIsIjYwNjg0YSJdLCJwaWVzIjpbInBpZXMiLCJkY2UyZWMiXX0sImhvamFzIjp7ImNpbnR1cm9uIjpbImM0NDYyOCIsZmFsc2VdfSwicGFzZWFyIjpmYWxzZSwieCI6MzAwLCJkaWFsb2dvIjpbIsKhSG9sYSwgdmlhamVybyEiXSwiYXJtYSI6WyJoYWNoYSIsImM4Y2NkOCJdfQ"

var juego
var fallos := 0
var capturas := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capturas="):
			capturas = a.substr(11)
	Datos.npcs = []
	add_child(load("res://escenas/juego.tscn").instantiate())
	_probar.call_deferred()


func _esperar(seg: float) -> void:
	var t := 0.0
	while t < seg:
		await get_tree().physics_frame
		t += 1.0 / 60.0


func _pulsar(accion: String) -> void:
	var ev := InputEventAction.new()
	ev.action = accion
	ev.pressed = true
	Input.parse_input_event(ev)
	await _esperar(0.05)
	ev = InputEventAction.new()
	ev.action = accion
	ev.pressed = false
	Input.parse_input_event(ev)
	await _esperar(0.05)


func _comprobar(ok: bool, que: String) -> void:
	if ok:
		print("OK   ", que)
	else:
		fallos += 1
		printerr("FALLO ", que)


func _captura(nombre: String) -> void:
	if capturas == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(capturas.path_join(nombre + ".png"))


func _npc(nombre: String) -> Npc:
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.datos["nombre"] == nombre:
			return n
	return null


func _probar() -> void:
	await _esperar(0.3)
	juego = get_child(0)
	for c in juego.get_children():
		if c.get_script() == preload("res://scripts/inicio.gd"):
			c._empezar_juego()
	await _esperar(0.3)
	for e in get_tree().get_nodes_in_group("enemigos"):
		e.queue_free()
	var h: Heroe = juego.heroe

	var n := Datos.decodificar_npc(CODIGO_WEB)
	_comprobar(n.get("nombre") == "Ñandú el Viejo" and n["dialogo"].size() == 2 and n["dialogo"][1].ends_with("¡corre!"), "lee el código de la web con tildes y signos: %s" % n.get("nombre"))
	_comprobar(n["pasear"] and n["ropa"].has("pies") and n["x"] == 300.0, "ropa, paseo y lugar del código")
	_comprobar(Datos.decodificar_npc("BTN1.xx%%").is_empty() and Datos.decodificar_npc("hola").is_empty() and Datos.decodificar_npc("BT1.2.corto.282020").is_empty(), "rechaza códigos no válidos")
	var raro := Datos.validar_npc({"nombre": "  X  ", "rol": "dragón", "piel": 99, "pelo": "cresta", "ojos": "zzz", "ropa": {"cabeza": ["corona", "ffffff"]}, "dialogo": ["a", "", "b", "c", "d", "e", "f", "g", "h", "i"], "x": -50})
	_comprobar(raro["rol"] == "aldeano" and raro["piel"] == 4 and raro["pelo"] == "" and raro["ropa"].is_empty() and raro["dialogo"].size() == Datos.MAX_LINEAS_NPC and raro["x"] == 30.0, "recorta datos raros")

	_comprobar(_npc("Orla") != null, "el NPC fijo de npcs/npcs.json está en el nivel")
	_comprobar(Datos.agregar_npc(CODIGO_WEB), "añade el NPC por código")
	await _esperar(0.2)
	var nd := _npc("Ñandú el Viejo")
	_comprobar(nd != null and Datos.npcs.size() == 1, "aparece en el nivel al añadirlo")
	_comprobar(Datos.agregar_npc(CODIGO_WEB) and Datos.npcs.size() == 1, "el mismo nombre se sustituye, no se duplica")
	await _esperar(0.2)
	nd = _npc("Ñandú el Viejo")
	_comprobar(nd.capas.has("eq_pies") and not nd.capas.has("eq_torso") and nd.capas.has("ojos"), "lleva su ropa por capas")

	# hablar con Orla (quieta junto al inicio)
	var orla := _npc("Orla")
	h.global_position = Vector2(orla.global_position.x - 20, h.global_position.y)
	h.reset_physics_interpolation()
	await _esperar(0.3)
	_comprobar(orla._pista.visible, "cerca sale la pista ▲ Hablar")
	await _pulsar("arriba")
	_comprobar(orla.hablando() and orla._texto.text == orla.datos["dialogo"][0], "▲ dice la primera línea")
	_comprobar(orla.mirando == -1, "mira al héroe al hablar")
	await _esperar(0.1)
	await _captura("npc_hablando")
	await _pulsar("arriba")
	_comprobar(orla._texto.text == orla.datos["dialogo"][1], "▲ pasa a la siguiente línea")
	await _pulsar("arriba")
	await _pulsar("arriba")
	_comprobar(not orla.hablando() and not orla._globo.visible, "tras la última se calla")
	await _pulsar("arriba")
	h.global_position.x += 120
	h.reset_physics_interpolation()
	await _esperar(0.2)
	_comprobar(not orla.hablando(), "al alejarse se calla")

	# paseo
	var x0 := nd.global_position.x
	var mov := 0.0
	for i in 420:
		await get_tree().physics_frame
		mov = maxf(mov, absf(nd.global_position.x - x0))
	_comprobar(mov > 5.0 and mov < 60.0, "el que pasea se mueve cerca de su sitio (%.0f px)" % mov)

	# prendas del juego, arma y Mis hojas
	_comprobar(Datos.agregar_npc(CODIGO_CAPAS), "añade un NPC con prendas, arma y Mis hojas")
	await _esperar(0.2)
	var br := _npc("Bram el herrero")
	_comprobar(br != null and br.capas.has("eq_cabeza") and br.capas.has("eq_torso") and br.capas.has("pelo"), "lleva capucha, cota y pelo del juego")
	_comprobar(br._arma != null and br._arma.get_child(0).polygon == Magia.forma_arma("hacha"), "lleva el hacha de la Forja a la espalda")
	_comprobar(not br.capas.has("hoja_cinturon"), "sin hoja de cinturón en Mis hojas no pinta nada")
	var bytes := FileAccess.get_file_as_bytes("res://assets/sprites/equipo/torso.png")
	if bytes.is_empty():
		var img: Image = load("res://assets/sprites/equipo/torso.png").get_image()
		bytes = img.save_png_to_buffer()
	Datos.guardar_hoja("cinturon", bytes)
	await _esperar(0.3)
	br = _npc("Bram el herrero")
	_comprobar(br != null and br.capas.has("hoja_cinturon"), "con la hoja de cinturón cargada en Mis hojas, el NPC la lleva")
	Datos.quitar_hoja("cinturon")
	await _esperar(0.2)
	Datos.quitar_npc(Datos.npcs.size() - 1)
	await _esperar(0.2)
	Datos.quitar_npc(0)
	await _esperar(0.2)
	_comprobar(_npc("Ñandú el Viejo") == null and _npc("Orla") != null, "quitar lo saca del nivel")
	Datos.cargar()
	print("FIN fallos=%d" % fallos)
	get_tree().quit(fallos)
