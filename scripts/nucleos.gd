class_name Nucleos
extends RefCounted
## Lógica de los dos núcleos (mágico y físico) de Meditar: experiencia general, PM y PF, mejoras por ciclos,
## evolución, bonos a los atributos, afinidades elementales y ruleta. Los datos están en NucleosDatos.
## Vive dentro de Datos (Datos.nucleos) y se guarda con la partida.

signal cambiado
signal evolucionado(nucleo: String, etapa: int)
signal subetapa_cambiada(grado: int)  # el núcleo mágico pasa de oscuro a medio o de medio a claro

const NUCLEOS := ["magico", "fisico"]
const D := preload("res://scripts/nucleos_datos.gd")

var experiencia := 0  # experiencia general, sin convertir
var puntos := {"magico": 0, "fisico": 0}  # PM y PF
## Evoluciones hechas: en el mágico, el color (0 = negro ... 6 = blanco); en el físico, la estrella (0 = primera).
## La subetapa del mágico (oscuro, medio, claro) no se guarda: sale de las mejoras del ciclo (subetapa()).
var etapa := {"magico": 0, "fisico": 0}
var ciclo := {"magico": 0, "fisico": 0}  # ciclos completados (= evoluciones hechas)
var mejoras_ciclo := {"magico": 0, "fisico": 0}  # mejoras compradas en el ciclo actual
var mejoras := {}  # id -> nivel (permanente)
var afinidades: Array = []  # afinidades desbloqueadas
var tiradas := 0  # tiradas de ruleta pendientes (una por evolución mágica)
var historial: Array = []  # sucesos para el registro (recompensas, ruleta, evoluciones)


static func nombre_punto(n: String) -> String:
	return "PM" if n == "magico" else "PF"


# --- Etapas -------------------------------------------------------------------

func etapa_max(n: String) -> int:
	return D.COLORES_MAGICO.size() - 1 if n == "magico" else D.ESTRELLAS.size() - 1


## Color del núcleo mágico (índice de color: 0 = negro).
func color_magico(e: int = -1) -> Array:
	if e < 0:
		e = etapa["magico"]
	return D.COLORES_MAGICO[clampi(e, 0, D.COLORES_MAGICO.size() - 1)]


## Subetapa del núcleo mágico (0 oscuro, 1 medio, 2 claro) según el porcentaje de mejoras del ciclo actual.
func subetapa() -> int:
	var nec := mejoras_necesarias("magico")
	var frac := float(mejoras_ciclo["magico"]) / float(maxi(1, nec))
	var s := 0
	for k in D.SUBETAPA_UMBRAL.size():
		if frac >= float(D.SUBETAPA_UMBRAL[k]) - 0.0001:
			s = k
	return s


## Mejoras del ciclo necesarias para llegar a la subetapa k del color actual.
func mejoras_para_subetapa(k: int) -> int:
	return int(ceil(float(D.SUBETAPA_UMBRAL[k]) * mejoras_necesarias("magico") - 0.0001))


## Grado visual del mágico: color * 3 + subetapa (0 = negro oscuro ... 20 = blanco claro).
func grado_magico() -> int:
	return etapa["magico"] * D.SUBETAPAS.size() + subetapa()


## Nombre de la etapa. En el mágico, la del color actual lleva su subetapa real; otro color, «oscuro».
func nombre_etapa(n: String, e: int = -1) -> String:
	if e < 0:
		e = etapa[n]
	if n == "magico":
		var sub := subetapa() if e == etapa["magico"] else 0
		return "Núcleo %s %s" % [color_magico(e)[1].to_lower(), D.SUBETAPAS[sub]]
	return "%s estrella" % D.ESTRELLAS[e]


## Color del núcleo mágico para un grado (color * 3 + subetapa; -1 = el actual): oscuro más apagado, claro más brillante.
func tono_magico(g: int = -1) -> Color:
	if g < 0:
		g = grado_magico()
	var c: Color = color_magico(g / D.SUBETAPAS.size())[2]
	match g % D.SUBETAPAS.size():
		0: return c.darkened(0.35)
		2: return c.lightened(0.25)
	return c


# --- Experiencia y conversión ---------------------------------------------------

func ganar_exp(cantidad: int, motivo: String = "") -> void:
	if cantidad <= 0:
		return
	experiencia += cantidad
	if motivo != "":
		_anotar("+%d EXP (%s)" % [cantidad, motivo])
	cambiado.emit()


## EXP total para llegar a la etapa `meta` desde cero, comprando siempre la mejora más barata disponible.
## Sirve para comparar el esfuerzo de los dos núcleos (equilibrio), no cambia la partida.
func exp_hasta(n: String, meta: int) -> int:
	var copia = get_script().new()
	var total := 0
	while copia.etapa[n] < meta:
		var falta: int = copia.mejoras_necesarias(n) - copia.mejoras_ciclo[n]
		var pts := 0
		if falta > 0:
			var baratas: Array = copia.mejoras_de(n).filter(func(m): return copia.etapa[n] >= int(m["etapa"]) and copia.nivel_mejora(m["id"]) < int(m["max"]))
			if baratas.is_empty():
				return -1  # el catálogo no alcanza para completar el ciclo
			baratas.sort_custom(func(a, b): return copia.coste_mejora(a["id"]) < copia.coste_mejora(b["id"]))
			var id: String = baratas[0]["id"]
			pts = copia.coste_mejora(id)
			total += pts * copia.exp_por_punto(n)
			copia.puntos[n] += pts
			if not copia.comprar_mejora(id):
				return -2
		else:
			pts = copia.coste_evolucion(n)
			total += pts * copia.exp_por_punto(n)
			copia.puntos[n] += pts
			if not copia.evolucionar(n):
				return -3
	return total


## EXP necesaria para 1 punto de ese núcleo. Sube con la etapa; la mejora de experiencia mágica la abarata.
func exp_por_punto(n: String) -> int:
	var c: Dictionary = D.CONVERSION[n]
	var v := float(c["base"] + c["por_etapa"] * etapa[n])
	if n == "magico":
		v /= bono("exp_magica")
	return maxi(1, int(round(v)))


func puede_convertir(n: String) -> bool:
	return experiencia >= exp_por_punto(n)


## Convierte EXP en puntos del núcleo elegido. Devuelve cuántos puntos dio.
func convertir(n: String, cantidad_puntos: int = 1) -> int:
	var dados := 0
	while dados < cantidad_puntos and puede_convertir(n):
		experiencia -= exp_por_punto(n)
		puntos[n] += 1
		dados += 1
	if dados > 0:
		cambiado.emit()
	return dados


## Recompensa directa (misiones, objetos, NPC, rituales): {"exp", "pm", "pf", "afinidad"}.
func conceder(r: Dictionary, motivo: String = "") -> Array:
	var partes := []
	if int(r.get("exp", 0)) > 0:
		experiencia += int(r["exp"])
		partes.append("+%d EXP" % int(r["exp"]))
	if int(r.get("pm", 0)) > 0:
		puntos["magico"] += int(r["pm"])
		partes.append("+%d PM" % int(r["pm"]))
	if int(r.get("pf", 0)) > 0:
		puntos["fisico"] += int(r["pf"])
		partes.append("+%d PF" % int(r["pf"]))
	if str(r.get("afinidad", "")) != "":
		partes.append_array(obtener_afinidad(str(r["afinidad"])))
	if str(r.get("tecnica", "")) != "":  # técnica exclusiva (maestros, libros, rituales...)
		var t := Habilidades.conceder_exclusiva(str(r["tecnica"]))
		if t != "":
			partes.append(t)
	if not partes.is_empty():
		_anotar("%s: %s" % [motivo if motivo != "" else "Recompensa", ", ".join(partes)])
	cambiado.emit()
	return partes


func conceder_recompensa(id: String) -> Array:
	var tabla: Dictionary = D.RECOMPENSAS if D.RECOMPENSAS.has(id) else Habilidades.D.RECOMPENSAS_TECNICA
	if not tabla.has(id):
		return []
	return conceder(tabla[id], tabla[id]["nombre"])


# --- Mejoras y ciclos -------------------------------------------------------------

func mejora_def(id: String) -> Dictionary:
	for m in D.MEJORAS:
		if m["id"] == id:
			return m
	return {}


func mejoras_de(n: String) -> Array:
	return D.MEJORAS.filter(func(m): return m["nucleo"] == n)


func nivel_mejora(id: String) -> int:
	return int(mejoras.get(id, 0))


func coste_mejora(id: String) -> int:
	var m := mejora_def(id)
	return int(m["coste"]) + nivel_mejora(id)


func mejoras_necesarias(n: String) -> int:
	var t: Array = D.MEJORAS_POR_CICLO[n]
	return int(t[mini(ciclo[n], t.size() - 1)])


## "" si se puede comprar; si no, el motivo.
func motivo_no_mejora(id: String) -> String:
	var m := mejora_def(id)
	if m.is_empty():
		return "No existe"
	var n: String = m["nucleo"]
	if nivel_mejora(id) >= int(m["max"]):
		return "Nivel máximo"
	if etapa[n] < int(m["etapa"]):
		return "Requiere " + nombre_etapa(n, int(m["etapa"]))
	if mejoras_ciclo[n] >= mejoras_necesarias(n) and etapa[n] < etapa_max(n):
		return "Ciclo completo: evoluciona"
	if puntos[n] < coste_mejora(id):
		return "Faltan %s" % nombre_punto(n)
	return ""


func comprar_mejora(id: String) -> bool:
	if motivo_no_mejora(id) != "":
		return false
	var m := mejora_def(id)
	var n: String = m["nucleo"]
	var sub_antes := subetapa()
	puntos[n] -= coste_mejora(id)
	mejoras[id] = nivel_mejora(id) + 1
	mejoras_ciclo[n] += 1
	if n == "magico" and subetapa() != sub_antes:
		_anotar("El núcleo pasa a " + nombre_etapa("magico"))
		subetapa_cambiada.emit(grado_magico())
	cambiado.emit()
	return true


# --- Evolución --------------------------------------------------------------------

func coste_evolucion(n: String) -> int:
	var c: Dictionary = D.COSTE_EVOLUCION[n]
	return int(c["base"] + c["por_etapa"] * etapa[n])


func motivo_no_evolucion(n: String) -> String:
	if etapa[n] >= etapa_max(n):
		return "Etapa máxima" if n == "magico" else "La 8ª y 9ª estrella aún no existen en el lore"
	if mejoras_ciclo[n] < mejoras_necesarias(n):
		return "Faltan mejoras (%d/%d)" % [mejoras_ciclo[n], mejoras_necesarias(n)]
	if puntos[n] < coste_evolucion(n):
		return "Faltan %s (%d)" % [nombre_punto(n), coste_evolucion(n)]
	return ""


## Lo que va a pasar al evolucionar (para la ventana previa): etapa nueva, coste, bonos que suben,
## mejoras que se abren, mejoras que pedirá el ciclo siguiente y si da tirada de ruleta.
func vista_evolucion(n: String) -> Dictionary:
	var v := {"nucleo": n, "posible": motivo_no_evolucion(n) == "", "motivo": motivo_no_evolucion(n),
		"desde": nombre_etapa(n), "hasta": "", "coste": coste_evolucion(n), "puntos": puntos[n],
		"bonos": [], "mejoras_nuevas": [], "mejoras_siguiente_ciclo": 0, "tirada": n == "magico"}
	if etapa[n] >= etapa_max(n):
		return v
	var sig: int = etapa[n] + 1
	v["hasta"] = nombre_etapa(n, sig)
	var cfg: Dictionary = D.BONO_EVOLUCION[n]
	for a in cfg["atributos"]:
		var antes := bono(a)
		v["bonos"].append({"atributo": a, "nombre": D.ATRIBUTOS[a]["nombre"], "antes": antes, "despues": antes + float(cfg["pct"])})
	for m in mejoras_de(n):
		if int(m["etapa"]) == sig:
			v["mejoras_nuevas"].append(m["nombre"])
	var t: Array = D.MEJORAS_POR_CICLO[n]
	v["mejoras_siguiente_ciclo"] = int(t[mini(ciclo[n] + 1, t.size() - 1)])
	return v


func evolucionar(n: String) -> bool:
	if motivo_no_evolucion(n) != "":
		return false
	puntos[n] -= coste_evolucion(n)
	etapa[n] += 1
	ciclo[n] += 1
	mejoras_ciclo[n] = 0
	if n == "magico":
		tiradas += 1
	_anotar("Evolución: " + nombre_etapa(n))
	evolucionado.emit(n, etapa[n])
	cambiado.emit()
	return true


# --- Bonos a los atributos ----------------------------------------------------------

## Multiplicador de un atributo (mejoras + evoluciones). Los "inversos" (coste) devuelven < 1.
func bono(atributo: String) -> float:
	var suma := 0.0
	for m in D.MEJORAS:
		if m["atributo"] == atributo:
			suma += float(m["valor"]) * nivel_mejora(m["id"])
	var info: Dictionary = D.ATRIBUTOS.get(atributo, {})
	var n: String = info.get("nucleo", "")
	if n != "" and atributo in D.BONO_EVOLUCION[n]["atributos"]:
		suma += float(D.BONO_EVOLUCION[n]["pct"]) * etapa[n]
	if info.get("inverso", false):
		return maxf(0.4, 1.0 - suma)
	return 1.0 + suma


# --- Afinidades y ruleta ----------------------------------------------------------

## Porcentajes [nada, básica, evolucionada/fusión, especial] para un color del núcleo mágico (-1 = el actual).
func probabilidades(e: int = -1) -> Array:
	if e < 0:
		e = etapa["magico"]
	var orden: Array = D.COLORES_MAGICO.map(func(c): return c[0])
	var i: int = clampi(e, 0, orden.size() - 1)  # un juego de porcentajes por color
	var propio = D.RULETA.get(orden[i])
	if propio is Array:
		return propio
	var a := i - 1
	while a > 0 and not (D.RULETA.get(orden[a]) is Array):
		a -= 1
	var b := i + 1
	while b < orden.size() - 1 and not (D.RULETA.get(orden[b]) is Array):
		b += 1
	var pa: Array = D.RULETA[orden[a]]
	var pb: Array = D.RULETA[orden[b]]
	var t := float(i - a) / float(b - a)
	var res := []
	for k in 4:
		res.append(lerpf(pa[k], pb[k], t))
	return res


## Elige categoría con las probabilidades dadas. `azar` en [0, 100) para pruebas controladas.
static func categoria_por_azar(probs: Array, azar: float) -> int:
	var acum := 0.0
	for k in probs.size():
		acum += float(probs[k])
		if azar < acum:
			return k
	return probs.size() - 1


static func elementos_categoria(k: int) -> Array:
	match k:
		1: return Datos.CATEGORIAS["Base"]
		2: return Datos.CATEGORIAS["Alterado"] + Datos.CATEGORIAS["Fusión"]
		3: return Datos.CATEGORIAS["Especial"]
	return []


## Gasta una tirada. Devuelve {categoria, elemento, mensajes}. azar/indice solo para pruebas.
func tirar_ruleta(azar: float = -1.0, indice: int = -1) -> Dictionary:
	if tiradas <= 0:
		return {}
	tiradas -= 1
	if azar < 0.0:
		azar = randf() * 100.0
	var k := categoria_por_azar(probabilidades(), azar)
	var res := {"categoria": k, "elemento": "", "mensajes": []}
	if k == 0:
		res["mensajes"] = ["Esta vez el maná no te revela ninguna afinidad."]
	else:
		var lista := elementos_categoria(k)
		var el: String = lista[indice % lista.size()] if indice >= 0 else lista[randi() % lista.size()]
		res["elemento"] = el
		res["mensajes"] = obtener_afinidad(el)
	_anotar("Ruleta: " + " ".join(res["mensajes"]))
	cambiado.emit()
	return res


## Aplica una afinidad: nueva, repetida (puede evolucionar) y fusiones que se completen.
func obtener_afinidad(el: String) -> Array:
	var msgs := []
	if el not in Datos.ELEMENTOS:
		return msgs
	if el in afinidades:
		var evo: String = D.EVOLUCION_ELEMENTO.get(el, "")
		if evo != "" and evo not in afinidades:
			afinidades.append(evo)
			msgs.append("%s repetido: evoluciona a %s." % [Datos.nombre(el), Datos.nombre(evo)])
		else:
			msgs.append("%s repetido: ya dominas todo lo que da." % Datos.nombre(el))
	else:
		afinidades.append(el)
		msgs.append("Nueva afinidad: %s." % Datos.nombre(el))
	for f in D.FUSIONES:
		if f["da"] in afinidades:
			continue
		if f["de"].all(func(x): return x in afinidades):
			afinidades.append(f["da"])
			msgs.append("%s + %s se funden: %s." % [Datos.nombre(f["de"][0]), Datos.nombre(f["de"][1]), Datos.nombre(f["da"])])
	return msgs


func _anotar(t: String) -> void:
	historial.append(t)
	if historial.size() > 40:
		historial.pop_front()


# --- Guardado ---------------------------------------------------------------------

func a_dict() -> Dictionary:
	return {"version": 2, "exp": experiencia, "puntos": puntos, "etapa": etapa, "ciclo": ciclo, "mejoras_ciclo": mejoras_ciclo,
		"mejoras": mejoras, "afinidades": afinidades, "tiradas": tiradas, "historial": historial}


func desde_dict(d: Dictionary) -> void:
	experiencia = maxi(0, int(d.get("exp", 0)))
	tiradas = maxi(0, int(d.get("tiradas", 0)))
	var antigua := int(d.get("version", 1)) < 2  # antes del 14/12 cada subetapa mágica era una evolución
	for n in NUCLEOS:
		puntos[n] = maxi(0, int(d.get("puntos", {}).get(n, 0)))
		var e := int(d.get("etapa", {}).get(n, 0))
		var c := int(d.get("ciclo", {}).get(n, 0))
		if antigua and n == "magico":
			e /= D.SUBETAPAS.size()
			c = e
		etapa[n] = clampi(e, 0, etapa_max(n))
		ciclo[n] = maxi(0, c)
		mejoras_ciclo[n] = maxi(0, int(d.get("mejoras_ciclo", {}).get(n, 0)))
	mejoras = {}
	if d.get("mejoras") is Dictionary:
		for id in d["mejoras"]:
			var m := mejora_def(str(id))
			if not m.is_empty():
				mejoras[str(id)] = clampi(int(d["mejoras"][id]), 0, int(m["max"]))
	afinidades = []
	if d.get("afinidades") is Array:
		for e in d["afinidades"]:
			if str(e) in Datos.ELEMENTOS and str(e) not in afinidades:
				afinidades.append(str(e))
	historial = []
	if d.get("historial") is Array:
		for h in d["historial"]:
			historial.append(str(h))
