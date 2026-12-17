extends Node
## Prueba del menú principal en forma de pergamino (diseño de Lomi, 17/12): cuatro entradas (Mapa, Ajustes,
## Meditar, Inventario), la espada señala la elegida, cada entrada abre su página y X / Esc vuelven al juego.
## Uso: godot --headless --fixed-fps 60 res://tools/prueba_menu.tscn  (con xvfb-run y -- --capturas=dir saca imágenes)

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


func _probar() -> void:
	await _esperar(20)
	for c in juego.get_children():
		if c.get_script() == preload("res://scripts/inicio.gd"):
			c._empezar_juego()
	get_tree().paused = false
	await _esperar(20)
	var menu = juego.menu
	menu.abrir()
	await _esperar(3)
	var perg: Control = menu._raiz.find_child("Pergamino", true, false)
	_ok(perg != null, "el menú es un pergamino")
	var nombres := []
	for b in perg.find_children("Entrada_*", "Button", true, false):
		nombres.append(b.text)
	_ok(nombres == ["MAPA", "AJUSTES", "MEDITAR", "INVENTARIO"], "cuatro entradas en el orden del diseño (%s)" % str(nombres))
	var vs: Vector2 = menu._raiz.get_viewport_rect().size
	var r := perg.get_global_rect()
	_ok(r.position.x >= 0 and r.position.y >= 0 and r.end.x <= vs.x and r.end.y <= vs.y, "cabe en la pantalla (%s en %s)" % [str(r), str(vs)])
	var mapa: Button = perg.find_child("Entrada_mapa", true, false)
	var esp: Control = perg.find_child("Espada", true, false)
	_ok(mapa.has_focus() and absf(esp.position.y + 4 - (mapa.get_parent().position.y + mapa.position.y + mapa.size.y / 2)) < 1.0, "la espada señala la primera entrada")
	await _capturar("menu_pergamino")
	var inv: Button = perg.find_child("Entrada_inventario", true, false)
	inv.grab_focus()
	await _esperar(2)
	_ok(esp.position.y > mapa.position.y + 40, "la espada baja a Inventario al elegirlo")
	await _capturar("menu_pergamino_inventario")
	for e in [["mapa", "mapa"], ["ajustes", "ajustes"], ["meditar", "meditar"], ["inventario", "inventario"]]:
		menu._mostrar("principal")
		await _esperar(2)
		(menu._raiz.find_child("Entrada_" + e[0], true, false) as Button).pressed.emit()
		await _esperar(2)
		_ok(menu._pagina == e[1], "la entrada %s abre su página" % e[0])
	menu._mostrar("principal")
	await _esperar(2)
	(menu._raiz.find_child("Cerrar", true, false) as Button).pressed.emit()
	await _esperar(2)
	_ok(not menu.visible and not get_tree().paused, "la X vuelve al juego")
	Datos.borrar_partida()
	print("FIN fallos=", fallos)
	get_tree().quit(1 if fallos else 0)
