class_name Heroe
extends Personaje
## El héroe: movimiento de plataformas, combo de 3 golpes, técnicas por dirección y barra de Maná.

signal cambio_barras
signal efecto_arma(tipo: String, pos: Vector2)  # efectos de las animaciones de arma (sonido, chispas...)

const VEL := 120.0
const ACEL := 900.0
const FRENO := 1100.0
const SALTO := -330.0
const COYOTE := 0.1
const BUFFER := 0.12

var mana := 60.0
var mana_max := 100.0
var estamina := 100.0  # la gastan las habilidades físicas
var estamina_max := 100.0
var _coyote := 0.0
var _buffer := 0.0
var _combo := 0  # golpe del combo en curso (1-3)
var _tipo_combo := 1  # 1 = golpear, 2 = abajo + golpear, 3 = arriba + golpear
var _cola_ataque := 0.0  # golpe pedido durante otro: sale en cuanto se puede encadenar
var _tipo_pedido := 1
var _t_impacto := -1.0  # cuenta atrás hasta el fotograma que golpea
var _dur_golpe := 0.0
var _t_lanzar := -1.0  # cuenta atrás hasta que sale la técnica
var _tec_receta = null
var _tec_ranura := "neutro"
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
var _t_salto := 0.0
var _t_aterrizar := 0.0
var _en_aire := false
var _vy_antes := 0.0
var _paso := -1
var _t_frenar := 0.0
var _t_embestida := 0.0
var _vel_embestida := 0.0
var _t_vida := 0.0
var _t_dano := 0.0  # pose de golpe recibido
var _t_bajar := 0.0  # dejándose caer de una plataforma
var arma_anim := {}  # animación de arma en curso (ArmasAnim.anim_para), {} = golpes sin arma
var _f_arma := -1  # último fotograma de la animación de arma ya procesado
var paradas := 0  # golpes parados con el bloqueo del arma (para pruebas y estadísticas)
var _golpeados_arma: Array = []  # enemigos ya tocados en la ventana de impacto actual

## Animaciones del héroe sobre heroe_poses.png (hoja de poses de Lomi sombreada con la paleta del personaje base).
## Fotogramas en los que el golpe toca: los barridos (120+) y los que ya llevan trazo dibujado.
## Fotograma de cada animación de técnica en el que sale el elemento.
const SALIDA_TECNICA := {"tecnica": 127, "tecnica_arriba": 107, "tecnica_abajo": 103,
	"tec_cortina": 90, "tec_oleada": 1, "tec_embestida": 76}
## Empuje al enemigo por golpe: los dos primeros lo dejan a tiro para encadenar, el remate lo lanza.
const EMPUJE_COMBO := [0.0, 45.0, 60.0, 210.0]
const IMPACTOS := [120, 121, 122, 123, 124, 125, 126, 70, 74, 101]

## Orden de la hoja: 0 estático, 1 agachado, 2 inicio de salto, 3 medio salto, 4 cayendo, 5-9 caminar,
## 10-14 correr, 15-23 puñetazos, 24-30 patadas, 31-36 guardias, 37-40 golpe recibido y caída, 41-46 técnicas.
const ANIMS_HEROE := {
	"quieto": [[0], 1.0, true],
	"agachado": [[1], 1.0, false],
	"salto_inicio": [[2], 1.0, false],
	"subir": [[3], 1.0, false],
	"caer": [[4], 1.0, false],
	# caminar y correr usan los 6 pasos de la primera hoja (fotogramas 48+), que tiene el ciclo más completo
	"caminar": [[48, 49, 50, 51, 52, 53], 10.0, true],
	"correr": [[54, 55, 56, 57, 58, 59], 15.0, true],
	"frenar": [[1], 1.0, false],
	# combos (tools/golpes_fluidos.py): golpeN_M = combo N, golpe M. Anticipación, barrido, impacto y recuperación.
	"golpe1_1": [[98, 98, 120, 60, 60, 60, 98, 98], 24.0, false],
	"golpe1_2": [[61, 61, 61, 121, 62, 62, 62, 62, 59, 59], 24.0, false],
	"golpe1_3": [[59, 59, 59, 59, 122, 63, 63, 63, 63, 63, 63, 98, 98], 24.0, false],
	"golpe2_1": [[78, 78, 70, 70, 70, 70, 78, 78], 24.0, false],
	"golpe2_2": [[72, 72, 71, 71, 124, 79, 123, 80, 80, 80, 80, 77, 77], 24.0, false],
	"golpe2_3": [[78, 78, 78, 74, 74, 73, 73, 73, 73, 77, 77], 24.0, false],
	"golpe3_1": [[98, 98, 99, 99, 99, 126, 100, 100, 100, 100, 98], 24.0, false],
	"golpe3_2": [[98, 125, 89, 89, 89, 89, 98, 98], 24.0, false],
	"golpe3_3": [[98, 98, 101, 101, 101, 101, 102, 102, 102, 103, 103, 103, 103], 24.0, false],
	"tecnica": [[81, 81, 81, 82, 82, 82, 85, 85, 127, 104, 104, 104, 104, 104, 104, 98, 98], 24.0, false],
	"tecnica_arriba": [[81, 81, 81, 114, 114, 110, 110, 108, 108, 107, 107, 107, 107, 107, 98, 98], 24.0, false],
	"tecnica_abajo": [[81, 81, 81, 83, 83, 88, 88, 103, 103, 103, 103, 103, 103, 1, 1], 24.0, false],
	# técnicas por dirección: de la postura neutra a brazos en alto / agachado / lanzado hacia delante
	"tec_cortina": [[0, 1, 1, 1, 92, 92, 92, 90, 90, 90, 90, 90, 90, 90, 98, 98], 24.0, false],
	"tec_oleada": [[0, 0, 92, 92, 92, 1, 1, 1, 1, 1, 1, 1, 1, 1, 98, 98], 24.0, false],
	"tec_embestida": [[81, 81, 81, 58, 58, 59, 76, 76, 76, 76, 76, 76, 63, 63, 63, 98], 24.0, false],
	"carga": [[31], 1.0, false],
	"guardia": [[35], 1.0, false],
	"dano": [[37], 1.0, false],
	"morir": [[37, 39, 38, 40], 8.0, false],
}


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 16  # 16: plataformas
	var forma := CollisionShape2D.new()
	var caps := CapsuleShape2D.new()
	caps.radius = 6
	caps.height = 30
	forma.shape = caps
	forma.position = Vector2(0, -15)
	add_child(forma)
	# las secuencias del Editor de sprites (animaciones/heroe_poses.json) sustituyen a las de la tabla
	anims = Secuencias.mezclar(ANIMS_HEROE, "res://animaciones/heroe_poses.json")
	anims.merge(ArmasAnim.tabla_cuerpo())  # cuerpo de las animaciones de arma (celdas de la misma hoja)
	crear_cuerpo(load("res://assets/sprites/heroe_poses.png"))
	armas = preload("res://scripts/orbita_armas.gd").new()
	armas.position = Vector2(0, -26)
	armas.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF  # giran en _process
	add_child(armas)
	_luz_personaje()
	Datos.cambio_estado.connect(_actualizar_aura)
	_actualizar_aura()
	Datos.cambio_estado.connect(aplicar_atributos)
	Datos.subio_nivel.connect(_subir_nivel)
	aplicar_atributos()
	vida = vida_max
	mana = minf(mana, mana_max)


## Vida y maná máximos según nivel y atributos (Vigor y Espíritu).
func aplicar_atributos() -> void:
	var antes := vida_max
	vida_max = Datos.vida_max_pj()
	if vida_max > antes:
		vida += vida_max - antes
	vida = mini(vida, vida_max)
	mana_max = Datos.mana_max_pj()
	mana = minf(mana, mana_max)
	estamina_max = 100.0 * Datos.nucleos.bono("estamina")
	estamina = minf(estamina, estamina_max)
	cambio_barras.emit()


func _subir_nivel(n: int) -> void:
	aplicar_atributos()
	vida = vida_max
	mana = mana_max
	estela(Color(1, 0.85, 0.4))
	VFX.estallido(get_parent(), global_position + Vector2(0, -24), Color(1, 0.88, 0.45), 26, 110)
	get_tree().call_group("hud", "aviso", "¡Nivel %d!  +%d puntos (Menú > Inventario)" % [n, Datos.PUNTOS_POR_NIVEL])
	cambio_barras.emit()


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
	mana = min(mana_max, mana + 7.0 * Datos.regen_mana() * delta)
	estamina = min(estamina_max, estamina + 14.0 * delta)
	cambio_barras.emit()
	_invulnerable -= delta
	_t_ataque -= delta
	_t_combo -= delta
	_t_tecnica -= delta
	_t_salto -= delta
	_t_aterrizar -= delta
	_t_frenar -= delta
	_t_embestida -= delta
	_t_vida += delta
	_t_dano -= delta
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
	# abajo + salto encima de una plataforma: se deja caer a través de ella
	_t_bajar -= delta
	if _buffer > 0 and is_on_floor() and Input.is_action_pressed("abajo") and _sobre_plataforma():
		_buffer = 0
		_coyote = 0
		_t_bajar = 0.25
		set_collision_mask_value(5, false)
		position.y += 2
	if _t_bajar <= 0.0 and not get_collision_mask_value(5):
		set_collision_mask_value(5, true)
	if _buffer > 0 and _coyote > 0:
		velocity.y = SALTO
		_buffer = 0
		_coyote = 0
		VFX.estallido(mundo, global_position, Color(0.92, 0.95, 1.0), 8, 60, 0.3, 1.5, 0, false)
		_t_salto = 0.09
		aplastar(Vector2(0.82, 1.18))
	if not Input.is_action_pressed("saltar") and velocity.y < -120:
		velocity.y = -120
	velocity.y = min(velocity.y + 900 * delta, 420)

	# agacharse: abajo en el suelo sin moverse
	var agachado := is_on_floor() and not atacando and not bloqueado and Input.is_action_pressed("abajo")
	if agachado:
		dir = 0
	# derrape al cambiar de sentido corriendo
	if is_on_floor() and not atacando and dir != 0 and signf(velocity.x) == -dir and absf(velocity.x) > 70.0:
		if _t_frenar <= -0.15:
			VFX.estallido(mundo, global_position + Vector2(-dir * 6, 0), Color(0.92, 0.95, 1.0), 6, 50, 0.3, 1.4, 0, false)
		_t_frenar = 0.1
	var objetivo := dir * VEL * Datos.nucleos.bono("velocidad") * (0.35 if atacando and is_on_floor() else 1.0)
	velocity.x = move_toward(velocity.x, objetivo, (ACEL if dir != 0 else FRENO) * delta)
	if not atacando:
		orientar(dir)
	_procesar_arma()

	if not bloqueado and Input.is_action_just_pressed("bloquear") and _puede_encadenar():
		bloquear()
	if not bloqueado:
		if Input.is_action_just_pressed("atacar"):
			_cola_ataque = 0.3
			_tipo_pedido = _tipo_pulsado()
	_cola_ataque -= delta
	if _cola_ataque > 0.0 and _puede_encadenar():
		_cola_ataque = 0.0
		_atacar(_tipo_pedido)
	if _t_lanzar > 0.0:
		_t_lanzar -= delta
		if _t_lanzar <= 0.0:
			_soltar_tecnica()
	if _t_impacto > 0.0:
		_t_impacto -= delta
		if _t_impacto <= 0.0:
			_impacto()
	if not bloqueado:
		if Input.is_action_just_pressed("tecnica"):
			_tecnica()
		if Input.is_action_just_pressed("elemento"):
			Datos.cambiar_elemento()
			VFX.estallido(mundo, global_position + Vector2(0, -24), Datos.COLORES[Datos.elemento_activo], 12, 90)
			if Datos.elemento_activo == "fuego":
				VFX.anim(mundo, "fuego_vortice", global_position + Vector2(0, -24), 16.0, false, 0, -1, 1.2, false, 0.5)
			elif Datos.elemento_activo == "viento":
				VFX.anim(mundo, "viento_rafaga", global_position + Vector2(0, -6), 20.0, false, 0, -1, 1.0)
			else:
				Estilos.cambio(mundo, global_position + Vector2(0, -24), Datos.elemento_activo)
			get_tree().call_group("hud", "aviso", Datos.nombre(Datos.elemento_activo))

	if _t_embestida > 0.0:
		velocity = Vector2(mirando * _vel_embestida, 0.0)
		_invulnerable = maxf(_invulnerable, 0.05)
		if fmod(_t_embestida, 0.06) < delta:
			estela(Datos.COLORES[Datos.elemento_activo], 0.18)
	_vy_antes = velocity.y
	move_and_slide()
	_aterrizaje()
	_animar(dir, agachado)


func _sobre_plataforma() -> bool:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y < -0.5 and c.get_collider() is Node and c.get_collider().is_in_group("plataformas"):
			return true
	return false


func _aterrizaje() -> void:
	if is_on_floor() and _en_aire:
		if _vy_antes > 160.0:
			_t_aterrizar = 0.08
			var fuerza := clampf(_vy_antes / 420.0, 0.3, 1.0)
			aplastar(Vector2(1.0 + 0.22 * fuerza, 1.0 - 0.2 * fuerza), 0.16)
			VFX.estallido(mundo, global_position, Color(0.92, 0.95, 1.0), int(4 + 6 * fuerza), 70, 0.3, 1.4, 0, false)
	_en_aire = not is_on_floor()


func _animar(dir: int, agachado: bool) -> void:
	if _t_ataque > 0.0 or _t_tecnica > 0.0:
		return
	if _t_dano > 0.0:
		anim("dano")
	elif not is_on_floor():
		if _t_salto > 0.0:
			anim("salto_inicio")
		elif velocity.y < 60.0:
			anim("subir")
		else:
			anim("caer")
	elif _t_aterrizar > 0.0 or agachado:
		anim("agachado")
	elif _t_frenar > 0.0:
		anim("frenar")
	elif dir != 0 and absf(velocity.x) > 4.0:  # empujando una pared se queda quieto, no camina en el sitio
		anim_paso(velocity.x, VEL)
		# polvo en cada pisada (inicio y mitad del ciclo)
		var mitad := cuerpo.sprite_frames.get_frame_count("correr") / 2
		if cuerpo.animation == "correr" and cuerpo.frame != _paso and cuerpo.frame in [0, mitad]:
			VFX.estallido(mundo, global_position + Vector2(-mirando * 4, 0), Color(0.92, 0.95, 1.0), 3, 30, 0.25, 1.2, 0, false)
		_paso = cuerpo.frame
	elif arma_id != "" and not ArmasAnim.anim_para(arma_id, "guardia").is_empty():
		# con arma equipada, la guardia del arma (en bucle) en vez del quieto
		anim(ArmasAnim.anim_para(arma_id, "guardia")["anim"])
	else:
		anim("quieto")
		# respiración: el pecho sube y baja muy poco
		if cuerpo.scale.x == 1.0:
			cuerpo.scale.y = 1.0 + 0.018 * sin(_t_vida * 2.6)


## Combo según la dirección: abajo = combo 2 (patadas), arriba = combo 3, si no combo 1 (puñetazos).
func _tipo_pulsado() -> int:
	if Input.is_action_pressed("abajo"):
		return 2
	if Input.is_action_pressed("arriba"):
		return 3
	return 1


## Se puede lanzar el siguiente golpe cuando el actual ya ha tocado y entra en su recuperación.
func _puede_encadenar() -> bool:
	if _t_tecnica > 0.0 or _t_embestida > 0.0:
		return false
	if _t_ataque <= 0.0:
		return true
	if _atacando_con_arma():
		return cuerpo.frame >= int(arma_anim.get("cancelable_desde", 999))
	if _t_impacto > 0.0:
		return false
	# el remate (3.er golpe) se deja ver casi entero antes de volver a empezar
	return _t_ataque <= _dur_golpe * (0.2 if _combo == 3 else 0.45)


## Segundos desde que empieza la animación hasta su fotograma de impacto.
func _tiempo_impacto(nombre: String) -> float:
	if not anims.has(nombre):
		return 0.08
	var fotos: Array = anims[nombre][0]
	var fps: float = anims[nombre][1]
	for i in fotos.size():
		if int(fotos[i]) in IMPACTOS:
			return i / fps
	for i in fotos.size():
		if fotos[i] != fotos[0]:
			return i / fps
	return fotos.size() * 0.35 / fps


func _atacar(tipo: int) -> void:
	if arma_id != "":
		var a := ArmasAnim.anim_para(arma_id, "ataque_%d" % tipo)
		if a.is_empty():
			a = ArmasAnim.anim_para(arma_id, "ataque_1")
		if not a.is_empty():
			_atacar_arma(a)
			return
	arma_anim = {}
	if tipo != _tipo_combo or _t_combo <= 0.0 or _combo >= 3:
		_combo = 1
	else:
		_combo += 1
	_tipo_combo = tipo
	# entre golpe y golpe se puede girar
	if not bloqueado:
		orientar(int(Input.is_action_pressed("derecha")) - int(Input.is_action_pressed("izquierda")))
	var nombre := "golpe%d_%d" % [tipo, _combo]
	if not cuerpo.sprite_frames.has_animation(nombre):
		nombre = "golpe1_%d" % _combo
	# el golpe dura lo que su animación (Editor de sprites) para que se vea entera
	_dur_golpe = maxf(0.2, duracion_anim(nombre))
	_t_ataque = _dur_golpe
	_t_combo = _t_ataque + 0.35
	_t_impacto = maxf(_tiempo_impacto(nombre), 0.001)
	anim(nombre, true)
	# anticipación: se encoge un poco antes de soltar el golpe
	aplastar(Vector2(0.94, 1.05), maxf(_t_impacto, 0.06))


## Bloqueo con el arma (animación «bloqueo» de su familia). Su ventana de impacto es la de parada.
func bloquear() -> bool:
	if arma_id == "":
		return false
	var a := ArmasAnim.anim_para(arma_id, "bloqueo")
	if a.is_empty():
		return false
	_atacar_arma(a)
	return true


func esta_bloqueando() -> bool:
	return _atacando_con_arma() and arma_anim.get("accion") == "bloqueo"


## En la ventana de parada, un golpe que llega de frente no hace daño.
func para_golpe(desde: Vector2) -> bool:
	if not esta_bloqueando() or not (cuerpo.frame in arma_anim.get("impacto", [])):
		return false
	var lado := signf(desde.x - global_position.x)
	return lado == 0.0 or int(lado) == mirando


func _atacando_con_arma() -> bool:
	return not arma_anim.is_empty() and _t_ataque > 0.0 and cuerpo.animation == arma_anim["anim"]


## Ataque con arma: la animación de su familia (corte horizontal...). Daño en su ventana de impacto,
## desplazamiento real por fotograma y efectos sincronizados con el fotograma.
func _atacar_arma(a: Dictionary) -> void:
	if not bloqueado:
		orientar(int(Input.is_action_pressed("derecha")) - int(Input.is_action_pressed("izquierda")))
	arma_anim = a
	_combo = 1
	_t_impacto = -1.0
	_f_arma = -1
	_golpeados_arma = []
	anim(a["anim"], true)
	_dur_golpe = maxf(0.2, duracion_anim(a["anim"]))
	_t_ataque = _dur_golpe
	_t_combo = _t_ataque + 0.35
	_procesar_arma()


## Cada fotograma nuevo de la animación de arma: desplazamiento real, efectos y ventana de impacto.
func _procesar_arma() -> void:
	if not _atacando_con_arma():
		return
	var f := cuerpo.frame
	# el desplazamiento real (no el del dibujo): px por fotograma convertidos en velocidad
	var dx := ArmasAnim.desplazamiento(arma_anim, f)
	if dx != 0.0 and is_on_floor():
		velocity.x = mirando * dx * float(arma_anim["fps"])
	if f == _f_arma:
		return
	_f_arma = f
	for e in arma_anim.get("efectos", []):
		if int(e.get("f", -1)) == f:
			_efecto_arma(str(e.get("tipo", "")))
	if f in arma_anim.get("impacto", []) and not esta_bloqueando():
		_impacto_arma(f)


func _efecto_arma(tipo: String) -> void:
	var hb := ArmasAnim.hitbox(arma_anim, arma_anim["impacto"][0], mirando)
	var pos := global_position + (hb.get_center() if hb.size != Vector2.ZERO else Vector2(mirando * 24, -30))
	if tipo == "chispas_acero":
		VFX.estallido(mundo, pos + Vector2(mirando * hb.size.x * 0.4, 0), Color(1.0, 0.95, 0.8), 6, 110, 0.22, 1.3)
	efecto_arma.emit(tipo, pos)


func _impacto_arma(f: int) -> void:
	var hb := ArmasAnim.hitbox(arma_anim, f, mirando)
	if hb.size == Vector2.ZERO:
		return
	var primero: bool = f == int(arma_anim["impacto"][0])
	if primero:
		aplastar(Vector2(1.08, 0.95), 0.1)
	var elem := Datos.elemento_activo
	var color: Color = Datos.COLORES[elem]
	var ar := ArmasAnim.arma(arma_id)
	var dano := int(round(float(ar.get("dano_base", 9)) * float(arma_anim.get("dano_mult", 1.0)) * Datos.mult_fuerza()))
	if randf() < Datos.prob_critico():
		dano = int(round(dano * 1.5))
	var rect := Rect2(global_position + hb.position, hb.size)
	var n := Magia.danar_en(mundo, rect, dano, global_position, float(arma_anim.get("empuje", 60)), color, "ninguno", elem, _golpeados_arma)
	if n > 0:
		VFX.pausa_golpe(0.05)
		VFX.sacudir(2.0)
		mana = min(mana_max, mana + 2.0 * n)


## El fotograma que golpea: daño, trazo del elemento, empuje y peso del golpe.
func _impacto() -> void:
	var tipo := _tipo_combo
	if _combo == 3:
		estela(Datos.COLORES[Datos.elemento_activo])
		aplastar(Vector2(1.14, 0.9), 0.14)
	else:
		aplastar(Vector2(1.08, 0.95), 0.1)
	var elem := Datos.elemento_activo
	var color: Color = Datos.COLORES[elem]
	var dano := 6 + _combo * 2
	var alcance := 26.0 + (6.0 if _combo == 3 else 0.0)
	var efecto := "ninguno"
	if arma_receta != null:
		dano += 3 + arma_receta["potencia"] * 2
		dano = int(round(dano * Datos.multiplicador(arma_receta["elemento"])))
		alcance += 10.0 + arma_receta["tamano"] * 4.0
		efecto = arma_receta["efecto"]
		color = Datos.COLORES[arma_receta["elemento"]]
		Magia.tajo_arma(self, _combo)
	# atributos: con arma cuenta la Fuerza; el combo de magia sin arma, el Poder. La Agilidad da críticos.
	if arma_receta != null:
		dano = int(round(dano * Datos.mult_fuerza()))
	else:
		dano = int(round(dano * Datos.mult_poder()))
	if randf() < Datos.prob_critico():
		dano = int(round(dano * 1.5))
	# zona del golpe: las patadas de abajo barren a ras de suelo y las de arriba suben
	var y := -38.0
	var alto := 34.0
	if tipo == 2 and _combo == 1:
		y = -22.0
		alto = 22.0
		alcance += 4.0
	elif tipo == 3:
		y = -52.0
		alto = 48.0
	var rect := Rect2(global_position + Vector2(0 if mirando > 0 else -alcance, y), Vector2(alcance, alto))
	var golpeados := Magia.danar_en(mundo, rect, dano, global_position, EMPUJE_COMBO[_combo], color, efecto, elem)
	var punto := global_position + Vector2(mirando * 22, y + alto * 0.45)
	VFX.estallido(mundo, punto, color, 4 + _combo * 2, 80, 0.25, 1.6)
	if arma_receta == null:
		# combo de magia: cada golpe suelta un trazo del elemento activo
		var p := punto + Vector2(-mirando * 2, (_combo - 2) * 4)
		var t: AnimatedSprite2D
		if elem == "fuego":
			t = VFX.anim(mundo, "fuego_chorro", p, 28.0, false, 0, -1, 0.7 + _combo * 0.15, false, 0.35)
		elif elem == "viento":
			t = VFX.anim(mundo, "viento_corte", p, 26.0, false, 0, -1, 0.5 + _combo * 0.12)
		else:
			t = Estilos.trazo_de(mundo, elem, p, mirando, _combo, 0.8 + _combo * 0.12)
		if t:
			t.flip_h = mirando < 0
			var giro: float = [0.0, -0.25, 0.25, 0.0][_combo]
			if tipo == 3:
				giro = -0.6
			elif tipo == 2 and _combo == 1:
				giro = 0.0
			t.rotation = giro * mirando
	if golpeados > 0:
		VFX.pausa_golpe(0.05 if _combo < 3 else 0.09)
		VFX.sacudir(1.5 + _combo)
		mana = min(mana_max, mana + 2.0 * golpeados)
	# el cuerpo acompaña al golpe: pasito en los primeros y embestida en el remate
	velocity.x += mirando * (140.0 if _combo == 3 and tipo == 1 else 50.0)
	if tipo == 3 and _combo == 3 and is_on_floor():
		velocity.y = -150.0  # rodillazo con saltito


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
		get_tree().call_group("hud", "aviso", "Ranura %s vacía: crea una técnica en Menú > Meditar" % ranura)
		return
	var coste := Habilidades.coste_uso(receta)
	var fisica := Habilidades.naturaleza(receta) == "fisica"
	if (estamina if fisica else mana) < coste:
		get_tree().call_group("hud", "aviso", "Te falta %s (%d)" % ["Estamina" if fisica else "Maná", coste])
		return
	if Input.is_action_pressed("izquierda"):
		orientar(-1)
	elif Input.is_action_pressed("derecha"):
		orientar(1)
	if fisica:
		estamina -= coste
	else:
		mana -= coste
	# una técnica corta el golpe en curso
	_t_impacto = -1.0
	_t_ataque = 0.0
	_cola_ataque = 0.0
	_t_tecnica = 0.35
	match receta["forma"]:
		"cortina":
			anim("tec_cortina", true)
			_t_tecnica = 0.55
		"oleada":
			anim("tec_oleada", true)
			_t_tecnica = 0.45
			aplastar(Vector2(1.1, 0.9), 0.12)
		"embestida":
			anim("tec_embestida", true)
		_:
			match ranura:
				"arriba":
					anim("tecnica_arriba", true)
				"abajo":
					anim("tecnica_abajo", true)
				_:
					anim("tecnica", true)
	_t_tecnica = maxf(_t_tecnica, duracion_anim(cuerpo.animation))
	# el elemento sale en el fotograma de salida de la animación, no al pulsar
	_tec_receta = receta
	_tec_ranura = ranura
	_t_lanzar = maxf(_tiempo_salida(String(cuerpo.animation)), 0.001)
	aplastar(Vector2(0.95, 1.05), _t_lanzar)


## Segundos hasta el fotograma en que sale la técnica (Heroe.SALIDA_TECNICA); si no está, a un tercio.
func _tiempo_salida(nombre: String) -> float:
	if not anims.has(nombre):
		return 0.1
	var fotos: Array = anims[nombre][0]
	var fps: float = anims[nombre][1]
	var salida: int = SALIDA_TECNICA.get(nombre, -1)
	for i in fotos.size():
		if int(fotos[i]) == salida:
			return i / fps
	return fotos.size() / 3.0 / fps


func _soltar_tecnica() -> void:
	if muerto or _tec_receta == null:
		return
	var receta = _tec_receta
	_tec_receta = null
	estela(Datos.COLORES[receta["elemento"]])
	aplastar(Vector2(1.1, 0.93), 0.12)
	Magia.lanzar(self, receta, _tec_ranura)


func embestir(duracion: float, velocidad: float) -> void:
	_t_embestida = duracion
	_vel_embestida = velocidad
	_t_tecnica = maxf(_t_tecnica, duracion + 0.08)


## Al volver a levantarse tras caer: un momento intocable para no morir otra vez nada más aparecer.
func levantarse() -> void:
	_invulnerable = 1.5
	quemadura = 0.0
	congelado = 0.0
	_t_ataque = 0.0
	_t_tecnica = 0.0
	_t_embestida = 0.0
	_t_lanzar = -1.0
	_tec_receta = null
	anim("quieto", true)
	var tw := cuerpo.create_tween().set_loops(6)
	tw.tween_property(cuerpo, "modulate:a", 0.35, 0.12)
	tw.tween_property(cuerpo, "modulate:a", 1.0, 0.12)


func _al_recibir() -> void:
	_invulnerable = 0.6
	_t_dano = 0.35
	VFX.sacudir(4.0)


func herir(dano: int, desde: Vector2) -> void:
	if _invulnerable > 0 or muerto:
		return
	if para_golpe(desde):
		paradas += 1
		_invulnerable = 0.15
		VFX.estallido(mundo, global_position + Vector2(mirando * 14, -26), Color(1.0, 0.95, 0.8), 8, 120, 0.22, 1.3)
		VFX.sacudir(1.5)
		efecto_arma.emit("parada", global_position + Vector2(mirando * 14, -26))
		return
	# la Defensa de la ropa reduce el daño
	dano = maxi(1, int(round(dano * Datos.factor_defensa())))
	recibir(dano, desde, 150.0, Color(1, 0.3, 0.3))
	cambio_barras.emit()
