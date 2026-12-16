extends Node
## Prueba automática de Meditar (núcleos mágico y físico): EXP por actividad, conversión independiente a PM/PF,
## mejoras y ciclos, evolución con bonos, ruleta (con azar controlado, sin tocar las probabilidades reales),
## repetidos que evolucionan, fusiones, recompensas directas, guardado/carga y la interfaz.
## Uso: godot --headless res://tools/prueba_nucleos.tscn  (con xvfb-run y -- --capturas=dir saca imágenes)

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
	Datos.afinidad = "fuego"
	add_child(load("res://escenas/juego.tscn").instantiate())
	_probar.call_deferred()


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

	# 1. partida nueva: Meditar enseña TU núcleo y TUS estrellas (Lomi 16/12): negro oscuro y una estrella
	juego.menu.abrir("principal")
	juego.menu._entrar("meditar")
	await _esperar(0.4)
	var pres = juego.menu.find_child("nucleo_visual", true, false)
	_ok(pres.modo == "presentacion" and pres.num_estrellas() == 1 and pres._estrellas.size() == 1, "partida nueva: la presentación tiene una sola estrella")
	_ok(pres._tinte["color"] == NucleoVisualDatos.tinte_magico(0)["color"] and nu.nombre_etapa("magico") == "Núcleo negro oscuro", "partida nueva: el núcleo es negro oscuro, no el blanco de la referencia")
	_capturar("presentacion_inicio")
	juego.menu.cerrar()
	await _esperar(0.2)

	# 3. EXP por actividad: derrotar enemigos llega a Meditar
	_ok(nu.experiencia == 0, "empieza sin EXP")
	for i in 10:
		Datos.ganar_xp_pj(Datos.XP_ENEMIGO)
	_ok(nu.experiencia == 100, "10 enemigos = 100 EXP en Meditar")
	nu.conceder_recompensa("entrenamiento")
	_ok(nu.experiencia == 125, "entrenar da EXP (125)")

	# 4-5. conversión independiente
	_ok(nu.exp_por_punto("magico") == 50 and nu.exp_por_punto("fisico") == 50, "etapa inicial: 1 PM = 1 PF = 50 EXP (100 EXP = 2 puntos)")
	_ok(nu.convertir("fisico", 2) == 2 and nu.puntos["fisico"] == 2 and nu.experiencia == 25, "100 EXP -> 2 PF")
	_ok(nu.convertir("magico", 1) == 0 and nu.puntos["magico"] == 0, "sin EXP suficiente no da PM")
	nu.etapa["magico"] = 3
	_ok(nu.exp_por_punto("magico") > 50 and nu.exp_por_punto("fisico") == 50, "subir el núcleo mágico encarece solo los PM")
	nu.etapa["magico"] = 0

	# recompensas directas
	nu.conceder_recompensa("libro_comprension")
	_ok(nu.puntos["magico"] == 1, "libro de comprensión = +1 PM directo")
	nu.conceder_recompensa("maestro_entrenamiento")
	_ok(nu.puntos["fisico"] == 4, "maestro = +2 PF directos")

	# 6-8. mejoras y primer ciclo de 3
	nu.puntos["magico"] = 80
	_ok(nu.mejoras_necesarias("magico") == 3, "el primer ciclo pide 3 mejoras")
	_ok(nu.motivo_no_evolucion("magico") != "" and not nu.evolucionar("magico"), "no se puede evolucionar sin las mejoras")
	var mana_antes := h.mana_max
	# Lomi (14/12): las subetapas se pasan solas al desbloquear un % de las mejoras del ciclo
	_ok(nu.nombre_etapa("magico") == "Núcleo negro oscuro" and nu.grado_magico() == 0, "empieza en núcleo negro oscuro")
	_ok(nu.comprar_mejora("caudal") and nu.nombre_etapa("magico") == "Núcleo negro medio" and nu.etapa["magico"] == 0, "1 de 3 mejoras (33%): pasa sola a negro medio, sin evolucionar")
	_ok(nu.comprar_mejora("caudal") and nu.nombre_etapa("magico") == "Núcleo negro claro" and nu.grado_magico() == 2, "2 de 3 mejoras (67%): negro claro")
	_ok(nu.comprar_mejora("canalizar") and nu.subetapa() == 2, "3 de 3: sigue en claro, listo para evolucionar")
	await _esperar(0.05)
	_ok(h.mana_max > mana_antes, "Caudal sube el maná del héroe (%d -> %d)" % [mana_antes, h.mana_max])
	_ok(not nu.comprar_mejora("respiracion"), "con el ciclo completo no se compran más: toca evolucionar")
	_ok(not nu.comprar_mejora("economia"), "mejora de etapa 1 bloqueada en etapa 0")

	# 9-10. evolución con bonos y siguiente ciclo
	var poder_antes := Datos.mult_poder()
	var pm_antes: int = nu.puntos["magico"]
	var coste := nu.coste_evolucion("magico")
	_ok(nu.evolucionar("magico") and nu.nombre_etapa("magico") == "Núcleo azul oscuro", "evolucionar pasa directo al color siguiente: " + nu.nombre_etapa("magico"))
	_ok(nu.ciclo["magico"] == 1 and nu.mejoras_necesarias("magico") >= 3 and nu.subetapa() == 0, "el color nuevo empieza en oscuro con su propio ciclo")
	_ok(nu.etapa["magico"] == 1 and nu.puntos["magico"] == pm_antes - coste, "cobra el coste de evolución (%d PM)" % coste)
	_ok(Datos.mult_poder() > poder_antes, "la evolución da bono de daño mágico")
	_ok(nu.mejoras_necesarias("magico") >= 3, "el ciclo 2 no pide menos mejoras")
	var anterior := 0
	var nunca_baja := true
	for c in 30:
		nu.ciclo["magico"] = c
		nunca_baja = nunca_baja and nu.mejoras_necesarias("magico") >= anterior
		anterior = nu.mejoras_necesarias("magico")
	nu.ciclo["magico"] = 1
	_ok(nunca_baja, "las mejoras por ciclo nunca bajan (30 ciclos)")
	_ok(nu.motivo_no_mejora("economia") == "", "la evolución desbloquea mejoras nuevas")
	_ok(nu.tiradas == 1, "evolucionar el mágico da una tirada de ruleta")
	var vista := nu.vista_evolucion("fisico")
	_ok(vista["hasta"] == nu.nombre_etapa("fisico", nu.etapa["fisico"] + 1) and vista["bonos"].size() == 3 and vista["mejoras_siguiente_ciclo"] >= nu.mejoras_necesarias("fisico"), "la vista previa dice la etapa siguiente, sus bonos y el ciclo que viene")
	var abre_algo := true
	for nn in ["magico", "fisico"]:
		var hay := 0
		for m in nu.mejoras_de(nn):
			if int(m["etapa"]) >= 2:
				hay += 1
		abre_algo = abre_algo and hay >= 5
	_ok(abre_algo, "etapas posteriores abren mejoras nuevas en los dos núcleos")

	# físico: tope en la 7ª estrella (8ª y 9ª no existen)
	nu.etapa["fisico"] = 6
	nu.mejoras_ciclo["fisico"] = 99
	nu.puntos["fisico"] = 999
	_ok(not nu.evolucionar("fisico"), "no se pasa de la séptima estrella")
	nu.etapa["fisico"] = 0
	nu.mejoras_ciclo["fisico"] = 0
	nu.puntos["fisico"] = 4

	# equilibrio: 7ª estrella tan difícil como el núcleo blanco (6 evoluciones cada uno)
	var ex_m := nu.exp_hasta("magico", nu.etapa_max("magico"))
	var ex_f := nu.exp_hasta("fisico", nu.etapa_max("fisico"))
	print("EXP hasta núcleo blanco: %d · hasta 7ª estrella: %d" % [ex_m, ex_f])
	_ok(ex_m > 0 and ex_f > 0 and absf(float(ex_f) / ex_m - 1.0) < 0.1, "7ª estrella y núcleo blanco cuestan lo mismo (±10%)")
	var ok_catalogo := true
	for e in nu.etapa_max("magico"):
		ok_catalogo = ok_catalogo and nu.exp_hasta("magico", e + 1) > 0
	_ok(ok_catalogo and nu.exp_hasta("magico", nu.etapa_max("magico")) > 0, "el catálogo de mejoras alcanza para todos los ciclos")

	# 11-13. ruleta controlada
	var p0 := nu.probabilidades(0)
	var pb := nu.probabilidades(nu.etapa_max("magico"))
	_ok(p0[0] == 75.0 and p0[3] == 1.0, "núcleo negro: 75% nada, 1% especial")
	_ok(pb == [1.0, 75.0, 18.0, 6.0], "núcleo blanco: 1/75/18/6")
	var ok_suma := true
	for e in nu.etapa_max("magico") + 1:
		var s := 0.0
		for x in nu.probabilidades(e):
			s += x
		ok_suma = ok_suma and absf(s - 100.0) < 0.01
	_ok(ok_suma, "las probabilidades suman 100 en los 7 colores")
	_ok(Nucleos.categoria_por_azar(p0, 10.0) == 0 and Nucleos.categoria_por_azar(p0, 80.0) == 1 and Nucleos.categoria_por_azar(p0, 99.5) == 3, "el azar cae en la categoría correcta")
	Datos.guardar()
	_ok("fuego" in nu.afinidades, "la afinidad de nacimiento (Fuego) está en el núcleo")
	var r := nu.tirar_ruleta(80.0, 0)  # básica, índice 0 = fuego (repetido)
	_ok(r["elemento"] == "fuego" and "rayo" in nu.afinidades, "Fuego repetido evoluciona a Rayo: " + " ".join(r["mensajes"]))
	nu.tiradas = 1
	r = nu.tirar_ruleta(80.0, 1)  # agua nueva -> fusión con fuego
	_ok("agua" in nu.afinidades and "vapor" in nu.afinidades, "Agua + Fuego desbloquea Vapor: " + " ".join(r["mensajes"]))
	nu.tiradas = 1
	r = nu.tirar_ruleta(10.0)
	_ok(r["categoria"] == 0 and r["elemento"] == "", "una tirada sin recompensa no da nada")
	_ok(nu.tirar_ruleta().is_empty(), "sin tiradas no se puede girar")

	# 19-20. guardar y cargar
	Datos.guardar()
	var copia := nu.a_dict().duplicate(true)
	Datos.nucleos.desde_dict({})
	_ok(Datos.nucleos.afinidades.is_empty(), "estado borrado en memoria")
	Datos.cargar()
	_ok(JSON.stringify(Datos.nucleos.a_dict()) == JSON.stringify(copia), "guardar y cargar conserva núcleos, puntos, mejoras, ciclos y afinidades")

	# 1-2. interfaz: abrir Meditar y cambiar de pestaña
	nu.tiradas = 1
	nu.experiencia = 300
	juego.menu.abrir("principal")
	juego.menu._entrar("meditar")
	await _esperar(0.3)
	_ok(juego.menu.find_child("nucleo_visual", true, false).modo == "presentacion", "Meditar abre en la presentación de los núcleos")
	juego.menu.find_child("tab_magico", true, false).pressed.emit()
	await _esperar(0.6)
	_ok(juego.menu.find_child("nucleo_visual", true, false).modo == "magico", "pestaña mágica")
	_capturar("meditar_magico")
	var b: Button = juego.menu.find_child("tab_fisico", true, false)
	b.pressed.emit()
	await _esperar(0.6)
	var vis = juego.menu.find_child("nucleo_visual", true, false)
	_ok(vis != null and vis.tipo == "fisico", "pestaña física")
	_capturar("meditar_fisico")
	var conv: Button = juego.menu.find_child("convertir_1", true, false)
	var pf: int = nu.puntos["fisico"]
	conv.pressed.emit()
	await _esperar(0.1)
	_ok(nu.puntos["fisico"] == pf + 1, "botón Convertir da 1 PF")
	juego.menu.find_child("tab_magico", true, false).pressed.emit()
	await _esperar(0.3)
	juego.menu.find_child("ruleta", true, false).pressed.emit()
	await _esperar(1.4)
	_capturar("ruleta_girando")
	await _esperar(1.8)
	_ok(juego.menu.find_child("aceptar_ruleta", true, false) != null, "la ruleta se para y explica el resultado")
	_capturar("ruleta_resultado")
	juego.menu.find_child("aceptar_ruleta", true, false).pressed.emit()
	await _esperar(0.3)
	# evolución con animación
	nu.puntos["magico"] = 50
	nu.mejoras_ciclo["magico"] = nu.mejoras_necesarias("magico")
	juego.menu._mostrar("meditar")
	await _esperar(0.2)
	var pm_previa: int = nu.puntos["magico"]
	juego.menu.find_child("evolucionar", true, false).pressed.emit()
	await _esperar(0.3)
	_capturar("evolucion_previa")
	_ok(juego.menu.find_child("capa_evolucion", true, false) != null and nu.etapa["magico"] == 1 and nu.puntos["magico"] == pm_previa, "evolucionar abre la ventana previa sin gastar nada")
	juego.menu.find_child("cancelar_evolucion", true, false).pressed.emit()
	await _esperar(0.2)
	_ok(nu.etapa["magico"] == 1 and nu.puntos["magico"] == pm_previa, "cancelar la ventana previa no evoluciona")
	juego.menu.find_child("evolucionar", true, false).pressed.emit()
	await _esperar(0.2)
	juego.menu.find_child("confirmar_evolucion", true, false).pressed.emit()
	await _esperar(0.35)
	_capturar("evolucion")
	_ok(nu.etapa["magico"] == 2, "evolución desde el botón: " + nu.nombre_etapa("magico"))
	# guardado antiguo (antes del 14/12, etapa mágica 0..20): se pasa a colores
	var viejo := Nucleos.new()
	viejo.desde_dict({"etapa": {"magico": 7, "fisico": 2}, "ciclo": {"magico": 7, "fisico": 2}})
	_ok(viejo.etapa["magico"] == 2 and viejo.ciclo["magico"] == 2 and viejo.etapa["fisico"] == 2, "una partida guardada antes del cambio carga con su color (verde medio -> verde)")
	juego.menu.find_child("tab_elementos", true, false).pressed.emit()
	await _esperar(0.4)
	_capturar("meditar_elementos")
	_ok(juego.menu.find_child("tab_elementos", true, false).button_pressed, "la pestaña Elementos conserva el árbol de antes")
	juego.menu.cerrar()
	Datos.borrar_partida()
	print("FALLOS: %d" % fallos)
	get_tree().quit(1 if fallos > 0 else 0)
