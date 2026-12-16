extends CanvasLayer
## Zona de entrenamiento: probar una habilidad antes de aceptarla. La habilidad se pone en su ranura solo
## mientras dura la prueba (no se guarda ni se pagan puntos); aparecen muñecos que no atacan ni mueren y se
## cuenta el daño. Los bandidos del nivel se apartan durante la prueba.
## PROVISIONAL: la zona se monta donde está el héroe; falta un escenario propio de entrenamiento.

signal terminada(aceptar: bool)

var juego: Node
var receta: Dictionary
var _munecos: Array = []
var _apartados: Array = []
var _info: Label
var _dano_total := 0
var _usos := 0


func _ready() -> void:
	layer = 15
	var tema := UI.tema()
	var barra := PanelContainer.new()
	barra.theme = tema
	barra.position = Vector2(150, 4)
	barra.custom_minimum_size = Vector2(270, 0)
	add_child(barra)
	var v := VBoxContainer.new()
	barra.add_child(v)
	var titulo := UI.etiqueta("Zona de entrenamiento · %s" % receta["nombre"], 8, UI.AMBAR)
	v.add_child(titulo)
	_info = UI.etiqueta("", 7, UI.SUAVE)
	v.add_child(_info)
	var h := HBoxContainer.new()
	v.add_child(h)
	var nat := Habilidades.naturaleza(receta)
	h.add_child(UI.boton("Aceptar (-%d %s)" % [Habilidades.coste_aceptar(receta), Habilidades.punto_de(nat)], func(): terminar(true)))
	h.add_child(UI.boton("Volver a editar", func(): terminar(false)))


func empezar(j: Node, r: Dictionary) -> void:
	juego = j
	receta = r
	var e: String = r["elemento"]
	var ra: String = r["ranura"]
	Datos.respaldo_prueba = {"elemento": e, "ranura": ra, "receta": Datos.tecnica(e, ra)}
	if not Datos.tecnicas.has(e):
		Datos.tecnicas[e] = {}
	Datos.tecnicas[e][ra] = r
	Datos.elemento_activo = e
	for b in juego.get_tree().get_nodes_in_group("enemigos"):
		b.remove_from_group("enemigos")
		b.process_mode = Node.PROCESS_MODE_DISABLED
		b.visible = false
		_apartados.append(b)
	var h: Heroe = juego.heroe
	h.mana = h.mana_max
	h.estamina = h.estamina_max
	for i in 3:
		var m := Enemigo.new()
		m.muneco = true
		m.position = h.position + Vector2(h.mirando * (60 + i * 34), -4)
		m.objetivo = h
		m.mundo = juego
		m.z_index = 1
		juego.add_child(m)
		m.vida_max = 9999
		m.vida = 9999
		m.modulate = Color(0.85, 0.78, 0.6)  # muñeco de paja (provisional: usa el cuerpo de los bandidos)
		_munecos.append(m)
	juego.get_tree().paused = false
	Datos.cambio_estado.emit()


func _process(_delta: float) -> void:
	_dano_total = 0
	for m in _munecos:
		if is_instance_valid(m):
			_dano_total += m.vida_max - m.vida
	var nat := Habilidades.naturaleza(receta)
	_info.text = "Técnica (%s) · Daño hecho: %d · %d %s/uso" % [
		receta["ranura"], _dano_total, Habilidades.coste_uso(receta), "Estamina" if nat == "fisica" else "Maná"]


func dano_total() -> int:
	return _dano_total


func terminar(aceptar: bool) -> void:
	var r := Datos.respaldo_prueba
	if not r.is_empty():
		if r["receta"] == null:
			Datos.tecnicas.get(r["elemento"], {}).erase(r["ranura"])
		else:
			Datos.tecnicas[r["elemento"]][r["ranura"]] = r["receta"]
	Datos.respaldo_prueba = {}
	for m in _munecos:
		if is_instance_valid(m):
			m.queue_free()
	for b in _apartados:
		if is_instance_valid(b):
			b.add_to_group("enemigos")
			b.process_mode = Node.PROCESS_MODE_INHERIT
			b.visible = true
	Magia.quitar_armas(juego.heroe)
	Datos.cambio_estado.emit()
	terminada.emit(aceptar)
	queue_free()
