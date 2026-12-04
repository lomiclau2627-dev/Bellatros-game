class_name Heroe
extends Personaje
## El héroe: movimiento de plataformas, combo de 3 golpes, técnicas por dirección y barra de Maná.

signal cambio_barras

const VEL := 120.0
const ACEL := 900.0
const FRENO := 1100.0
const SALTO := -330.0
const COYOTE := 0.1
const BUFFER := 0.12

var mana := 60.0
var mana_max := 100.0
var _coyote := 0.0
var _buffer := 0.0
var _combo := 0
var _t_ataque := 0.0
var _t_combo := 0.0
var _t_tecnica := 0.0
var _invulnerable := 0.0
var _aura: CPUParticles2D
var armas: Node2D  # armas conjuradas activas (las gestiona Magia)
var arma_receta = null
var arma_tiempo := 0.0
var mundo: Node2D
var bloqueado := false


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var forma := CollisionShape2D.new()
	var caps := CapsuleShape2D.new()
	caps.radius = 6
	caps.height = 30
	forma.shape = caps
	forma.position = Vector2(0, -15)
	add_child(forma)
	crear_cuerpo(load("res://assets/sprites/cuerpo_base.png"))
	armas = preload("res://scripts/orbita_armas.gd").new()
	armas.position = Vector2(0, -26)
	add_child(armas)
	_luz_personaje()
	Datos.cambio_estado.connect(_actualizar_aura)
	_actualizar_aura()


func _luz_personaje() -> void:
	var l := VFX.luz(self, Color(1, 0.85, 0.7), 0.55, 3.0)
	l.position = Vector2(0, -24)


func _actualizar_aura() -> void:
	if _aura:
		_aura.queue_free()
	_aura = VFX.emisor(self, Datos.elemento_activo, 0.35)
	_aura.position = Vector2(0, -6)
	_aura.amount = 8
	cambio_barras.emit()


func _physics_process(delta: float) -> void:
	procesar_estados(delta)
	if muerto:
		velocity.y += 900 * delta
		velocity.x = move_toward(velocity.x, 0, FRENO * delta)
		move_and_slide()
		return
	mana = min(mana_max, mana + 7.0 * delta)
	cambio_barras.emit()
	_invulnerable -= delta
	_t_ataque -= delta
	_t_combo -= delta
	_t_tecnica -= delta
	if arma_receta != null:
		arma_tiempo -= delta
		if arma_tiempo <= 0:
			Magia.quitar_armas(self)

	var dir := 0
	if not bloqueado:
		dir = int(Input.is_action_pressed("derecha")) - int(Input.is_action_pressed("izquierda"))
	var atacando := _t_ataque > 0.0 or _t_tecnica > 0.0

	if is_on_floor():
		_coyote = COYOTE
	else:
		_coyote -= delta
	if not bloqueado and Input.is_action_just_pressed("saltar"):
		_buffer = BUFFER
	else:
		_buffer -= delta
	if _buffer > 0 and _coyote > 0:
		velocity.y = SALTO
		_buffer = 0
		_coyote = 0
		VFX.estallido(mundo, global_position, Color(0.9, 0.95, 0.8), 8, 60, 0.3, 1.5, 0, false)
	if not Input.is_action_pressed("saltar") and velocity.y < -120:
		velocity.y = -120
	velocity.y = min(velocity.y + 900 * delta, 420)

	var objetivo := dir * VEL * (0.35 if atacando and is_on_floor() else 1.0)
	velocity.x = move_toward(velocity.x, objetivo, (ACEL if dir != 0 else FRENO) * delta)
	if not atacando:
		orientar(dir)

	if not bloqueado:
		if Input.is_action_just_pressed("atacar"):
			_atacar()
		if Input.is_action_just_pressed("tecnica"):
			_tecnica()
		if Input.is_action_just_pressed("elemento"):
			Datos.cambiar_elemento()
			VFX.estallido(mundo, global_position + Vector2(0, -24), Datos.COLORES[Datos.elemento_activo], 12, 90)
			if Datos.elemento_activo == "fuego":
				VFX.anim(mundo, "fuego_vortice", global_position + Vector2(0, -24), 16.0, false, 0, -1, 1.2, false, 0.5)
			else:
				VFX.anim(mundo, "viento_rafaga", global_position + Vector2(0, -6), 20.0, false, 0, -1, 1.0)

	move_and_slide()
	_animar(dir)


func _animar(dir: int) -> void:
	if _t_ataque > 0.0 or _t_tecnica > 0.0:
		return
	if _invulnerable > 0.25:
		anim("dano")
	elif not is_on_floor():
		anim("saltar" if velocity.y < 0 else "caer")
	elif dir != 0:
		anim("correr")
	else:
		anim("quieto")


func _atacar() -> void:
	if _t_ataque > 0.08:
		return
	_combo = (_combo % 3) + 1 if _t_combo > 0 else 1
	_t_combo = 0.55
	_t_ataque = 0.26 if _combo < 3 else 0.36
	anim("golpe%d" % _combo)
	var elem := Datos.elemento_activo
	var color: Color = Datos.COLORES[elem]
	var dano := 6 + _combo * 2
	var alcance := 26.0
	var efecto := "ninguno"
	if arma_receta != null:
		dano += 3 + arma_receta["potencia"] * 2
		alcance += 10.0 + arma_receta["tamano"] * 4.0
		efecto = arma_receta["efecto"]
		color = Datos.COLORES[arma_receta["elemento"]]
		Magia.tajo_arma(self, _combo)
	var rect := Rect2(global_position + Vector2(0 if mirando > 0 else -alcance, -38), Vector2(alcance, 34))
	var golpeados := Magia.danar_en(mundo, rect, dano, global_position, 90.0 + _combo * 40.0, color, efecto, elem)
	VFX.estallido(mundo, global_position + Vector2(mirando * 22, -24), color, 4 + _combo * 2, 80, 0.25, 1.6)
	if arma_receta == null:
		# combo de magia: cada golpe suelta un trazo del elemento activo
		var p := global_position + Vector2(mirando * 20, -24 + (_combo - 2) * 4)
		var t: AnimatedSprite2D
		if elem == "fuego":
			t = VFX.anim(mundo, "fuego_chorro", p, 28.0, false, 0, -1, 0.7 + _combo * 0.15, false, 0.35)
		else:
			t = VFX.anim(mundo, "viento_corte", p, 26.0, false, 0, -1, 0.5 + _combo * 0.12)
		t.flip_h = mirando < 0
		t.rotation = [0.0, -0.25, 0.25, 0.0][_combo] * mirando
	if golpeados > 0:
		VFX.pausa_golpe(0.05 if _combo < 3 else 0.09)
		VFX.sacudir(1.5 + _combo)
		mana = min(mana_max, mana + 2.0 * golpeados)
	velocity.x += mirando * 40.0


func _ranura_pulsada() -> String:
	if Input.is_action_pressed("arriba"):
		return "arriba"
	if Input.is_action_pressed("abajo"):
		return "abajo"
	if Input.is_action_pressed("izquierda") or Input.is_action_pressed("derecha"):
		return "lado"
	return "neutro"


func _tecnica() -> void:
	if _t_tecnica > 0:
		return
	var ranura := _ranura_pulsada()
	var elem := Datos.elemento_activo
	var receta = Datos.tecnica(elem, ranura)
	if receta == null:
		get_tree().call_group("hud", "aviso", "Ranura %s vacía: crea una técnica en la Forja (F)" % ranura)
		return
	var coste := Receta.coste_mana(receta)
	if mana < coste:
		get_tree().call_group("hud", "aviso", "Te falta Maná (%d)" % coste)
		return
	if Input.is_action_pressed("izquierda"):
		orientar(-1)
	elif Input.is_action_pressed("derecha"):
		orientar(1)
	mana -= coste
	_t_tecnica = 0.35
	match ranura:
		"arriba":
			anim("tecnica_arriba")
		"abajo":
			anim("tecnica_abajo")
		_:
			anim("tecnica")
	Magia.lanzar(self, receta, ranura)


func _al_recibir() -> void:
	_invulnerable = 0.6
	VFX.sacudir(4.0)


func herir(dano: int, desde: Vector2) -> void:
	if _invulnerable > 0 or muerto:
		return
	recibir(dano, desde, 150.0, Color(1, 0.3, 0.3))
	cambio_barras.emit()
