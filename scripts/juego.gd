extends Node2D
## Monta la Llanura del Orio: fondo por capas, suelo, plataformas, luz, héroe, bandidos, HUD y Forja.

const ANCHO := 2400
const SUELO_Y := 232
const VIGNETA := """
shader_type canvas_item;
uniform float fuerza = 0.55;
void fragment() {
	vec2 uv = UV - 0.5;
	float d = length(uv * vec2(1.0, 0.8));
	float v = smoothstep(0.35, 0.85, d);
	COLOR = vec4(0.04, 0.02, 0.08, v * fuerza);
}
"""

var heroe: Heroe
var camara: Camera2D
var hud
var forja
var _mundo: Node2D
var _rayos: Array = []
var _t := 0.0
const POS_BANDIDOS := [420, 640, 900, 1150, 1400, 1650, 1900, 2150]


func _ready() -> void:
	add_to_group("juego")
	_mundo = self
	if OS.has_feature("web"):
		var lento = JavaScriptBridge.eval("new URLSearchParams(location.search).get('lento')")
		if lento != null and str(lento).is_valid_float():
			Datos.velocidad = clampf(float(str(lento)), 0.05, 1.0)
			Engine.time_scale = Datos.velocidad
	var tinte := CanvasModulate.new()
	tinte.color = Color(0.86, 0.8, 0.92)
	add_child(tinte)
	_fondo()
	_suelo()
	_plataformas()
	_ambiente()
	heroe = Heroe.new()
	heroe.mundo = self
	heroe.position = Vector2(120, SUELO_Y)
	heroe.z_index = 2
	add_child(heroe)
	camara = Camera2D.new()
	camara.limit_left = 0
	camara.limit_right = ANCHO
	camara.limit_top = 0
	camara.limit_bottom = 270
	camara.position_smoothing_enabled = true
	camara.position_smoothing_speed = 7.0
	add_child(camara)
	VFX.camara = camara
	_primer_plano()
	_bandidos()
	hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	hud.conectar(heroe)
	forja = preload("res://scripts/forja.gd").new()
	add_child(forja)
	heroe.murio.connect(_heroe_murio)


func _process(delta: float) -> void:
	_t += delta
	if heroe:
		camara.position = heroe.position + Vector2(heroe.mirando * 40, -40)
	for i in _rayos.size():
		_rayos[i].modulate.a = 0.10 + 0.06 * sin(_t * 0.7 + i * 1.7)
	if Input.is_action_just_pressed("forja") and not forja.visible:
		forja.abrir()


func _capa(textura: String, escala: float, z: int, repetir: float, y: float = 0.0) -> Parallax2D:
	var p := Parallax2D.new()
	p.scroll_scale = Vector2(escala, 1.0)
	p.repeat_size = Vector2(repetir, 0)
	p.repeat_times = 4
	p.z_index = z
	var s := Sprite2D.new()
	s.texture = load(textura)
	s.centered = false
	s.position.y = y
	p.add_child(s)
	add_child(p)
	return p


func _fondo() -> void:
	_capa("res://assets/fondo/cielo.png", 0.02, -100, 480)
	_capa("res://assets/fondo/montanas_lejanas.png", 0.12, -90, 960)
	_capa("res://assets/fondo/montanas.png", 0.22, -80, 960)
	# rayos de luz entre capas
	var capa_rayos := Parallax2D.new()
	capa_rayos.scroll_scale = Vector2(0.3, 1.0)
	capa_rayos.repeat_size = Vector2(960, 0)
	capa_rayos.repeat_times = 4
	capa_rayos.z_index = -75
	for i in 5:
		var poly := Polygon2D.new()
		var x := 120.0 + i * 190.0
		var w := 18.0 + (i % 3) * 14.0
		poly.polygon = PackedVector2Array([Vector2(x, -10), Vector2(x + w, -10), Vector2(x + w - 150, 260), Vector2(x - 150 - w * 1.5, 260)])
		poly.color = Color(1, 0.85, 0.6)
		poly.material = VFX.aditivo()
		poly.modulate.a = 0.12
		capa_rayos.add_child(poly)
		_rayos.append(poly)
	add_child(capa_rayos)
	_capa("res://assets/fondo/bosque_lejano.png", 0.38, -70, 960)
	_capa("res://assets/fondo/ruinas.png", 0.55, -60, 960)
	_capa("res://assets/fondo/bosque.png", 0.72, -50, 960)


func _suelo() -> void:
	var cuerpo := StaticBody2D.new()
	cuerpo.collision_layer = 1
	var forma := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(ANCHO + 400, 100)
	forma.shape = rect
	forma.position = Vector2(ANCHO / 2.0, SUELO_Y + 50)
	cuerpo.add_child(forma)
	for x in [-10, ANCHO + 10]:
		var pared := CollisionShape2D.new()
		var r2 := RectangleShape2D.new()
		r2.size = Vector2(20, 600)
		pared.shape = r2
		pared.position = Vector2(x, 0)
		cuerpo.add_child(pared)
	add_child(cuerpo)
	var s := Sprite2D.new()
	s.texture = load("res://assets/fondo/suelo.png")
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, ANCHO + 128, 96)
	s.centered = false
	s.position = Vector2(-64, SUELO_Y - 10)
	s.z_index = -10
	add_child(s)


func _plataformas() -> void:
	var datos := [[520, 180], [760, 150], [1040, 175], [1320, 140], [1560, 178], [1800, 150], [2050, 175]]
	for d in datos:
		var p := StaticBody2D.new()
		p.position = Vector2(d[0], d[1])
		var forma := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(92, 8)
		forma.shape = r
		forma.position = Vector2(48, 6)
		forma.one_way_collision = true
		p.add_child(forma)
		var s := Sprite2D.new()
		s.texture = load("res://assets/fondo/plataforma.png")
		s.centered = false
		p.add_child(s)
		var sombra := VFX.halo(p, Color(0, 0, 0, 0.35), 1.0)
		sombra.material = null
		sombra.scale = Vector2(1.6, 0.2)
		sombra.position = Vector2(48, SUELO_Y - d[1] + 1)
		sombra.z_index = -1
		p.z_index = -5
		add_child(p)


func _ambiente() -> void:
	# luciérnagas que siguen a la cámara
	var luci := CPUParticles2D.new()
	luci.amount = 40
	luci.lifetime = 6.0
	luci.preprocess = 6.0
	luci.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	luci.emission_rect_extents = Vector2(ANCHO / 2.0, 70)
	luci.position = Vector2(ANCHO / 2.0, 150)
	luci.gravity = Vector2(0, -3)
	luci.direction = Vector2.UP
	luci.spread = 180
	luci.initial_velocity_min = 4
	luci.initial_velocity_max = 12
	luci.texture = VFX.brillo()
	luci.scale_amount_min = 0.06
	luci.scale_amount_max = 0.12
	luci.amount = 120
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 0.5, 0), Color(0.9, 1, 0.5, 1), Color(1, 0.9, 0.4, 0)])
	g.offsets = PackedFloat32Array([0, 0.5, 1])
	luci.color_ramp = g
	luci.material = VFX.aditivo()
	luci.z_index = 3
	add_child(luci)
	# niebla baja
	for i in 10:
		var n := VFX.halo(self, Color(0.85, 0.7, 0.95, 0.18), 1.0)
		n.material = null
		n.scale = Vector2(6.0, 0.7)
		n.position = Vector2(i * 260 + 60, SUELO_Y - 6)
		n.z_index = -8
		var tw := n.create_tween().set_loops()
		tw.tween_property(n, "position:x", n.position.x + 60, 7.0 + i % 3).set_trans(Tween.TRANS_SINE)
		tw.tween_property(n, "position:x", n.position.x, 7.0 + i % 3).set_trans(Tween.TRANS_SINE)


func _primer_plano() -> void:
	var p := Parallax2D.new()
	p.scroll_scale = Vector2(1.15, 1.0)
	p.repeat_size = Vector2(960, 0)
	p.repeat_times = 5
	p.z_index = 30
	var hojas := Sprite2D.new()
	hojas.texture = load("res://assets/fondo/marco_hojas.png")
	hojas.centered = false
	p.add_child(hojas)
	var hierba := Sprite2D.new()
	hierba.texture = load("res://assets/fondo/hierba_frontal.png")
	hierba.centered = false
	hierba.position.y = 242
	p.add_child(hierba)
	add_child(p)
	var capa := CanvasLayer.new()
	capa.layer = 4
	var vig := ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = VIGNETA
	var mat := ShaderMaterial.new()
	mat.shader = sh
	vig.material = mat
	capa.add_child(vig)
	add_child(capa)


func _bandidos() -> void:
	for x in POS_BANDIDOS:
		_crear_bandido(Vector2(x + randf_range(-30, 30), SUELO_Y - 2))


func _crear_bandido(pos: Vector2) -> void:
	var e := Enemigo.new()
	e.position = pos
	e.objetivo = heroe
	e.mundo = self
	e.z_index = 1
	add_child(e)


func enemigo_derrotado(e: Enemigo) -> void:
	var elem := e.ultimo_elemento
	Datos.ganar_xp(elem, 12)
	heroe.mana = min(heroe.mana_max, heroe.mana + 12)
	# orbes de experiencia que vuelan al héroe
	for i in 5:
		var o := VFX.halo(self, Datos.COLORES[elem], 0.18)
		o.global_position = e.global_position + Vector2(randf_range(-10, 10), -20 + randf_range(-10, 10))
		var tw := o.create_tween()
		tw.tween_property(o, "global_position", o.global_position + Vector2(randf_range(-30, 30), randf_range(-40, -10)), 0.3).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(t): if is_instance_valid(heroe): o.global_position = o.global_position.lerp(heroe.global_position + Vector2(0, -24), t), 0.0, 1.0, 0.45)
		tw.tween_callback(o.queue_free)
	hud.aviso("+12 XP de %s" % elem)
	await get_tree().create_timer(6.0).timeout
	if get_tree().get_nodes_in_group("enemigos").filter(func(x): return not x.muerto).size() < 4:
		var x: float = POS_BANDIDOS.pick_random()
		if absf(x - heroe.position.x) > 220:
			_crear_bandido(Vector2(x, SUELO_Y - 2))


func _heroe_murio(_h) -> void:
	hud.aviso("Has caído... vuelves a levantarte")
	await get_tree().create_timer(2.0).timeout
	heroe.muerto = false
	heroe.vida = heroe.vida_max
	heroe.mana = heroe.mana_max * 0.5
	heroe.velocity = Vector2.ZERO
	heroe.position.y = SUELO_Y - 40
	VFX.estallido(self, heroe.global_position + Vector2(0, -20), Color(1, 0.95, 0.7), 30, 120)
