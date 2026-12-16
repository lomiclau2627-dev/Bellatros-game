class_name Enemigo
extends Personaje
## Bandido sombrío del primer nivel: patrulla, persigue al héroe y ataca con aviso previo.

var objetivo: Heroe
var mundo: Node2D
var ultimo_elemento := "fuego"
var _t_ataque := 0.0
var _preparando := 0.0
var _origen_x := 0.0
var _patrulla := 1
var _aturdido := 0.0
var vel := 55.0
var muneco := false  # muñeco de la zona de entrenamiento: no ataca, no muere y no da experiencia
var _t_golpe := 0.0  # mientras dura la animación del golpe no se cambia de animación


func _ready() -> void:
	add_to_group("enemigos")
	collision_layer = 4
	collision_mask = 1 | 8 | 16  # 16: plataformas de un solo sentido
	vida_max = 42
	vida = vida_max
	var forma := CollisionShape2D.new()
	var caps := CapsuleShape2D.new()
	caps.radius = 6
	caps.height = 30
	forma.shape = caps
	forma.position = Vector2(0, -15)
	add_child(forma)
	# los enemigos usan el mismo cuerpo y animaciones que el héroe, con piel sombría
	anims = Secuencias.mezclar(Heroe.ANIMS_HEROE, "res://animaciones/heroe_poses.json")
	crear_cuerpo(load("res://assets/sprites/heroe_poses.png"))
	poner_piel(Datos.PIEL_ENEMIGO)
	_origen_x = global_position.x
	vel = randf_range(48, 66)


func _aturdir(segundos: float) -> void:
	_aturdido = maxf(_aturdido, segundos)
	destello(Color(0.6, 0.8, 1.0))


func _al_recibir() -> void:
	_t_golpe = 0.0
	_aturdido = 0.35
	_preparando = 0.0
	anim("dano")


func _physics_process(delta: float) -> void:
	procesar_estados(delta)
	velocity.y = min(velocity.y + 900 * delta, 420)
	if muneco:
		velocity.x = move_toward(velocity.x, 0, 400 * delta)
		move_and_slide()
		if not cuerpo.is_playing():
			anim("quieto")
		return
	if muerto:
		velocity.x = move_toward(velocity.x, 0, 500 * delta)
		move_and_slide()
		return
	_t_ataque -= delta * lentitud()
	_aturdido -= delta
	if _aturdido > 0:
		velocity.x = move_toward(velocity.x, 0, 400 * delta)
		move_and_slide()
		return
	if _t_golpe > 0.0:
		_t_golpe -= delta
		velocity.x = move_toward(velocity.x, 0, 300 * delta)
		move_and_slide()
		return
	var dx := objetivo.global_position.x - global_position.x if objetivo else 9999.0
	var dy := absf(objetivo.global_position.y - global_position.y) if objetivo else 9999.0
	if _preparando > 0:
		_preparando -= delta
		velocity.x = move_toward(velocity.x, 0, 600 * delta)
		if _preparando <= 0:
			_golpear()
	elif objetivo and not objetivo.muerto and absf(dx) < 170 and dy < 60:
		orientar(int(signf(dx)))
		if absf(dx) < 28 and _t_ataque <= 0:
			_preparando = 0.38 / lentitud()
			anim("guardia")
			destello(Color(1, 0.2, 0.2))
		elif absf(dx) >= 24:
			velocity.x = move_toward(velocity.x, signf(dx) * vel * 1.3 * lentitud(), 500 * delta)
			anim_paso(velocity.x, vel * 1.3)
		else:
			velocity.x = move_toward(velocity.x, 0, 500 * delta)
			anim("quieto")
	else:
		if absf(global_position.x - _origen_x) > 60:
			_patrulla = int(signf(_origen_x - global_position.x))
		orientar(_patrulla)
		velocity.x = move_toward(velocity.x, _patrulla * vel * 0.5 * lentitud(), 400 * delta)
		anim_paso(velocity.x, vel * 1.3)
	move_and_slide()
	if is_on_wall() and _preparando <= 0:
		_patrulla *= -1


func _golpear() -> void:
	_t_ataque = 1.1
	anim("golpe1_1")
	_t_golpe = duracion_anim("golpe1_1")
	velocity.x = mirando * 90
	var rect := Rect2(global_position + Vector2(0 if mirando > 0 else -30, -36), Vector2(30, 32))
	VFX.estallido(mundo, global_position + Vector2(mirando * 20, -24), Color(1, 0.6, 0.5), 6, 60, 0.2, 1.4, 0, false)
	if objetivo and rect.intersects(Rect2(objetivo.global_position + Vector2(-7, -36), Vector2(14, 36))):
		objetivo.herir(9, global_position)


func morir() -> void:
	super.morir()
	collision_layer = 0
	var color: Color = Datos.COLORES.get(ultimo_elemento, Color.WHITE)
	VFX.estallido(mundo, global_position + Vector2(0, -20), color, 20, 150, 0.6, 2.5)
	if ultimo_elemento == "fuego":
		VFX.anim(mundo, "fuego_impacto", global_position + Vector2(0, 2), 14.0, false, 0, -1, 0.9, true, 0.4)
	elif ultimo_elemento == "viento":
		VFX.anim(mundo, "viento_ciclon", global_position + Vector2(0, -20), 18.0, false, 0, -1, 0.8, false, 0.2)
		Magia.hojas(mundo, global_position + Vector2(0, -20), 10)
	else:
		Estilos.muerte(mundo, global_position, ultimo_elemento)
	VFX.sacudir(4.0)
	get_tree().call_group("juego", "enemigo_derrotado", self)
	var tw := create_tween()
	tw.tween_interval(0.7)
	tw.tween_property(self, "modulate:a", 0.0, 0.5)
	tw.tween_callback(queue_free)
