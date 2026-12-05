class_name Magia
extends RefCounted
## Ejecuta las recetas. Cada forma es una pieza programada a mano; la receta solo cambia sus números.


static func color_de(elem: String) -> Color:
	return Datos.COLORES.get(elem, Color.WHITE)


static func dano_de(r: Dictionary) -> int:
	return 5 + r["potencia"] * 5


## Daña a todos los enemigos cuyo cuerpo toque el rectángulo. Devuelve cuántos ha golpeado.
static func danar_en(mundo: Node, rect: Rect2, dano: int, desde: Vector2, empuje: float, color: Color, efecto: String, elem: String, ya: Array = []) -> int:
	var n := 0
	for e in mundo.get_tree().get_nodes_in_group("enemigos"):
		if e.muerto or e in ya:
			continue
		var caja := Rect2(e.global_position + Vector2(-9, -40), Vector2(18, 40))
		if rect.intersects(caja):
			e.ultimo_elemento = elem
			var emp := empuje * (1.8 if efecto == "empuje" else 1.0)
			e.recibir(dano, desde, emp, color, efecto)
			var punto := caja.get_center() + Vector2(randf_range(-4, 4), randf_range(-6, 6))
			VFX.impacto(mundo, punto, color, 0.7)
			golpe_elemental(mundo, punto, desde, elem)
			ya.append(e)
			n += 1
	return n


## Golpe con la esencia de cada elemento: el fuego revienta en llamarada, el viento corta en abanico.
static func golpe_elemental(mundo: Node, punto: Vector2, desde: Vector2, elem: String) -> void:
	match elem:
		"fuego":
			VFX.anim(mundo, "fuego_bola_loop", punto, 18.0, false, 3, 5, 0.75, false, 0.35)
			VFX.estallido(mundo, punto, Color(1, 0.5, 0.1), 8, 90, 0.5, 1.6, -60)
		"viento":
			var a := VFX.anim(mundo, "viento_impacto", punto, 24.0, false, 0, -1, 0.7)
			a.offset.y = -12
			a.rotation = (punto - desde).angle() + PI / 2.0
			hojas(mundo, punto, 5)


## El viento levanta nieve y escarcha a su paso.
static func hojas(mundo: Node, pos: Vector2, n: int) -> void:
	VFX.estallido(mundo, pos, Color(0.9, 0.96, 1.0), n, 110, 0.8, 1.4, 40, false)


static func lanzar(h: Heroe, r: Dictionary, ranura: String) -> void:
	var mundo := h.mundo
	var color := color_de(r["elemento"])
	var mano := h.global_position + Vector2(h.mirando * 14, -26)
	if r["elemento"] == "fuego":
		VFX.anim(mundo, "fuego_vortice", mano, 20.0, false, 0, -1, 0.8, false, 0.5)
		VFX.estallido(mundo, mano, color, 10, 90, 0.35, 2.0, -50)
	else:
		var g := VFX.anim(mundo, "viento_rafaga", mano, 24.0, false, 0, -1, 0.7)
		g.rotation = -PI / 2.0 * h.mirando
		VFX.estallido(mundo, mano, color, 10, 130, 0.3, 1.6)
	match r["forma"]:
		"proyectil":
			var n: int = r["cantidad"]
			for i in n:
				var p := Proyectil.new()
				var base_ang := 0.0
				var origen := h.global_position + Vector2(h.mirando * 16, -26)
				match ranura:
					"arriba":
						base_ang = -PI / 4.0
					"abajo":
						origen.y = h.global_position.y - 6
				var abanico := (i - (n - 1) / 2.0) * (0.16 if ranura != "abajo" else 0.0)
				var dir := Vector2.from_angle(base_ang + abanico)
				dir.x *= h.mirando
				p.configurar(mundo, r, origen + Vector2(0, (i - (n - 1) / 2.0) * (6 if ranura == "abajo" else 0)), dir, i * 0.06 if ranura == "abajo" else 0.0)
				mundo.add_child(p)
			VFX.sacudir(1.5)
		"arma_conjurada":
			conjurar_armas(h, r)
		"zona":
			var z := Zona.new()
			var pos := h.global_position
			match ranura:
				"neutro", "lado":
					pos += Vector2(h.mirando * (40 + r["tamano"] * 10), 0)
				"arriba":
					pos += Vector2(h.mirando * 20, 0)
			z.configurar(mundo, r, pos, ranura)
			mundo.add_child(z)
			VFX.sacudir(2.5)
		"muro":
			var m := Muro.new()
			m.configurar(mundo, r, h.global_position + Vector2(h.mirando * 34, 0))
			mundo.add_child(m)
			VFX.sacudir(2.0)


# --- Armas conjuradas ---------------------------------------------------------

static func forma_arma(arma: String) -> PackedVector2Array:
	match arma:
		"espada":
			return PackedVector2Array([Vector2(0, -14), Vector2(2, -11), Vector2(2, 5), Vector2(5, 5), Vector2(5, 7), Vector2(1, 7), Vector2(1, 11), Vector2(-1, 11), Vector2(-1, 7), Vector2(-5, 7), Vector2(-5, 5), Vector2(-2, 5), Vector2(-2, -11)])
		"lanza":
			return PackedVector2Array([Vector2(0, -18), Vector2(3, -12), Vector2(1, -11), Vector2(1, 14), Vector2(-1, 14), Vector2(-1, -11), Vector2(-3, -12)])
		"hacha":
			return PackedVector2Array([Vector2(1, -12), Vector2(8, -14), Vector2(9, -6), Vector2(1, -5), Vector2(1, 10), Vector2(-1, 10), Vector2(-1, -12)])
		_:
			return PackedVector2Array([Vector2(0, -9), Vector2(2, -5), Vector2(2, 2), Vector2(4, 2), Vector2(4, 4), Vector2(1, 4), Vector2(1, 7), Vector2(-1, 7), Vector2(-1, 4), Vector2(-4, 4), Vector2(-4, 2), Vector2(-2, 2), Vector2(-2, -5)])


static func conjurar_armas(h: Heroe, r: Dictionary) -> void:
	quitar_armas(h)
	h.arma_receta = r
	h.arma_tiempo = 4.0 + r["duracion"] * 1.5
	var color := color_de(r["elemento"])
	for i in r["cantidad"]:
		var a := Node2D.new()
		a.set_meta("indice", i)
		var cuerpo := Polygon2D.new()
		cuerpo.polygon = forma_arma(r["arma"])
		cuerpo.color = color.lightened(0.55)
		cuerpo.scale = Vector2.ONE * (0.8 + r["tamano"] * 0.15)
		var borde := Line2D.new()
		var pts := cuerpo.polygon.duplicate()
		pts.append(pts[0])
		borde.points = pts
		borde.width = 1.0
		borde.default_color = color.darkened(0.2)
		cuerpo.add_child(borde)
		a.add_child(cuerpo)
		VFX.halo(a, color, 0.45)
		var e := VFX.emisor(a, r["elemento"], 0.3)
		e.amount = 6
		if r["elemento"] == "fuego":
			var ll := VFX.anim(a, "fuego_llama", Vector2(0, -6), 12.0, true, 0, 3, 0.5, true, 0.3)
			ll.frame = i % 4
		else:
			var hv := VFX.anim(a, "viento_hojas", Vector2.ZERO, 14.0, true, 0, -1, 0.45)
			hv.frame = i % 5
			hv.modulate.a = 0.7
		h.armas.add_child(a)
		VFX.estallido(h.mundo, h.global_position + Vector2(0, -26), color, 14, 100)


static func tajo_arma(h: Heroe, combo: int) -> void:
	var color := color_de(h.arma_receta["elemento"])
	var i := 0
	for a in h.armas.get_children():
		a.set_meta("tajo", true)
		var tw := a.create_tween()
		var destino := Vector2(h.mirando * (22 + i * 6), -6 + (combo - 2) * 8 + i * 4)
		tw.tween_property(a, "position", destino, 0.06)
		tw.parallel().tween_property(a, "rotation", (PI / 2.0) * h.mirando + (0.6 if combo % 2 else -0.6), 0.06)
		tw.tween_interval(0.08)
		tw.tween_callback(func(): if is_instance_valid(a): a.remove_meta("tajo"))
		i += 1
	# tajo dibujado: chorro de llama curvo (fuego) o cortes en diagonal (viento)
	var centro := h.global_position + Vector2(h.mirando * 22, -26)
	var t: AnimatedSprite2D
	if h.arma_receta["elemento"] == "fuego":
		t = VFX.anim(h.mundo, "fuego_chorro", centro, 30.0, false, 0, -1, 1.0 + i * 0.1, false, 0.4)
	else:
		t = VFX.anim(h.mundo, "viento_tajo", centro, 30.0, false, 0, -1, 0.9 + i * 0.08)
	t.flip_h = h.mirando < 0
	t.rotation = (0.35 if combo % 2 else -0.35) * h.mirando
	t.z_index = 8
	# arco de corte
	var arco := Line2D.new()
	var pts := PackedVector2Array()
	for k in 9:
		var ang := lerpf(-1.1, 1.0, k / 8.0) * (1 if combo % 2 else -1)
		pts.append(Vector2(cos(ang) * 26 * h.mirando, sin(ang) * 20))
	arco.points = pts
	arco.width = 3.0
	var c := Curve.new()
	c.add_point(Vector2(0, 0.1))
	c.add_point(Vector2(0.5, 1))
	c.add_point(Vector2(1, 0.1))
	arco.width_curve = c
	arco.default_color = color.lightened(0.3)
	arco.material = VFX.aditivo()
	arco.position = h.global_position + Vector2(h.mirando * 4, -26)
	arco.z_index = 8
	h.mundo.add_child(arco)
	var tw2 := arco.create_tween()
	tw2.tween_property(arco, "modulate:a", 0.0, 0.16)
	tw2.tween_callback(arco.queue_free)


static func quitar_armas(h: Heroe) -> void:
	if h.arma_receta != null:
		var color := color_de(h.arma_receta["elemento"])
		VFX.estallido(h.mundo, h.global_position + Vector2(0, -26), color, 10, 60)
	h.arma_receta = null
	for a in h.armas.get_children():
		a.queue_free()


# --- Proyectil ----------------------------------------------------------------

class Proyectil extends Node2D:
	var r: Dictionary
	var mundo: Node
	var dir := Vector2.RIGHT
	var vel := 200.0
	var vida := 1.4
	var retraso := 0.0
	var golpeados: Array = []
	var color: Color
	var tam := 1.0
	var _forma: Node2D
	var _t := 0.0
	var _t_cambio := 0.0
	var _t_estela := 0.0
	var _variante := 0

	func configurar(m: Node, receta: Dictionary, pos: Vector2, d: Vector2, espera: float) -> void:
		mundo = m
		r = receta
		global_position = pos
		dir = d.normalized()
		vel = 150.0 + r["velocidad"] * 70.0
		tam = 0.6 + r["tamano"] * 0.3
		retraso = espera
		color = Magia.color_de(r["elemento"])
		z_index = 6
		visible = espera <= 0.0

	func _ready() -> void:
		if r["elemento"] == "fuego":
			# el núcleo va cambiando de dibujo (bola, llamarada) y de tamaño mientras vuela
			var nucleo := VFX.anim(self, "fuego_bola_loop", Vector2.ZERO, 14.0, true, 0, 2, 1.0, false, 0.2)
			nucleo.z_index = 1
			VFX.halo(self, Color(1, 0.45, 0.1, 0.35), 0.35 * tam)
			var e := VFX.emisor(self, "fuego", 0.45 * tam)
			e.amount = int(10 * tam)
			e.gravity = Vector2(0, -40)
			VFX.luz(self, Color(1, 0.55, 0.2), 0.7, 1.5 * tam)
			_forma = nucleo
		else:
			var cuchilla := VFX.anim(self, "viento_cuchilla", Vector2.ZERO, 16.0, true, 0, 3, 1.0, false, 0.25)
			cuchilla.flip_h = true
			cuchilla.z_index = 0
			cuchilla.modulate = Color(0.45, 0.85, 0.8)  # más oscuro para que se vea sobre la nieve
			var estela := VFX.anim(self, "viento_corte", Vector2(-18 * tam, 0), 14.0, true, 0, -1, 0.6 * tam)
			estela.modulate.a = 0.6
			estela.z_index = -1
			VFX.halo(self, Color(0.3, 0.8, 0.7, 0.35), 0.4 * tam)
			var e := VFX.emisor(self, "viento", 0.5 * tam)
			e.direction = -dir
			_forma = cuchilla
		rotation = dir.angle()
		_forma.scale = Vector2.ONE * 0.3 * tam

	## Fuego: alterna entre la bola giratoria y la llama que se estira hacia atrás.
	func _cambiar_fuego() -> void:
		var a := _forma as AnimatedSprite2D
		_variante = (_variante + 1 + randi() % 2) % 3
		match _variante:
			0:
				a.sprite_frames = VFX._sprite_frames("fuego_bola_loop", 0, 2, 14.0, true)
				a.rotation = 0.0
			1:
				a.sprite_frames = VFX._sprite_frames("fuego_bola", 1, 3, 12.0, true)
				a.rotation = -PI / 2.0  # la punta de la llama queda detrás
			2:
				a.sprite_frames = VFX._sprite_frames("fuego_bola_loop", 1, 2, 18.0, true)
				a.rotation = 0.0
		a.play("default")

	## Forma viva: crece al salir, late y se estira con la velocidad; deja estela.
	func _animar_forma(delta: float) -> void:
		_t += delta
		var entrada := minf(1.0, _t / 0.12)
		var latido := 1.0 + 0.14 * sin(_t * 17.0) + 0.06 * sin(_t * 31.0)
		var esc := tam * lerpf(0.3, 1.0, entrada) * latido
		if r["elemento"] == "fuego":
			var s := esc * (0.85 if _variante == 1 else 0.9)
			_forma.scale = Vector2(s * 1.12, s * 0.92)
			_t_cambio -= delta
			if _t_cambio <= 0.0:
				_t_cambio = randf_range(0.12, 0.22)
				_cambiar_fuego()
			_t_estela -= delta
			if _t_estela <= 0.0:
				_t_estela = 0.035
				var ll := VFX.anim(mundo, "fuego_llama", global_position - dir * 6.0 * tam + Vector2(randf_range(-2, 2), randf_range(-2, 2)), 18.0, false, randi() % 3, 4, 0.55 * tam, false, 0.25)
				ll.rotation = rotation - PI / 2.0
				ll.z_index = 5
				var tw := ll.create_tween()
				tw.set_parallel(true)
				tw.tween_property(ll, "scale", Vector2.ONE * 0.1, 0.28)
				tw.tween_property(ll, "modulate:a", 0.0, 0.28)
				tw.tween_property(ll, "position", ll.position + Vector2(0, -8), 0.28)
		else:
			_forma.scale = Vector2(esc * 0.75, esc * 0.75 * (1.0 + 0.1 * sin(_t * 40.0)))
			_forma.rotation = sin(_t * 30.0) * 0.12
			_t_estela -= delta
			if _t_estela <= 0.0:
				_t_estela = 0.05
				var g := VFX.anim(mundo, "viento_cuchilla", global_position - dir * 5.0, 1.0, false, 0, 0, 0.7 * esc)
				g.flip_h = true
				g.rotation = rotation
				g.z_index = 5
				g.modulate = Color(0.4, 0.8, 0.75, 0.45)
				var tw := g.create_tween()
				tw.tween_property(g, "modulate:a", 0.0, 0.18)
				tw.tween_callback(g.queue_free)

	func _physics_process(delta: float) -> void:
		if retraso > 0.0:
			retraso -= delta
			if retraso <= 0.0:
				visible = true
			return
		vida -= delta
		global_position += dir * vel * delta
		_animar_forma(delta)
		var rect := Rect2(global_position - Vector2(8, 8) * tam, Vector2(16, 16) * tam)
		var n := Magia.danar_en(mundo, rect, Magia.dano_de(r), global_position - dir * 20, 110.0, color, r["efecto"], r["elemento"], golpeados)
		if n > 0:
			VFX.pausa_golpe(0.04)
			VFX.sacudir(2.0)
			if r["efecto"] != "perforar":
				_explotar()
				return
		var espacio := get_world_2d().direct_space_state
		var q := PhysicsPointQueryParameters2D.new()
		q.position = global_position
		q.collision_mask = 1
		if vida <= 0.0 or not espacio.intersect_point(q, 1).is_empty():
			_explotar()

	func _explotar() -> void:
		VFX.estallido(mundo, global_position, color, int(14 * tam), 120 * tam, 0.45, 2.0)
		if r["elemento"] == "fuego":
			# si toca el suelo, llamarada que sube desde el suelo; en el aire, la bola revienta
			if _toca_suelo():
				VFX.anim(mundo, "fuego_impacto", global_position + Vector2(0, 4), 16.0, false, 0, -1, 0.6 * tam + 0.3, true, 0.35)
			else:
				VFX.anim(mundo, "fuego_bola_loop", global_position, 16.0, false, 3, 5, tam, false, 0.4)
			VFX.estallido(mundo, global_position, Color(0.3, 0.2, 0.25), 6, 40, 0.8, 4.0, -40, false)
		else:
			var g := VFX.anim(mundo, "viento_rafaga", global_position, 22.0, false, 0, -1, 0.6 * tam)
			g.rotation = dir.angle() + PI / 2.0
			Magia.hojas(mundo, global_position, 6)
		queue_free()

	func _toca_suelo() -> bool:
		var q := PhysicsPointQueryParameters2D.new()
		q.position = global_position + Vector2(0, 6)
		q.collision_mask = 1
		return not get_world_2d().direct_space_state.intersect_point(q, 1).is_empty()


# --- Zona ---------------------------------------------------------------------

class Zona extends Node2D:
	var r: Dictionary
	var mundo: Node
	var dur := 1.0
	var t := 0.0
	var tick := 0.0
	var radio := 30.0
	var color: Color
	var anillos: Array = []
	var ranura := "lado"
	var pilares: Array = []
	var tornado: AnimatedSprite2D
	var _giro := 0.0

	func configurar(m: Node, receta: Dictionary, pos: Vector2, ra: String) -> void:
		mundo = m
		r = receta
		ranura = ra
		global_position = pos
		radio = 16.0 + r["tamano"] * 12.0
		dur = 0.5 + r["duracion"] * 0.55
		color = Magia.color_de(r["elemento"])
		z_index = 5

	func _ready() -> void:
		var alto := radio * (2.4 if ranura == "arriba" else 1.6)
		var suelo_brillo := VFX.halo(self, Color(color, 0.55), radio / 30.0)
		suelo_brillo.scale = Vector2(radio / 22.0, radio / 90.0)
		if r["elemento"] == "fuego":
			# columnas de llamas que brotan del suelo, crecen, arden y se apagan en brasas
			var n: int = 2 + r["tamano"]
			for i in n:
				var x := 0.0 if n == 1 else lerpf(-radio * 0.7, radio * 0.7, float(i) / (n - 1))
				var esc := alto / 42.0 * (1.0 if absf(x) < radio * 0.3 else 0.75) * randf_range(0.9, 1.05)
				var p := VFX.anim(self, "fuego_pilar", Vector2(x, 2), randf_range(20.0, 26.0), false, 0, 6, esc, true, 0.3)
				p.animation_finished.disconnect(p.queue_free)
				p.animation_finished.connect(_arder.bind(p))
				pilares.append(p)
			var e := VFX.emisor(self, "fuego", 0.6 + r["tamano"] * 0.2)
			e.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			e.emission_rect_extents = Vector2(radio * 0.8, 4)
			e.amount = int(6 + r["tamano"] * 4)
			e.initial_velocity_min = 30.0
			e.initial_velocity_max = 30.0 + alto
			e.gravity = Vector2(0, -alto)
			e.lifetime = 0.8
			VFX.luz(self, Color(1, 0.5, 0.15), 1.4, radio / 14.0).position = Vector2(0, -alto * 0.4)
			VFX.estallido(mundo, global_position + Vector2(0, -10), color, 10, 120, 0.5, 1.6, -80)
			suelo_brillo.modulate.a = 0.3
		else:
			# tornado: nace pequeño, crece y gira (alternando el dibujo), con hojas atrapadas
			tornado = VFX.anim(self, "viento_vortice", Vector2(0, 2), 16.0, false, 0, -1, alto * 1.25 / 60.0, true)
			tornado.animation_finished.disconnect(tornado.queue_free)
			tornado.animation_finished.connect(_girar_tornado)
			for i in 2:
				var an := Line2D.new()
				var pts := PackedVector2Array()
				var w := radio * (0.5 + i * 0.35)
				for k in 17:
					var a := TAU * k / 16.0
					pts.append(Vector2(cos(a) * w, sin(a) * w * 0.25))
				an.points = pts
				an.width = 1.5
				an.default_color = Color(0.8, 1, 0.92, 0.8 - i * 0.1)
				an.material = VFX.aditivo()
				an.position = Vector2(0, -alto * (0.15 + i * 0.6))
				add_child(an)
				anillos.append(an)
			var e := VFX.emisor(self, "viento", 1.0 + r["tamano"] * 0.3)
			e.position = Vector2(0, -alto * 0.4)
			e.emission_sphere_radius = radio * 0.6
			e.amount = int(30 + r["tamano"] * 15)
		scale = Vector2(0.2, 0.2)
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK)

	func _physics_process(delta: float) -> void:
		t += delta
		tick -= delta
		for i in anillos.size():
			anillos[i].position.x = sin(t * 9.0 + i * 0.8) * 4.0
		if tornado:
			_giro -= delta
			if _giro <= 0.0:
				_giro = 0.07
				tornado.flip_h = not tornado.flip_h
			tornado.position.x = sin(t * 7.0) * 3.0
		if tick <= 0.0:
			tick = 0.25
			var alto := radio * (2.4 if ranura == "arriba" else 1.6)
			var rect := Rect2(global_position + Vector2(-radio, -alto), Vector2(radio * 2, alto + 4))
			var dano: int = 2 + r["potencia"] * 2
			Magia.danar_en(mundo, rect, dano, global_position, 50.0, color, r["efecto"], r["elemento"])
			if r["elemento"] == "viento":
				Magia.hojas(mundo, global_position + Vector2(randf_range(-0.5, 0.5) * radio, -alto * 0.5), 2)
				for e in get_tree().get_nodes_in_group("enemigos"):
					if not e.muerto and rect.has_point(e.global_position + Vector2(0, -10)):
						e.velocity.y = -160.0
						e.velocity.x += signf(global_position.x - e.global_position.x) * 40.0
		if t >= dur:
			set_physics_process(false)
			var tw := create_tween()
			tw.tween_property(self, "modulate:a", 0.0, 0.45)
			for c in get_children():
				if c is CPUParticles2D:
					c.emitting = false
			for p in pilares:
				if is_instance_valid(p):
					p.sprite_frames = VFX._sprite_frames("fuego_pilar", 8, 10, 14.0, false)
					p.play("default")
			tw.tween_interval(0.5)
			tw.tween_callback(queue_free)

	func _arder(p: AnimatedSprite2D) -> void:
		if not is_instance_valid(p) or t >= dur:
			return
		p.sprite_frames = VFX._sprite_frames("fuego_pilar", 5, 7, randf_range(9.0, 12.0), true)
		p.play("default")

	func _girar_tornado() -> void:
		tornado.sprite_frames = VFX._sprite_frames("viento_vortice", 3, 4, 10.0, true)
		tornado.play("default")


# --- Muro ---------------------------------------------------------------------

class Muro extends StaticBody2D:
	var r: Dictionary
	var mundo: Node
	var dur := 3.0
	var t := 0.0
	var tick := 0.0
	var alto := 40.0
	var color: Color

	func configurar(m: Node, receta: Dictionary, pos: Vector2) -> void:
		mundo = m
		r = receta
		global_position = pos
		alto = 28.0 + r["tamano"] * 14.0
		dur = 2.0 + r["duracion"] * 0.8
		color = Magia.color_de(r["elemento"])
		collision_layer = 8
		collision_mask = 0
		z_index = 5

	func _ready() -> void:
		var forma := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(10, alto)
		forma.shape = rect
		forma.position = Vector2(0, -alto / 2.0)
		add_child(forma)
		var e := VFX.emisor(self, r["elemento"], 0.55)
		e.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		e.emission_rect_extents = Vector2(5, alto / 2.0)
		e.position = Vector2(0, -alto / 2.0)
		e.amount = int(30 + alto)
		e.amount = int(6 + alto * 0.2)
		if r["elemento"] == "fuego":
			e.gravity = Vector2(0, -120)
			VFX.luz(self, Color(1, 0.5, 0.15), 1.2, alto / 18.0).position = Vector2(0, -alto / 2.0)
			# muro de llamas: dos columnas que arden desfasadas
			for k in 2:
				var p := VFX.anim(self, "fuego_pilar", Vector2(k * 4 - 2, 2), 10.0 + k * 2.0, true, 5, 7, 1.0, true, 0.3)
				p.scale = Vector2(0.75, alto / 52.0)
				p.frame = k
				p.flip_h = k == 1
		else:
			e.direction = Vector2.UP
			e.initial_velocity_min = 40
			e.initial_velocity_max = 90
			# muro de viento: remolinos de hojas apilados
			var n := int(ceil(alto / 24.0))
			for k in n:
				var hv := VFX.anim(self, "viento_hojas", Vector2(0, -12 - k * 22), 16.0, true, 0, -1, 0.8)
				hv.frame = k % 5
				hv.flip_h = k % 2 == 1
		scale = Vector2(1, 0.1)
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK)
		VFX.estallido(mundo, global_position, color, 20, 120)

	func _physics_process(delta: float) -> void:
		t += delta
		tick -= delta
		if tick <= 0.0:
			tick = 0.35
			var rect := Rect2(global_position + Vector2(-12, -alto), Vector2(24, alto))
			Magia.danar_en(mundo, rect, 2 + r["potencia"] * 2, global_position, 140.0, color, r["efecto"], r["elemento"])
		if t >= dur:
			set_physics_process(false)
			collision_layer = 0
			for c in get_children():
				if c is CPUParticles2D:
					c.emitting = false
			var tw := create_tween()
			tw.tween_property(self, "modulate:a", 0.0, 0.4)
			tw.tween_callback(queue_free)
