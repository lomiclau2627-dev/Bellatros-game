extends Node
## Estado global de la partida: experiencia elemental, técnicas por ranura y configuración.

signal cambio_estado

const ELEMENTOS := ["fuego", "viento"]
const RANURAS := ["neutro", "lado", "arriba", "abajo"]
const XP_POR_NIVEL := 50
const COSTE_FORJA := 30
const RUTA_GUARDADO := "user://belatross.json"

const COLORES := {
	"fuego": Color(1.0, 0.55, 0.15),
	"viento": Color(0.55, 1.0, 0.8),
}

var xp := {"fuego": 60, "viento": 60}  # la demo empieza con XP para probar la forja
var elemento_activo := "fuego"
var tecnicas := {}  # elemento -> ranura -> receta (Dictionary)
var api_key := ""
var modelo := "claude-opus-5-5"
## Tonos de piel de la personalización: nombre y [luz, media, sombra]. El primero es el diseño original.
const PIELES := [
	["Original", [Color8(245, 245, 251), Color8(200, 200, 206), Color8(150, 150, 156)]],
	["Clara", [Color8(255, 228, 208), Color8(236, 194, 166), Color8(196, 148, 122)]],
	["Trigueña", [Color8(236, 198, 158), Color8(210, 164, 124), Color8(166, 120, 88)]],
	["Morena", [Color8(198, 142, 102), Color8(164, 112, 78), Color8(122, 80, 56)]],
	["Oscura", [Color8(134, 92, 66), Color8(106, 70, 50), Color8(76, 48, 36)]],
]
## Piel de los bandidos: el mismo cuerpo del héroe, pero sombrío.
const PIEL_ENEMIGO := [Color8(156, 118, 140), Color8(122, 86, 110), Color8(88, 58, 82)]
const BONO_AFINIDAD := 1.5

var piel := 0
var afinidad := ""  # elemento que tocó en la ruleta ("" = aún no ha girado)
var sacudida := true
var numeros := true
var tactil := true
var velocidad := 1.0  # ?lento=0.2 en la URL de la web: cámara lenta para revisar efectos


func _ready() -> void:
	_crear_controles()
	_tecnicas_base()
	cargar()


func _tecnicas_base() -> void:
	tecnicas = {
		"fuego": {
			"neutro": Receta.validar({"nombre": "Bola de fuego", "elemento": "fuego", "forma": "proyectil", "ranura": "neutro",
				"potencia": 2, "cantidad": 1, "tamano": 2, "velocidad": 2, "duracion": 1, "efecto": "quemadura", "arma": "ninguna"}),
			"lado": Receta.validar({"nombre": "Estallido ígneo", "elemento": "fuego", "forma": "zona", "ranura": "lado",
				"potencia": 2, "cantidad": 1, "tamano": 1, "velocidad": 2, "duracion": 1, "efecto": "quemadura", "arma": "ninguna"}),
		},
		"viento": {
			"neutro": Receta.validar({"nombre": "Cuchilla de viento", "elemento": "viento", "forma": "proyectil", "ranura": "neutro",
				"potencia": 2, "cantidad": 1, "tamano": 1, "velocidad": 3, "duracion": 1, "efecto": "perforar", "arma": "ninguna"}),
			"lado": Receta.validar({"nombre": "Remolino", "elemento": "viento", "forma": "zona", "ranura": "lado",
				"potencia": 1, "cantidad": 1, "tamano": 2, "velocidad": 2, "duracion": 2, "efecto": "empuje", "arma": "ninguna"}),
		},
	}


func nivel(elemento: String) -> int:
	return 1 + int(xp.get(elemento, 0) / XP_POR_NIVEL)


func ganar_xp(elemento: String, cantidad: int) -> void:
	if elemento == afinidad:
		cantidad = int(round(cantidad * BONO_AFINIDAD))
	xp[elemento] = xp.get(elemento, 0) + cantidad
	cambio_estado.emit()
	guardar()


func tecnica(elemento: String, ranura: String):
	return tecnicas.get(elemento, {}).get(ranura, null)


func puede_forjar(elemento: String) -> bool:
	return xp.get(elemento, 0) >= COSTE_FORJA


func aprender(receta: Dictionary) -> void:
	var e: String = receta["elemento"]
	xp[e] = max(0, xp.get(e, 0) - COSTE_FORJA)
	if not tecnicas.has(e):
		tecnicas[e] = {}
	tecnicas[e][receta["ranura"]] = receta
	cambio_estado.emit()
	guardar()


func cambiar_elemento() -> void:
	var i := ELEMENTOS.find(elemento_activo)
	elemento_activo = ELEMENTOS[(i + 1) % ELEMENTOS.size()]
	cambio_estado.emit()


func guardar() -> void:
	var f := FileAccess.open(RUTA_GUARDADO, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"xp": xp, "tecnicas": tecnicas, "api_key": api_key, "modelo": modelo,
			"piel": piel, "afinidad": afinidad, "sacudida": sacudida, "numeros": numeros, "tactil": tactil}))


func cargar() -> void:
	if not FileAccess.file_exists(RUTA_GUARDADO):
		return
	var f := FileAccess.open(RUTA_GUARDADO, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return
	if d.get("xp") is Dictionary:
		for e in ELEMENTOS:
			xp[e] = int(d["xp"].get(e, xp[e]))
	if d.get("tecnicas") is Dictionary:
		for e in d["tecnicas"]:
			if e in ELEMENTOS and d["tecnicas"][e] is Dictionary:
				for r in d["tecnicas"][e]:
					var rec = Receta.validar(d["tecnicas"][e][r])
					if rec:
						tecnicas[e][r] = rec
	api_key = str(d.get("api_key", ""))
	modelo = str(d.get("modelo", modelo))
	piel = clampi(int(d.get("piel", 0)), 0, PIELES.size() - 1)
	afinidad = str(d.get("afinidad", ""))
	if afinidad != "" and afinidad not in ELEMENTOS:
		afinidad = ""
	if afinidad != "":
		elemento_activo = afinidad
	sacudida = bool(d.get("sacudida", true))
	numeros = bool(d.get("numeros", true))
	tactil = bool(d.get("tactil", true))


func borrar_partida() -> void:
	xp = {"fuego": 60, "viento": 60}
	afinidad = ""
	piel = 0
	elemento_activo = "fuego"
	_tecnicas_base()
	guardar()
	cambio_estado.emit()


func _crear_controles() -> void:
	var mapa := {
		"izquierda": [KEY_A, KEY_LEFT],
		"derecha": [KEY_D, KEY_RIGHT],
		"arriba": [KEY_W, KEY_UP],
		"abajo": [KEY_S, KEY_DOWN],
		"saltar": [KEY_SPACE],
		"atacar": [KEY_J, KEY_Z],
		"tecnica": [KEY_K, KEY_X],
		"elemento": [KEY_L, KEY_C],
		"menu": [KEY_F, KEY_TAB, KEY_M],
	}
	for accion in mapa:
		if not InputMap.has_action(accion):
			InputMap.add_action(accion)
		for tecla in mapa[accion]:
			var ev := InputEventKey.new()
			ev.physical_keycode = tecla
			InputMap.action_add_event(accion, ev)
	var botones := {"saltar": JOY_BUTTON_A, "atacar": JOY_BUTTON_X, "tecnica": JOY_BUTTON_Y, "elemento": JOY_BUTTON_B, "menu": JOY_BUTTON_START}
	for accion in botones:
		var jb := InputEventJoypadButton.new()
		jb.button_index = botones[accion]
		InputMap.action_add_event(accion, jb)
	for par in [["izquierda", JOY_AXIS_LEFT_X, -1.0], ["derecha", JOY_AXIS_LEFT_X, 1.0], ["arriba", JOY_AXIS_LEFT_Y, -1.0], ["abajo", JOY_AXIS_LEFT_Y, 1.0]]:
		var jm := InputEventJoypadMotion.new()
		jm.axis = par[1]
		jm.axis_value = par[2]
		InputMap.action_add_event(par[0], jm)
