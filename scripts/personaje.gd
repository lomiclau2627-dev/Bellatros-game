class_name Personaje
extends CharacterBody2D
## Base para héroe y enemigos: animaciones desde la hoja de 72x72, vida, golpe y destello.

signal murio(quien)

const CELDA := 72
const COLUMNAS := 12
const ANIMS := {
	"quieto": [[20], 1.0, true],
	"correr": [[6, 7, 8, 9, 10, 11], 13.0, true],
	"saltar": [[29], 1.0, false],
	"caer": [[35], 1.0, false],
	"golpe1": [[12, 13], 16.0, false],
	"golpe2": [[14, 15], 16.0, false],
	"golpe3": [[31, 32], 14.0, false],
	"tecnica": [[59, 66], 12.0, false],
	"tecnica_arriba": [[44, 42], 12.0, false],
	"tecnica_abajo": [[30, 40], 12.0, false],
	"carga": [[67], 1.0, false],
	"dano": [[47], 1.0, false],
	"morir": [[47, 49, 46], 8.0, false],
	"guardia": [[19], 1.0, false],
}

var vida_max := 100
var vida := 100
var mirando := 1
var muerto := false
var cuerpo: AnimatedSprite2D
var anims: Dictionary = ANIMS  # cada personaje puede usar su propia tabla de animaciones
var _mat_destello: ShaderMaterial
var quemadura := 0.0
var _tick_quemadura := 0.0
var _humo: CPUParticles2D
var congelado := 0.0  # hielo: se mueve y ataca más lento mientras dure

const SHADER_DESTELLO := """
shader_type canvas_item;
uniform float destello : hint_range(0.0, 1.0) = 0.0;
uniform vec4 color_destello : source_color = vec4(1.0);
// tono de piel: los grises claros del cuerpo base se cambian por estos tres tonos
uniform bool usar_piel = false;
uniform vec4 piel_luz : source_color = vec4(0.96, 0.96, 0.98, 1.0);
uniform vec4 piel_media : source_color = vec4(0.78, 0.78, 0.81, 1.0);
uniform vec4 piel_sombra : source_color = vec4(0.59, 0.59, 0.61, 1.0);
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	if (usar_piel) {
		float mx = max(t.r, max(t.g, t.b));
		float mn = min(t.r, min(t.g, t.b));
		if (mx - mn < 0.05) {
			if (mx > 0.88) { t.rgb = piel_luz.rgb; }
			else if (mx > 0.70) { t.rgb = piel_media.rgb; }
			else if (mx > 0.50) { t.rgb = piel_sombra.rgb; }
			else if (mx > 0.30) { t.rgb = piel_sombra.rgb * 0.7; }
		}
	}
	vec4 c = t * COLOR;
	COLOR = vec4(mix(c.rgb, color_destello.rgb, destello), c.a);
}
"""


## Tinte de capas (pelo, ropa): los 4 grises de la capa (luz, medio, sombra, contorno) pasan al color
## elegido conservando el sombreado y el contorno.
const SHADER_TINTE := """
shader_type canvas_item;
uniform vec4 tinte : source_color = vec4(1.0);
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float l = max(t.r, max(t.g, t.b));
	vec3 c;
	if (l > 0.85) { c = mix(tinte.rgb, vec3(1.0), 0.38); }
	else if (l > 0.58) { c = tinte.rgb; }
	else if (l > 0.3) { c = tinte.rgb * 0.62; }
	else { c = tinte.rgb * 0.16 + vec3(0.05, 0.04, 0.07); }
	COLOR = vec4(c, t.a * COLOR.a);
}
"""

## Tinte de la capa de ojos: solo el iris (grises medio y sombra) toma el color elegido; el píxel claro de la
## capa es el blanco del ojo y se queda blanco, con el mismo blanco que la hoja de Lomi (pose quieta).
const SHADER_OJOS := """
shader_type canvas_item;
uniform vec4 tinte : source_color = vec4(1.0);
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float l = max(t.r, max(t.g, t.b));
	vec3 c;
	if (l > 0.85) { c = vec3(1.0); }
	else if (l > 0.58) { c = tinte.rgb; }
	else if (l > 0.3) { c = tinte.rgb * 0.62; }
	else { c = tinte.rgb * 0.16 + vec3(0.05, 0.04, 0.07); }
	COLOR = vec4(c, t.a * COLOR.a);
}
"""

var capas := {}  # nombre -> AnimatedSprite2D pegado encima del cuerpo
var arma_id := ""  # arma equipada con animaciones propias (ArmasAnim), "" = sin arma
var capa_arma: AnimatedSprite2D


func _frames_de(hoja: Texture2D, es_cuerpo: bool = false) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for nombre in anims:
		var datos: Array = anims[nombre]
		frames.add_animation(nombre)
		frames.set_animation_speed(nombre, datos[1])
		frames.set_animation_loop(nombre, datos[2])
		for i in datos[0]:
			if i >= 1000:  # pose nueva de las animaciones de arma (ArmasAnim)
				var tp := ArmasAnim.textura_pose(hoja, i, es_cuerpo)
				if tp:
					frames.add_frame(nombre, tp)
				continue
			var at := AtlasTexture.new()
			at.atlas = hoja
			at.region = Rect2((i % COLUMNAS) * CELDA, (i / COLUMNAS) * CELDA, CELDA, CELDA)
			frames.add_frame(nombre, at)
	return frames


func crear_cuerpo(hoja: Texture2D) -> void:
	cuerpo = AnimatedSprite2D.new()
	cuerpo.sprite_frames = _frames_de(hoja, true)
	cuerpo.centered = false
	cuerpo.offset = Vector2(-CELDA / 2.0, -69)
	var sh := Shader.new()
	sh.code = SHADER_DESTELLO
	_mat_destello = ShaderMaterial.new()
	_mat_destello.shader = sh
	cuerpo.material = _mat_destello
	# fluidez: el personaje se mueve en los pasos de física y se interpola entre ellos al dibujar (pantallas de
	# 90/120 Hz o fotogramas irregulares en móvil). El cuerpo se estira con tweens fuera de la física: no se interpola.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	cuerpo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cuerpo)
	# sombra en el suelo
	var sombra := Sprite2D.new()
	sombra.texture = VFX.brillo()
	sombra.modulate = Color(0, 0, 0, 0.45)
	sombra.scale = Vector2(0.55, 0.12)
	sombra.position = Vector2(0, 0)
	sombra.z_index = -1
	add_child(sombra)
	cuerpo.play("quieto")


## Pone (o quita, con hoja null) una capa alineada con la hoja del cuerpo, teñida de un color.
## Va como hija del cuerpo: hereda su escala al aplastarse y sigue su animación fotograma a fotograma.
func poner_capa(nombre: String, hoja: Texture2D, color: Color, orden: int = 0, tenir: bool = true) -> void:
	if capas.has(nombre):
		capas[nombre].queue_free()
		capas.erase(nombre)
	if hoja == null:
		return
	var c := AnimatedSprite2D.new()
	c.sprite_frames = _frames_de(hoja)
	c.centered = false
	c.offset = cuerpo.offset
	c.flip_h = cuerpo.flip_h
	c.z_index = orden
	if tenir:
		var sh := Shader.new()
		sh.code = SHADER_OJOS if nombre == "ojos" else SHADER_TINTE
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("tinte", color)
		c.material = m
	cuerpo.add_child(c)
	capas[nombre] = c
	if not cuerpo.frame_changed.is_connected(_sincronizar_capas):
		cuerpo.frame_changed.connect(_sincronizar_capas)
		cuerpo.animation_changed.connect(_sincronizar_capas)
	_sincronizar_capas()


## Equipa un arma con animaciones de familia (ArmasAnim). La capa del arma sigue al cuerpo fotograma a
## fotograma y solo se ve en las animaciones de arma; delante o detrás del cuerpo según el fotograma.
func equipar_arma(id: String) -> void:
	if capa_arma:
		capa_arma.queue_free()
		capa_arma = null
	arma_id = id
	if id == "" or ArmasAnim.anims_de_arma(id).is_empty():
		return  # sin animaciones usables: el personaje sigue con las de sin arma
	capa_arma = AnimatedSprite2D.new()
	capa_arma.name = "Arma"
	capa_arma.sprite_frames = ArmasAnim.frames_arma(id)
	capa_arma.centered = false
	capa_arma.visible = false
	cuerpo.add_child(capa_arma)
	if not cuerpo.frame_changed.is_connected(_sincronizar_capas):
		cuerpo.frame_changed.connect(_sincronizar_capas)
		cuerpo.animation_changed.connect(_sincronizar_capas)
	_sincronizar_capas()


func _sincronizar_arma() -> void:
	if capa_arma == null:
		return
	var nombre := String(cuerpo.animation)
	if not capa_arma.sprite_frames.has_animation(nombre):
		capa_arma.visible = false
		return
	var a: Dictionary = ArmasAnim.catalogo()["animaciones"][nombre]
	if capa_arma.animation != nombre:
		capa_arma.animation = nombre
	capa_arma.frame = cuerpo.frame
	capa_arma.flip_h = cuerpo.flip_h
	capa_arma.offset = Vector2(-float(a["pie"][0]), -float(a["pie"][1]))
	var capas_f: Array = a.get("capas", [])
	capa_arma.z_index = ArmasAnim.Z_DETRAS if cuerpo.frame < capas_f.size() and capas_f[cuerpo.frame] == "detras" else ArmasAnim.Z_DELANTE
	capa_arma.visible = true


func _sincronizar_capas() -> void:
	_sincronizar_arma()
	for c in capas.values():
		if c.animation != cuerpo.animation:
			c.animation = cuerpo.animation
		c.frame = cuerpo.frame
		c.flip_h = cuerpo.flip_h
		c.offset = cuerpo.offset


## Estira o aplasta el cuerpo y vuelve a su forma (da peso al saltar y aterrizar).
func aplastar(escala: Vector2, tiempo: float = 0.14) -> void:
	cuerpo.scale = escala
	var tw := cuerpo.create_tween()
	tw.tween_property(cuerpo, "scale", Vector2.ONE, tiempo).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Imagen fantasma del fotograma actual que se desvanece (estela de movimiento rápido).
func estela(color: Color, vida: float = 0.22) -> void:
	var tex := cuerpo.sprite_frames.get_frame_texture(cuerpo.animation, cuerpo.frame)
	if tex == null:
		return
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.offset = cuerpo.offset
	s.flip_h = cuerpo.flip_h
	s.global_position = global_position
	s.modulate = Color(color.r, color.g, color.b, 0.55)
	s.material = VFX.aditivo()
	s.z_index = -1
	get_parent().add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "modulate:a", 0.0, vida)
	tw.tween_callback(s.queue_free)


## Lo que dura una animación de principio a fin (segundos).
func duracion_anim(nombre: String) -> float:
	var sf := cuerpo.sprite_frames
	if not sf.has_animation(nombre):
		return 0.0
	return sf.get_frame_count(nombre) / maxf(sf.get_animation_speed(nombre), 0.1)


func anim(nombre: String, reiniciar: bool = false) -> void:
	if reiniciar or cuerpo.animation != nombre:
		cuerpo.speed_scale = 1.0
		cuerpo.play(nombre)
		cuerpo.frame = 0


## Caminar o correr según la velocidad real. El ciclo va al ritmo del desplazamiento (los pies no patinan al
## arrancar ni al frenar) y al pasar de caminar a correr se conserva la fase del paso, sin saltos de pose.
## vel_ref: velocidad a la que «correr» se ve a sus fps de la hoja.
func anim_paso(vx: float, vel_ref: float) -> void:
	var v := absf(vx)
	var actual := String(cuerpo.animation)
	# histéresis: no parpadea entre las dos cerca del umbral
	var umbral := 0.5 if actual == "correr" else 0.65
	var nombre := "correr" if v >= vel_ref * umbral else "caminar"
	var sf := cuerpo.sprite_frames
	if not sf.has_animation(nombre):
		nombre = "correr"
	if actual != nombre:
		var fase := 0.0
		if actual in ["caminar", "correr"]:
			fase = (cuerpo.frame + cuerpo.frame_progress) / float(maxi(sf.get_frame_count(actual), 1))
		cuerpo.play(nombre)
		var n := maxi(sf.get_frame_count(nombre), 1)
		var pos := fase * n
		cuerpo.set_frame_and_progress(int(pos) % n, pos - floorf(pos))
	var ref := vel_ref * (1.0 if nombre == "correr" else 0.45)
	cuerpo.speed_scale = clampf(v / ref, 0.6, 1.35)


func orientar(dir: int) -> void:
	if dir != 0:
		mirando = dir
		cuerpo.flip_h = dir < 0
		cuerpo.offset.x = -CELDA / 2.0 if dir > 0 else -CELDA / 2.0
		if not capas.is_empty() or capa_arma:
			_sincronizar_capas()


## Aplica un tono de piel: [luz, media, sombra].
func poner_piel(tonos: Array) -> void:
	_mat_destello.set_shader_parameter("usar_piel", true)
	_mat_destello.set_shader_parameter("piel_luz", tonos[0])
	_mat_destello.set_shader_parameter("piel_media", tonos[1])
	_mat_destello.set_shader_parameter("piel_sombra", tonos[2])


func destello(color: Color = Color.WHITE) -> void:
	_mat_destello.set_shader_parameter("color_destello", color)
	_mat_destello.set_shader_parameter("destello", 1.0)
	var tw := create_tween()
	tw.tween_method(func(v): _mat_destello.set_shader_parameter("destello", v), 0.9, 0.0, 0.18)


## Recibir daño. Devuelve true si el golpe lo ha matado.
func recibir(dano: int, desde: Vector2, empuje: float = 120.0, color: Color = Color.WHITE, efecto: String = "ninguno") -> bool:
	if muerto:
		return false
	vida -= dano
	destello(color.lightened(0.5))
	VFX.numero(get_parent(), global_position + Vector2(0, -48), dano, color, dano >= 18)
	var dir := signf(global_position.x - desde.x)
	if dir == 0:
		dir = 1
	velocity.x = dir * empuje
	velocity.y = -empuje * 0.45
	if efecto == "quemadura":
		quemadura = 3.0
	if vida <= 0:
		morir()
		return true
	_al_recibir()
	match efecto:
		"congelar":
			if congelado <= 0.0:
				VFX.estallido(get_parent(), global_position + Vector2(0, -20), Color(0.75, 0.93, 1.0), 10, 60, 0.5, 1.6, 30, false)
			congelado = 2.5
		"aturdir":
			_aturdir(1.0)
		"atraer":
			velocity.x = -dir * empuje * 0.7
	return false


## Lo que tarda en reaccionar tras un golpe que aturde (rayo). Cada personaje decide qué hace.
func _aturdir(_segundos: float) -> void:
	pass


## 1 = normal; menos de 1 = congelado.
func lentitud() -> float:
	return 0.4 if congelado > 0.0 else 1.0


func _al_recibir() -> void:
	pass


func morir() -> void:
	muerto = true
	vida = 0
	anim("morir")
	murio.emit(self)


func procesar_estados(delta: float) -> void:
	if congelado > 0.0:
		congelado -= delta
		if cuerpo:
			cuerpo.self_modulate = Color(0.65, 0.88, 1.15) if congelado > 0.0 and not muerto else Color.WHITE
	if quemadura > 0.0 and not muerto:
		quemadura -= delta
		_tick_quemadura -= delta
		if _humo == null:
			_humo = VFX.emisor(self, "fuego", 0.6)
			_humo.position = Vector2(0, -24)
		if _tick_quemadura <= 0.0:
			_tick_quemadura = 0.5
			vida -= 2
			VFX.numero(get_parent(), global_position + Vector2(0, -50), 2, Color(1, 0.5, 0.1))
			if vida <= 0:
				morir()
	elif _humo:
		_humo.emitting = false
		var h := _humo
		_humo = null
		get_tree().create_timer(0.8).timeout.connect(h.queue_free)
