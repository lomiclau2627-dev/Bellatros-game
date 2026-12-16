extends Node2D
## Monta la Llanura del Orio: fondo por capas, suelo, plataformas, luz, héroe, bandidos, HUD y Forja.

const ANCHO := 2400
const SUELO_Y := 232
const VIGNETA := """
shader_type canvas_item;
uniform float fuerza = 0.35;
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
var menu
var _mundo: Node2D
var _rayos: Array = []
var _t := 0.0
var _mira := 40.0
var _elem_inicial := ""
const POS_BANDIDOS := [420, 640, 900, 1150, 1400, 1650, 1900, 2150]


func _ready() -> void:
	add_to_group("juego")
	_mundo = self
	# interpolación de física solo en lo que se mueve en la física (personajes, proyectiles y cámara);
	# lo que se anima con tweens o en _process se dibuja tal cual
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if OS.has_feature("web"):
		var lento = JavaScriptBridge.eval("new URLSearchParams(location.search).get('lento')")
		if lento != null and str(lento).is_valid_float():
			Datos.velocidad = clampf(float(str(lento)), 0.05, 1.0)
			Engine.time_scale = Datos.velocidad
		# ?pj=BT1.2.coleta.c44628: personaje hecho en el Creador de personajes
		var pj = JavaScriptBridge.eval("new URLSearchParams(location.search).get('pj')")
		if pj != null and Datos.aplicar_codigo(str(pj)):
			Datos.guardar()
		# ?elem=hielo: empieza con ese elemento (para revisar los efectos de uno en concreto)
		var elem_url = JavaScriptBridge.eval("new URLSearchParams(location.search).get('elem')")
		if elem_url != null and str(elem_url) in Datos.ELEMENTOS:
			_elem_inicial = str(elem_url)
		# ?npc=BTN1.xxx,BTN1.yyy: NPC hechos en el Creador de NPC (se guardan en la partida)
		var npc_url = JavaScriptBridge.eval("new URLSearchParams(location.search).get('npc')")
		if npc_url != null and str(npc_url) != "":
			for c in str(npc_url).split(","):
				Datos.agregar_npc(c)
			Datos.guardar()
	var tinte := CanvasModulate.new()
	tinte.color = Color(0.96, 0.97, 1.0)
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
	camara.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	camara.position = heroe.position + Vector2(40, -40)
	add_child(camara)
	camara.reset_smoothing()
	VFX.camara = camara
	_primer_plano()
	_bandidos()
	_poner_npcs()
	Datos.npcs_cambiados.connect(_poner_npcs)
	Datos.hojas_cambiadas.connect(_poner_npcs)  # los NPC que usan Mis hojas se rehacen al cambiarlas
	hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	hud.conectar(heroe)
	forja = preload("res://scripts/forja.gd").new()
	add_child(forja)
	menu = preload("res://scripts/menu.gd").new()
	menu.juego = self
	add_child(menu)
	forja.cerrada.connect(menu.volver_de_iluminacion)
	heroe.murio.connect(_heroe_murio)
	_poner_piel()
	# antes de jugar: personalización y ruleta
	var inicio = preload("res://scripts/inicio.gd").new()
	inicio.empezar.connect(_poner_piel)
	Datos.hojas_cambiadas.connect(_poner_piel)
	Datos.cambio_estado.connect(_vestir)
	add_child(inicio)


func _poner_piel() -> void:
	heroe.poner_piel(Datos.tonos_piel())
	heroe.poner_capa("ojos", load("res://assets/sprites/ojos.png"), Datos.color_ojos, Datos.ORDEN_CAPA["ojos"])
	var hoja: Texture2D = null
	if Datos.pelo != "" and not Datos.hojas.has("pelo"):
		hoja = load("res://assets/sprites/pelos/%s.png" % Datos.pelo)
	heroe.poner_capa("pelo", hoja, Datos.color_pelo, Datos.ORDEN_CAPA["pelo"])
	_poner_hojas()
	_vestir()


## Hojas propias del jugador (Mis hojas): el cuerpo cambia la hoja del héroe; las demás van por capas.
func _poner_hojas() -> void:
	if heroe == null or heroe.cuerpo == null:
		return
	var cuerpo_propio: Texture2D = Datos.textura_hoja("cuerpo")
	var clave_cuerpo := "propio" if cuerpo_propio else "base"
	if cuerpo_propio or heroe.get_meta("hoja_cuerpo", "base") != "base":
		var anim := heroe.cuerpo.animation
		var fot := heroe.cuerpo.frame
		heroe.cuerpo.sprite_frames = heroe._frames_de(cuerpo_propio if cuerpo_propio else load("res://assets/sprites/heroe_poses.png"), cuerpo_propio == null)
		heroe.cuerpo.play(anim)
		heroe.cuerpo.frame = fot
		heroe.set_meta("hoja_cuerpo", clave_cuerpo)
	var usar_piel: bool = cuerpo_propio == null or bool(Datos.hojas.get("cuerpo", {}).get("tenir", true))
	heroe._mat_destello.set_shader_parameter("usar_piel", usar_piel)
	for c in Datos.CAPAS_HOJA:
		if c[0] == "cuerpo":
			continue
		var h: Dictionary = Datos.hojas.get(c[0], {})
		var tex: Texture2D = Datos.textura_hoja(c[0]) if not h.is_empty() else null
		if tex == null and not heroe.capas.has("hoja_" + c[0]):
			continue
		heroe.poner_capa("hoja_" + c[0], tex, Color.html(str(h.get("color", "ffffff"))), c[2], bool(h.get("tenir", false)))


## Pone sobre el héroe la ropa y la armadura equipadas (cabeza, torso, piernas y pies).
func _vestir() -> void:
	if heroe == null or heroe.cuerpo == null:
		return
	for hueco in Datos.HUECOS_VISIBLES:
		var id: String = Datos.aspecto_hueco(hueco)  # lo social manda sobre lo de combate
		var aspecto = Datos.ASPECTO.get(id)
		var hoja: Texture2D = null
		var color := Color.WHITE
		if aspecto != null:
			hoja = load("res://assets/sprites/equipo/%s.png" % aspecto[0])
			color = aspecto[1]
		# solo se rehace la capa si ha cambiado lo que lleva puesto
		var clave := id
		if heroe.get_meta("eq_" + hueco, "-") == clave:
			continue
		heroe.set_meta("eq_" + hueco, clave)
		heroe.poner_capa("eq_" + hueco, hoja, color, Datos.ORDEN_CAPA[hueco])
	if _elem_inicial != "":
		Datos.elemento_activo = _elem_inicial
		Datos.cambio_estado.emit()


## La cámara sigue al héroe en el mismo paso de física en que él se mueve (y se interpola igual que él),
## así el personaje no tiembla respecto al fondo.
func _physics_process(delta: float) -> void:
	if heroe:
		# la cámara se adelanta poco a poco hacia donde mira el héroe
		_mira = lerpf(_mira, heroe.mirando * 40.0, minf(1.0, delta * 2.5))
		camara.position = heroe.position + Vector2(_mira, -40)


func _process(delta: float) -> void:
	_t += delta
	for i in _rayos.size():
		_rayos[i].modulate.a = 0.06 + 0.04 * sin(_t * 0.7 + i * 1.7)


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
	# cielo de respaldo por si la cámara asoma por encima de la imagen
	var cielo := ColorRect.new()
	cielo.color = Color(0.62, 0.74, 0.9)
	cielo.position = Vector2(-200, -400)
	cielo.size = Vector2(ANCHO + 400, 800)
	cielo.z_index = -110
	add_child(cielo)
	# la ciudadela nevada (imagen de referencia de Lomi), muy lejos: se mueve poco
	var p := Parallax2D.new()
	p.scroll_scale = Vector2(0.08, 0.35)
	p.z_index = -100
	var img := Sprite2D.new()
	img.texture = load("res://assets/fondo/ciudadela.png")
	img.centered = false
	img.position = Vector2(0, -20)
	img.modulate = Color(0.92, 0.94, 1.0)
	p.add_child(img)
	add_child(p)
	# bruma fría delante del fondo para separar los planos
	var bruma := Parallax2D.new()
	bruma.scroll_scale = Vector2(0.3, 1.0)
	bruma.z_index = -70
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.85, 0.9, 1.0, 0.0), Color(0.85, 0.9, 1.0, 0.35)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 8
	gt.height = 64
	var b := Sprite2D.new()
	b.texture = gt
	b.centered = false
	b.scale = Vector2((ANCHO + 400) / 8.0, 1.6)
	b.position = Vector2(-200, SUELO_Y - 100)
	bruma.add_child(b)
	add_child(bruma)
	# rayos de sol suaves
	var capa_rayos := Parallax2D.new()
	capa_rayos.scroll_scale = Vector2(0.3, 1.0)
	capa_rayos.repeat_size = Vector2(960, 0)
	capa_rayos.repeat_times = 4
	capa_rayos.z_index = -75
	for i in 4:
		var poly := Polygon2D.new()
		var x := 160.0 + i * 230.0
		var w := 16.0 + (i % 3) * 12.0
		poly.polygon = PackedVector2Array([Vector2(x, -10), Vector2(x + w, -10), Vector2(x + w - 120, 260), Vector2(x - 120 - w * 1.5, 260)])
		poly.color = Color(1, 0.97, 0.88)
		poly.material = VFX.aditivo()
		poly.modulate.a = 0.08
		capa_rayos.add_child(poly)
		_rayos.append(poly)
	add_child(capa_rayos)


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
	s.texture = load("res://assets/fondo/suelo_nieve.png")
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
		p.collision_layer = 16  # capa propia: el héroe puede dejarse caer (abajo + salto)
		p.add_to_group("plataformas")
		p.position = Vector2(d[0], d[1])
		var forma := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(92, 8)
		forma.shape = r
		forma.position = Vector2(48, 6)
		forma.one_way_collision = true
		p.add_child(forma)
		var s := Sprite2D.new()
		s.texture = load("res://assets/fondo/plataforma_nieve.png")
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
	# nieve que cae en dos planos (copos grandes y rápidos delante, pequeños y lentos detrás)
	for capa in 2:
		var nv := CPUParticles2D.new()
		nv.amount = 160 if capa == 0 else 70
		nv.lifetime = 7.0 if capa == 0 else 4.5
		nv.preprocess = 7.0
		nv.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		nv.emission_rect_extents = Vector2(ANCHO / 2.0 + 100, 4)
		nv.position = Vector2(ANCHO / 2.0, -40)
		nv.direction = Vector2(-0.3, 1)
		nv.spread = 15
		nv.gravity = Vector2(-4, 6)
		nv.initial_velocity_min = 18.0 if capa == 0 else 40.0
		nv.initial_velocity_max = 30.0 if capa == 0 else 60.0
		nv.texture = VFX.brillo()
		nv.scale_amount_min = 0.03 if capa == 0 else 0.06
		nv.scale_amount_max = 0.05 if capa == 0 else 0.09
		nv.color = Color(1, 1, 1, 0.75 if capa == 0 else 0.9)
		nv.z_index = -20 if capa == 0 else 25
		add_child(nv)
	# niebla baja
	for i in 10:
		var n := VFX.halo(self, Color(0.9, 0.95, 1.0, 0.22), 1.0)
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
	var nieve := Sprite2D.new()
	nieve.texture = load("res://assets/fondo/nieve_frontal.png")
	nieve.centered = false
	nieve.position.y = 238
	p.add_child(nieve)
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


## NPC del nivel: los fijos del juego (res://npcs/npcs.json) y los que el jugador añade con su código.
func _poner_npcs() -> void:
	for n in get_tree().get_nodes_in_group("npcs"):
		n.remove_from_group("npcs")
		n.queue_free()
	for datos in Datos.npcs_fijos() + Datos.npcs:
		var n := Npc.new()
		n.configurar(datos, heroe)
		n.position = Vector2(datos["x"], SUELO_Y - 2)
		n.z_index = 1
		add_child(n)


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
	Datos.ganar_xp_pj(Datos.XP_ENEMIGO)
	_soltar_botin(e.global_position)
	heroe.mana = min(heroe.mana_max, heroe.mana + 12)
	# orbes de experiencia que vuelan al héroe
	for i in 5:
		var o := VFX.halo(self, Datos.COLORES[elem], 0.18)
		o.global_position = e.global_position + Vector2(randf_range(-10, 10), -20 + randf_range(-10, 10))
		var tw := o.create_tween()
		tw.tween_property(o, "global_position", o.global_position + Vector2(randf_range(-30, 30), randf_range(-40, -10)), 0.3).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(t): if is_instance_valid(heroe): o.global_position = o.global_position.lerp(heroe.global_position + Vector2(0, -24), t), 0.0, 1.0, 0.45)
		tw.tween_callback(o.queue_free)
	hud.aviso("+12 XP de %s" % Datos.nombre(elem))
	await get_tree().create_timer(6.0).timeout
	if get_tree().get_nodes_in_group("enemigos").filter(func(x): return not x.muerto).size() < 4:
		var x: float = POS_BANDIDOS.pick_random()
		if absf(x - heroe.position.x) > 220:
			_crear_bandido(Vector2(x, SUELO_Y - 2))


## Botín: a veces el bandido suelta una pieza de ropa que vuela al héroe y va a la mochila.
func _soltar_botin(pos: Vector2) -> void:
	if randf() >= Datos.PROB_BOTIN:
		return
	var id := Datos.botin_aleatorio()
	var color: Color = Datos.RAREZAS[Datos.OBJETOS[id]["rareza"]][1]
	if not Datos.dar_objeto(id):
		hud.aviso("Mochila llena")
		return
	var o := VFX.halo(self, color, 0.3)
	o.global_position = pos + Vector2(0, -24)
	var tw := o.create_tween()
	tw.tween_property(o, "global_position", o.global_position + Vector2(0, -30), 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(t): if is_instance_valid(heroe): o.global_position = o.global_position.lerp(heroe.global_position + Vector2(0, -24), t), 0.0, 1.0, 0.4)
	tw.tween_callback(o.queue_free)
	await get_tree().create_timer(0.8).timeout
	hud.aviso("Botín: %s (%s)" % [Datos.OBJETOS[id]["nombre"], Datos.RAREZAS[Datos.OBJETOS[id]["rareza"]][0]])


func _heroe_murio(_h) -> void:
	hud.aviso("Has caído... vuelves a levantarte")
	await get_tree().create_timer(2.0).timeout
	heroe.muerto = false
	heroe.vida = heroe.vida_max
	heroe.mana = heroe.mana_max * 0.5
	heroe.velocity = Vector2.ZERO
	heroe.position.y = SUELO_Y - 40
	heroe.reset_physics_interpolation()  # reaparece sin barrido desde donde cayó
	heroe.levantarse()
	VFX.estallido(self, heroe.global_position + Vector2(0, -20), Color(1, 0.95, 0.7), 30, 120)
