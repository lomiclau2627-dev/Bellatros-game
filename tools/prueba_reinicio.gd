extends Node
## Prueba de reinicio real (Fase 1, criterios 19 y 20): se lanza DOS veces, en dos procesos distintos.
##   1) godot --headless --fixed-fps 60 res://tools/prueba_reinicio.tscn -- --fase=1   (prepara y guarda)
##   2) godot --headless --fixed-fps 60 res://tools/prueba_reinicio.tscn -- --fase=2   (abre el juego de cero y comprueba)
## La fase 1 apunta lo esperado en user://reinicio_esperado.json; la 2 lo compara con lo que carga el juego.

const ESPERADO := "user://reinicio_esperado.json"
var fallos := 0
var fase := 1


func _ok(cond: bool, texto: String) -> void:
	if cond:
		print("ok   ", texto)
	else:
		fallos += 1
		printerr("FALLO ", texto)


func _esperar(seg: float) -> void:
	var t := 0.0
	while t < seg:
		await get_tree().process_frame
		t += 1.0 / 60.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fase="):
			fase = int(a.split("=")[1])
	if fase == 1:
		Datos.borrar_partida()
		Datos.api_key = ""
		Datos.afinidad = "fuego"
	add_child(load("res://escenas/juego.tscn").instantiate())
	_probar.call_deferred()


func _resumen() -> Dictionary:
	var nu: Nucleos = Datos.nucleos
	var tec := {}
	for e in Datos.tecnicas:
		for r in Datos.tecnicas[e]:
			var t = Datos.tecnicas[e][r]
			if t is Dictionary and t.get("aprendida", false):
				tec["%s/%s" % [e, r]] = [t["nombre"], t["forma"], t["potencia"], int(t.get("modificaciones", 0)), str(t.get("afinidad_id", "")), str(t.get("exclusiva_id", ""))]
	return {"exp": nu.experiencia, "pm": nu.puntos["magico"], "pf": nu.puntos["fisico"], "etapa": nu.etapa.duplicate(),
		"ciclo": nu.ciclo.duplicate(), "mejoras": nu.mejoras.duplicate(), "afinidades": nu.afinidades.duplicate(),
		"tiradas": nu.tiradas, "creadas": Datos.creadas.size(), "tecnicas": tec, "afinidad": Datos.afinidad,
		"mana_max": Datos.mana_max() if Datos.has_method("mana_max") else 0}


func _probar() -> void:
	await _esperar(0.3)
	var juego = get_child(0)
	for c in juego.get_children():
		if c.get_script() == preload("res://scripts/inicio.gd"):
			c._empezar_juego()
	get_tree().paused = false
	await _esperar(0.3)
	if fase == 1:
		await _fase1(juego)
	else:
		await _fase2(juego)
	print("FALLOS: %d" % fallos)
	get_tree().quit(1 if fallos > 0 else 0)


func _fase1(juego) -> void:
	var nu: Nucleos = Datos.nucleos
	var f = juego.forja
	# progreso real por las vías del juego: EXP de combate, conversión, mejoras, evolución, ruleta
	for i in 40:
		Datos.ganar_xp_pj(Datos.XP_ENEMIGO)
	nu.conceder({"exp": 1500, "pm": 60, "pf": 20}, "Prueba")  # evolucionar a azul cuesta 36 PM desde el 14/12
	nu.convertir("magico", 3)
	nu.convertir("fisico", 3)
	_ok(nu.comprar_mejora("caudal") and nu.comprar_mejora("caudal") and nu.comprar_mejora("canalizar"), "3 mejoras mágicas")
	_ok(nu.evolucionar("magico"), "evoluciona el núcleo mágico")
	nu.tirar_ruleta(80.0, 1)  # agua: nueva, y con fuego se funde en vapor
	_ok("vapor" in nu.afinidades, "ruleta: agua + fuego = vapor")
	# habilidades: mágica creada, física creada, de afinidad y exclusiva
	f.abrir()
	f._naturaleza.select(0)
	f._elemento.select(Datos.ELEMENTOS.find("fuego"))
	f._ranura.select(0)
	f._texto.text = "lanzo tres bolas de fuego rapidas"
	f._pulsar_forjar()
	await _esperar(0.2)
	f._pulsar_aprender()
	f.abrir()
	f._naturaleza.select(1)
	f._naturaleza.item_selected.emit(1)
	f._ranura.select(0)
	f._texto.text = "estocada con espada a toda velocidad"
	f._pulsar_forjar()
	await _esperar(0.2)
	f._pulsar_aprender()
	f.abrir()
	_ok(f.elegir_afinidad("niebla_vapor"), "técnica de afinidad de Vapor disponible")
	f._pulsar_aprender()
	nu.conceder_recompensa("codice_rojo")
	var res := _resumen()
	_ok(res["tecnicas"].size() >= 4, "4 habilidades aprendidas (%d)" % res["tecnicas"].size())
	Datos.guardar()
	var fa := FileAccess.open(ESPERADO, FileAccess.WRITE)
	fa.store_string(JSON.stringify(res))
	fa.close()
	print("guardado para la fase 2: ", JSON.stringify(res))


func _fase2(juego) -> void:
	_ok(FileAccess.file_exists(ESPERADO), "hay datos de la fase 1")
	var esperado = JSON.parse_string(FileAccess.get_file_as_string(ESPERADO))
	var ahora = JSON.parse_string(JSON.stringify(_resumen()))  # mismos tipos que lo leído
	for k in esperado:
		_ok(str(esperado[k]) == str(ahora[k]), "tras reiniciar se conserva %s" % k)
	# y todo sigue funcionando
	var nu: Nucleos = Datos.nucleos
	juego.menu.abrir("meditar")
	await _esperar(0.3)
	_ok(juego.menu.find_child("nucleo_visual", true, false) != null, "Meditar abre tras reiniciar")
	juego.menu.cerrar()
	var pm0: int = nu.puntos["magico"]
	var f = juego.forja
	f.abrir()
	_ok(f._afin.item_count > 1, "la Iluminación lista las técnicas de afinidad tras reiniciar")
	f._naturaleza.select(0)
	f._elemento.select(Datos.ELEMENTOS.find("agua"))
	f._ranura.select(0)
	f._texto.text = "un pajaro de agua que ataca"
	f._pulsar_forjar()
	await _esperar(0.2)
	_ok(f._receta != null and nu.puntos["magico"] == pm0, "crear sigue funcionando y no cobra antes de aceptar")
	f.cerrar_forja(false)
	var h: Heroe = juego.heroe
	Datos.elemento_activo = "fuego"
	var m0 := h.mana
	h._t_tecnica = 0
	h._tecnica()
	await _esperar(0.1)
	_ok(h.mana < m0, "la habilidad creada se usa en combate tras reiniciar")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ESPERADO))
