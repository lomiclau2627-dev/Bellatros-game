extends Node2D
## Escena de pruebas de las animaciones de arma (familias de tools/anim). Sin partida completa.
##
## Con ventana: elige animación y arma, mira a derecha o izquierda, cámara lenta, paso a paso y hitbox.
##   Teclas: ←/→ orientación · espacio reproducir · . fotograma siguiente · L lenta · H hitbox · A arma siguiente
## Automática: godot --headless --fixed-fps 60 res://tools/prueba_espadas.tscn -- --comprobar
##   1) el juego NO usa animaciones sin aprobar; 2) visor: capa del arma sincronizada con el cuerpo, volteo,
##   z por fotograma; 3) partida real: el héroe con espada corta golpea en su ventana de impacto (una vez por
##   enemigo), avanza lo declarado y vuelve a su estado normal, mirando a los dos lados.
## Capturas (con xvfb-run, sin --headless): -- --capturas=/ruta

var pj: Personaje
var anims: Array = []
var armas: Array = []
var i_anim := 0
var i_arma := 0
var lenta := false
var ver_hitbox := true
var info: Label
var fallos := 0
var capturas := ""
var comprobar := false
var cam: Camera2D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capturas="):
			capturas = a.split("=")[1]
		if a == "--comprobar":
			comprobar = true
	ArmasAnim.permitir_validadas = true
	ArmasAnim.recargar()
	armas = ArmasAnim.catalogo().get("armas", {}).keys()
	RenderingServer.set_default_clear_color(Color(0.23, 0.26, 0.34))
	cam = Camera2D.new()
	cam.position = Vector2(0, -30)
	cam.zoom = Vector2(3, 3)
	add_child(cam)
	var suelo := Line2D.new()
	suelo.points = PackedVector2Array([Vector2(-200, 0), Vector2(200, 0)])
	suelo.width = 1
	suelo.default_color = Color(0.45, 0.5, 0.62)
	add_child(suelo)
	pj = Personaje.new()
	pj.anims = Secuencias.mezclar(Heroe.ANIMS_HEROE, "res://animaciones/heroe_poses.json")
	pj.anims.merge(ArmasAnim.tabla_cuerpo())
	add_child(pj)
	pj.crear_cuerpo(load("res://assets/sprites/heroe_poses.png"))
	pj.poner_piel([Color("f2c9a0"), Color("d9a77c"), Color("b07a55")])
	# capas como en la partida: pelo y ojos tienen que seguir también a las poses nuevas
	pj.poner_capa("ojos", load("res://assets/sprites/ojos.png"), Color("3c6ec8"), 1)
	pj.poner_capa("pelo", load("res://assets/sprites/pelos/corto.png"), Color("6a3a1e"), 2)
	var capa := CanvasLayer.new()
	add_child(capa)
	info = Label.new()
	info.position = Vector2(6, 4)
	info.add_theme_font_size_override("font_size", 9)
	capa.add_child(info)
	_poner_arma()
	if comprobar or capturas != "":
		_pruebas.call_deferred()


func _poner_arma() -> void:
	if armas.is_empty():
		return
	pj.equipar_arma(armas[i_arma])
	anims = ArmasAnim.anims_de_arma(armas[i_arma])
	i_anim = clampi(i_anim, 0, maxi(anims.size() - 1, 0))
	_reproducir()


func _reproducir() -> void:
	if anims.is_empty():
		return
	pj.anim(anims[i_anim], true)
	pj.cuerpo.speed_scale = 0.25 if lenta else 1.0


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed):
		return
	match e.keycode:
		KEY_LEFT: pj.orientar(-1)
		KEY_RIGHT: pj.orientar(1)
		KEY_SPACE: _reproducir()
		KEY_UP: i_anim = (i_anim + 1) % maxi(anims.size(), 1); _reproducir()
		KEY_L: lenta = not lenta; pj.cuerpo.speed_scale = 0.25 if lenta else 1.0
		KEY_H: ver_hitbox = not ver_hitbox
		KEY_A: i_arma = (i_arma + 1) % maxi(armas.size(), 1); _poner_arma()
		KEY_PERIOD:
			pj.cuerpo.pause()
			pj.cuerpo.frame = (pj.cuerpo.frame + 1) % pj.cuerpo.sprite_frames.get_frame_count(pj.cuerpo.animation)


func _process(_d: float) -> void:
	queue_redraw()
	if not is_instance_valid(pj):
		info.text = "Partida de prueba con espada corta"
		return
	if anims.is_empty():
		info.text = "Sin animaciones de arma en el catálogo"
		return
	var a: Dictionary = ArmasAnim.catalogo()["animaciones"].get(String(pj.cuerpo.animation), {})
	var f := pj.cuerpo.frame
	info.text = "%s (%s) · %s · %s\nfotograma %d/%d  %s  capa %s  estado %s\n↑ animación · ←/→ orientación · espacio · . paso · L lenta · H hitbox · A arma" % [
		a.get("id", "-"), a.get("nombre", ""), armas[i_arma], "izquierda" if pj.mirando < 0 else "derecha",
		f, pj.cuerpo.sprite_frames.get_frame_count(pj.cuerpo.animation) - 1,
		"IMPACTO" if f in a.get("impacto", []) else "", a.get("capas", ["?"])[mini(f, a.get("capas", [""]).size() - 1)],
		a.get("estado", "")]


func _draw() -> void:
	if not ver_hitbox or anims.is_empty() or not is_instance_valid(pj):
		return
	var a: Dictionary = ArmasAnim.catalogo()["animaciones"].get(String(pj.cuerpo.animation), {})
	var r := ArmasAnim.hitbox(a, pj.cuerpo.frame, pj.mirando)
	if r.size != Vector2.ZERO:
		draw_rect(Rect2(pj.position + r.position, r.size), Color(1, 0.3, 0.2, 0.9), false, 0.5)


# ------------------------------------------------------------------ pruebas automáticas

func _fallo(t: String) -> void:
	printerr("FALLO ", t)
	fallos += 1


func _pruebas() -> void:
	await get_tree().process_frame
	# 1) sin aprobar no entra en el juego
	ArmasAnim.permitir_validadas = false
	for ar in armas:
		for n in ArmasAnim.anims_de_arma(ar):
			if ArmasAnim.catalogo()["animaciones"][n]["estado"] != "aprobada":
				_fallo("el juego usaría %s sin aprobar" % n)
	ArmasAnim.permitir_validadas = true
	if anims.is_empty():
		_fallo("no hay animaciones de arma validadas")
	# 2) visor: reproducción completa a los dos lados, con cada arma
	var todas: Array = []
	for ar in armas:
		for n in ArmasAnim.anims_de_arma(ar):
			todas.append([ar, n])
	for par in todas:
		var nombre: String = par[1]
		pj.equipar_arma(par[0])
		var a: Dictionary = ArmasAnim.catalogo()["animaciones"][nombre]
		for lado in [1, -1]:
			pj.orientar(lado)
			pj.anim(nombre, true)
			var vistos := {}
			var t := 0.0
			while t < 2.0 and pj.cuerpo.is_playing():
				await get_tree().process_frame
				t += get_process_delta_time()
				var f := pj.cuerpo.frame
				vistos[f] = true
				var c := pj.capa_arma
				if c == null or not c.visible or c.animation != pj.cuerpo.animation or c.frame != f:
					_fallo("%s: capa del arma desincronizada en el fotograma %d" % [nombre, f])
					break
				if c.flip_h != (lado < 0):
					_fallo("%s: el arma no se voltea con el cuerpo" % nombre)
					break
				for capa_n in pj.capas:
					var cp: AnimatedSprite2D = pj.capas[capa_n]
					if cp.sprite_frames.get_frame_texture(nombre, f) == null or cp.frame != f:
						_fallo("%s: la capa %s no tiene el fotograma %d" % [nombre, capa_n, f])
				var z := ArmasAnim.Z_DETRAS if a["capas"][f] == "detras" else ArmasAnim.Z_DELANTE
				if c.z_index != z:
					_fallo("%s: capa %s mal ordenada en %d" % [nombre, a["capas"][f], f])
				if capturas != "" and lado == 1:
					get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [capturas, nombre, f])
			if vistos.size() < a["cuerpo"].size() * 0.7:
				_fallo("%s (%d): solo se vieron %d de %d fotogramas" % [nombre, lado, vistos.size(), a["cuerpo"].size()])
			if not a["bucle"] and pj.cuerpo.is_playing():
				_fallo("%s no termina" % nombre)
			print("visor ", nombre, " lado ", lado, ": ", vistos.size(), "/", a["cuerpo"].size(), " fotogramas, ", snappedf(t, 0.01), " s")
		if a["impacto"].is_empty():
			continue  # guardia: sin golpe
		var r1 := ArmasAnim.hitbox(a, a["impacto"][0], 1)
		var r2 := ArmasAnim.hitbox(a, a["impacto"][0], -1)
		if not (r1.position.x + r1.size.x > 0 and r2.position.x < 0 and is_equal_approx(r1.position.x, -r2.end.x)):
			_fallo("%s: hitbox mal volteada %s / %s" % [nombre, r1, r2])
	# 3) partida real
	await _partida()
	print("FIN fallos=", fallos)
	get_tree().quit(1 if fallos else 0)


func _esperar(seg: float) -> void:
	var t := 0.0
	while t < seg:
		await get_tree().physics_frame
		t += 1.0 / 60.0


func _partida() -> void:
	pj.queue_free()
	cam.queue_free()  # la cámara del juego sigue al héroe
	var juego = load("res://escenas/juego.tscn").instantiate()
	add_child(juego)
	await _esperar(0.3)
	for c in juego.get_children():
		if c.get_script() == preload("res://scripts/inicio.gd"):
			c._empezar_juego()
	get_tree().paused = false
	await _esperar(0.5)
	var h: Heroe = juego.heroe
	# fuera los enemigos del nivel: la prueba pone los suyos
	for en in get_tree().get_nodes_in_group("enemigos"):
		en.queue_free()
	await _esperar(0.1)
	for arma_id in ["espada_corta", "mandoble"]:
		print("--- partida con ", arma_id)
		await _probar_arma(juego, h, arma_id)
	await _probar_bloqueo(h)


## Bloqueo del mandoble: con la tecla de bloquear, un golpe de frente en la ventana de parada no quita vida;
## uno por la espalda sí. Con arma, en reposo se ve la guardia del arma.
func _probar_bloqueo(h: Heroe) -> void:
	h.equipar_arma("mandoble")
	h.global_position = Vector2(400, 232)
	h.velocity = Vector2.ZERO
	h.orientar(1)
	await _esperar(0.6)
	var g := ArmasAnim.anim_para("mandoble", "guardia")
	if g.is_empty() or String(h.cuerpo.animation) != g["anim"]:
		_fallo("con el mandoble en reposo no se ve la guardia (%s)" % h.cuerpo.animation)
	for por_detras in [false, true]:
		h._invulnerable = 0.0
		var vida0: int = h.vida
		Input.action_press("bloquear")
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release("bloquear")
		if not h.esta_bloqueando():
			_fallo("la tecla de bloquear no bloquea")
			return
		var b: Dictionary = h.arma_anim
		while not (h.cuerpo.frame in b["impacto"]):
			await get_tree().physics_frame
		h.herir(6, h.global_position + Vector2(-20 if por_detras else 20, -10))
		print("bloqueo ", "por detrás" if por_detras else "de frente", ": vida ", vida0, " -> ", h.vida, ", paradas ", h.paradas)
		if por_detras and h.vida >= vida0:
			_fallo("el bloqueo para golpes por la espalda")
		if not por_detras and h.vida != vida0:
			_fallo("el bloqueo no para un golpe de frente")
		await _esperar(1.0)
		h.vida = h.vida_max


func _probar_arma(juego, h: Heroe, arma_id: String) -> void:
	h.equipar_arma(arma_id)
	# desplazamiento real, sin nadie delante (con enemigo, la pausa de golpe y los choques lo alteran)
	for lado in [1, -1]:
		h.global_position = Vector2(400, 232)
		h.velocity = Vector2.ZERO
		h.orientar(lado)
		await _esperar(0.4)
		var xa: float = h.global_position.x
		Input.action_press("atacar")
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release("atacar")
		var dec := 0.0
		for k in h.arma_anim.get("desplazamiento_real_px", {}):
			dec += float(h.arma_anim["desplazamiento_real_px"][k])
		await _esperar(0.9)
		var av: float = (h.global_position.x - xa) * lado
		print("desplazamiento real lado ", lado, ": ", snappedf(av, 0.1), " px (declarado ", dec, " px; el dibujo no mueve al personaje)")
		if av < dec * 0.6 or av > dec * 1.6:
			_fallo("lado %d: desplazamiento real %.1f px lejos de lo declarado %.1f" % [lado, av, dec])
		var reposo := "quieto"
		if not ArmasAnim.anim_para(arma_id, "guardia").is_empty():
			reposo = ArmasAnim.anim_para(arma_id, "guardia")["anim"]
		if String(h.cuerpo.animation) != reposo:
			_fallo("lado %d: tras el corte no vuelve a quieto (%s)" % [lado, h.cuerpo.animation])
	if h.capa_arma == null:
		_fallo("el héroe no tiene capa de arma")
		return
	for lado in [1, -1]:
		h.global_position = Vector2(400, 232)
		h.velocity = Vector2.ZERO
		h.orientar(lado)
		await _esperar(0.3)
		var e := Enemigo.new()
		e.objetivo = h
		e.mundo = juego
		e.position = h.global_position + Vector2(lado * 30, -2)
		juego.add_child(e)
		e.vida_max = 9999
		e.vida = 9999
		await _esperar(0.25)
		e.objetivo = null  # quieto: que no se mueva ni golpee durante la medición
		h.global_position.x = e.global_position.x - lado * 30
		h.velocity = Vector2.ZERO
		await _esperar(0.1)
		var vida0: int = e.vida
		Input.action_press("atacar")
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release("atacar")
		var a: Dictionary = h.arma_anim
		if a.is_empty() or String(h.cuerpo.animation) != a.get("anim", "?"):
			_fallo("lado %d: el héroe no usa la animación de espada (%s)" % [lado, h.cuerpo.animation])
			e.queue_free()
			continue
		var golpe_en := -1
		var golpes := 0
		var t := 0.0
		while t < 1.2:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			if OS.has_environment("DEPURAR"):
				print(snappedf(t, 0.01), " ", h.cuerpo.animation, " ", h.cuerpo.frame, " x=", snappedf(h.global_position.x, 0.1), " e=", snappedf(e.global_position.x, 0.1), " t_ataque=", snappedf(h._t_ataque, 0.01), " con_arma=", h._atacando_con_arma())
			if e.vida < vida0:
				golpes += 1
				if golpe_en < 0:
					golpe_en = h.cuerpo.frame
				vida0 = e.vida
			if capturas != "" and String(h.cuerpo.animation) == a["anim"] and h.cuerpo.frame == a["impacto"][0]:
				get_viewport().get_texture().get_image().save_png("%s/juego_lado%d.png" % [capturas, lado])
		print("partida lado ", lado, ": golpe en fotograma ", golpe_en, " (ventana ", a["impacto"], "), golpes ", golpes, ", termina en ", h.cuerpo.animation)
		if golpe_en not in a["impacto"]:
			_fallo("lado %d: el daño no llega en la ventana de impacto (%d)" % [lado, golpe_en])
		if golpes != 1:
			_fallo("lado %d: el corte golpeó %d veces al mismo enemigo" % [lado, golpes])
		if String(h.cuerpo.animation) == a["anim"]:
			_fallo("lado %d: no vuelve al estado normal" % lado)
		e.queue_free()
		await _esperar(0.2)
