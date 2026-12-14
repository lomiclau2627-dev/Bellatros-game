class_name Habilidades
extends RefCounted
## Creación de habilidades mágicas y físicas (Iluminación). La IA solo propone una configuración (una receta
## de piezas existentes); aquí el juego la valida, la ajusta, calcula su coste en PM/PF, la compara con las
## habilidades existentes y la guarda. Nunca se ejecuta nada que venga de la IA: solo números y nombres de piezas.
## Datos (costes, formas, exclusivas) en scripts/habilidades_datos.gd.

const D := preload("res://scripts/habilidades_datos.gd")


static func naturaleza(r: Dictionary) -> String:
	return "fisica" if str(r.get("naturaleza", "")) == "fisica" or str(r.get("elemento", "")) == D.POSTURA_FISICA else "magica"


static func nucleo_de(nat: String) -> String:
	return "fisico" if nat == "fisica" else "magico"


static func punto_de(nat: String) -> String:
	return "PF" if nat == "fisica" else "PM"


## Descripción estructurada de las piezas disponibles: es lo que ve la IA (y la prueba) para elegir.
static func catalogo(nat: String) -> Dictionary:
	var formas := {}
	for f in D.FORMAS[nat]:
		formas[f] = {"que_es": D.DESCRIPCION_FORMA[nat][f], "animacion": D.ANIMACION_FORMA[f]}
	var c := {"naturaleza": nat, "formas": formas, "efectos": D.EFECTOS[nat], "armas": D.ARMAS, "limites": Receta.LIMITES}
	if nat == "magica":
		var elems := {}
		for e in Datos.ELEMENTOS:
			elems[e] = {"categoria": Datos.categoria(e), "efecto_propio": Datos.efecto_de(e), "afin": e in Datos.nucleos.afinidades}
		c["elementos"] = elems
	return c


## Configuración limpia y dentro de los límites, o null. Valida todo lo que propone la IA.
static func validar(d, nat: String, con_tope := true) -> Variant:
	if typeof(d) != TYPE_DICTIONARY or nat not in D.NATURALEZAS:
		return null
	var copia: Dictionary = d.duplicate()
	if nat == "fisica":
		copia["elemento"] = "fuego"  # Receta.validar exige un elemento; el físico se pone después
	var r = Receta.validar(copia)
	if r == null:
		return null
	if str(d.get("forma", "")) not in D.FORMAS[nat]:
		r["forma"] = {"arriba": "oleada", "abajo": "oleada", "lado": "embestida"}.get(r["ranura"], D.FORMAS[nat][0])
	if r["efecto"] not in D.EFECTOS[nat]:
		r["efecto"] = "ninguno"
	if nat == "fisica":
		r["elemento"] = D.POSTURA_FISICA
		if r["forma"] == "arma_conjurada" and r["arma"] == "ninguna":
			r["arma"] = "espada"
	r["naturaleza"] = nat
	r["recargo"] = 0
	r["modificaciones"] = int(d.get("modificaciones", 0))
	if str(d.get("afinidad_id", "")) != "":
		r["afinidad_id"] = str(d["afinidad_id"])
	if con_tope:
		r = ajustar(r)
		r["recargo"] = recargo(r)
	return r


## Poder máximo permitido ahora mismo para esa naturaleza (y elemento).
static func tope(r: Dictionary) -> int:
	if naturaleza(r) == "fisica":
		return D.TOPE["base"] + D.TOPE["por_estrella"] * (1 + Datos.nucleos.etapa["fisico"])
	return D.TOPE["base"] + D.TOPE["por_nivel"] * Datos.nivel(r["elemento"]) + D.TOPE["por_etapa_magica"] * Datos.nucleos.etapa["magico"]


static func ajustar(r: Dictionary) -> Dictionary:
	var tope_r := tope(r)
	var orden := ["potencia", "cantidad", "duracion", "tamano", "velocidad"]
	var guardia := 0
	while Receta.puntos(r) > tope_r and guardia < 60:
		guardia += 1
		var mayor := ""
		var mejor := 0
		for k in orden:
			if r[k] - Receta.LIMITES[k][0] > mejor:
				mejor = r[k] - Receta.LIMITES[k][0]
				mayor = k
		if mayor == "":
			break
		r[mayor] = maxi(Receta.LIMITES[mayor][0], r[mayor] - (2 if mayor == "duracion" else 1))
	return r


# --- Costes -------------------------------------------------------------------------

## PM o PF que cuesta aprenderla.
static func coste_crear(r: Dictionary) -> int:
	return D.COSTE_CREAR["base"] + int(ceil(Receta.puntos(r) / float(D.COSTE_CREAR["divisor"])))


## PM o PF que cuesta cambiar una habilidad aprendida por la nueva versión. Nunca es 0.
static func coste_modificar(vieja: Dictionary, nueva: Dictionary) -> int:
	var subida := maxi(0, Receta.puntos(nueva) - Receta.puntos(vieja))
	var piezas := 0
	for k in ["forma", "arma", "efecto", "elemento"]:
		if str(vieja.get(k, "")) != str(nueva.get(k, "")):
			piezas += 1
	var valores := 0
	for k in Receta.LIMITES:
		if int(vieja.get(k, 0)) != int(nueva.get(k, 0)):
			valores += 1
	return D.COSTE_MODIFICAR["base"] + int(ceil(subida / float(D.COSTE_MODIFICAR["divisor"]))) + piezas * D.COSTE_MODIFICAR["por_pieza"] + (1 if valores >= 3 else 0)


## Maná (mágicas) o estamina (físicas) que gasta cada uso.
static func coste_uso(r: Dictionary) -> int:
	var c := float(Receta.coste_mana(r) + int(r.get("recargo", 0)))
	if naturaleza(r) == "fisica":
		return int(ceil(c * D.FACTOR_ESTAMINA * Datos.nucleos.bono("coste_fisico")))
	return int(ceil(c * Datos.nucleos.bono("coste_magico")))


# --- Comparación de potencia --------------------------------------------------------

## Ejes de comparación (mismas reglas para una bola de fuego y para un dragón de llamas).
static func ejes(r: Dictionary) -> Dictionary:
	var area: bool = r["forma"] in ["zona", "oleada", "cortina"]
	var alcance := {"proyectil": 1.3, "zona": 1.0, "oleada": 1.2, "cortina": 1.0, "embestida": 1.1, "muro": 0.8, "arma_conjurada": 0.9}
	var persiste: bool = r["forma"] in ["arma_conjurada", "zona", "muro"]
	return {
		"dano": 5.0 + r["potencia"] * 5.0,
		"alcance": alcance.get(r["forma"], 1.0) * (1.0 + 0.15 * (r["tamano"] - 1)),
		"duracion": (1.0 + 0.12 * r["duracion"]) if persiste else 1.0,
		"velocidad": 1.0 + 0.1 * (r["velocidad"] - 1),
		"objetivos": r["cantidad"] * (1.6 if area else 1.0),
		"efecto": 1.15 if r["efecto"] != "ninguno" else 1.0,
		"consumo": float(maxi(1, Receta.coste_mana(r) + int(r.get("recargo", 0)))),
	}


static func valor(r: Dictionary) -> float:
	var e := ejes(r)
	return e["dano"] * e["alcance"] * e["duracion"] * e["velocidad"] * e["objetivos"] * e["efecto"]


static func eficiencia(r: Dictionary) -> float:
	return valor(r) / ejes(r)["consumo"]


## Habilidades con las que se compara: las básicas y aprendidas del elemento (o las físicas aprendidas).
static func referencias(r: Dictionary) -> Array:
	var refs := []
	var elem: String = r["elemento"] if naturaleza(r) == "magica" else "fuego"
	for ra in Datos.RANURAS:
		var t = Datos.tecnica(elem, ra)
		if t != null:
			refs.append(t)
		if naturaleza(r) == "fisica":
			var f = Datos.tecnica(D.POSTURA_FISICA, ra)
			if f != null:
				refs.append(f)
	return refs


## Recargo de coste de uso para que ninguna habilidad rinda más que "fuerte" frente a las existentes.
static func recargo(r: Dictionary) -> int:
	var refs := referencias(r)
	if refs.is_empty():
		return 0
	var media := 0.0
	for t in refs:
		media += eficiencia(t)
	media /= refs.size()
	var sin := r.duplicate()
	sin["recargo"] = 0
	var ratio := eficiencia(sin) / maxf(media, 0.001)
	if ratio <= D.UMBRAL["fuerte"]:
		return 0
	var consumo: float = ejes(sin)["consumo"]
	return int(ceil(consumo * (ratio / D.UMBRAL["fuerte"] - 1.0)))


## Informe de comparación eje a eje: {"ratio", "veredicto", "lineas": [[eje, valor, media]]}.
static func comparar(r: Dictionary) -> Dictionary:
	var refs := referencias(r)
	var mio := ejes(r)
	var nombres := {"dano": "Daño", "alcance": "Alcance", "duracion": "Duración", "velocidad": "Velocidad",
		"objetivos": "Objetivos", "efecto": "Efectos", "consumo": "Consumo"}
	var lineas := []
	var media_ef := 0.0
	for k in nombres:
		var m := 0.0
		for t in refs:
			m += ejes(t)[k]
		m = m / refs.size() if refs.size() > 0 else mio[k]
		lineas.append([nombres[k], mio[k], m])
	for t in refs:
		media_ef += eficiencia(t)
	media_ef = media_ef / refs.size() if refs.size() > 0 else eficiencia(r)
	var ratio := eficiencia(r) / maxf(media_ef, 0.001)
	var veredicto := "equilibrada"
	if ratio < D.UMBRAL["debil"]:
		veredicto = "más débil que tus técnicas"
	elif ratio > D.UMBRAL["fuerte"] * 1.01:
		veredicto = "más fuerte que tus técnicas"
	return {"ratio": ratio, "veredicto": veredicto, "lineas": lineas, "referencias": refs.size()}


# --- Aprender, modificar y técnicas exclusivas ------------------------------------------

## Lo que hay ahora en esa ranura y que se cambiaría (solo si es aprendida: las básicas se sustituyen sin más).
static func actual(r: Dictionary):
	var t = Datos.tecnica(r["elemento"], r["ranura"])
	return t if t != null and t.get("aprendida", false) else null


## Coste real de aceptar: crear o modificar según si la ranura ya tiene una habilidad aprendida.
static func coste_aceptar(r: Dictionary) -> int:
	var a = actual(r)
	if a != null:
		return coste_modificar(a, r)
	return coste_crear(r)


static func puede_pagar(r: Dictionary) -> bool:
	return Datos.nucleos.puntos[nucleo_de(naturaleza(r))] >= coste_aceptar(r)


## Paga los puntos y la guarda. Solo aquí se descuentan PM/PF. Devuelve false si no llega.
static func aceptar(r: Dictionary) -> bool:
	var nat := naturaleza(r)
	var n := nucleo_de(nat)
	var coste := coste_aceptar(r)
	if Datos.nucleos.puntos[n] < coste:
		return false
	var a = actual(r)
	Datos.nucleos.puntos[n] -= coste
	r = r.duplicate()
	r["aprendida"] = true
	if a != null:
		r["modificaciones"] = int(a.get("modificaciones", 0)) + 1
	_poner(r)
	var que := "Modificada" if a != null else "Creada"
	# historial completo: la versión aceptada y, si es una modificación, la versión anterior (para comparar)
	Datos.creadas.append({"nombre": r["nombre"], "naturaleza": nat, "elemento": r["elemento"], "ranura": r["ranura"],
		"forma": r["forma"], "coste": coste, "punto": punto_de(nat), "accion": que.to_lower(), "antes": a["nombre"] if a != null else "",
		"descripcion": r.get("descripcion", ""), "fecha": Time.get_datetime_string_from_system(false, true),
		"modificaciones": int(r.get("modificaciones", 0)), "version": _resumen(r), "anterior": _resumen(a) if a != null else {}})
	Datos.nucleos.historial.append("%s %s (%s, -%d %s)" % [que, r["nombre"], D.NOMBRE_NATURALEZA[nat], coste, punto_de(nat)])
	Datos.nucleos.cambiado.emit()
	return true


## Copia ligera de una habilidad para el historial (solo sus piezas y números).
static func _resumen(r: Dictionary) -> Dictionary:
	var res := {}
	for k in ["nombre", "forma", "arma", "efecto", "elemento", "potencia", "cantidad", "tamano", "velocidad", "duracion"]:
		if r.has(k):
			res[k] = r[k]
	return res


static func _poner(r: Dictionary) -> void:
	var e: String = r["elemento"]
	if not Datos.tecnicas.has(e):
		Datos.tecnicas[e] = {}
	Datos.tecnicas[e][r["ranura"]] = r
	Datos.cambio_estado.emit()
	Datos.guardar()


## Técnica exclusiva (maestros, libros, rituales...). No pasa por el creador ni por sus límites.
static func exclusiva(id: String) -> Variant:
	if not D.EXCLUSIVAS.has(id):
		return null
	var x: Dictionary = D.EXCLUSIVAS[id].duplicate()
	x["elemento"] = x.get("elemento", D.POSTURA_FISICA) if x["naturaleza"] == "magica" else D.POSTURA_FISICA
	x["exclusiva_id"] = id
	x["aprendida"] = true
	x["recargo"] = 0
	x["modificaciones"] = 0
	return x


static func conceder_exclusiva(id: String) -> String:
	var x = exclusiva(id)
	if x == null:
		return ""
	_poner(x)
	Datos.creadas.append({"nombre": x["nombre"], "naturaleza": x["naturaleza"], "elemento": x["elemento"], "ranura": x["ranura"],
		"forma": x["forma"], "coste": 0, "accion": "exclusiva", "antes": "", "descripcion": x["descripcion"]})
	return "Técnica exclusiva: %s (%s)" % [x["nombre"], x["origen"]]


## Al cargar: valida una habilidad guardada (las exclusivas se rehacen desde sus datos).
static func desde_guardado(bruta) -> Variant:
	if not (bruta is Dictionary and bruta.get("aprendida", false)):
		return null
	if str(bruta.get("exclusiva_id", "")) != "":
		var x = exclusiva(str(bruta["exclusiva_id"]))
		if x != null:
			x["ranura"] = str(bruta.get("ranura", x["ranura"]))
		return x
	var guardado_recargo := int(bruta.get("recargo", 0))
	var r = validar(bruta, naturaleza(bruta), false)
	if r == null:
		return null
	r["nombre"] = str(bruta.get("nombre", r["nombre"])).substr(0, 28)
	r["recargo"] = maxi(r["recargo"], guardado_recargo)  # nunca abarata al cargar
	r["aprendida"] = true
	return r


# --- Técnicas de afinidad ------------------------------------------------------------

## Técnicas extra que abren las afinidades que tiene el personaje (en el orden de sus afinidades).
## Cada una es una propuesta {elemento, ranura, ...} lista para la vista previa; aún no está aprendida.
static func de_afinidad() -> Array:
	var res := []
	for e in Datos.nucleos.afinidades:
		for t in D.DE_AFINIDAD.get(e, []):
			var r: Dictionary = t.duplicate()
			r["elemento"] = e
			r["naturaleza"] = "magica"
			r["afinidad_id"] = t["id"]
			res.append(r)
	return res


## ¿Ya está aprendida esa técnica de afinidad en alguna ranura?
static func afinidad_aprendida(id: String) -> bool:
	for e in Datos.tecnicas:
		for ran in Datos.tecnicas[e]:
			var t = Datos.tecnicas[e][ran]
			if t is Dictionary and str(t.get("afinidad_id", "")) == id:
				return true
	return false
