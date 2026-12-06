extends Node
## Prueba automática: lanza todas las técnicas de los 15 elementos (y zona, muro y armas), el combo,
## la muerte de bandidos, el cambio de elemento, la ruleta y el árbol de Meditar. Cualquier error sale en la consola.
## Uso: godot --headless res://tools/prueba_elementos.tscn

var juego
var fallos := 0
var capturas := ""  # --capturas=/ruta: guarda imágenes de cada técnica (necesita pantalla, p. ej. xvfb-run)
const MOMENTO := {"neutro": 0.22, "lado": 0.14, "arriba": 0.42, "abajo": 0.22, "zona": 0.6, "muro": 0.5, "arma_conjurada": 0.2}


func _capturar(nombre: String) -> void:
	if capturas == "":
		return
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [capturas, nombre])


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
		await get_tree().process_frame
		t += 1.0 / 60.0


func _probar() -> void:
	await _esperar(0.3)
	juego = get_child(0)
	# la pantalla de inicio: ruleta con los 15 elementos
	var inicio = null
	for c in juego.get_children():
		if c.get_script() == preload("res://scripts/inicio.gd"):
			inicio = c
	inicio._ruleta()
	await _esperar(0.1)
	inicio._girar_ruleta()
	await _esperar(4.0)
	_capturar("ruleta")
	print("ruleta: ", Datos.afinidad)
	inicio._empezar_juego()
	get_tree().paused = false
	await _esperar(0.3)
	var h: Heroe = juego.heroe
	for elem in Datos.ELEMENTOS:
		Datos.elemento_activo = elem
		for ranura in Datos.RANURAS:
			_bandido(h, 40)
			h.mana = h.mana_max
			h.global_position = Vector2(300, 232)
			var r = Datos.tecnica(elem, ranura)
			if r == null:
				printerr("FALTA técnica ", elem, " ", ranura)
				fallos += 1
				continue
			if ranura == "lado":
				h.orientar(1)
			Magia.lanzar(h, r, ranura)
			await _esperar(MOMENTO[ranura])
			_capturar("%s_%s" % [elem, ranura])
			await _esperar(0.9 - MOMENTO[ranura])
		for forma in ["zona", "muro", "arma_conjurada"]:
			_bandido(h, 40)
			var r = Receta.validar({"nombre": "Prueba", "elemento": elem, "forma": forma, "ranura": "neutro", "potencia": 3,
				"cantidad": 2, "tamano": 2, "velocidad": 2, "duracion": 2, "efecto": Datos.efecto_de(elem), "arma": "espada"})
			h.global_position = Vector2(300, 232)
			Magia.lanzar(h, r, "neutro")
			await _esperar(MOMENTO[forma])
			if forma != "arma_conjurada":
				_capturar("%s_%s" % [elem, forma])
			if forma == "arma_conjurada":
				for k in 3:
					h._atacar(1)
					await _esperar(0.1)
					if k == 1:
						_capturar("%s_arma" % elem)
					await _esperar(0.2)
				Magia.quitar_armas(h)
			await _esperar(1.0)
		# combo de magia y muerte de un bandido con el elemento
		for k in 3:
			h._atacar(1)
			await _esperar(0.08)
			if k == 2:
				_capturar("%s_combo" % elem)
			await _esperar(0.22)
		var b := _bandido(h, 20)
		b.ultimo_elemento = elem
		b.recibir(999, h.global_position, 100.0, Datos.COLORES[elem], Datos.efecto_de(elem))
		await _esperar(0.15)
		_capturar("%s_muerte" % elem)
		await _esperar(0.35)
		Datos.cambiar_elemento()
		if Estilos.tiene(Datos.elemento_activo):
			Estilos.cambio(juego, h.global_position, Datos.elemento_activo)
		print("ok ", elem, " nodos=", juego.get_child_count())
	# interpretar descripciones de la Iluminación sin IA
	for t in ["lanzo una bola de hielo enorme", "una lluvia de meteoros", "me lanzo envuelto en rayos", "pilares de roca", "un pulso de sonido que aturde", "agujero negro que atrae"]:
		var rec := Receta.interpretar_local(t, "fuego", "neutro")
		print(t, " -> ", rec["elemento"], " ", rec["forma"], " ", rec["efecto"], " ", rec["nombre"])
	# árbol de Meditar de cada elemento
	for elem in Datos.ELEMENTOS:
		juego.menu._elem_arbol = elem
		juego.menu.abrir("meditar")
		await _esperar(0.05)
		if elem == "hielo":
			_capturar("meditar_hielo")
	print("FIN fallos=", fallos)
	get_tree().quit(1 if fallos else 0)


func _bandido(h: Heroe, dx: float) -> Enemigo:
	var e := Enemigo.new()
	e.objetivo = h
	e.mundo = juego
	e.position = h.global_position + Vector2(dx, -2)
	juego.add_child(e)
	return e
