extends Node
## Prueba de juego con entradas reales (como si se pulsaran los botones): inicio, menú, movimiento,
## salto, combo, técnicas por dirección, cambio de elemento, muerte y vuelta, páginas del menú.
## Uso: godot --headless --fixed-fps 60 res://tools/prueba_juego.tscn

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


func _pulsar(accion: String, seg: float = 0.05) -> void:
	var ev := InputEventAction.new()
	ev.action = accion
	ev.pressed = true
	Input.parse_input_event(ev)
	await _esperar(seg)
	var ev2 := InputEventAction.new()
	ev2.action = accion
	ev2.pressed = false
	Input.parse_input_event(ev2)
	await _esperar(0.03)


func _comprobar(ok: bool, que: String) -> void:
	if ok:
		print("OK   ", que)
	else:
		fallos += 1
		printerr("FALLO ", que)


func _probar() -> void:
	await _esperar(0.3)
	juego = get_child(0)
	var inicio = null
	for c in juego.get_children():
		if c.get_script() == preload("res://scripts/inicio.gd"):
			inicio = c
	_comprobar(inicio != null and get_tree().paused, "pantalla de inicio al arrancar y juego en pausa")
	inicio._ruleta()
	await _esperar(0.1)
	inicio._girar_ruleta()
	await _esperar(4.0)
	inicio._empezar_juego()
	await _esperar(0.3)
	_comprobar(not get_tree().paused, "el juego empieza sin pausa")
	var h: Heroe = juego.heroe
	# quitar bandidos cercanos para probar movimiento en paz
	for e in get_tree().get_nodes_in_group("enemigos"):
		e.queue_free()
	await _esperar(0.1)
	# menú: abrir y cerrar con la misma tecla
	await _pulsar("menu")
	await _esperar(0.1)
	_comprobar(juego.menu.visible, "el botón Menú abre el menú")
	await _pulsar("menu")
	await _esperar(0.2)
	_comprobar(not juego.menu.visible and not get_tree().paused, "el botón Menú lo vuelve a cerrar")
	# submenú + atrás
	juego.menu.abrir("ajustes")
	await _esperar(0.1)
	await _pulsar("ui_cancel")
	await _esperar(0.2)
	_comprobar(juego.menu.visible and juego.menu._pagina == "principal", "Esc en Ajustes vuelve al menú principal")
	await _pulsar("ui_cancel")
	await _esperar(0.2)
	_comprobar(not juego.menu.visible and not get_tree().paused, "Esc en el menú principal vuelve al juego")
	# movimiento
	var x0 := h.global_position.x
	await _pulsar("derecha", 1.0)
	_comprobar(h.global_position.x > x0 + 60, "camina a la derecha (%.0f px)" % (h.global_position.x - x0))
	await _esperar(0.4)
	var y0 := h.global_position.y
	var ymin := y0
	var ev := InputEventAction.new()
	ev.action = "saltar"; ev.pressed = true
	Input.parse_input_event(ev)
	for i in 40:
		await get_tree().physics_frame
		ymin = minf(ymin, h.global_position.y)
	var ev2 := InputEventAction.new()
	ev2.action = "saltar"; ev2.pressed = false
	Input.parse_input_event(ev2)
	_comprobar(y0 - ymin > 40, "salta (%.0f px)" % (y0 - ymin))
	await _esperar(1.0)
	_comprobar(h.is_on_floor(), "aterriza")
	# subir a una plataforma y dejarse caer con abajo + salto
	h.global_position = Vector2(560, 170)
	h.velocity = Vector2.ZERO
	await _esperar(0.6)
	var en_plat := h.is_on_floor() and h.global_position.y < 200
	_comprobar(en_plat, "se queda de pie en la plataforma (y=%.0f)" % h.global_position.y)
	var ab := InputEventAction.new()
	ab.action = "abajo"; ab.pressed = true
	Input.parse_input_event(ab)
	await _esperar(0.05)
	await _pulsar("saltar")
	var ab2 := InputEventAction.new()
	ab2.action = "abajo"; ab2.pressed = false
	Input.parse_input_event(ab2)
	await _esperar(0.8)
	_comprobar(h.global_position.y > 225 and h.is_on_floor(), "abajo + salto baja de la plataforma (y=%.0f)" % h.global_position.y)
	# combo con golpes rápidos
	var anims := []
	for i in 6:
		await _pulsar("atacar", 0.03)
		anims.append(h.cuerpo.animation)
		await _esperar(0.12)
	print("     combo: ", anims)
	await _esperar(0.8)
	# técnicas por dirección
	for dir in ["", "arriba", "abajo", "derecha"]:
		h.mana = h.mana_max
		if dir != "":
			var d := InputEventAction.new()
			d.action = dir; d.pressed = true
			Input.parse_input_event(d)
			await _esperar(0.05)
		await _pulsar("tecnica")
		print("     técnica ", dir, " -> ", h.cuerpo.animation)
		if dir != "":
			var d2 := InputEventAction.new()
			d2.action = dir; d2.pressed = false
			Input.parse_input_event(d2)
		await _esperar(1.2)
		_comprobar(not h.bloqueado, "tras técnica %s el héroe responde" % dir)
	# cambiar de elemento 15 veces vuelve al mismo
	var e0 := Datos.elemento_activo
	for i in Datos.ELEMENTOS.size() + 1:  # + postura física
		await _pulsar("elemento")
	_comprobar(Datos.elemento_activo == e0, "16 cambios (15 elementos + postura física) vuelven al primero")
	# muerte y vuelta
	h.global_position = Vector2(600, 200)
	await _esperar(0.5)
	h.recibir(999, h.global_position + Vector2(-10, 0))
	await _esperar(0.3)
	_comprobar(h.muerto, "el héroe muere")
	await _esperar(2.5)
	_comprobar(not h.muerto and h.vida == h.vida_max, "el héroe se levanta con la vida llena")
	await _esperar(0.3)
	print("     anim tras levantarse: ", h.cuerpo.animation, "  en suelo=", h.is_on_floor())
	# todas las páginas del menú
	for p in ["mapa", "inventario", "meditar", "ajustes", "principal"]:
		juego.menu.abrir(p)
		await _esperar(0.1)
	juego.menu.cerrar()
	await _esperar(0.2)
	# iluminación desde meditar y cerrar
	juego.menu.abrir("meditar")
	juego.menu._iluminacion()
	await _esperar(0.2)
	_comprobar(juego.forja.visible, "Iluminación se abre desde Meditar")
	# describir una técnica en cada ranura con el intérprete básico (sin clave)
	for i in 4:
		juego.forja._ranura.select(i)
		juego.forja._texto.text = "algo de fuego muy potente"
		juego.forja._pulsar_forjar()
		await _esperar(0.05)
		_comprobar(juego.forja._receta != null and juego.forja._resultado.text != "", "Iluminación crea técnica en ranura %d (%s)" % [i, juego.forja._receta["forma"] if juego.forja._receta else "-"])
	juego.forja.cerrar_forja(false)
	await _esperar(0.2)
	_comprobar(juego.menu.visible, "al cerrar la Iluminación vuelve a Meditar")
	juego.menu.cerrar()
	await _esperar(0.2)
	_comprobar(not get_tree().paused, "el juego sigue tras cerrar todo")
	# matar un bandido y empezar partida nueva enseguida (el aviso de reaparición no debe fallar)
	var b := Enemigo.new()
	b.objetivo = h
	b.mundo = juego
	b.position = h.global_position + Vector2(30, -2)
	juego.add_child(b)
	await _esperar(0.1)
	b.recibir(999, h.global_position)
	await _esperar(0.2)
	juego.menu.abrir("ajustes")
	await _esperar(0.1)
	var boton: Button = null
	for n in juego.menu.find_children("*", "Button", true, false):
		if n.text == "Nueva partida":
			boton = n
	boton.pressed.emit()
	_comprobar(boton.text.begins_with("Se borrará"), "Nueva partida pide confirmación")
	# la escena de prueba no puede recargarse a sí misma: se hace lo mismo a mano
	Datos.borrar_partida()
	juego.menu.cerrar()
	juego.queue_free()
	await _esperar(0.1)
	add_child(load("res://escenas/juego.tscn").instantiate())
	await _esperar(0.3)
	juego = get_child(0)
	_comprobar(Datos.afinidad == "" and juego.menu.visible == false, "Nueva partida vuelve a la pantalla de inicio")
	await _esperar(7.0)
	print("FIN fallos=", fallos)
	get_tree().quit(1 if fallos else 0)
