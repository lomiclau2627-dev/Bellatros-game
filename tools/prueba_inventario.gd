extends Node
## Prueba del Inventario (disposición de la referencia de Lomi, 16/12): huecos de la norma de ítems (casco,
## pechera, pantalones, botas, guantes, accesorio) y sus versiones sociales, estadísticas, técnicas activas,
## pestañas de la mochila, papelera, Ordenar y guardado (también de partidas con los huecos viejos).
## Uso: godot --headless --fixed-fps 60 res://tools/prueba_inventario.tscn  (con xvfb-run y -- --capturas=dir saca imágenes)

var fallos := 0
var capturas := ""
var juego


func _ok(cond: bool, texto: String) -> void:
	print(("OK   " if cond else "FALLO ") + texto)
	if not cond:
		fallos += 1


func _capturar(nombre: String) -> void:
	if capturas != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [capturas, nombre])


func _esperar(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capturas="):
			capturas = a.split("=")[1]
	Datos.borrar_partida()
	Datos.afinidad = "fuego"
	juego = load("res://escenas/juego.tscn").instantiate()
	add_child(juego)
	_probar.call_deferred()


func _buscar(n: Node, nombre: String) -> Node:
	return n.find_child(nombre, true, false)


func _probar() -> void:
	await _esperar(20)
	for c in juego.get_children():
		if c.get_script() == preload("res://scripts/inicio.gd"):
			c._empezar_juego()
	get_tree().paused = false
	await _esperar(20)
	var menu = juego.menu
	var h: Heroe = juego.heroe
	# huecos de la norma de Lomi
	_ok(Datos.HUECOS == ["casco", "pechera", "pantalones", "botas", "guantes", "accesorio"], "6 huecos: casco, pechera, pantalones, botas, guantes y accesorio")
	for id in ["capucha_lana", "yelmo_vigia", "cota_cuero", "guantes_lana", "anillo_vigia", "tunica_lana", "botas_nieve"]:
		Datos.dar_objeto(id)
	_ok(Datos.equipar(Datos.mochila.find("yelmo_vigia")) and Datos.equipo.get("casco") == "yelmo_vigia", "el yelmo va al casco")
	_ok(Datos.equipar(Datos.mochila.find("guantes_lana")) and Datos.equipo.get("guantes") == "guantes_lana", "los guantes van a su hueco")
	_ok(Datos.equipar(Datos.mochila.find("anillo_vigia")) and Datos.equipo.get("accesorio") == "anillo_vigia", "el anillo va al accesorio")
	var def: int = Datos.defensa()
	# social: solo aspecto
	_ok(Datos.equipar(Datos.mochila.find("capucha_lana"), true) and Datos.equipo.get("social_casco") == "capucha_lana", "la capucha va al casco social")
	_ok(Datos.defensa() == def and Datos.atributo("vigor") == 2, "lo social no da estadísticas (vigor %d)" % Datos.atributo("vigor"))
	_ok(Datos.aspecto_hueco("casco") == "capucha_lana", "se ve lo social encima de lo de combate")
	await _esperar(2)
	_ok(h.get_meta("eq_casco", "") == "capucha_lana", "la capa del casco del héroe enseña la capucha social")
	# menú
	menu.abrir("inventario")
	await _esperar(3)
	var r: Control = menu._raiz
	for cat in Datos.PESTANAS_MOCHILA:
		_ok(_buscar(r, "Cat_" + cat[0]) != null, "pestaña %s" % cat[1])
	_ok(_buscar(r, "Papelera") != null and _buscar(r, "Ordenar") != null, "hay papelera y botón Ordenar")
	for hu in Datos.HUECOS:
		_ok(_buscar(r, "Hueco_" + hu) != null, "hueco %s en el anillo" % hu)
	_ok((_buscar(r, "Stat_Vida") as Label).text == str(Datos.vida_max_pj()), "la vida sale en estadísticas")
	_ok((_buscar(r, "Stat_Defensa") as Label).text == str(Datos.defensa()), "la defensa sale en estadísticas")
	_ok((_buscar(r, "Stat_Daño") as Label).text.ends_with("%"), "el daño sale en %")
	_ok((_buscar(r, "Mochila") as GridContainer).get_child_count() == Datos.MOCHILA_MAX, "la cuadrícula tiene %d casillas" % Datos.MOCHILA_MAX)
	await _capturar("inventario")
	# elegir y equipar desde la interfaz
	menu._elegir("m%d" % Datos.mochila.find("cota_cuero"))
	await _esperar(2)
	_ok((_buscar(menu._raiz, "Ficha") as Label).text.begins_with("Cota de cuero"), "la ficha enseña el objeto elegido")
	await _capturar("inventario_elegido")
	menu._equipar_sel()
	await _esperar(2)
	_ok(Datos.equipo.get("pechera") == "cota_cuero" and menu._sel == "epechera", "Equipar desde el inventario")
	menu._quitar_sel()
	await _esperar(2)
	_ok(not Datos.equipo.has("pechera") and Datos.mochila.has("cota_cuero"), "Quitar la devuelve a la mochila")
	# vista social
	menu._cambiar_social()
	await _esperar(2)
	_ok(_buscar(menu._raiz, "Hueco_social_casco") != null, "el anillo cambia a los huecos sociales")
	await _capturar("inventario_social")
	menu._cambiar_social()
	# pestañas
	menu._cambiar_categoria("comida")
	await _esperar(2)
	var vacias := true
	for b in (_buscar(menu._raiz, "Mochila") as GridContainer).get_children():
		vacias = vacias and (b as Button).text == ""
	_ok(vacias, "la pestaña Comida está vacía (la ropa va en Items)")
	menu._cambiar_categoria("items")
	# papelera: dos toques
	var n: int = Datos.mochila.size()
	menu._elegir("m%d" % Datos.mochila.find("tunica_lana"))
	menu._papelera()
	await _esperar(2)
	_ok(Datos.mochila.size() == n and menu._confirmar_tirar and (_buscar(menu._raiz, "Papelera") as Button).text == "¿Tirar?", "la papelera pregunta antes de tirar")
	await _capturar("inventario_tirar")
	menu._papelera()
	await _esperar(2)
	_ok(Datos.mochila.size() == n - 1 and not Datos.mochila.has("tunica_lana"), "el segundo toque tira el objeto")
	# ordenar
	Datos.mochila = ["botas_nieve", "cota_cuero", "colmillo_fenrak", "grebas_hierro"]
	menu._ordenar()
	_ok(Datos.mochila == ["cota_cuero", "grebas_hierro", "botas_nieve", "colmillo_fenrak"], "Ordenar por hueco y rareza (%s)" % str(Datos.mochila))
	# atributos siguen accesibles
	menu._cambiar_pestana("personaje")
	await _esperar(2)
	_ok(menu._raiz != null and _buscar(menu._raiz, "Inventario") == null, "el botón Atributos abre la ficha de atributos")
	menu._cambiar_pestana("equipo")
	menu.cerrar()
	# guardado y partidas viejas
	Datos.guardar()
	var antes: Dictionary = Datos.equipo.duplicate()
	Datos.equipo = {}
	Datos.cargar()
	_ok(Datos.equipo == antes, "equipo (también social) se guarda")
	var f := FileAccess.open(Datos.RUTA_GUARDADO, FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	f.close()
	d["equipo"] = {"cabeza": "yelmo_vigia", "torso": "cota_cuero", "amuleto": "colgante_hueso", "anillo": "anillo_cobre"}
	d["mochila"] = []
	f = FileAccess.open(Datos.RUTA_GUARDADO, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	Datos.cargar()
	_ok(Datos.equipo.get("casco") == "yelmo_vigia" and Datos.equipo.get("pechera") == "cota_cuero" and Datos.equipo.has("accesorio"), "una partida vieja pasa a los huecos nuevos (%s)" % str(Datos.equipo))
	_ok(Datos.mochila.size() == 1, "el segundo accesorio viejo vuelve a la mochila")
	Datos.borrar_partida()
	print("FIN fallos=", fallos)
	get_tree().quit(1 if fallos else 0)
