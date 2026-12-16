extends Node
## Prueba de fluidez: interpolación de física, ritmo del paso, cambio caminar/correr sin saltos ni parpadeo,
## pausas de golpe solapadas, cámara fija respecto al héroe y técnica hacia abajo que crece al alejarse.
## Uso: godot --headless --fixed-fps 60 res://tools/prueba_fluidez.tscn

var juego
var fallos := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(load("res://escenas/juego.tscn").instantiate())
	_probar.call_deferred()


func _esperar(seg: float) -> void:
	var t := 0.0
	while t < seg:
		await get_tree().physics_frame
		t += 1.0 / 60.0


func _accion(accion: String, pulsada: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = accion
	ev.pressed = pulsada
	Input.parse_input_event(ev)


func _comprobar(ok: bool, que: String) -> void:
	if ok:
		print("OK   ", que)
	else:
		fallos += 1
		printerr("FALLO ", que)


func _probar() -> void:
	await _esperar(0.3)
	juego = get_child(0)
	for c in juego.get_children():
		if c.get_script() == preload("res://scripts/inicio.gd"):
			c._empezar_juego()
	await _esperar(0.3)
	for e in get_tree().get_nodes_in_group("enemigos"):
		e.queue_free()
	await _esperar(0.2)
	var h: Heroe = juego.heroe
	_comprobar(ProjectSettings.get_setting("physics/common/physics_interpolation"), "interpolación de física activa")
	_comprobar(h.is_physics_interpolated() and juego.camara.is_physics_interpolated(), "héroe y cámara se interpolan")
	_comprobar(not h.cuerpo.is_physics_interpolated() and not juego.is_physics_interpolated(), "cuerpo (tweens) y decorado no se interpolan")

	# arrancar a correr: registro de animaciones fotograma a fotograma
	var secuencia: Array = []
	var escalas := {}
	_accion("derecha", true)
	for i in 60:
		await get_tree().physics_frame
		var a := String(h.cuerpo.animation)
		if secuencia.is_empty() or secuencia[-1] != a:
			secuencia.append(a)
		escalas[a] = h.cuerpo.speed_scale
	var cambios := 0
	for i in range(1, secuencia.size()):
		if secuencia[i - 1] in ["caminar", "correr"] and secuencia[i] in ["caminar", "correr"]:
			cambios += 1
	_comprobar(secuencia.has("correr") and cambios <= 1, "arranca y pasa a correr sin parpadear: %s" % [secuencia])
	_comprobar(absf(escalas.get("correr", 0.0) - 1.0) < 0.05, "a toda velocidad el ciclo va a sus fps (x%.2f)" % escalas.get("correr", 0.0))
	_accion("derecha", false)
	await _esperar(0.6)
	_comprobar(h.cuerpo.animation == "quieto", "se para y vuelve a quieto")

	# fase conservada al pasar de caminar a correr
	h.anim("caminar")
	h.cuerpo.set_frame_and_progress(2, 0.5)
	var n_cam := h.cuerpo.sprite_frames.get_frame_count("caminar")
	var fase := 2.5 / n_cam
	h.anim_paso(h.VEL, h.VEL)
	var n_cor := h.cuerpo.sprite_frames.get_frame_count("correr")
	var fase2 := (h.cuerpo.frame + h.cuerpo.frame_progress) / n_cor
	_comprobar(h.cuerpo.animation == "correr" and absf(fase - fase2) < 0.01, "caminar→correr conserva la fase del paso (%.2f → %.2f)" % [fase, fase2])
	h.anim_paso(h.VEL * 0.3, h.VEL)
	_comprobar(h.cuerpo.animation == "caminar" and h.cuerpo.speed_scale < 1.0, "a poca velocidad camina y el paso se ralentiza (x%.2f)" % h.cuerpo.speed_scale)
	h.anim_paso(h.VEL * 0.6, h.VEL)
	_comprobar(h.cuerpo.animation == "caminar", "histéresis: cerca del umbral sigue caminando")
	h.anim("quieto")
	_comprobar(h.cuerpo.speed_scale == 1.0, "las demás animaciones vuelven a velocidad normal")

	# la cámara sigue al héroe en la física: distancia estable mientras corre
	_accion("derecha", true)
	await _esperar(1.2)
	var difs: Array = []
	for i in 30:
		await get_tree().physics_frame
		difs.append(juego.camara.get_screen_center_position().x - h.global_position.x)
	_accion("derecha", false)
	var salto_max := 0.0
	for i in range(1, difs.size()):
		salto_max = maxf(salto_max, absf(difs[i] - difs[i - 1]))
	_comprobar(salto_max < 1.5, "cámara sin tirones respecto al héroe (máx %.2f px por paso)" % salto_max)
	await _esperar(0.5)

	# pausas de golpe solapadas: la corta no corta la larga y al final vuelve la velocidad
	var vel := Engine.time_scale
	VFX.pausa_golpe(0.2)
	VFX.pausa_golpe(0.05)
	await get_tree().create_timer(0.1, true, false, true).timeout
	_comprobar(Engine.time_scale < vel * 0.5, "la pausa larga sigue tras acabar la corta")
	await get_tree().create_timer(0.2, true, false, true).timeout
	_comprobar(is_equal_approx(Engine.time_scale, vel), "después vuelve la velocidad normal")

	# técnica hacia abajo con proyectiles: crecen de pequeño a grande al alejarse
	var r := {"forma": "proyectil", "elemento": "fuego", "cantidad": 1, "potencia": 1, "tamano": 1,
		"velocidad": 1, "duracion": 1, "efecto": "ninguno", "nombre": "prueba"}
	for elem in ["fuego", "agua", "viento"]:
		r["elemento"] = elem
		Magia.lanzar(h, r, "abajo")
		var p = null
		for c in juego.get_children():
			if c is Magia.Proyectil and c.crecer:
				p = c
		await _esperar(0.05)
		var k1: float = p._k if is_instance_valid(p) else 0.0
		await _esperar(0.3)
		var k2: float = p._k if is_instance_valid(p) else 0.0
		_comprobar(p != null and k1 > 0.0 and k2 > k1 * 1.5, "abajo (%s): el proyectil crece al alejarse (x%.2f → x%.2f)" % [elem, k1, k2])
		await _esperar(1.5)

	print("FIN fallos=%d" % fallos)
	get_tree().quit(fallos)
