extends Node
## Prueba del pelo: la pantalla Crea tu personaje (peinado y color), y en el juego la capa sigue al cuerpo
## (misma animación, fotograma y orientación). Uso: godot --headless --fixed-fps 60 res://tools/prueba_pelo.tscn [-- --capturas=dir]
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

func _cap(n: String) -> void:
	if capturas != "":
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [capturas, n])

func _ok(c: bool, t: String) -> void:
	print(("OK   " if c else "FALLO ") + t)
	if not c:
		fallos += 1

func _esperar(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _probar() -> void:
	await _esperar(20)
	juego = get_child(0)
	var inicio = null
	for c in juego.get_children():
		if c.get_script() == preload("res://scripts/inicio.gd"):
			inicio = c
	Datos.pelo = ""
	inicio._pasar_pelo(3)
	inicio._elegir_color_pelo(Datos.COLORES_PELO[3])
	await _esperar(5)
	_ok(Datos.pelo == "coleta", "las flechas cambian el peinado (%s)" % Datos.pelo)
	_ok(inicio._vista_pelo.texture != null, "la vista previa enseña el pelo")
	_cap("crear_personaje")
	inicio._codigo.text = "BT1.2.punta.4466d2"
	inicio._cargar_codigo()
	_ok(Datos.piel == 2 and Datos.pelo == "punta" and Datos.color_pelo.to_html(false) == "4466d2", "carga el código del Creador")
	inicio._codigo.text = "BT1.d9a07a.corto.282024.46963c"
	inicio._cargar_codigo()
	_ok(Datos.piel_libre == "d9a07a" and Datos.pelo == "corto" and Datos.color_ojos.to_html(false) == "46963c", "carga piel libre y color de ojos")
	_ok(Datos.codigo_personaje() == "BT1.d9a07a.corto.282024.46963c", "el código vuelve igual (%s)" % Datos.codigo_personaje())
	var tn: Array = Datos.tonos_piel()
	_ok(tn[0].v > tn[1].v and tn[1].v > tn[2].v, "la piel libre tiene luz, media y sombra")
	await _esperar(3)
	_cap("codigo_libre")
	inicio._codigo.text = "nada"
	inicio._cargar_codigo()
	_ok(Datos.pelo == "corto", "un código malo no cambia nada")
	_cap("codigo")
	_ok((inicio._mat_ojos.shader as Shader).code == Personaje.SHADER_OJOS, "la vista previa de la personalización usa el mismo tinte de iris")
	inicio._empezar_juego()
	get_tree().paused = false
	await _esperar(30)
	var h: Heroe = juego.heroe
	_ok(h.capas.has("pelo"), "el héroe lleva la capa de pelo")
	_ok(h.capas.has("ojos") and (h.capas["ojos"].material as ShaderMaterial).get_shader_parameter("tinte").to_html(false) == "46963c", "el héroe lleva los ojos del color elegido")
	var mo := h.capas["ojos"].material as ShaderMaterial
	_ok(mo.shader.code == Personaje.SHADER_OJOS, "los ojos usan el tinte de iris (el blanco del ojo no se tiñe)")
	_ok(Personaje.SHADER_OJOS.contains("c = vec3(1.0)"), "el píxel claro de la capa de ojos se pinta blanco, no del color elegido")
	var c: AnimatedSprite2D = h.capas.get("pelo")
	Input.action_press("izquierda")
	await _esperar(20)
	_ok(c.flip_h == h.cuerpo.flip_h and c.flip_h, "el pelo se gira con el cuerpo")
	Input.action_release("izquierda")
	for k in 6:
		Input.action_press("atacar")
		await _esperar(2)
		Input.action_release("atacar")
		await _esperar(5)
		_ok(c.animation == h.cuerpo.animation and c.frame == h.cuerpo.frame, "el pelo sigue al cuerpo en %s:%d" % [h.cuerpo.animation, h.cuerpo.frame])
	_cap("juego_pelo")
	# el equipo puesto se ve encima del cuerpo y se quita al desequiparlo
	Datos.pelo = ""
	juego._poner_piel()
	Datos.equipo = {}
	Datos.mochila = ["yelmo_vigia", "cota_cuero", "grebas_hierro", "botas_runicas"]
	for k in 4:
		Datos.equipar(0)
	await _esperar(5)
	_ok(h.capas.has("eq_cabeza") and h.capas.has("eq_torso") and h.capas.has("eq_piernas") and h.capas.has("eq_pies"), "se ven yelmo, cota, grebas y botas")
	_cap("equipo")
	Datos.quitar("cabeza")
	await _esperar(2)
	_ok(not h.capas.has("eq_cabeza"), "al quitar el yelmo desaparece")
	_ok(not h.capas.has("pelo"), "sin pelo quita la capa")
	# Mis hojas: una hoja propia (rejilla de 64 px) se guarda, se dibuja en todas las animaciones y se quita
	var img := Image.create(64 * 12, 64 * 12, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(0, 0, 64, 64), Color(0.9, 0.2, 0.2, 0.5))
	var mh := preload("res://scripts/mis_hojas.gd").new()
	add_child(mh)
	Datos.pelo = "corto"
	mh.cargar_bytes("pelo", img.save_png_to_buffer())
	await _esperar(3)
	_ok(Datos.hojas.has("pelo") and FileAccess.file_exists(Datos.ruta_hoja("pelo")), "la hoja de pelo se guarda en el dispositivo")
	var guardada := Image.load_from_file(Datos.ruta_hoja("pelo"))
	_ok(guardada.get_width() == 864 and absf(guardada.get_pixel(4, 8).a - 0.5) < 0.01 and absf(guardada.get_pixel(4, 8).r - 0.9) < 0.01 and guardada.get_pixel(2, 2).a == 0.0, "conserva color y transparencia, celda centrada en la rejilla de 72")
	_ok(h.capas.has("hoja_pelo") and h.capas["hoja_pelo"].material == null, "se dibuja sin teñir sobre el héroe")
	_ok(not h.capas.has("pelo"), "la hoja propia sustituye al peinado del juego")
	Input.action_press("izquierda")
	await _esperar(12)
	var hp: AnimatedSprite2D = h.capas["hoja_pelo"]
	_ok(hp.flip_h == h.cuerpo.flip_h and hp.animation == h.cuerpo.animation and hp.frame == h.cuerpo.frame, "sigue al cuerpo al girar y caminar")
	Input.action_release("izquierda")
	mh._cambiar_tenir("pelo")
	await _esperar(2)
	_ok(h.capas["hoja_pelo"].material != null, "Teñir: sí la tiñe")
	_ok(mh.cargar_bytes.call("cara", PackedByteArray([1, 2, 3])) == null and not Datos.hojas.has("cara"), "un archivo que no es PNG no se guarda")
	Datos.cargar()
	_ok(Datos.hojas.has("pelo"), "la hoja sigue al recargar la partida")
	mh._quitar("pelo")
	await _esperar(2)
	_ok(not h.capas.has("hoja_pelo") and h.capas.has("pelo"), "al quitarla vuelve el peinado del juego")
	_cap("mis_hojas")
	print("FIN fallos=", fallos)
	get_tree().quit(1 if fallos else 0)
