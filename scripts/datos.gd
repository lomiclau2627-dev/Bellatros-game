extends Node
## Estado global de la partida: experiencia elemental, técnicas por ranura y configuración.

signal cambio_estado
signal subio_nivel(nivel)

## Los 15 elementos del lore. Base: fuego, agua, viento, tierra. Alterados: rayo, curación, sonido, metal.
## Fusiones: vapor (fuego+agua), magma (fuego+tierra), gravedad (tierra+viento), hielo (agua+viento).
## Especiales: luz, oscuridad, cósmico.
const ELEMENTOS := ["fuego", "agua", "viento", "tierra", "rayo", "curacion", "sonido", "metal",
	"vapor", "magma", "gravedad", "hielo", "luz", "oscuridad", "cosmico"]
const NOMBRES := {"fuego": "Fuego", "agua": "Agua", "viento": "Viento", "tierra": "Tierra", "rayo": "Rayo",
	"curacion": "Curación", "sonido": "Sonido", "metal": "Metal", "vapor": "Vapor", "magma": "Magma",
	"gravedad": "Gravedad", "hielo": "Hielo", "luz": "Luz", "oscuridad": "Oscuridad", "cosmico": "Cósmico",
	"fisico": "Físico"}  # "fisico" no es un elemento: es la postura de las habilidades físicas
## Complemento para los nombres que inventa la Iluminación sin IA ("Cortina de sombras").
const COMPLEMENTO := {"fuego": "de fuego", "agua": "de agua", "viento": "de viento", "tierra": "de tierra", "rayo": "de rayos",
	"curacion": "de sanación", "sonido": "de sonido", "metal": "de acero", "vapor": "de vapor", "magma": "de magma",
	"gravedad": "de gravedad", "hielo": "de hielo", "luz": "de luz", "oscuridad": "de sombras", "cosmico": "de estrellas"}
const CATEGORIAS := {
	"Base": ["fuego", "agua", "viento", "tierra"],
	"Alterado": ["rayo", "curacion", "sonido", "metal"],
	"Fusión": ["vapor", "magma", "gravedad", "hielo"],
	"Especial": ["luz", "oscuridad", "cosmico"],
}
## Peso de cada categoría en la ruleta de afinidad: los especiales son los más raros.
const PESO_CATEGORIA := {"Base": 4.0, "Alterado": 2.5, "Fusión": 2.0, "Especial": 1.0}
## Nombres de las técnicas básicas: neutra, lado, arriba, abajo.
const TECNICAS_BASE := {
	"fuego": ["Bola de fuego", "Embestida ígnea", "Cortina de llamas", "Oleada ígnea"],
	"agua": ["Esfera de agua", "Embestida de marea", "Cortina de géiseres", "Oleada de manantial"],
	"viento": ["Cuchilla de viento", "Embestida de viento", "Cortina de vendaval", "Oleada de viento"],
	"tierra": ["Roca lanzada", "Embestida de roca", "Muralla de pilares", "Oleada sísmica"],
	"rayo": ["Orbe eléctrico", "Embestida relámpago", "Cortina de rayos", "Descarga rasante"],
	"curacion": ["Orbe vital", "Embestida de savia", "Pilares de sanación", "Oleada sanadora"],
	"sonido": ["Pulso sónico", "Embestida resonante", "Columna de resonancia", "Ola de eco"],
	"metal": ["Sierra de acero", "Embestida de acero", "Pilares de hierro", "Oleada de cuchillas"],
	"vapor": ["Núcleo de vapor", "Embestida de niebla", "Cortina de chorros", "Oleada de nubes"],
	"magma": ["Orbe de magma", "Embestida volcánica", "Pilares de lava", "Oleada de erupciones"],
	"gravedad": ["Singularidad", "Embestida gravitatoria", "Columna de escombros", "Oleada aplastante"],
	"hielo": ["Orbe de hielo", "Embestida de escarcha", "Cortina de cristales", "Oleada glacial"],
	"luz": ["Motas de luz", "Embestida radiante", "Muralla de escudos", "Oleada de luz"],
	"oscuridad": ["Esfera del vacío", "Embestida sombría", "Cortina de agujas", "Oleada de sombras"],
	"cosmico": ["Orbe nebular", "Embestida astral", "Lluvia de meteoros", "Oleada de estrellas"],
}
const RANURAS := ["neutro", "lado", "arriba", "abajo"]
const XP_POR_NIVEL := 50
const RUTA_GUARDADO := "user://belatross.json"

const COLORES := {
	"fuego": Color(1.0, 0.55, 0.15),
	"agua": Color(0.2, 0.62, 1.0),
	"viento": Color(0.55, 1.0, 0.8),
	"tierra": Color(0.74, 0.54, 0.32),
	"rayo": Color(0.45, 0.62, 1.0),
	"curacion": Color(0.6, 0.95, 0.55),
	"sonido": Color(0.76, 0.79, 0.86),
	"metal": Color(0.58, 0.67, 0.8),
	"vapor": Color(0.86, 0.88, 0.92),
	"magma": Color(1.0, 0.32, 0.12),
	"gravedad": Color(0.72, 0.42, 1.0),
	"hielo": Color(0.7, 0.92, 1.0),
	"luz": Color(1.0, 0.88, 0.5),
	"oscuridad": Color(0.52, 0.36, 0.7),
	"cosmico": Color(0.42, 0.5, 0.95),
	"fisico": Color(0.92, 0.88, 0.8),  # habilidades físicas (acero y cuerpo)
}

var xp := xp_inicial()  # la demo empieza con XP para probar la forja
var elemento_activo := "fuego"
var tecnicas := {}  # elemento -> ranura -> receta (Dictionary); "fisico" guarda las habilidades físicas
var respaldo_prueba := {}  # lo que había en la ranura mientras se prueba una habilidad (zona de entrenamiento)
var creadas: Array = []  # historial de habilidades creadas, modificadas y exclusivas (Habilidades.aceptar)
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
## Peinados (capas en assets/sprites/pelos/, tools/pelos_propios.py): id y nombre. "" = sin pelo.
const PELOS := [["", "Sin pelo"], ["corto", "Corto"], ["largo", "Largo"], ["coleta", "Coleta"], ["punta", "De punta"], ["mono", "Moño"]]
const COLORES_PELO := [Color8(40, 32, 30), Color8(110, 66, 38), Color8(226, 186, 96), Color8(196, 70, 40),
	Color8(236, 236, 240), Color8(70, 110, 210), Color8(226, 106, 170), Color8(80, 170, 100)]
## Color de ojos (capa assets/sprites/ojos.png, tools/ojos_propios.py).
const COLORES_OJOS := [Color8(60, 110, 200), Color8(70, 150, 90), Color8(120, 74, 44), Color8(40, 30, 34),
	Color8(200, 60, 50), Color8(230, 170, 40), Color8(150, 80, 200), Color8(150, 160, 180)]
## Piel de los bandidos: el mismo cuerpo del héroe, pero sombrío.
const PIEL_ENEMIGO := [Color8(156, 118, 140), Color8(122, 86, 110), Color8(88, 58, 82)]
const BONO_AFINIDAD := 1.5

## Árbol de Meditación: nivel de cada mejora por elemento. "elemento" sube el daño de todo el elemento,
## y cada ranura sube su técnica. Para ampliar el árbol basta con añadir nodos en Meditacion.NODOS.
const MEJORA_MAX := 3
const MEJORA_POR_NIVEL := 0.15
var mejoras := {}
## Núcleos mágico y físico de Meditar (EXP general, PM/PF, mejoras, evoluciones, afinidades).
var nucleos := Nucleos.new()

## Hojas PNG propias que el jugador carga desde su dispositivo ("Mis hojas"), por categoría del Creador.
## Se guardan en user://hojas/<capa>.png (en la web, en el almacenamiento del navegador) ya pasadas a la
## rejilla del héroe (celdas de 72 px, 12 columnas). [capa, nombre, orden de pintado].
const CAPAS_HOJA := [["espalda", "Espalda", -1], ["cuerpo", "Cuerpo", 0], ["pies", "Pies", 2], ["pantalon", "Pantalón", 1],
	["top", "Top interior", 3], ["pecho", "Pecho", 3], ["cinturon", "Cinturón", 3], ["brazos", "Brazos", 3],
	["encima", "Sobre encima", 3], ["cara", "Cara", 0], ["pelo", "Pelo", 4], ["casco", "Casco", 5],
	["cabeza", "Acc. cabeza", 5], ["arma", "Arma", 6]]
var hojas := {}  # capa -> {"tenir": bool, "color": "rrggbb"}
signal hojas_cambiadas
signal npcs_cambiados

var piel := 0
var piel_libre := ""  # tono de piel elegido a mano en el Creador (RRGGBB); "" = el tono de PIELES[piel]
var color_ojos: Color = COLORES_OJOS[0]
var pelo := ""
var nombre_pj := "Viajero"  # nombre que sale en la cabecera del Inventario
var color_pelo := Color8(40, 32, 30)
var afinidad := ""  # elemento que tocó en la ruleta ("" = aún no ha girado)
var sacudida := true
var numeros := true
var tactil := true
var velocidad := 1.0  # ?lento=0.2 en la URL de la web: cámara lenta para revisar efectos


func _ready() -> void:
	_crear_controles()
	_tecnicas_base()
	cargar()
	nucleos.cambiado.connect(_nucleos_cambiados)


func _nucleos_cambiados() -> void:
	cambio_estado.emit()
	guardar()


static func xp_inicial() -> Dictionary:
	var d := {}
	for e in ELEMENTOS:
		d[e] = 60
	return d


func nombre(elemento: String) -> String:
	return NOMBRES.get(elemento, elemento.capitalize())


func categoria(elemento: String) -> String:
	for c in CATEGORIAS:
		if elemento in CATEGORIAS[c]:
			return c
	return ""


## Efecto propio de cada elemento: quemadura, empuje, perforar, congelar, aturdir, atraer o curar.
func efecto_de(elemento: String) -> String:
	match elemento:
		"fuego":
			return "quemadura"
		"viento":
			return "empuje"
	return Estilos.de(elemento).get("efecto", "ninguno")


func _tecnicas_base() -> void:
	tecnicas = {}
	var formas := {"neutro": "proyectil", "lado": "embestida", "arriba": "cortina", "abajo": "oleada"}
	for e in ELEMENTOS:
		if e == "fuego" or e == "viento":
			continue
		tecnicas[e] = {}
		for i in RANURAS.size():
			var ranura: String = RANURAS[i]
			tecnicas[e][ranura] = Receta.validar({"nombre": TECNICAS_BASE[e][i], "elemento": e, "forma": formas[ranura], "ranura": ranura,
				"potencia": 2, "cantidad": 1, "tamano": 2, "velocidad": 2, "duracion": 1, "efecto": efecto_de(e), "arma": "ninguna"})
	_tecnicas_fuego_viento()


func _tecnicas_fuego_viento() -> void:
	tecnicas["fuego"] = {
			"neutro": Receta.validar({"nombre": "Bola de fuego", "elemento": "fuego", "forma": "proyectil", "ranura": "neutro",
				"potencia": 2, "cantidad": 1, "tamano": 2, "velocidad": 2, "duracion": 1, "efecto": "quemadura", "arma": "ninguna"}),
			"lado": Receta.validar({"nombre": "Embestida ígnea", "elemento": "fuego", "forma": "embestida", "ranura": "lado",
				"potencia": 2, "cantidad": 1, "tamano": 2, "velocidad": 2, "duracion": 1, "efecto": "quemadura", "arma": "ninguna"}),
			"arriba": Receta.validar({"nombre": "Cortina de llamas", "elemento": "fuego", "forma": "cortina", "ranura": "arriba",
				"potencia": 2, "cantidad": 1, "tamano": 2, "velocidad": 2, "duracion": 1, "efecto": "quemadura", "arma": "ninguna"}),
			"abajo": Receta.validar({"nombre": "Oleada ígnea", "elemento": "fuego", "forma": "oleada", "ranura": "abajo",
				"potencia": 2, "cantidad": 1, "tamano": 2, "velocidad": 2, "duracion": 1, "efecto": "quemadura", "arma": "ninguna"}),
		}
	tecnicas["viento"] = {
			"neutro": Receta.validar({"nombre": "Cuchilla de viento", "elemento": "viento", "forma": "proyectil", "ranura": "neutro",
				"potencia": 2, "cantidad": 1, "tamano": 1, "velocidad": 3, "duracion": 1, "efecto": "perforar", "arma": "ninguna"}),
			"lado": Receta.validar({"nombre": "Embestida de viento", "elemento": "viento", "forma": "embestida", "ranura": "lado",
				"potencia": 2, "cantidad": 1, "tamano": 2, "velocidad": 3, "duracion": 1, "efecto": "empuje", "arma": "ninguna"}),
			"arriba": Receta.validar({"nombre": "Cortina de vendaval", "elemento": "viento", "forma": "cortina", "ranura": "arriba",
				"potencia": 2, "cantidad": 1, "tamano": 2, "velocidad": 2, "duracion": 1, "efecto": "empuje", "arma": "ninguna"}),
			"abajo": Receta.validar({"nombre": "Oleada de viento", "elemento": "viento", "forma": "oleada", "ranura": "abajo",
				"potencia": 2, "cantidad": 1, "tamano": 2, "velocidad": 2, "duracion": 1, "efecto": "empuje", "arma": "ninguna"}),
		}


# --- Atributos y nivel del personaje (fase 2 del diseño RPG) -------------------------------------
## La XP de nivel (enemigos y misiones) sube el nivel; cada nivel da puntos libres para los atributos.
## La XP elemental (arriba) sigue siendo aparte y se gasta en Meditar.
const ATRIBUTOS := ["vigor", "fuerza", "agilidad", "poder", "espiritu"]
const INFO_ATRIBUTO := {
	"vigor": ["Vigor", "+10 de vida"],
	"fuerza": ["Fuerza", "+3% daño con armas"],
	"agilidad": ["Agilidad", "+2% crítico"],
	"poder": ["Poder", "+3% daño de magia y técnicas"],
	"espiritu": ["Espíritu", "+5 maná y +4% regeneración"],
}
const NIVEL_MAX := 10  # tope de la Llanura del Orio
const PUNTOS_POR_NIVEL := 3
const XP_ENEMIGO := 10
var nivel_pj := 1
var xp_pj := 0
var puntos := 0
var atributos := atributos_iniciales()


static func atributos_iniciales() -> Dictionary:
	var d := {}
	for a in ATRIBUTOS:
		d[a] = 0
	return d


func xp_siguiente() -> int:
	return 40 + (nivel_pj - 1) * 30


func ganar_xp_pj(cantidad: int) -> void:
	nucleos.ganar_exp(cantidad)  # toda la experiencia de las actividades también llega a Meditar
	if nivel_pj >= NIVEL_MAX:
		return
	xp_pj += cantidad
	while nivel_pj < NIVEL_MAX and xp_pj >= xp_siguiente():
		xp_pj -= xp_siguiente()
		nivel_pj += 1
		puntos += PUNTOS_POR_NIVEL
		subio_nivel.emit(nivel_pj)
	if nivel_pj >= NIVEL_MAX:
		xp_pj = 0
	cambio_estado.emit()
	guardar()


## Gasta un punto libre en un atributo. Devuelve true si se pudo.
func asignar(atributo: String) -> bool:
	if puntos <= 0 or atributo not in ATRIBUTOS:
		return false
	puntos -= 1
	atributos[atributo] += 1
	cambio_estado.emit()
	guardar()
	return true


## Devuelve todos los puntos repartidos (gratis hasta que haya oro).
func reiniciar_atributos() -> void:
	for a in ATRIBUTOS:
		puntos += atributos[a]
		atributos[a] = 0
	cambio_estado.emit()
	guardar()


## Valor total de un atributo: puntos repartidos más lo que da el equipo puesto.
func atributo(a: String) -> int:
	return int(atributos.get(a, 0)) + bono_equipo(a)


# --- Ropa y equipo (fase 3 del diseño RPG) ---------------------------------------------------------
## 6 huecos según la norma de ítems de Lomi (14/12): casco (casco + accesorio de cabeza), pechera (top
## interior + pecho), pantalones (cinturón + pantalón), botas, guantes (brazos) y un accesorio extra.
## Cada hueco tiene además su versión «social»: solo cambia el aspecto, no da estadísticas.
const HUECOS := ["casco", "pechera", "pantalones", "botas", "guantes", "accesorio"]
const NOMBRE_HUECO := {"casco": "Casco", "pechera": "Pechera", "pantalones": "Pantalones", "botas": "Botas", "guantes": "Guantes", "accesorio": "Accesorio"}
const SOCIAL := "social_"  # prefijo de los huecos sociales en `equipo` (p. ej. "social_casco")
## Huecos de partidas guardadas antes del 16/12 -> huecos nuevos.
const HUECOS_VIEJOS := {"cabeza": "casco", "torso": "pechera", "piernas": "pantalones", "pies": "botas", "amuleto": "accesorio", "anillo": "accesorio"}
## Pestañas de la mochila: [id, nombre]. La ropa y el equipo van en «items».
const PESTANAS_MOCHILA := [["varios", "Varios"], ["bloques", "Bloques"], ["objetos", "Objetos"], ["items", "Items"], ["comida", "Comida"]]
## rareza -> [nombre, color, peso en el botín de los bandidos]
const RAREZAS := {
	"comun": ["Común", Color(0.78, 0.78, 0.82), 70.0],
	"rara": ["Rara", Color(0.38, 0.62, 1.0), 25.0],
	"epica": ["Épica", Color(0.74, 0.45, 1.0), 5.0],
	"legendaria": ["Legendaria", Color(1.0, 0.8, 0.3), 0.0],
}
const ORDEN_RAREZA := ["legendaria", "epica", "rara", "comun"]
const MOCHILA_MAX := 28  # 4 x 7 casillas en el Inventario
const PROB_BOTIN := 0.3  # probabilidad de que un bandido suelte algo
## Objetos de la Llanura del Orio. bonos: atributos y "defensa" (cada punto quita un 2% del daño recibido).
## categoria: pestaña de la mochila (PESTANAS_MOCHILA); si falta, "items".
const OBJETOS := {
	"capucha_lana": {"nombre": "Capucha de lana", "hueco": "casco", "rareza": "comun", "bonos": {"vigor": 2}},
	"yelmo_vigia": {"nombre": "Yelmo del vigía", "hueco": "casco", "rareza": "rara", "bonos": {"vigor": 2, "defensa": 3}},
	"tunica_lana": {"nombre": "Túnica de lana", "hueco": "pechera", "rareza": "comun", "bonos": {"defensa": 3}},
	"cota_cuero": {"nombre": "Cota de cuero curtido", "hueco": "pechera", "rareza": "rara", "bonos": {"defensa": 5, "fuerza": 1}},
	"calzas_pastor": {"nombre": "Calzas del pastor", "hueco": "pantalones", "rareza": "comun", "bonos": {"agilidad": 1}},
	"grebas_hierro": {"nombre": "Grebas de hierro", "hueco": "pantalones", "rareza": "rara", "bonos": {"defensa": 4, "vigor": 1}},
	"botas_nieve": {"nombre": "Botas de nieve", "hueco": "botas", "rareza": "comun", "bonos": {"agilidad": 2}},
	"botas_runicas": {"nombre": "Botas rúnicas", "hueco": "botas", "rareza": "rara", "bonos": {"agilidad": 1, "espiritu": 2}},
	"guantes_lana": {"nombre": "Guantes de lana", "hueco": "guantes", "rareza": "comun", "bonos": {"agilidad": 1}},
	"guanteletes_hierro": {"nombre": "Guanteletes de hierro", "hueco": "guantes", "rareza": "rara", "bonos": {"defensa": 2, "fuerza": 1}},
	"colgante_hueso": {"nombre": "Colgante de hueso", "hueco": "accesorio", "rareza": "comun", "bonos": {"poder": 1}},
	"amuleto_escarcha": {"nombre": "Amuleto de escarcha", "hueco": "accesorio", "rareza": "epica", "bonos": {"poder": 2, "espiritu": 2, "defensa": 2}},
	"anillo_cobre": {"nombre": "Anillo de cobre", "hueco": "accesorio", "rareza": "comun", "bonos": {"fuerza": 1}},
	"anillo_vigia": {"nombre": "Anillo del vigía", "hueco": "accesorio", "rareza": "rara", "bonos": {"fuerza": 2, "agilidad": 1}},
	"colmillo_fenrak": {"nombre": "Colmillo de Fenrak", "hueco": "accesorio", "rareza": "legendaria", "bonos": {"fuerza": 3, "agilidad": 3, "vigor": 3}},
}
## Cómo se ve cada objeto puesto: capa de assets/sprites/equipo/ (tools/equipo_propio.py) y su color.
## Guantes y accesorios aún no se ven sobre el cuerpo (faltan sus capas: docs/REGISTRO_RECURSOS.md).
const ASPECTO := {
	"capucha_lana": ["capucha", Color8(150, 120, 84)],
	"yelmo_vigia": ["yelmo", Color8(168, 172, 184)],
	"tunica_lana": ["torso", Color8(176, 150, 110)],
	"cota_cuero": ["torso", Color8(122, 78, 44)],
	"calzas_pastor": ["piernas", Color8(96, 104, 70)],
	"grebas_hierro": ["piernas", Color8(140, 144, 156)],
	"botas_nieve": ["pies", Color8(220, 226, 236)],
	"botas_runicas": ["pies", Color8(98, 72, 160)],
}
## Orden de las capas sobre el cuerpo (más alto, más encima).
## Las claves viejas (cabeza, torso, piernas, pies) las siguen usando los NPC.
const ORDEN_CAPA := {"ojos": 0, "piernas": 1, "pies": 2, "torso": 3, "pelo": 4, "cabeza": 5,
	"pantalones": 1, "botas": 2, "pechera": 3, "casco": 5}
## Huecos que se ven sobre el cuerpo y la capa de assets/sprites/equipo/ que usan.
const HUECOS_VISIBLES := ["casco", "pechera", "pantalones", "botas"]
var mochila: Array = []  # ids de objetos
var equipo := {}  # hueco -> id


func bono_equipo(clave: String) -> int:
	var t := 0
	for h in equipo:
		if str(h).begins_with(SOCIAL):
			continue  # lo social solo es aspecto
		var o = OBJETOS.get(equipo[h])
		if o:
			t += int(o["bonos"].get(clave, 0))
	return t


func defensa() -> int:
	return bono_equipo("defensa")


## Parte del daño que llega tras la Defensa (máximo un 60% de reducción).
func factor_defensa() -> float:
	return 1.0 - minf(0.6, defensa() * 0.02)


## Mete un objeto en la mochila. Devuelve false si está llena.
func dar_objeto(id: String) -> bool:
	if not OBJETOS.has(id) or mochila.size() >= MOCHILA_MAX:
		return false
	mochila.append(id)
	cambio_estado.emit()
	guardar()
	return true


## Elige un objeto al azar para el botín de un bandido según el peso de cada rareza.
func botin_aleatorio() -> String:
	var total := 0.0
	for id in OBJETOS:
		total += RAREZAS[OBJETOS[id]["rareza"]][2]
	var r := randf() * total
	for id in OBJETOS:
		r -= RAREZAS[OBJETOS[id]["rareza"]][2]
		if r < 0.0:
			return id
	return "capucha_lana"


## Pone el objeto de la posición i de la mochila; lo que hubiera en ese hueco vuelve a la mochila.
## Con social = true va al hueco social del mismo tipo (solo aspecto).
func equipar(i: int, social: bool = false) -> bool:
	if i < 0 or i >= mochila.size():
		return false
	var id: String = mochila[i]
	var hueco: String = (SOCIAL if social else "") + str(OBJETOS[id]["hueco"])
	mochila.remove_at(i)
	if equipo.has(hueco):
		mochila.append(equipo[hueco])
	equipo[hueco] = id
	cambio_estado.emit()
	guardar()
	return true


func quitar(hueco: String) -> bool:
	if not equipo.has(hueco) or mochila.size() >= MOCHILA_MAX:
		return false
	mochila.append(equipo[hueco])
	equipo.erase(hueco)
	cambio_estado.emit()
	guardar()
	return true


## Lo que se ve en un hueco: lo social si hay algo puesto ahí; si no, lo de combate.
func aspecto_hueco(hueco: String) -> String:
	return str(equipo.get(SOCIAL + hueco, equipo.get(hueco, "")))


func categoria_de(id: String) -> String:
	return str(OBJETOS.get(id, {}).get("categoria", "items"))


## Papelera: tira el objeto de la posición i de la mochila.
func tirar(i: int) -> bool:
	if i < 0 or i >= mochila.size():
		return false
	mochila.remove_at(i)
	cambio_estado.emit()
	guardar()
	return true


## Botón Ordenar: por pestaña, hueco, rareza (de mejor a peor) y nombre.
func ordenar_mochila() -> void:
	var cats := PESTANAS_MOCHILA.map(func(c): return c[0])
	mochila.sort_custom(func(a, b):
		var ka := [cats.find(categoria_de(a)), HUECOS.find(OBJETOS[a]["hueco"]), ORDEN_RAREZA.find(OBJETOS[a]["rareza"]), OBJETOS[a]["nombre"]]
		var kb := [cats.find(categoria_de(b)), HUECOS.find(OBJETOS[b]["hueco"]), ORDEN_RAREZA.find(OBJETOS[b]["rareza"]), OBJETOS[b]["nombre"]]
		for k in ka.size():
			if ka[k] != kb[k]:
				return ka[k] < kb[k]
		return false)
	cambio_estado.emit()
	guardar()


## Texto corto de los bonos de un objeto: "+2 Vigor, +3 Defensa".
func texto_bonos(id: String) -> String:
	var partes := []
	for k in OBJETOS[id]["bonos"]:
		var n: String = "Defensa" if k == "defensa" else INFO_ATRIBUTO[k][0]
		partes.append("+%d %s" % [OBJETOS[id]["bonos"][k], n])
	return ", ".join(partes)


func vida_max_pj() -> int:
	return int(round((100 + 5 * (nivel_pj - 1) + 10 * atributo("vigor")) * nucleos.bono("vida_max")))


func mana_max_pj() -> float:
	return (100.0 + 5.0 * atributo("espiritu")) * nucleos.bono("mana_max")


func regen_mana() -> float:
	return (1.0 + 0.04 * atributo("espiritu")) * nucleos.bono("regen_mana")


func mult_fuerza() -> float:
	return (1.0 + 0.03 * atributo("fuerza")) * nucleos.bono("dano_fisico") * nucleos.bono("fuerza")


func mult_poder() -> float:
	return (1.0 + 0.03 * atributo("poder")) * nucleos.bono("dano_magico")


func prob_critico() -> float:
	return (0.05 + 0.02 * atributo("agilidad")) * nucleos.bono("agilidad")


func mejora(elemento: String, nodo: String) -> int:
	return int(mejoras.get(elemento, {}).get(nodo, 0))


func coste_mejora(elemento: String, nodo: String) -> int:
	return 20 + mejora(elemento, nodo) * 15


## Sube un nodo del árbol pagando con XP de ese elemento. Devuelve true si se pudo.
func mejorar(elemento: String, nodo: String) -> bool:
	var c := coste_mejora(elemento, nodo)
	if mejora(elemento, nodo) >= MEJORA_MAX or xp.get(elemento, 0) < c:
		return false
	xp[elemento] -= c
	if not mejoras.has(elemento):
		mejoras[elemento] = {}
	mejoras[elemento][nodo] = mejora(elemento, nodo) + 1
	cambio_estado.emit()
	guardar()
	return true


## Multiplicador de daño que dan las mejoras del árbol para un elemento y una ranura.
func multiplicador(elemento: String, ranura: String = "") -> float:
	var m := mult_poder() + MEJORA_POR_NIVEL * mejora(elemento, "elemento")
	if ranura != "":
		m += MEJORA_POR_NIVEL * mejora(elemento, ranura)
	return m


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


func cambiar_elemento() -> void:
	# la postura física va detrás de los elementos
	var ciclo: Array = ELEMENTOS + [Habilidades.D.POSTURA_FISICA]
	var i := ciclo.find(elemento_activo)
	elemento_activo = ciclo[(i + 1) % ciclo.size()]
	cambio_estado.emit()


## Tres tonos [luz, media, sombra] de la piel actual. Con un tono libre, la media y la sombra salen del
## color elegido: más oscuras, algo más saturadas y un poco hacia el rojo, como los tonos de PIELES.
func tonos_piel() -> Array:
	if piel_libre == "" or not Color.html_is_valid(piel_libre):
		return PIELES[piel][1]
	return tonos_de(Color.html(piel_libre))


static func tonos_de(c: Color) -> Array:
	var media := Color.from_hsv(fposmod(c.h - 0.012, 1.0), minf(1.0, c.s + 0.07), c.v * 0.84)
	var sombra := Color.from_hsv(fposmod(c.h - 0.025, 1.0), minf(1.0, c.s + 0.13), c.v * 0.66)
	return [c, media, sombra]


## Código de personaje del Creador de personajes (web): "BT1.<piel>.<peinado>.<pelo>[.<ojos>]".
## <piel> es el número de un tono de PIELES o un color RRGGBB; <pelo> y <ojos> son colores RRGGBB.
## Ejemplos: "BT1.2.coleta.c44628" (código antiguo) o "BT1.d9a07a.corto.282024.46963c".
## Devuelve true si era válido y lo aplica.
func aplicar_codigo(codigo: String) -> bool:
	var t := codigo.strip_edges().split(".")
	if t.size() < 4 or t.size() > 5 or t[0] != "BT1":
		return false
	var p := -1
	var libre := ""
	if t[1].is_valid_int() and t[1].length() < 3:
		p = int(t[1])
		if p < 0 or p >= PIELES.size():
			return false
	elif t[1].length() == 6 and Color.html_is_valid(t[1]):
		libre = t[1].to_lower()
	else:
		return false
	if not PELOS.any(func(x): return x[0] == t[2]):
		return false
	if not Color.html_is_valid(t[3]) or (t.size() == 5 and not Color.html_is_valid(t[4])):
		return false
	piel = maxi(p, 0)
	piel_libre = libre
	pelo = t[2]
	color_pelo = Color.html(t[3])
	if t.size() == 5:
		color_ojos = Color.html(t[4])
	return true


func codigo_personaje() -> String:
	var p := piel_libre if piel_libre != "" else str(piel)
	return "BT1.%s.%s.%s.%s" % [p, pelo, color_pelo.to_html(false), color_ojos.to_html(false)]


# --- NPC (Creador de NPC web) -------------------------------------------------

## Piezas de ropa que puede llevar un NPC por hueco (las hojas de assets/sprites/equipo/).
const PIEZAS_NPC := {"cabeza": ["capucha", "yelmo"], "torso": ["torso"], "piernas": ["piernas"], "pies": ["pies"]}
const ROLES_NPC := ["aldeano", "mercader", "guardia", "sabio", "viajero", "herrero", "niño"]
const ARMAS_NPC := ["daga", "espada", "lanza", "hacha"]
const MAX_NPCS := 24
const MAX_LINEAS_NPC := 8
var npcs: Array = []  # NPC añadidos por el jugador (diccionarios ya validados)


## Código de NPC del Creador de NPC: "BTN1." + JSON en base64 (url, sin relleno). Devuelve el NPC validado o {}.
static func decodificar_npc(codigo: String) -> Dictionary:
	var c := codigo.strip_edges()
	if not c.begins_with("BTN1."):
		return {}
	var b := c.substr(5).replace("-", "+").replace("_", "/")
	while b.length() % 4 != 0:
		b += "="
	var bytes := Marshalls.base64_to_raw(b)
	if bytes.is_empty():
		return {}
	var d = JSON.parse_string(bytes.get_string_from_utf8())
	if typeof(d) != TYPE_DICTIONARY:
		return {}
	return validar_npc(d)


## Recorta y comprueba un NPC (venga de un código o de res://npcs/npcs.json). {} si no sirve.
static func validar_npc(d: Dictionary) -> Dictionary:
	var nombre := str(d.get("nombre", "")).strip_edges().left(24)
	if nombre == "":
		return {}
	var n := {"nombre": nombre}
	var rol := str(d.get("rol", "aldeano"))
	n["rol"] = rol if rol in ROLES_NPC else "aldeano"
	var piel = d.get("piel", 1)
	if typeof(piel) == TYPE_STRING and str(piel).length() == 6 and Color.html_is_valid(str(piel)):
		n["piel"] = str(piel).to_lower()
	else:
		n["piel"] = clampi(int(piel) if typeof(piel) in [TYPE_INT, TYPE_FLOAT] else 1, 0, PIELES.size() - 1)
	var pelo_n := str(d.get("pelo", ""))
	n["pelo"] = pelo_n if PELOS.any(func(x): return x[0] == pelo_n) else ""
	n["color_pelo"] = _hex(d.get("color_pelo", ""), "282020")
	n["ojos"] = _hex(d.get("ojos", ""), "3c6ec8")
	var ropa := {}
	if d.get("ropa") is Dictionary:
		for hueco in PIEZAS_NPC:
			var r = d["ropa"].get(hueco)
			if r is Array and r.size() == 2 and str(r[0]) in PIEZAS_NPC[hueco]:
				ropa[hueco] = [str(r[0]), _hex(r[1], "8c7a5a")]
	n["ropa"] = ropa
	# arma (las de la Forja: daga, espada, lanza, hacha), a la espalda
	var arma = d.get("arma")
	if arma is Array and arma.size() == 2 and str(arma[0]) in ARMAS_NPC:
		n["arma"] = [str(arma[0]), _hex(arma[1], "c8ccd8")]
	# capas de «Mis hojas» del jugador (las hojas PNG que cargó en su dispositivo): capa -> [color, teñir]
	var hj := {}
	if d.get("hojas") is Dictionary:
		for c in CAPAS_HOJA:
			var v = d["hojas"].get(c[0])
			if v is Array and v.size() == 2:
				hj[c[0]] = [_hex(v[0], "c44628"), bool(v[1])]
	n["hojas"] = hj
	n["ojos_on"] = bool(d.get("ojos_on", true))
	n["pasear"] = bool(d.get("pasear", false))
	n["x"] = clampf(float(d.get("x", 240)) if typeof(d.get("x", 240)) in [TYPE_INT, TYPE_FLOAT] else 240.0, 30.0, 2370.0)
	var lineas: Array = []
	if d.get("dialogo") is Array:
		for l in d["dialogo"]:
			var t := str(l).strip_edges().left(140)
			if t != "" and lineas.size() < MAX_LINEAS_NPC:
				lineas.append(t)
	n["dialogo"] = lineas
	return n


static func _hex(v, defecto: String) -> String:
	var t := str(v).trim_prefix("#").to_lower()
	return t if t.length() == 6 and Color.html_is_valid(t) else defecto


## Tres tonos de piel de un NPC.
static func tonos_npc(n: Dictionary) -> Array:
	if typeof(n["piel"]) == TYPE_STRING:
		return tonos_de(Color.html(n["piel"]))
	return PIELES[int(n["piel"])][1]


## Añade (o sustituye si ya hay uno con ese nombre) un NPC desde su código. true si era válido.
func agregar_npc(codigo: String) -> bool:
	var n := decodificar_npc(codigo)
	if n.is_empty():
		return false
	for i in npcs.size():
		if npcs[i]["nombre"] == n["nombre"]:
			npcs[i] = n
			npcs_cambiados.emit()
			return true
	if npcs.size() >= MAX_NPCS:
		return false
	npcs.append(n)
	npcs_cambiados.emit()
	return true


func quitar_npc(i: int) -> void:
	if i >= 0 and i < npcs.size():
		npcs.remove_at(i)
		npcs_cambiados.emit()


## Los NPC fijos del juego (res://npcs/npcs.json: {"npcs": [código o diccionario, ...]}).
static func npcs_fijos() -> Array:
	var lista: Array = []
	if not FileAccess.file_exists("res://npcs/npcs.json"):
		return lista
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://npcs/npcs.json"))
	if typeof(d) != TYPE_DICTIONARY or not (d.get("npcs") is Array):
		return lista
	for e in d["npcs"]:
		var n: Dictionary = decodificar_npc(e) if typeof(e) == TYPE_STRING else (validar_npc(e) if e is Dictionary else {})
		if not n.is_empty():
			lista.append(n)
	return lista


func ruta_hoja(capa: String) -> String:
	return "user://hojas/%s.png" % capa


## Guarda una hoja PNG para una capa. Admite rejillas de 72 o 64 px con cualquier número de columnas:
## cada celda N pasa a la celda N de la rejilla del héroe (las de 64 px, centradas y apoyadas en el suelo).
## La imagen no se retoca: se conservan sus colores y su transparencia. Devuelve "" o el motivo del error.
func guardar_hoja(capa: String, bytes: PackedByteArray) -> String:
	if not CAPAS_HOJA.any(func(c): return c[0] == capa):
		return "Categoría desconocida"
	var img := Image.new()
	if img.load_png_from_buffer(bytes) != OK:
		return "No es un PNG válido"
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var cs := 0
	if w % 72 == 0 and h % 72 == 0:
		cs = 72
	elif w % 64 == 0 and h % 64 == 0:
		cs = 64
	if cs == 0:
		return "Medidas %dx%d: la hoja debe ser una rejilla de celdas de 72 o 64 px" % [w, h]
	var cols := w / cs
	var n := cols * (h / cs)
	var filas := maxi(12, ceili(n / 12.0))
	var out := Image.create(72 * 12, 72 * filas, false, Image.FORMAT_RGBA8)
	var dx := (72 - cs) / 2
	var dy := 72 - cs
	for i in n:
		out.blit_rect(img, Rect2i((i % cols) * cs, (i / cols) * cs, cs, cs), Vector2i((i % 12) * 72 + dx, (i / 12) * 72 + dy))
	DirAccess.make_dir_recursive_absolute("user://hojas")
	if out.save_png(ruta_hoja(capa)) != OK:
		return "No se pudo guardar la hoja"
	var antes: Dictionary = hojas.get(capa, {})
	hojas[capa] = {"tenir": bool(antes.get("tenir", capa == "cuerpo")), "color": str(antes.get("color", "c44628"))}
	guardar()
	hojas_cambiadas.emit()
	return ""


func textura_hoja(capa: String) -> Texture2D:
	if not hojas.has(capa) or not FileAccess.file_exists(ruta_hoja(capa)):
		return null
	var img := Image.load_from_file(ruta_hoja(capa))
	return ImageTexture.create_from_image(img) if img else null


func quitar_hoja(capa: String) -> void:
	hojas.erase(capa)
	if FileAccess.file_exists(ruta_hoja(capa)):
		DirAccess.remove_absolute(ruta_hoja(capa))
	guardar()
	hojas_cambiadas.emit()


func ajustar_hoja(capa: String, clave: String, valor) -> void:
	if hojas.has(capa):
		hojas[capa][clave] = valor
		guardar()
		hojas_cambiadas.emit()


func guardar() -> void:
	if afinidad != "" and afinidad not in nucleos.afinidades:
		nucleos.afinidades.insert(0, afinidad)  # la afinidad de nacimiento es la primera
	var t := tecnicas
	if not respaldo_prueba.is_empty():  # en la zona de entrenamiento la habilidad de prueba no se guarda
		t = tecnicas.duplicate(true)
		var e: String = respaldo_prueba["elemento"]
		if respaldo_prueba["receta"] == null:
			t.get(e, {}).erase(respaldo_prueba["ranura"])
		else:
			t[e][respaldo_prueba["ranura"]] = respaldo_prueba["receta"]
	var f := FileAccess.open(RUTA_GUARDADO, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"xp": xp, "tecnicas": t, "api_key": api_key, "modelo": modelo, "mejoras": mejoras,
			"piel": piel, "piel_libre": piel_libre, "color_ojos": color_ojos.to_html(false), "pelo": pelo, "nombre_pj": nombre_pj, "color_pelo": color_pelo.to_html(false), "afinidad": afinidad, "sacudida": sacudida, "numeros": numeros, "tactil": tactil,
			"nivel_pj": nivel_pj, "xp_pj": xp_pj, "puntos": puntos, "atributos": atributos,
			"mochila": mochila, "equipo": equipo, "hojas": hojas, "npcs": npcs, "nucleos": nucleos.a_dict(), "creadas": creadas}))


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
			if (e in ELEMENTOS or e == Habilidades.D.POSTURA_FISICA) and d["tecnicas"][e] is Dictionary:
				for r in d["tecnicas"][e]:
					var rec = Habilidades.desde_guardado(d["tecnicas"][e][r])
					if rec and rec["elemento"] == e and r in RANURAS:
						rec["ranura"] = r
						if not tecnicas.has(e):
							tecnicas[e] = {}
						tecnicas[e][r] = rec
	creadas = []
	if d.get("creadas") is Array:
		for c in d["creadas"]:
			if c is Dictionary:
				creadas.append(c)
	if d.get("mejoras") is Dictionary:
		for e in d["mejoras"]:
			if e in ELEMENTOS and d["mejoras"][e] is Dictionary:
				mejoras[e] = {}
				for n in d["mejoras"][e]:
					mejoras[e][n] = clampi(int(d["mejoras"][e][n]), 0, MEJORA_MAX)
	api_key = str(d.get("api_key", ""))
	modelo = str(d.get("modelo", modelo))
	piel = clampi(int(d.get("piel", 0)), 0, PIELES.size() - 1)
	hojas = {}
	if d.get("hojas") is Dictionary:
		for c in d["hojas"]:
			if d["hojas"][c] is Dictionary and FileAccess.file_exists(ruta_hoja(c)):
				hojas[c] = {"tenir": bool(d["hojas"][c].get("tenir", false)), "color": str(d["hojas"][c].get("color", "c44628"))}
	piel_libre = str(d.get("piel_libre", ""))
	if piel_libre != "" and not Color.html_is_valid(piel_libre):
		piel_libre = ""
	color_ojos = Color.from_string(str(d.get("color_ojos", "")), color_ojos)
	pelo = str(d.get("pelo", ""))
	nombre_pj = str(d.get("nombre_pj", "Viajero")).strip_edges().left(20)
	if nombre_pj == "":
		nombre_pj = "Viajero"
	if not PELOS.any(func(x): return x[0] == pelo):
		pelo = ""
	color_pelo = Color.from_string(str(d.get("color_pelo", "")), color_pelo)
	afinidad = str(d.get("afinidad", ""))
	if afinidad != "" and afinidad not in ELEMENTOS:
		afinidad = ""
	if afinidad != "":
		elemento_activo = afinidad
	sacudida = bool(d.get("sacudida", true))
	numeros = bool(d.get("numeros", true))
	tactil = bool(d.get("tactil", true))
	nivel_pj = clampi(int(d.get("nivel_pj", 1)), 1, NIVEL_MAX)
	xp_pj = maxi(0, int(d.get("xp_pj", 0)))
	puntos = maxi(0, int(d.get("puntos", 0)))
	atributos = atributos_iniciales()
	if d.get("atributos") is Dictionary:
		for a in ATRIBUTOS:
			atributos[a] = maxi(0, int(d["atributos"].get(a, 0)))
	mochila = []
	if d.get("mochila") is Array:
		for id in d["mochila"]:
			if OBJETOS.has(str(id)) and mochila.size() < MOCHILA_MAX:
				mochila.append(str(id))
	npcs = []
	if d.get("npcs") is Array:
		for e in d["npcs"]:
			if e is Dictionary and npcs.size() < MAX_NPCS:
				var n := validar_npc(e)
				if not n.is_empty():
					npcs.append(n)
	nucleos.desde_dict(d.get("nucleos") if d.get("nucleos") is Dictionary else {})
	equipo = {}
	if d.get("equipo") is Dictionary:
		for h0 in d["equipo"]:
			var id := str(d["equipo"][h0])
			var social := str(h0).begins_with(SOCIAL)
			var h := str(h0).trim_prefix(SOCIAL)
			h = HUECOS_VIEJOS.get(h, h)  # partidas de antes del 16/12
			if not (h in HUECOS and OBJETOS.has(id) and OBJETOS[id]["hueco"] == h):
				continue
			var clave := (SOCIAL if social else "") + h
			if equipo.has(clave):
				if mochila.size() < MOCHILA_MAX:
					mochila.append(id)  # amuleto y anillo viejos comparten ahora el hueco de accesorio
			else:
				equipo[clave] = id


func borrar_partida() -> void:
	nivel_pj = 1
	xp_pj = 0
	puntos = 0
	atributos = atributos_iniciales()
	mochila = []
	equipo = {}
	xp = xp_inicial()
	afinidad = ""
	piel = 0
	piel_libre = ""
	color_ojos = COLORES_OJOS[0]
	pelo = ""
	mejoras = {}
	creadas = []
	nucleos.desde_dict({})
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
		"bloquear": [KEY_I, KEY_V],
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
	var botones := {"saltar": JOY_BUTTON_A, "atacar": JOY_BUTTON_X, "tecnica": JOY_BUTTON_Y, "elemento": JOY_BUTTON_B, "menu": JOY_BUTTON_START, "bloquear": JOY_BUTTON_RIGHT_SHOULDER}
	for accion in botones:
		var jb := InputEventJoypadButton.new()
		jb.button_index = botones[accion]
		InputMap.action_add_event(accion, jb)
	for par in [["izquierda", JOY_AXIS_LEFT_X, -1.0], ["derecha", JOY_AXIS_LEFT_X, 1.0], ["arriba", JOY_AXIS_LEFT_Y, -1.0], ["abajo", JOY_AXIS_LEFT_Y, 1.0]]:
		var jm := InputEventJoypadMotion.new()
		jm.axis = par[1]
		jm.axis_value = par[2]
		InputMap.action_add_event(par[0], jm)
