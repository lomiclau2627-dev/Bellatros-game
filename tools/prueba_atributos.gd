extends Node
## Prueba automática de la fase 2 (atributos y nivel): subir de nivel, repartir puntos, vida y maná,
## daño con Fuerza/Poder, guardado y ficha del Inventario. Cualquier fallo sale como "FALLO".
## Uso: godot --headless res://tools/prueba_atributos.tscn  (con xvfb-run y -- --capturas=dir saca imágenes)

var fallos := 0
var capturas := ""


func _ok(cond: bool, texto: String) -> void:
	if cond:
		print("ok   ", texto)
	else:
		fallos += 1
		printerr("FALLO ", texto)


func _capturar(nombre: String) -> void:
	if capturas != "":
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [capturas, nombre])


func _esperar(seg: float) -> void:
	var t := 0.0
	while t < seg:
		await get_tree().process_frame
		t += 1.0 / 60.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capturas="):
			capturas = a.split("=")[1]
	Datos.borrar_partida()
	Datos.afinidad = "fuego"
	add_child(load("res://escenas/juego.tscn").instantiate())
	_probar.call_deferred()


func _probar() -> void:
	await _esperar(0.3)
	var juego = get_child(0)
	for c in juego.get_children():
		if c.get_script() == preload("res://scripts/inicio.gd"):
			c._empezar_juego()
	get_tree().paused = false
	await _esperar(0.3)
	var h: Heroe = juego.heroe
	_ok(Datos.nivel_pj == 1 and h.vida_max == 100 and h.vida == 100, "empieza en nivel 1 con 100 de vida")
	# 4 enemigos (40 XP) suben al nivel 2
	for i in 4:
		Datos.ganar_xp_pj(Datos.XP_ENEMIGO)
	await _esperar(0.1)
	_ok(Datos.nivel_pj == 2 and Datos.puntos == 3, "4 enemigos = nivel 2 y 3 puntos")
	_ok(h.vida_max == 105 and h.vida == 105, "nivel 2 da +5 de vida y cura")
	_ok(Datos.asignar("vigor") and h.vida_max == 115, "Vigor +10 de vida")
	_ok(Datos.asignar("espiritu") and is_equal_approx(h.mana_max, 105.0), "Espíritu +5 de maná")
	_ok(Datos.asignar("poder") and is_equal_approx(Datos.multiplicador("fuego"), 1.03), "Poder +3% a las técnicas")
	_ok(not Datos.asignar("fuerza"), "sin puntos no se puede asignar")
	Datos.reiniciar_atributos()
	_ok(Datos.puntos == 3 and h.vida_max == 105, "reiniciar devuelve los puntos")
	# mucha XP de golpe no pasa del tope
	Datos.ganar_xp_pj(100000)
	_ok(Datos.nivel_pj == Datos.NIVEL_MAX and Datos.puntos == 3 * (Datos.NIVEL_MAX - 1), "tope en nivel %d" % Datos.NIVEL_MAX)
	# guardado y carga
	Datos.asignar("fuerza")
	Datos.guardar()
	Datos.nivel_pj = 1
	Datos.atributos = Datos.atributos_iniciales()
	Datos.cargar()
	_ok(Datos.nivel_pj == Datos.NIVEL_MAX and Datos.atributo("fuerza") == 1, "se guarda y se carga")
	# combate real: el golpe y la muerte del bandido dan XP sin errores
	Datos.borrar_partida()
	Datos.afinidad = "fuego"
	var e := Enemigo.new()
	e.objetivo = h
	e.mundo = juego
	e.position = h.global_position + Vector2(24, -2)
	juego.add_child(e)
	await _esperar(0.2)
	h.mirando = 1
	for i in 12:
		if e.muerto:
			break
		h._atacar(1)
		await _esperar(0.45)
	await _esperar(0.5)
	_ok(Datos.xp_pj == Datos.XP_ENEMIGO, "vencer a un bandido da %d XP de nivel (xp=%d)" % [Datos.XP_ENEMIGO, Datos.xp_pj])
	Datos.ganar_xp_pj(30)
	await _esperar(0.5)
	_capturar("hud_nivel")
	juego.menu.abrir("inventario")
	await _esperar(0.3)
	_capturar("inventario")
	Datos.asignar("vigor")
	juego.menu._mostrar("inventario")
	await _esperar(0.3)
	_capturar("inventario_asignado")
	# fase 3: ropa y equipo
	Datos.borrar_partida()
	h.aplicar_atributos()
	_ok(Datos.dar_objeto("capucha_lana") and Datos.dar_objeto("yelmo_vigia") and Datos.dar_objeto("cota_cuero"), "la mochila recibe objetos")
	_ok(Datos.equipar(0) and Datos.equipo["casco"] == "capucha_lana" and h.vida_max == 120, "Capucha +2 Vigor = +20 de vida")
	_ok(Datos.equipar(0) and Datos.equipo["casco"] == "yelmo_vigia" and Datos.mochila.has("capucha_lana"), "cambiar de casco devuelve el viejo a la mochila")
	Datos.equipar(Datos.mochila.find("cota_cuero"))
	_ok(Datos.defensa() == 8 and is_equal_approx(Datos.factor_defensa(), 0.84), "Defensa 8 = 16% menos daño")
	var antes := h.vida
	h._invulnerable = 0
	h.herir(20, h.global_position + Vector2(10, 0))
	_ok(antes - h.vida == 17, "un golpe de 20 quita 17 con Defensa 8 (quitó %d)" % (antes - h.vida))
	Datos.guardar()
	Datos.equipo = {}
	Datos.mochila = []
	Datos.cargar()
	_ok(Datos.equipo.get("pechera") == "cota_cuero" and Datos.mochila == ["capucha_lana"], "equipo y mochila se guardan")
	_ok(Datos.quitar("pechera") and not Datos.equipo.has("pechera"), "quitar devuelve a la mochila")
	var cuenta := {}
	for i in 2000:
		var r: String = Datos.OBJETOS[Datos.botin_aleatorio()]["rareza"]
		cuenta[r] = cuenta.get(r, 0) + 1
	_ok(not cuenta.has("legendaria") and cuenta.get("comun", 0) > cuenta.get("rara", 0), "botín por rarezas: %s" % str(cuenta))
	for id in ["botas_nieve", "anillo_vigia", "amuleto_escarcha", "tunica_lana"]:
		Datos.dar_objeto(id)
	Datos.equipar(Datos.mochila.find("amuleto_escarcha"))
	juego.menu._pestana = "equipo"
	juego.menu._sel = "m0"
	juego.menu.abrir("inventario")
	await _esperar(0.3)
	_capturar("equipo")
	juego.menu._pestana = "personaje"
	juego.menu._mostrar("inventario")
	await _esperar(0.3)
	_capturar("personaje_con_equipo")
	juego.menu.cerrar()
	Datos.borrar_partida()
	print("FALLOS: ", fallos)
	get_tree().quit(1 if fallos > 0 else 0)
