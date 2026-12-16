class_name Receta
extends RefCounted
## Una técnica es una "receta": combinación de piezas fijas que el juego sabe ejecutar.
## La IA (o el intérprete local) solo elige piezas y valores; el juego valida, recorta y pone el coste.

const FORMAS := ["proyectil", "arma_conjurada", "zona", "muro", "cortina", "oleada", "embestida"]
const EFECTOS := ["quemadura", "empuje", "perforar", "congelar", "aturdir", "atraer", "curar", "ninguno"]
## Palabras que delatan cada elemento en la descripción (intérprete sin IA). El orden importa: fusiones antes que bases.
const PALABRAS := [
	["vapor", ["vapor", "niebla", "bruma", "neblina"]],
	["magma", ["magma", "lava", "volcán", "volcan", "erupción", "erupcion"]],
	["gravedad", ["gravedad", "gravit", "singularidad", "agujero negro", "aplast", "levita"]],
	["hielo", ["hielo", "helad", "escarcha", "glaci", "congel", "cristal de hielo", "nieve"]],
	["cosmico", ["cósmic", "cosmic", "estrella", "astral", "meteor", "galaxia", "nebulosa", "cometa"]],
	["oscuridad", ["oscur", "sombra", "tinieblas", "vacío", "vacio", "umbr"]],
	["luz", ["luz", "luminos", "sagrad", "radiante", "brillo", "divin"]],
	["curacion", ["cura", "sana", "sanación", "sanacion", "vital", "regener"]],
	["rayo", ["rayo", "relámpago", "relampago", "trueno", "eléctric", "electric", "tormenta eléctrica"]],
	["sonido", ["sonido", "sónic", "sonic", "eco", "grito", "resonan", "música", "musica"]],
	["metal", ["metal", "acero", "hierro", "sierra", "cuchillas de"]],
	["fuego", ["fuego", "llama", "ígne", "igne", "ardiente", "brasa", "infierno", "quema"]],
	["agua", ["agua", "marea", "géiser", "geiser", "ola ", "acuátic", "acuatic", "torrente"]],
	["tierra", ["tierra", "roca", "piedra", "terremoto", "sísmic", "sismic", "montaña"]],
	["viento", ["viento", "aire", "ráfaga", "rafaga", "tornado", "huracán", "huracan", "brisa", "vendaval", "torbellino"]],
]
const ARMAS := ["daga", "espada", "lanza", "hacha", "ninguna"]
const LIMITES := {
	"potencia": [1, 5], "cantidad": [1, 5], "tamano": [1, 3], "velocidad": [1, 3], "duracion": [1, 10],
}
const COSTE_BASE := {"proyectil": 8, "arma_conjurada": 18, "zona": 14, "muro": 12, "cortina": 10, "oleada": 10, "embestida": 10}


## Devuelve una receta limpia y dentro de los límites, o null si no se puede usar.
static func validar(d) -> Variant:
	if typeof(d) != TYPE_DICTIONARY:
		return null
	var r := {}
	r["elemento"] = str(d.get("elemento", "fuego"))
	if r["elemento"] not in Datos.ELEMENTOS:
		return null
	r["forma"] = str(d.get("forma", "proyectil"))
	if r["forma"] not in FORMAS:
		r["forma"] = "proyectil"
	r["ranura"] = str(d.get("ranura", "neutro"))
	if r["ranura"] not in ["neutro", "lado", "arriba", "abajo"]:
		r["ranura"] = "neutro"
	for k in LIMITES:
		r[k] = clampi(int(d.get(k, LIMITES[k][0])), LIMITES[k][0], LIMITES[k][1])
	r["efecto"] = str(d.get("efecto", "ninguno"))
	if r["efecto"] not in EFECTOS:
		r["efecto"] = "ninguno"
	r["arma"] = str(d.get("arma", "ninguna"))
	if r["arma"] not in ARMAS:
		r["arma"] = "ninguna"
	if r["forma"] == "arma_conjurada" and r["arma"] == "ninguna":
		r["arma"] = "daga"
	var nombre := str(d.get("nombre", "Técnica sin nombre")).strip_edges()
	r["nombre"] = nombre.substr(0, 28) if nombre != "" else "Técnica sin nombre"
	r["descripcion"] = str(d.get("descripcion", "")).substr(0, 140)
	return r


## Puntos de poder: lo que "pesa" la técnica. Tiene que caber en el nivel elemental.
static func puntos(r: Dictionary) -> int:
	return r["potencia"] + r["cantidad"] + r["tamano"] + r["velocidad"] + int(ceil(r["duracion"] / 2.0))


static func max_puntos(nivel: int) -> int:
	return 7 + nivel * 3


static func coste_mana(r: Dictionary) -> int:
	var c: int = COSTE_BASE[r["forma"]] + r["potencia"] * 3 + (r["cantidad"] - 1) * 4 + (r["tamano"] - 1) * 4 + (r["velocidad"] - 1) * 2
	if r["forma"] in ["arma_conjurada", "zona", "muro"]:
		c += r["duracion"]
	if r["efecto"] != "ninguno":
		c += 3
	return c


## Si la receta se pasa del máximo, baja valores (empezando por los más caros) hasta que quepa.
static func ajustar_a_nivel(r: Dictionary, nivel: int) -> Dictionary:
	var tope := max_puntos(nivel)
	var orden := ["potencia", "cantidad", "duracion", "tamano", "velocidad"]
	var guardia := 0
	while puntos(r) > tope and guardia < 60:
		guardia += 1
		var mayor := ""
		var mejor := -1
		for k in orden:
			var sobre: int = r[k] - LIMITES[k][0]
			if sobre > mejor:
				mejor = sobre
				mayor = k
		if mejor <= 0:
			break
		r[mayor] -= 2 if mayor == "duracion" else 1
		r[mayor] = max(r[mayor], LIMITES[mayor][0])
	return r


## Intérprete sin IA: reconoce palabras clave en español. Sirve sin conexión o sin clave.
static func interpretar_local(texto: String, elemento: String, ranura: String) -> Dictionary:
	var t := texto.to_lower()
	var r := {"elemento": elemento, "ranura": ranura, "forma": "proyectil", "potencia": 2, "cantidad": 1,
		"tamano": 2, "velocidad": 2, "duracion": 4, "efecto": "ninguno", "arma": "ninguna"}
	for par in PALABRAS:
		if _hay(t, par[1]):
			r["elemento"] = par[0]
			break
	for arma in ["daga", "espada", "lanza", "hacha"]:
		if arma in t:
			r["forma"] = "arma_conjurada"
			r["arma"] = arma
	if _hay(t, ["cuchillo", "puñal", "katana", "hoja", "garra"]) and r["forma"] != "arma_conjurada":
		r["forma"] = "arma_conjurada"
		r["arma"] = "espada" if "katana" in t else "daga"
	# cada dirección tiene su movimiento propio salvo que la descripción pida otra cosa
	if r["forma"] == "proyectil":
		r["forma"] = {"arriba": "cortina", "abajo": "oleada", "lado": "embestida"}.get(ranura, "proyectil")
	if _hay(t, ["bola", "esfera", "lanzo", "lanza ", "disparo", "proyectil", "saeta"]) and r["forma"] != "arma_conjurada":
		r["forma"] = "proyectil"
	if _hay(t, ["cortina", "ola gigante", "arco", "levanto"]):
		r["forma"] = "cortina"
	elif _hay(t, ["onda", "oleada", "expande", "alrededor", "aura"]):
		r["forma"] = "oleada"
	elif _hay(t, ["embist", "carga", "dash", "me lanzo", "cometa", "envuelto"]):
		r["forma"] = "embestida"
	if _hay(t, ["muro", "pared", "barrera", "escudo", "muralla", "torre"]):
		r["forma"] = "muro"
	elif _hay(t, ["lluvia", "zona", "área", "area", "círculo", "circulo", "pilar", "columna", "tornado", "explosión", "explosion", "tormenta", "géiser", "geiser", "remolino", "suelo", "estallido"]):
		r["forma"] = "zona"
	if _hay(t, ["lluvia", "enjambre", "muchas", "muchos", "ráfaga de", "metralla"]):
		r["cantidad"] = 4
	elif _hay(t, ["dagas", "espadas", "dos ", "doble", "par de", "gemel"]):
		r["cantidad"] = 2
	elif _hay(t, ["tres", "triple"]):
		r["cantidad"] = 3
	if _hay(t, ["enorme", "gigante", "gran ", "grande", "colosal", "masiv"]):
		r["tamano"] = 3
		r["potencia"] = 3
	if _hay(t, ["rápid", "rapid", "veloz", "relámpago", "relampago", "fugaz"]):
		r["velocidad"] = 3
	if _hay(t, ["lent", "pesad"]):
		r["velocidad"] = 1
		r["potencia"] += 1
	if _hay(t, ["quem", "arde", "incendi", "abras"]):
		r["efecto"] = "quemadura"
	elif _hay(t, ["empuj", "lanza lejos", "repel", "sopl", "aleja"]):
		r["efecto"] = "empuje"
	elif _hay(t, ["atraviesa", "perfor", "penetr", "corta"]):
		r["efecto"] = "perforar"
	elif _hay(t, ["congel", "hiel", "ralentiz"]):
		r["efecto"] = "congelar"
	elif _hay(t, ["aturd", "paraliz", "electrocut"]):
		r["efecto"] = "aturdir"
	elif _hay(t, ["atrae", "atraer", "absorbe", "succion"]):
		r["efecto"] = "atraer"
	elif _hay(t, ["cura", "sana", "regener"]):
		r["efecto"] = "curar"
	else:
		r["efecto"] = Datos.efecto_de(r["elemento"])
	r["nombre"] = _nombre_de(texto, r)
	r["descripcion"] = texto.substr(0, 140)
	return r


static func _hay(t: String, palabras: Array) -> bool:
	for p in palabras:
		if p in t:
			return true
	return false


static func _nombre_de(texto: String, r: Dictionary) -> String:
	var nombres := {
		"proyectil": {"fuego": "Proyectil ígneo", "viento": "Saeta de viento"},
		"arma_conjurada": {"fuego": "%s de fuego", "viento": "%s de viento"},
		"zona": {"fuego": "Tormenta ígnea", "viento": "Torbellino"},
		"muro": {"fuego": "Muro de llamas", "viento": "Muralla de aire"},
		"cortina": {"fuego": "Cortina de llamas", "viento": "Cortina de vendaval"},
		"oleada": {"fuego": "Oleada ígnea", "viento": "Oleada de viento"},
		"embestida": {"fuego": "Embestida ígnea", "viento": "Embestida de viento"},
	}
	var genericos := {"proyectil": "Proyectil %s", "arma_conjurada": "%%s %s", "zona": "Tormenta %s", "muro": "Muro %s",
		"cortina": "Cortina %s", "oleada": "Oleada %s", "embestida": "Embestida %s"}
	var elem: String = r["elemento"]
	var n: String = nombres[r["forma"]].get(elem, genericos[r["forma"]] % Datos.COMPLEMENTO.get(elem, ""))
	if "%s" in n:
		var arma: String = r["arma"]
		var plural := arma + "s" if r["cantidad"] > 1 else arma
		n = n % plural.capitalize()
	return n


## Esquema JSON que se pide a la IA (salida estructurada).
static func esquema_json() -> Dictionary:
	var entero := {"type": "integer"}
	return {
		"type": "object",
		"additionalProperties": false,
		"required": ["nombre", "elemento", "forma", "arma", "potencia", "cantidad", "tamano", "velocidad", "duracion", "efecto", "descripcion"],
		"properties": {
			"nombre": {"type": "string", "description": "Nombre corto y épico en español, máximo 28 letras"},
			"elemento": {"type": "string", "enum": Datos.ELEMENTOS},
			"forma": {"type": "string", "enum": FORMAS},
			"arma": {"type": "string", "enum": ARMAS},
			"potencia": entero, "cantidad": entero, "tamano": entero, "velocidad": entero, "duracion": entero,
			"efecto": {"type": "string", "enum": EFECTOS},
			"descripcion": {"type": "string", "description": "Una frase sobre cómo se ve y se siente la técnica"},
		},
	}


static func prompt_sistema() -> String:
	return """Eres la Forja de Belatross, un juego de plataformas 2D de acción con magia elemental.
El jugador describe con sus palabras una técnica nueva. Tu trabajo es traducirla a una receta usando SOLO estas piezas:

forma:
- proyectil: algo que se lanza y vuela (bolas, saetas, cuchillas, ondas).
- arma_conjurada: el personaje crea armas del elemento y pega con ellas en sus combos durante un tiempo (dagas de fuego, espada de viento...). Indica el arma: daga, espada, lanza o hacha.
- zona: un área que hace daño durante un tiempo (pilar de fuego, tornado, lluvia de llamas, explosión).
- muro: una barrera que bloquea y daña a los enemigos que la tocan.
- cortina: el personaje levanta los brazos y alza delante una cortina gigante del elemento (típico de la ranura arriba).
- oleada: el personaje se agacha y el elemento se expande bajo y a ras de suelo hacia los dos lados (típico de la ranura abajo).
- embestida: el personaje se lanza hacia delante envuelto en el elemento, golpeando lo que atraviesa (típico de la ranura lado).
valores (enteros): potencia 1-5 (daño), cantidad 1-5 (cuántos), tamano 1-3, velocidad 1-3, duracion 1-10 (segundos que dura, para arma, zona y muro).
efecto: quemadura (daño continuo: fuego, magma, vapor), empuje (aleja: viento, agua, tierra, sonido), perforar (atraviesa enemigos: metal, luz, cósmico), congelar (ralentiza: hielo), aturdir (paraliza un momento: rayo), atraer (acerca al enemigo: gravedad), curar (cura al jugador al golpear: curación) o ninguno.
elemento: fuego, agua, viento, tierra (base); rayo, curacion, sonido, metal (alterados); vapor, magma, gravedad, hielo (fusiones); luz, oscuridad, cosmico (especiales).

Reglas:
- Elige la forma que mejor encaje con la idea aunque no sea exacta. No inventes piezas nuevas.
- Si la ranura es arriba, abajo o lado y la descripción no pide otra cosa, usa cortina, oleada o embestida respectivamente.
- Respeta el elemento que se indica salvo que la descripción pida claramente otro.
- Sé generoso con lo que pide el jugador; el juego ajusta el poder a su nivel después.
- El nombre va en español, corto y con estilo de fantasía medieval."""
