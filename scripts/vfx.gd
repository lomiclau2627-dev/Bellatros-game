extends Node
## Efectos visuales compartidos: partículas, brillos, sacudida de cámara, pausa al golpear y números de daño.

var camara: Camera2D
var _sacudida := 0.0
var _brillo: Texture2D
var _punto: Texture2D
var _mat_aditivo: CanvasItemMaterial
var _fuente: Font
var _cache_anim := {}

## Hojas de efectos (assets/efectos, sacadas de las hojas de Lomi): nombre -> nº de fotogramas en tira horizontal.
const FX := {"fuego_llama": 5, "fuego_vortice": 3, "fuego_bola": 4, "fuego_bola_loop": 6, "fuego_chorro": 5, "fuego_chorro_largo": 1, "fuego_impacto": 4, "fuego_destello": 2, "fuego_pilar": 11, "fuego_anillo": 1, "viento_vortice": 5, "viento_rafaga": 5, "viento_cinta": 1, "viento_hojas": 5, "viento_cuchilla": 5, "viento_corte": 3, "viento_impacto": 5, "viento_tajo": 4, "viento_ciclon": 6}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_brillo = _textura_radial(64, [Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)], [0.0, 0.35, 1.0])
	_punto = _textura_radial(8, [Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)], [0.0, 0.5, 1.0])
	_mat_aditivo = CanvasItemMaterial.new()
	_mat_aditivo.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD


func _textura_radial(tam: int, colores: Array, offsets: Array) -> Texture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray(colores)
	g.offsets = PackedFloat32Array(offsets)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = tam
	t.height = tam
	return t


func _sprite_frames(nombre: String, desde: int, hasta: int, fps: float, bucle: bool) -> SpriteFrames:
	var clave := "%s_%d_%d_%d_%s" % [nombre, desde, hasta, int(fps), bucle]
	if _cache_anim.has(clave):
		return _cache_anim[clave]
	var tex: Texture2D = load("res://assets/efectos/%s.png" % nombre)
	var n := frames_de(nombre)
	var w := tex.get_width() / n
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", fps)
	sf.set_animation_loop("default", bucle)
	var fin := n - 1 if hasta < 0 else mini(hasta, n - 1)
	for i in range(desde, fin + 1):
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * w, 0, w, tex.get_height())
		sf.add_frame("default", at)
	_cache_anim[clave] = sf
	return sf


## Nº de fotogramas: los de fuego y viento están aquí; los de los demás elementos en EfectosInfo.
func frames_de(nombre: String) -> int:
	return FX[nombre] if FX.has(nombre) else int(EfectosInfo.FRAMES[nombre])


func tam_fx(nombre: String) -> Vector2:
	var tex: Texture2D = load("res://assets/efectos/%s.png" % nombre)
	return Vector2(tex.get_width() / frames_de(nombre), tex.get_height())


## Animación de efecto dibujada a mano. Si no es en bucle se borra sola al terminar.
## abajo = el pie del dibujo queda en pos (llamas, estallidos de suelo).
## resplandor = copia aditiva algo mayor encima, para que el efecto "brille".
func anim(padre: Node, nombre: String, pos: Vector2, fps: float = 14.0, bucle: bool = false, desde: int = 0, hasta: int = -1, escala: float = 1.0, abajo: bool = false, resplandor: float = 0.0) -> AnimatedSprite2D:
	var a := AnimatedSprite2D.new()
	a.sprite_frames = _sprite_frames(nombre, desde, hasta, fps, bucle)
	a.position = pos
	a.scale = Vector2.ONE * escala
	a.z_index = 6
	if abajo:
		a.offset.y = -tam_fx(nombre).y / 2.0 + 1.0
	if resplandor > 0.0:
		var g := AnimatedSprite2D.new()
		g.sprite_frames = a.sprite_frames
		g.material = _mat_aditivo
		g.modulate = Color(1, 1, 1, resplandor)
		g.offset = a.offset
		g.scale = Vector2.ONE * 1.12
		a.add_child(g)
		a.frame_changed.connect(func(): g.frame = a.frame)
	# fundido entre fotogramas: el anterior se desvanece encima del nuevo, así los efectos no "saltan"
	var previo := AnimatedSprite2D.new()
	previo.sprite_frames = a.sprite_frames
	previo.offset = a.offset
	previo.modulate.a = 0.0
	if resplandor > 0.0:
		previo.material = _mat_aditivo
	a.add_child(previo)
	a.set_meta("ultimo", 0)
	var dur := 1.0 / maxf(fps, 1.0)
	a.frame_changed.connect(func():
		previo.flip_h = a.flip_h
		previo.frame = a.get_meta("ultimo")
		previo.modulate.a = 0.6
		var tw := previo.create_tween()
		tw.tween_property(previo, "modulate:a", 0.0, dur)
		a.set_meta("ultimo", a.frame))
	a.sprite_frames_changed.connect(func():
		previo.sprite_frames = a.sprite_frames
		previo.modulate.a = 0.0
		a.set_meta("ultimo", 0))
	padre.add_child(a)
	a.play("default")
	if not bucle:
		a.animation_finished.connect(a.queue_free)
	return a


func brillo() -> Texture2D:
	return _brillo


func aditivo() -> CanvasItemMaterial:
	return _mat_aditivo


func _process(delta: float) -> void:
	if camara:
		if _sacudida > 0.01:
			camara.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _sacudida
			_sacudida = lerp(_sacudida, 0.0, min(1.0, delta * 14.0))
		else:
			camara.offset = Vector2.ZERO


func sacudir(fuerza: float) -> void:
	if not Datos.sacudida:
		return
	_sacudida = max(_sacudida, fuerza)


var _pausas := 0


## Congela un instante el juego al golpear. Varias a la vez se solapan: solo la última devuelve la velocidad,
## así una pausa corta no corta otra más larga ni deja el juego a tirones.
func pausa_golpe(segundos: float = 0.06) -> void:
	_pausas += 1
	Engine.time_scale = 0.05 * Datos.velocidad
	await get_tree().create_timer(segundos, true, false, true).timeout
	_pausas -= 1
	if _pausas <= 0:
		_pausas = 0
		Engine.time_scale = Datos.velocidad


## Halo de luz aditivo que se puede pegar a cualquier nodo.
func halo(padre: Node, color: Color, escala: float = 1.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _brillo
	s.material = _mat_aditivo
	s.modulate = color
	s.scale = Vector2.ONE * escala
	s.z_index = 5
	padre.add_child(s)
	return s


func luz(padre: Node, color: Color, energia: float = 1.0, escala: float = 2.5) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = _brillo
	l.color = color
	l.energy = energia
	l.texture_scale = escala
	padre.add_child(l)
	return l


## Ráfaga de partículas de un solo disparo.
func estallido(mundo: Node, pos: Vector2, color: Color, cantidad: int = 18, velocidad: float = 120.0, vida: float = 0.45, tam: float = 2.0, gravedad: float = 0.0, aditivo_on: bool = true) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = cantidad
	p.lifetime = vida
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = velocidad * 0.4
	p.initial_velocity_max = velocidad
	p.gravity = Vector2(0, gravedad)
	p.damping_min = velocidad * 1.2
	p.damping_max = velocidad * 2.0
	p.scale_amount_min = tam * 0.6
	p.scale_amount_max = tam * 1.3
	p.texture = _punto
	p.scale_amount_curve = _curva_bajada()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 0.85, 0.9), color, Color(color.r * 0.4, color.g * 0.3, color.b * 0.3, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	p.color_ramp = g
	if aditivo_on:
		p.material = _mat_aditivo
	p.z_index = 6
	mundo.add_child(p)
	p.emitting = true
	get_tree().create_timer(vida + 0.2, false).timeout.connect(p.queue_free)


func _curva_bajada() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0))
	return c


## Emisor continuo (estelas, auras, fuego persistente). El que llama decide cuándo borrarlo.
func emisor(padre: Node, tipo: String, escala: float = 1.0) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = _punto
	p.material = _mat_aditivo
	p.local_coords = false
	p.z_index = 4
	p.scale_amount_curve = _curva_bajada()
	var g := Gradient.new()
	match tipo:
		"fuego":
			p.amount = int(28 * escala)
			p.lifetime = 0.55
			p.direction = Vector2.UP
			p.spread = 25.0
			p.gravity = Vector2(0, -90)
			p.initial_velocity_min = 8.0
			p.initial_velocity_max = 30.0
			p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
			p.emission_sphere_radius = 4.0 * escala
			p.scale_amount_min = 2.0 * escala
			p.scale_amount_max = 3.5 * escala
			g.colors = PackedColorArray([Color(1, 0.85, 0.45, 0.9), Color(1, 0.45, 0.08, 0.85), Color(0.75, 0.12, 0.05, 0.6), Color(0.2, 0.05, 0.08, 0)])
			g.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
		"viento":
			p.amount = int(24 * escala)
			p.lifetime = 0.45
			p.direction = Vector2.RIGHT
			p.spread = 40.0
			p.gravity = Vector2.ZERO
			p.initial_velocity_min = 20.0
			p.initial_velocity_max = 60.0
			p.orbit_velocity_min = 0.6
			p.orbit_velocity_max = 1.2
			p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
			p.emission_sphere_radius = 6.0 * escala
			p.scale_amount_min = 1.0 * escala
			p.scale_amount_max = 2.2 * escala
			g.colors = PackedColorArray([Color(0.85, 1, 0.95, 0.6), Color(0.5, 0.95, 0.8, 0.5), Color(0.3, 0.8, 0.7, 0)])
			g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
		"humo":
			p.amount = int(10 * escala)
			p.lifetime = 0.9
			p.direction = Vector2.UP
			p.gravity = Vector2(0, -30)
			p.initial_velocity_min = 5.0
			p.initial_velocity_max = 15.0
			p.scale_amount_min = 3.0
			p.scale_amount_max = 5.0
			p.material = null
			g.colors = PackedColorArray([Color(0.3, 0.25, 0.3, 0.5), Color(0.15, 0.12, 0.18, 0)])
		_:
			_emisor_elemento(p, g, tipo, escala)
	p.color_ramp = g
	padre.add_child(p)
	p.emitting = true
	return p


## Partículas de los demás elementos: color del elemento y un movimiento propio (sube, cae, gira, chispea, flota).
func _emisor_elemento(p: CPUParticles2D, g: Gradient, elem: String, escala: float) -> void:
	var c: Color = Datos.COLORES.get(elem, Color.WHITE)
	var mov: String = Estilos.de(elem).get("particulas", "flota") if Estilos.tiene(elem) else "flota"
	p.amount = int(20 * escala) + 1
	p.lifetime = 0.5
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 5.0 * escala
	p.scale_amount_min = 1.2 * escala
	p.scale_amount_max = 2.6 * escala
	p.spread = 30.0
	match mov:
		"sube":
			p.direction = Vector2.UP
			p.gravity = Vector2(0, -60)
			p.initial_velocity_min = 6.0
			p.initial_velocity_max = 22.0
		"cae":
			p.direction = Vector2.UP
			p.spread = 50.0
			p.gravity = Vector2(0, 160)
			p.initial_velocity_min = 20.0
			p.initial_velocity_max = 45.0
		"gira":
			p.direction = Vector2.RIGHT
			p.spread = 180.0
			p.initial_velocity_min = 4.0
			p.initial_velocity_max = 14.0
			p.orbit_velocity_min = 0.8
			p.orbit_velocity_max = 1.4
			p.gravity = Vector2.ZERO
		"chispa":
			p.lifetime = 0.25
			p.direction = Vector2.UP
			p.spread = 180.0
			p.gravity = Vector2.ZERO
			p.initial_velocity_min = 40.0
			p.initial_velocity_max = 90.0
			p.scale_amount_max = 1.8 * escala
		_:
			p.direction = Vector2.UP
			p.spread = 180.0
			p.gravity = Vector2(0, -15)
			p.initial_velocity_min = 4.0
			p.initial_velocity_max = 16.0
	if mov == "oscuro":
		p.material = null
	g.colors = PackedColorArray([c.lightened(0.5), c, Color(c.darkened(0.3), 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])


## Número de daño que salta y se desvanece.
func numero(mundo: Node, pos: Vector2, valor: int, color: Color, critico: bool = false) -> void:
	if not Datos.numeros:
		return
	var l := Label.new()
	l.text = str(valor)
	l.z_index = 20
	l.add_theme_font_size_override("font_size", 14 if critico else 11)
	l.add_theme_color_override("font_color", color.lightened(0.35))
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.1))
	l.add_theme_constant_override("outline_size", 4)
	l.position = pos + Vector2(randf_range(-6, 6) - 8, -10)
	l.scale = Vector2.ONE * 0.6
	mundo.add_child(l)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE * (1.25 if critico else 1.0), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", l.position.y - 22, 0.6).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(l, "modulate:a", 0.0, 0.25)
	tw.chain().tween_callback(l.queue_free)


## Destello de golpe: estrella de líneas que se abre y desaparece.
func impacto(mundo: Node, pos: Vector2, color: Color, tam: float = 1.0) -> void:
	var n := Node2D.new()
	n.position = pos
	n.z_index = 7
	n.material = _mat_aditivo
	for i in 6:
		var ln := Line2D.new()
		var ang := TAU * i / 6.0 + randf() * 0.4
		ln.points = PackedVector2Array([Vector2.ZERO, Vector2.from_angle(ang) * 14.0 * tam])
		ln.width = 2.0
		ln.default_color = color.lightened(0.4)
		ln.width_curve = _curva_bajada()
		n.add_child(ln)
	var h := Sprite2D.new()
	h.texture = _brillo
	h.modulate = color
	h.scale = Vector2.ONE * 0.6 * tam
	n.add_child(h)
	mundo.add_child(n)
	n.scale = Vector2.ONE * 0.3
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector2.ONE * 1.2, 0.08)
	tw.parallel().tween_property(n, "modulate:a", 0.0, 0.18).set_delay(0.06)
	tw.tween_callback(n.queue_free)
