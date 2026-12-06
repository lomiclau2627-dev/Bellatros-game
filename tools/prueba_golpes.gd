extends Node
## Prueba de los combos del héroe con pulsaciones de verdad (Input.action_press):
## golpear = combo 1, abajo + golpear = combo 2, arriba + golpear = combo 3. Comprueba que cada golpe
## encadena el siguiente, que toca al bandido en su fotograma de impacto y que el combo vuelve a empezar.
## Uso: godot --headless --fixed-fps 60 res://tools/prueba_golpes.tscn  [-- --capturas=/ruta]

var juego
var fallos := 0
var capturas := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capturas="):
			capturas = a.split("=")[1]
	add_child(load("res://escenas/juego.tscn").instantiate())
	_probar.call_deferred()


func _esperar(seg: float) -> void:
	var t := 0.0
	while t < seg:
		await get_tree().physics_frame
		t += 1.0 / 60.0


func _fallo(txt: String) -> void:
	printerr("FALLO ", txt)
	fallos += 1


func _pulsar(accion: String) -> void:
	Input.action_press(accion)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(accion)


func _probar() -> void:
	await _esperar(0.3)
	juego = get_child(0)
	for c in juego.get_children():
		if c.get_script() == preload("res://scripts/inicio.gd"):
			c._empezar_juego()
	get_tree().paused = false
	await _esperar(0.5)
	var h: Heroe = juego.heroe
	for nombre in ["golpe1_1", "golpe1_2", "golpe1_3", "golpe2_1", "golpe2_2", "golpe2_3", "golpe3_1", "golpe3_2", "golpe3_3"]:
		if not h.cuerpo.sprite_frames.has_animation(nombre):
			_fallo("no existe " + nombre)
	for viejo in ["golpe1", "golpe2", "golpe3"]:
		if h.cuerpo.sprite_frames.has_animation(viejo):
			_fallo("sigue el combo entero en " + viejo)
	for tipo in [1, 2, 3]:
		var dir: String = ["", "", "abajo", "arriba"][tipo]
		await _esperar(1.0)
		h.global_position = Vector2(300, 232)
		h.velocity = Vector2.ZERO
		h.orientar(1)
		var b := _bandido(h, 22)
		b.vida_max = 9999
		b.vida = 9999
		await _esperar(0.2)
		if dir != "":
			Input.action_press(dir)
		var vistos: Array = []
		var golpes_dados := 0
		# machacar el botón: 3 golpes encadenados y luego vuelve a empezar
		for k in 14:
			var vida_antes := b.vida
			await _pulsar("atacar")
			await _esperar(0.12)
			if h.cuerpo.animation not in vistos:
				vistos.append(h.cuerpo.animation)
				if capturas != "":
					get_viewport().get_texture().get_image().save_png("%s/%s.png" % [capturas, h.cuerpo.animation])
			if b.vida < vida_antes:
				golpes_dados += 1
		if dir != "":
			Input.action_release(dir)
		print("combo ", tipo, ": ", vistos, " golpes que tocan: ", golpes_dados)
		for m in [1, 2, 3]:
			if "golpe%d_%d" % [tipo, m] not in vistos:
				_fallo("combo %d no llega al golpe %d" % [tipo, m])
		for v in vistos:
			if String(v).begins_with("golpe") and not String(v).begins_with("golpe%d_" % tipo):
				_fallo("combo %d mezcla %s" % [tipo, v])
		if golpes_dados < 3:
			_fallo("combo %d solo tocó %d veces" % [tipo, golpes_dados])
		b.queue_free()
	# técnicas por dirección: la animación arranca al pulsar y el elemento sale en su fotograma de salida
	Datos.elemento_activo = "fuego"
	for dir in ["", "derecha", "arriba", "abajo"]:
		await _esperar(1.2)
		h.global_position = Vector2(300, 232)
		h.velocity = Vector2.ZERO
		h.mana = h.mana_max
		if dir != "":
			Input.action_press(dir)
		await _pulsar("tecnica")
		if dir != "":
			Input.action_release(dir)
		var nombre := String(h.cuerpo.animation)
		var hijos: int = juego.get_child_count()
		if h._tec_receta == null:
			_fallo("técnica %s: salió al pulsar, sin preparación" % dir)
		var salio_en := -1.0
		var t := 0.0
		while t < 1.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			if salio_en < 0.0 and h._tec_receta == null:
				salio_en = t
				if capturas != "":
					await get_tree().physics_frame
					get_viewport().get_texture().get_image().save_png("%s/%s.png" % [capturas, nombre])
			if capturas != "" and salio_en > 0.0 and absf(t - salio_en - 0.3) < 0.01:
				get_viewport().get_texture().get_image().save_png("%s/%s_despues.png" % [capturas, nombre])
		print("técnica ", dir if dir != "" else "neutra", ": ", nombre, " sale a los ", snappedf(salio_en, 0.01), " s, nodos ", hijos, " -> ", juego.get_child_count())
		if not nombre.begins_with("tec"):
			_fallo("técnica %s sin animación de técnica (%s)" % [dir, nombre])
		if salio_en < 0.0:
			_fallo("técnica %s no salió" % dir)
	# el bandido también golpea con su animación sin cortarla
	await _esperar(0.5)
	h.global_position = Vector2(300, 232)
	var e := _bandido(h, 20)
	var vio := false
	for i in 150:
		await get_tree().physics_frame
		if e.cuerpo.animation == "golpe1_1":
			vio = true
	if not vio:
		_fallo("el bandido no muestra su golpe")
	print("FIN fallos=", fallos)
	get_tree().quit(1 if fallos else 0)


func _bandido(h: Heroe, dx: float) -> Enemigo:
	var e := Enemigo.new()
	e.objetivo = h
	e.mundo = juego
	e.position = h.global_position + Vector2(dx, -2)
	juego.add_child(e)
	return e
