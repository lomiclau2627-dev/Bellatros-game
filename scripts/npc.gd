class_name Npc
extends Personaje
## Personaje no jugador hecho en el Creador de NPC: mismo cuerpo que el héroe, piel, pelo, ojos y ropa por
## capas, nombre encima y diálogo. Se habla con él pulsando arriba (▲) cerca. Puede quedarse quieto o pasear.

const DIST_HABLAR := 34.0
const NOMBRE_ROL := {"aldeano": "Aldeano", "mercader": "Mercader", "guardia": "Guardia", "sabio": "Sabio",
	"viajero": "Viajero", "herrero": "Herrero", "niño": "Niño"}

var datos: Dictionary
var heroe: Heroe
var _linea := -1  # línea del diálogo que se ve (-1 = callado)
var _origen_x := 0.0
var _destino := 0.0
var _t_espera := 0.0
var _nombre: Label
var _pista: Label
var _globo: PanelContainer
var _texto: Label
var _arma: Node2D


func configurar(n: Dictionary, h: Heroe) -> void:
	datos = n
	heroe = h


func _ready() -> void:
	add_to_group("npcs")
	collision_layer = 0  # no estorba al héroe ni a los bandidos
	collision_mask = 1 | 16
	var forma := CollisionShape2D.new()
	var caps := CapsuleShape2D.new()
	caps.radius = 6
	caps.height = 30
	forma.shape = caps
	forma.position = Vector2(0, -15)
	add_child(forma)
	anims = Secuencias.mezclar(Heroe.ANIMS_HEROE, "res://animaciones/heroe_poses.json")
	crear_cuerpo(load("res://assets/sprites/heroe_poses.png"))
	vestir()
	_origen_x = global_position.x
	_destino = _origen_x
	_t_espera = randf_range(0.5, 2.5)
	orientar(-1 if randf() < 0.5 else 1)
	_etiquetas()


## Aplica piel, ojos, pelo, ropa, arma y las capas de «Mis hojas» del NPC, con las mismas piezas y tintes
## que el héroe (también sirve para rehacerlo si cambian sus datos).
func vestir() -> void:
	var hj: Dictionary = datos.get("hojas", {})
	# cuerpo propio de Mis hojas: sustituye a la hoja base, como en el héroe
	var cuerpo_propio: Texture2D = Datos.textura_hoja("cuerpo") if hj.has("cuerpo") else null
	if cuerpo_propio:
		cuerpo.sprite_frames = _frames_de(cuerpo_propio)
		cuerpo.play("quieto")
	poner_piel(Datos.tonos_npc(datos))
	_mat_destello.set_shader_parameter("usar_piel", cuerpo_propio == null or bool(hj["cuerpo"][1]))
	poner_capa("ojos", load("res://assets/sprites/ojos.png") if datos.get("ojos_on", true) else null, Color.html(datos["ojos"]), Datos.ORDEN_CAPA["ojos"])
	var pelo: Texture2D = null
	if datos["pelo"] != "" and not (hj.has("pelo") and Datos.textura_hoja("pelo")):
		pelo = load("res://assets/sprites/pelos/%s.png" % datos["pelo"])
	poner_capa("pelo", pelo, Color.html(datos["color_pelo"]), Datos.ORDEN_CAPA["pelo"])
	for hueco in Datos.PIEZAS_NPC:
		var r = datos["ropa"].get(hueco)
		var hoja: Texture2D = load("res://assets/sprites/equipo/%s.png" % r[0]) if r else null
		poner_capa("eq_" + hueco, hoja, Color.html(r[1]) if r else Color.WHITE, Datos.ORDEN_CAPA[hueco])
	for c in Datos.CAPAS_HOJA:
		if c[0] == "cuerpo":
			continue
		var tex: Texture2D = Datos.textura_hoja(c[0]) if hj.has(c[0]) else null
		poner_capa("hoja_" + c[0], tex, Color.html(hj[c[0]][0]) if tex else Color.WHITE, c[2], bool(hj[c[0]][1]) if tex else false)
	_poner_arma()


## El arma (la misma forma que las armas de la Forja) a la espalda, cruzada y por detrás del cuerpo.
func _poner_arma() -> void:
	if _arma:
		_arma.queue_free()
		_arma = null
	var a = datos.get("arma")
	if a == null:
		return
	var col := Color.html(a[1])
	_arma = Node2D.new()
	_arma.position = Vector2(-7 * mirando, -26)
	_arma.scale.x = mirando
	_arma.z_index = -1
	var p := Polygon2D.new()
	p.polygon = Magia.forma_arma(a[0])
	p.color = col
	p.rotation = -0.5
	p.scale = Vector2.ONE * 1.15
	var borde := Line2D.new()
	var pts := p.polygon.duplicate()
	pts.append(pts[0])
	borde.points = pts
	borde.width = 1.0
	borde.default_color = col.darkened(0.55)
	p.add_child(borde)
	_arma.add_child(p)
	add_child(_arma)


func _etiquetas() -> void:
	_nombre = UI.etiqueta(datos["nombre"], 6, Color(1, 0.86, 0.55))
	_nombre.theme = UI.tema()
	_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nombre.size = Vector2(90, 10)
	_nombre.position = Vector2(-45, -58)
	_nombre.z_index = 8
	add_child(_nombre)
	_pista = UI.etiqueta("▲ Hablar", 6)
	_pista.theme = UI.tema()
	_pista.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pista.size = Vector2(60, 10)
	_pista.position = Vector2(-30, -67)
	_pista.z_index = 8
	_pista.visible = false
	add_child(_pista)
	_globo = PanelContainer.new()
	_globo.theme = UI.tema()
	_globo.z_index = 9
	_globo.visible = false
	_texto = UI.etiqueta("", 6)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.custom_minimum_size.x = 130
	_globo.add_child(_texto)
	add_child(_globo)


## true si es el NPC más cercano al héroe y está a distancia de hablar.
func _al_alcance() -> bool:
	if heroe == null or heroe.muerto:
		return false
	var d := absf(heroe.global_position.x - global_position.x)
	if d > DIST_HABLAR or absf(heroe.global_position.y - global_position.y) > 30.0:
		return false
	for o in get_tree().get_nodes_in_group("npcs"):
		if o != self and absf(heroe.global_position.x - o.global_position.x) < d:
			return false
	return true


func _physics_process(delta: float) -> void:
	velocity.y = minf(velocity.y + 900 * delta, 420)
	var cerca := _al_alcance()
	if cerca and Input.is_action_just_pressed("arriba") and not Input.is_action_pressed("atacar"):
		hablar()
	if not cerca and _linea >= 0:
		callar()
	_pista.visible = cerca and _linea < 0 and not datos["dialogo"].is_empty()
	if _linea >= 0:
		# mientras habla se para y mira al héroe
		velocity.x = move_toward(velocity.x, 0.0, 600 * delta)
		orientar(int(signf(heroe.global_position.x - global_position.x)))
	elif datos["pasear"]:
		_pasear(delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 600 * delta)
	move_and_slide()
	if _arma:
		_arma.position.x = -7 * mirando
		_arma.scale.x = mirando
	if absf(velocity.x) > 4.0:
		anim_paso(velocity.x, 75.0)
	else:
		anim("quieto")
	_colocar_globo()


## Pasea unos pasos a un lado y otro de su sitio, con pausas.
func _pasear(delta: float) -> void:
	if _t_espera > 0.0:
		_t_espera -= delta
		velocity.x = move_toward(velocity.x, 0.0, 400 * delta)
		if _t_espera <= 0.0:
			# a un lado u otro de su sitio, siempre unos pasos (no se queda arrastrando los pies)
			var lado := -1.0 if global_position.x > _origen_x else 1.0
			if randf() < 0.3:
				lado = -lado
			_destino = _origen_x + lado * randf_range(15.0, 45.0)
		return
	var dx := _destino - global_position.x
	if absf(dx) < 3.0 or is_on_wall():
		_t_espera = randf_range(1.2, 3.0)
		return
	orientar(int(signf(dx)))
	velocity.x = move_toward(velocity.x, signf(dx) * 26.0, 300 * delta)


## Siguiente línea del diálogo; tras la última se calla.
func hablar() -> void:
	if datos["dialogo"].is_empty():
		return
	_linea += 1
	if _linea >= datos["dialogo"].size():
		callar()
		return
	_texto.text = datos["dialogo"][_linea]
	_globo.visible = true
	_globo.reset_size()
	aplastar(Vector2(0.96, 1.04), 0.12)


func callar() -> void:
	_linea = -1
	_globo.visible = false


func hablando() -> bool:
	return _linea >= 0


func _colocar_globo() -> void:
	if not _globo.visible:
		return
	var tam := _globo.get_combined_minimum_size()
	_globo.size = tam
	_globo.position = Vector2(-tam.x / 2.0, -62.0 - tam.y)
