class_name ProveedorIA
extends Node
## Interfaz con el proveedor de IA de la Iluminación. Intercambiable: hoy hay dos (Claude por la API de
## Anthropic y el intérprete local sin IA). Para añadir otro modelo o proveedor basta con otra rama en
## _pedir_remoto() que devuelva el mismo diccionario. La IA SOLO devuelve una configuración (JSON con
## nombres de piezas y números), que después valida Habilidades.validar(); nunca código.
##
## Requisitos para la IA real: una clave de la API de Anthropic (Menú > Ajustes) y conexión a internet.
## Sin clave se usa el intérprete local (PROVISIONAL: entiende palabras clave, no ideas complejas).

signal respondio(bruta: Dictionary, origen: String, aviso: String)

const URL_API := "https://api.anthropic.com/v1/messages"
var _http: HTTPRequest
var _pedido := {}


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 60.0
	_http.request_completed.connect(_respuesta)
	add_child(_http)


static func hay_ia() -> bool:
	return Datos.api_key != ""


static func nombre_proveedor() -> String:
	return "Claude (%s)" % Datos.modelo if hay_ia() else "Intérprete local (sin IA, provisional)"


## Pide una habilidad. "actual" es la versión aprendida que se quiere modificar (o {}).
func pedir(texto: String, nat: String, elemento: String, ranura: String, actual: Dictionary = {}) -> void:
	_pedido = {"texto": texto, "nat": nat, "elemento": elemento, "ranura": ranura, "actual": actual}
	if not hay_ia():
		respondio.emit(local(texto, nat, elemento, ranura), "local", "")
		return
	var cuerpo := {
		"model": Datos.modelo,
		"max_tokens": 4000,
		"system": prompt_sistema(nat),
		"output_config": {"effort": "low", "format": {"type": "json_schema", "schema": esquema(nat)}},
		"fallbacks": "default",
		"messages": [{"role": "user", "content": mensaje(texto, nat, elemento, ranura, actual)}],
	}
	var cabeceras := PackedStringArray([
		"content-type: application/json",
		"x-api-key: " + Datos.api_key,
		"anthropic-version: 2026-10-21",
		"anthropic-beta: server-side-fallback-2026-07-01",
		"anthropic-dangerous-direct-browser-access: true",
	])
	var err := _http.request(URL_API, cabeceras, HTTPClient.METHOD_POST, JSON.stringify(cuerpo))
	if err != OK:
		_fallo("No se pudo conectar (%d)" % err)


func _respuesta(resultado: int, codigo: int, _cab: PackedStringArray, datos: PackedByteArray) -> void:
	if resultado != HTTPRequest.RESULT_SUCCESS:
		_fallo("Sin conexión con la IA")
		return
	var j = JSON.parse_string(datos.get_string_from_utf8())
	if codigo != 200 or typeof(j) != TYPE_DICTIONARY:
		var msg := ""
		if typeof(j) == TYPE_DICTIONARY and j.get("error") is Dictionary:
			msg = str(j["error"].get("message", ""))
		_fallo("La IA respondió %d %s" % [codigo, msg.substr(0, 60)])
		return
	if j.get("stop_reason") == "refusal":
		_fallo("La IA no quiso crear esa idea")
		return
	var texto := ""
	for bloque in j.get("content", []):
		if bloque.get("type") == "text":
			texto += str(bloque.get("text", ""))
	var bruta = JSON.parse_string(texto)
	if typeof(bruta) != TYPE_DICTIONARY:
		_fallo("Respuesta de la IA ilegible")
		return
	bruta["ranura"] = _pedido["ranura"]
	respondio.emit(bruta, "ia", "")


func _fallo(motivo: String) -> void:
	respondio.emit(local(_pedido["texto"], _pedido["nat"], _pedido["elemento"], _pedido["ranura"]), "local", motivo)


# --- Intérprete local (sin IA) ------------------------------------------------------

static func local(texto: String, nat: String, elemento: String, ranura: String) -> Dictionary:
	if nat == "magica":
		return Receta.interpretar_local(texto, elemento, ranura)
	var t := texto.to_lower()
	var r := Receta.interpretar_local(texto, "fuego", ranura)  # aprovecha cantidades, tamaño y velocidad
	r.erase("elemento")
	var forma: String = {"arriba": "oleada", "abajo": "oleada", "lado": "embestida"}.get(ranura, "embestida")
	if Receta._hay(t, ["daga", "espada", "lanza", "hacha", "katana", "garra", "puñal", "cuchillo"]):
		forma = "arma_conjurada"
	if Receta._hay(t, ["carga", "embist", "estocada", "me lanzo", "dash", "placaje", "rodilla"]):
		forma = "embestida"
	elif Receta._hay(t, ["suelo", "pisot", "terremoto", "onda de choque", "machaco", "salto y caigo"]):
		forma = "oleada"
	elif Receta._hay(t, ["arroj", "lanzo", "tajo a distancia", "onda de corte", "corte volador", "tiro"]):
		forma = "proyectil"
	r["forma"] = forma
	if forma != "arma_conjurada":
		r["arma"] = "ninguna"
	r["efecto"] = "ninguno"
	if Receta._hay(t, ["empuj", "lanza lejos", "derrib", "aleja", "barrido"]):
		r["efecto"] = "empuje"
	elif Receta._hay(t, ["atraviesa", "perfor", "penetr", "estocada", "corta"]):
		r["efecto"] = "perforar"
	elif Receta._hay(t, ["aturd", "noque", "conmoc", "maza", "puñetazo"]):
		r["efecto"] = "aturdir"
	var nombres := {"arma_conjurada": "Técnica de %s" % str(r.get("arma", "espada")), "embestida": "Carga del guerrero",
		"oleada": "Golpe sísmico", "proyectil": "Tajo volador"}
	r["nombre"] = nombres[forma]
	return r


# --- Lo que se le manda a la IA ---------------------------------------------------------

static func mensaje(texto: String, nat: String, elemento: String, ranura: String, actual: Dictionary) -> String:
	var m := "Naturaleza: %s\nRanura: %s\n" % [nat, ranura]
	if nat == "magica":
		m += "Elemento elegido: %s\nAfinidades del personaje: %s\n" % [elemento, ", ".join(Datos.nucleos.afinidades)]
	m += "Piezas disponibles (catálogo del juego): %s\n" % JSON.stringify(Habilidades.catalogo(nat))
	if not actual.is_empty():
		m += "Versión actual que el jugador quiere modificar: %s\n" % JSON.stringify(actual)
	m += "Descripción del jugador: %s" % texto
	return m


static func esquema(nat: String) -> Dictionary:
	var e := Receta.esquema_json()
	e["properties"]["forma"] = {"type": "string", "enum": Habilidades.D.FORMAS[nat]}
	e["properties"]["efecto"] = {"type": "string", "enum": Habilidades.D.EFECTOS[nat]}
	if nat == "fisica":
		e["properties"].erase("elemento")
		e["required"] = e["required"].filter(func(k): return k != "elemento")
	return e


static func prompt_sistema(nat: String) -> String:
	if nat == "magica":
		return Receta.prompt_sistema() + "\n- Usa solo las formas y efectos del catálogo que se te pasa.\n- Si se te da una versión actual, construye la versión nueva partiendo de ella."
	return """Eres el maestro de armas de Belatross, un juego de plataformas 2D de acción.
El jugador describe una técnica FÍSICA (cuerpo, fuerza, armas; sin magia ni elementos). Tradúcela a una configuración
usando SOLO las piezas del catálogo que se te pasa (formas, efectos y armas), con estos valores enteros:
potencia 1-5 (daño), cantidad 1-5 (golpes u objetivos), tamano 1-3, velocidad 1-3, duracion 1-10 (segundos, para técnica de arma).
Reglas:
- Elige la forma que mejor encaje aunque no sea exacta. No inventes piezas nuevas.
- Si la ranura es lado usa embestida, si es arriba o abajo usa oleada, salvo que la descripción pida otra cosa.
- Nada de elementos ni magia: es una habilidad física.
- Sé generoso; el juego ajusta el poder y el coste después.
- Si se te da una versión actual, construye la versión nueva partiendo de ella.
- El nombre va en español, corto y con estilo de fantasía medieval."""
