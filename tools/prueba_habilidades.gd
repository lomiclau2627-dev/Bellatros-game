extends Node
## Prueba automática de la creación de habilidades (Fase 1, parte 2): mágica y física con el proveedor de IA
## (sin clave = intérprete local), vista previa, zona de entrenamiento, que no se cobra antes de aceptar,
## modificación con coste, técnicas exclusivas, comparación de potencia y guardado/carga.
## Uso: godot --headless res://tools/prueba_habilidades.tscn  (con xvfb-run y -- --capturas=dir saca imágenes)

var fallos := 0
var capturas := ""


func _ok(cond: bool, texto: String) -> void:
	if cond:
		print("ok   ", texto)
	else:
		fallos += 1
		printerr("FALLO ", texto)


func _capturar(nombre: String) -> void:
	if capturas != "":
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [capturas, nombre])


func _esperar(seg: float) -> void:
	var t := 0.0
	while t < seg:
		await get_tree().process_frame
		t += 1.0 / 60.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capturas="):
			capturas = a.split("=")[1]
	Datos.borrar_partida()
	Datos.api_key = ""
	Datos.afinidad = "fuego"
	add_child(load("res://escenas/juego.tscn").instantiate())
	_probar.call_deferred()


func _entrenamiento(juego) -> Node:
	for c in juego.get_children():
		if c.get_script() == preload("res://scripts/entrenamiento.gd"):
			return c
	return null


func _probar() -> void:
	await _esperar(0.3)
	var juego = get_child(0)
	for c in juego.get_children():
		if c.get_script() == preload("res://scripts/inicio.gd"):
			c._empezar_juego()
	get_tree().paused = false
	await _esperar(0.3)
	var nu: Nucleos = Datos.nucleos
	var h: Heroe = juego.heroe
	var f = juego.forja
	nu.conceder({"pm": 12, "pf": 12}, "Prueba")
	_ok(not ProveedorIA.hay_ia() and "local" in ProveedorIA.nombre_proveedor(), "sin clave: proveedor local marcado como provisional")
	_ok(JSON.stringify(ProveedorIA.esquema("fisica")).find("\"elemento\"") == -1, "esquema físico sin elemento (no hay híbridas)")
	_ok(Habilidades.catalogo("magica")["formas"].size() == 7 and Habilidades.catalogo("fisica")["formas"].size() == 4, "catálogo de piezas por naturaleza")

	# 14. habilidad mágica descrita libremente
	f.abrir()
	f._naturaleza.select(0)
	f._elemento.select(Datos.ELEMENTOS.find("fuego"))
	f._ranura.select(0)
	f._texto.text = "invoco un pájaro de fuego enorme que atraviesa a los enemigos"
	f._pulsar_forjar()
	await _esperar(0.2)
	var mag = f._receta
	_ok(mag != null and mag["naturaleza"] == "magica" and mag["elemento"] == "fuego", "14. habilidad mágica creada")
	_ok(mag != null and mag["efecto"] == "perforar" and mag["tamano"] == 3, "la configuración recoge la descripción (perfora, grande)")
	_ok(not f._probar.disabled and not f._aprender.disabled, "vista previa con Probar y Aceptar")
	_ok("Frente a tus" in f._resultado.text, "vista previa compara con las técnicas existentes")
	_capturar("1_vista_previa_magica")
	_ok(nu.puntos["magico"] == 12, "17. vista previa no cobra PM")

	# 16. zona de entrenamiento con la mágica
	f._pulsar_probar()
	await _esperar(0.3)
	var ent = _entrenamiento(juego)
	_ok(ent != null and not f.visible and not get_tree().paused, "16. zona de entrenamiento abierta")
	_ok(Datos.tecnica("fuego", "neutro")["nombre"] == mag["nombre"], "la habilidad de prueba está en su ranura")
	Datos.guardar()
	var txt := FileAccess.get_file_as_string(Datos.RUTA_GUARDADO)
	_ok(not (mag["nombre"] in txt), "guardar durante la prueba no guarda la habilidad de prueba")
	var mana0 := h.mana
	h._t_tecnica = 0
	h._tecnica()
	await _esperar(1.6)
	_capturar("2_entrenamiento_magica")
	_ok(h.mana < mana0, "la habilidad gasta Maná en la prueba")
	_ok(ent.dano_total() > 0, "los muñecos reciben daño (%d)" % ent.dano_total())
	_ok(get_tree().get_nodes_in_group("enemigos").all(func(e): return e.muneco), "los bandidos se apartan durante la prueba")
	_ok(nu.puntos["magico"] == 12, "17. probar no cobra PM")
	ent.terminar(false)
	await _esperar(0.2)
	_ok(f.visible and Datos.tecnica("fuego", "neutro")["nombre"] == "Bola de fuego", "volver a editar restaura la ranura")
	_ok(get_tree().get_nodes_in_group("enemigos").filter(func(e): return e.muneco).is_empty(), "los muñecos desaparecen")

	# aceptar: ahora sí cobra
	var coste_mag := Habilidades.coste_aceptar(mag)
	f._pulsar_aprender()
	_ok(nu.puntos["magico"] == 12 - coste_mag and coste_mag > 0, "aceptar cobra %d PM" % coste_mag)
	_ok(Datos.tecnica("fuego", "neutro")["nombre"] == mag["nombre"], "la habilidad mágica queda aprendida")

	# 15. habilidad física
	f.abrir()
	f._naturaleza.select(1)
	f._naturaleza.item_selected.emit(1)
	f._ranura.select(0)
	f._texto.text = "cargo con todo el cuerpo a gran velocidad y derribo a los enemigos"
	f._pulsar_forjar()
	await _esperar(0.2)
	var fis = f._receta
	_ok(fis != null and fis["naturaleza"] == "fisica" and fis["elemento"] == "fisico", "15. habilidad física creada")
	_ok(fis != null and fis["forma"] == "embestida" and fis["efecto"] == "empuje", "física: embestida que empuja")
	_capturar("3_vista_previa_fisica")
	f._pulsar_probar()
	await _esperar(0.3)
	ent = _entrenamiento(juego)
	var est0 := h.estamina
	var mana1 := h.mana
	h._t_tecnica = 0
	h._tecnica()
	await _esperar(0.05)
	_ok(h.estamina < est0 and h.mana == mana1, "la física gasta Estamina, no Maná")
	await _esperar(1.0)
	_capturar("4_entrenamiento_fisica")
	_ok(ent.dano_total() > 0, "16. la física daña a los muñecos (%d)" % ent.dano_total())
	_ok(nu.puntos["fisico"] == 12, "17. probar no cobra PF")
	var coste_fis := Habilidades.coste_aceptar(fis)
	ent.terminar(true)  # Aceptar desde la zona de entrenamiento
	await _esperar(0.2)
	_ok(nu.puntos["fisico"] == 12 - coste_fis and nu.puntos["magico"] == 12 - coste_mag, "aceptar cobra %d PF y no toca los PM" % coste_fis)
	_ok(Datos.tecnica("fisico", "neutro") != null, "la física queda en la postura física")

	# arma física (técnica de arma) se ejecuta sin errores
	var arma = Habilidades.validar({"forma": "arma_conjurada", "arma": "lanza", "potencia": 3, "duracion": 4, "nombre": "Lanza firme"}, "fisica")
	_ok(arma["elemento"] == "fisico" and arma["arma"] == "lanza", "técnica de arma física validada")
	Magia.lanzar(h, arma, "neutro")
	await _esperar(0.3)
	Magia.quitar_armas(h)

	# 18. modificar con coste
	f.abrir()
	f._naturaleza.select(0)
	f._naturaleza.item_selected.emit(0)
	f._elemento.select(Datos.ELEMENTOS.find("fuego"))
	f._ranura.select(0)
	f._texto.text = "tres pájaros de fuego gigantes y rápidos que queman"
	f._pulsar_forjar()
	await _esperar(0.2)
	var nueva = f._receta
	var cm := Habilidades.coste_aceptar(nueva)
	_ok(Habilidades.actual(nueva) != null and cm >= 1, "18. modificar tiene coste (%d PM)" % cm)
	_ok("Modificar" in f._aprender.text and "Modifica" in f._resultado.text, "la vista previa avisa de que modifica")
	_capturar("5_modificar")
	var pm0: int = nu.puntos["magico"]
	f._pulsar_aprender()
	_ok(nu.puntos["magico"] == pm0 - cm, "modificar cobra lo calculado")
	_ok(int(Datos.tecnica("fuego", "neutro").get("modificaciones", 0)) == 1, "se anota la modificación")
	var ult: Dictionary = Datos.creadas[-1]
	_ok(ult["accion"] == "modificada" and not ult["anterior"].is_empty() and ult["version"]["nombre"] == Datos.tecnica("fuego", "neutro")["nombre"] and ult.has("fecha"), "el historial guarda la versión nueva y la anterior")
	var igual = Datos.tecnica("fuego", "neutro").duplicate()
	_ok(Habilidades.coste_modificar(igual, igual) >= 1, "ninguna modificación es gratis")

	# equilibrio: una versión muy eficaz paga recargo; el creador no pasa sus límites
	var bola = Habilidades.validar({"forma": "proyectil", "elemento": "fuego", "potencia": 2, "cantidad": 1, "tamano": 2, "velocidad": 2, "nombre": "Bola"}, "magica")
	var dragon = Habilidades.validar({"forma": "proyectil", "elemento": "fuego", "potencia": 2, "cantidad": 1, "tamano": 2, "velocidad": 2, "nombre": "Dragón de llamas que cruza la pantalla"}, "magica")
	_ok(is_equal_approx(Habilidades.valor(bola), Habilidades.valor(dragon)), "bola de fuego y dragón con los mismos valores valen lo mismo")
	var exceso = Habilidades.validar({"forma": "zona", "elemento": "fuego", "potencia": 99, "cantidad": 99, "tamano": 99, "velocidad": 99, "duracion": 99}, "magica")
	_ok(Receta.puntos(exceso) <= Habilidades.tope(exceso), "valores imposibles de la IA se recortan al tope (%d/%d)" % [Receta.puntos(exceso), Habilidades.tope(exceso)])
	var barata = Habilidades.validar({"forma": "zona", "elemento": "fuego", "potencia": 5, "cantidad": 3, "tamano": 3, "duracion": 6}, "magica")
	_ok(Habilidades.comparar(barata)["ratio"] <= Habilidades.D.UMBRAL["fuerte"] * 1.01, "una muy eficaz paga recargo y queda en el límite (recargo %d)" % barata["recargo"])
	_ok(Habilidades.validar({"forma": "zona", "efecto": "quemadura"}, "fisica")["forma"] != "zona", "una física no puede usar piezas mágicas")

	# técnicas exclusivas
	var partes := nu.conceder_recompensa("maestro_puno")
	var ex = Datos.tecnica("fisico", "lado")
	_ok(ex != null and ex["potencia"] == 6 and ex.get("exclusiva_id") == "puno_del_maestro", "técnica exclusiva del maestro concedida (%s)" % ", ".join(partes))
	_ok(Habilidades.validar(ex, "fisica")["potencia"] <= 5, "el creador no puede igualar una exclusiva")

	# 19-20. guardar, "reiniciar" y cargar
	var creadas := Datos.creadas.size()
	var guardado := {"pm": nu.puntos["magico"], "pf": nu.puntos["fisico"], "mag": Datos.tecnica("fuego", "neutro").duplicate(), "fis": Datos.tecnica("fisico", "neutro").duplicate()}
	Datos.guardar()
	Datos._tecnicas_base()
	Datos.creadas = []
	nu.desde_dict({})
	Datos.cargar()
	var m2 = Datos.tecnica("fuego", "neutro")
	_ok(m2["nombre"] == guardado["mag"]["nombre"] and m2["potencia"] == guardado["mag"]["potencia"] and int(m2["modificaciones"]) == 1, "19. habilidad mágica modificada se carga igual")
	_ok(Datos.tecnica("fisico", "neutro")["forma"] == guardado["fis"]["forma"], "habilidad física se carga")
	_ok(Datos.tecnica("fisico", "lado")["potencia"] == 6, "exclusiva se carga con sus valores")
	_ok(Datos.creadas.size() == creadas and creadas == 4, "historial de habilidades creadas (%d)" % creadas)
	_ok(nu.puntos["magico"] == guardado["pm"] and nu.puntos["fisico"] == guardado["pf"], "PM y PF se cargan")
	_ok(Habilidades.coste_uso(m2) == Habilidades.coste_uso(guardado["mag"]), "cargar no abarata el uso")

	# 20. todo sigue funcionando tras cargar: postura física y técnica en combate
	Datos.elemento_activo = "cosmico"
	Datos.cambiar_elemento()
	_ok(Datos.elemento_activo == "fisico", "cambiar elemento llega a la postura física")
	h.estamina = h.estamina_max
	h._t_tecnica = 0
	h._tecnica()
	await _esperar(0.05)
	_ok(h.estamina < h.estamina_max, "20. tras cargar, la física se usa en combate")
	await _esperar(0.8)
	_capturar("6_juego_postura_fisica")
	# 10. técnicas de afinidad: cada afinidad abre las suyas
	var ids := Habilidades.de_afinidad().map(func(t): return t["afinidad_id"])
	_ok("garras_fuego" in ids and not ("puno_magma" in ids), "10. la afinidad de fuego abre sus técnicas y no las de magma")
	var guard_af: Array = nu.afinidades.duplicate()
	nu.afinidades = ["agua"]
	var ids_agua := Habilidades.de_afinidad().map(func(t): return t["afinidad_id"])
	nu.afinidades = guard_af
	_ok(ids_agua != ids and "ave_agua" in ids_agua, "mismo núcleo, otra afinidad: técnicas distintas")
	var completas := true
	for e in Datos.ELEMENTOS:
		completas = completas and HabilidadesDatos.DE_AFINIDAD.get(e, []).size() > 0
	_ok(completas, "las 15 afinidades tienen técnicas propias")
	nu.obtener_afinidad("agua")
	ids = Habilidades.de_afinidad().map(func(t): return t["afinidad_id"])
	_ok("ave_agua" in ids and "niebla_vapor" in ids, "conseguir Agua abre las suyas y las de la fusión Vapor")
	_ok(Habilidades.catalogo("magica")["elementos"]["vapor"]["afin"], "la IA ve las afinidades en el catálogo")
	nu.conceder({"pm": 10}, "Prueba")
	var pm_af: int = nu.puntos["magico"]
	f.abrir()
	_ok(f._afin.item_count == Habilidades.de_afinidad().size() + 1 and not f._afin.disabled, "la Iluminación lista las técnicas de afinidad")
	_ok(f.elegir_afinidad("garras_fuego") and f._receta != null and f._receta.get("afinidad_id") == "garras_fuego", "elegir una carga su vista previa")
	_ok(f._receta["ranura"] == "lado" and f._receta["forma"] == "arma_conjurada" and not f._probar.disabled, "se puede probar en la zona de entrenamiento")
	_ok(nu.puntos["magico"] == pm_af, "ver la técnica de afinidad no cobra")
	await _esperar(0.1)
	_capturar("8_tecnica_afinidad")
	var c_af := Habilidades.coste_aceptar(f._receta)
	f._pulsar_aprender()
	_ok(nu.puntos["magico"] == pm_af - c_af and c_af > 0 and Habilidades.afinidad_aprendida("garras_fuego"), "aprenderla cobra %d PM" % c_af)
	Datos.guardar()
	Datos._tecnicas_base()
	Datos.cargar()
	_ok(Habilidades.afinidad_aprendida("garras_fuego"), "la técnica de afinidad se guarda y se carga")

	Datos.elemento_activo = "fuego"
	f.abrir()
	await _esperar(0.2)
	_capturar("7_iluminacion")
	f.cerrar_forja(false)

	print("FALLOS: %d" % fallos)
	get_tree().quit(1 if fallos > 0 else 0)
