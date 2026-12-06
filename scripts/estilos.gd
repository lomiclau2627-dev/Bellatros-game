class_name Estilos
extends RefCounted
## Esencia visual de cada elemento del lore (salvo fuego y viento, que tienen su código propio en magia.gd).
## Cada papel apunta a una tira de assets/efectos sacada de la hoja de ese elemento:
##   [efecto, desde, hasta, fps, escala, resplandor]
## orbe = núcleo del proyectil · tajo = trazo del combo · impacto = golpe/explosión · pilar = cortina y muros
## suelo = lo que brota en la oleada · estela = envoltura de la embestida · chispa = destello al lanzar.

const ESTILOS := {
	"agua": {
		"orbe": ["agua_orbe", 0, 2, 12.0, 1.0, 0.0], "gira": true,
		"tajo": ["agua_chorro", 2, 4, 24.0, 0.55, 0.0],
		"impacto": ["agua_salpicon", 0, -1, 16.0, 0.8, 0.0], "impacto_abajo": true,
		"pilar": ["agua_geiser", 0, 3, 18.0, 1.0, 0.0], "pilar_bucle": [1, 3],
		"suelo": ["agua_geiser_peq", 0, -1, 18.0, 0.8, 0.0],
		"estela": ["agua_chorro", 3, 3, 1.0, 0.7, 0.0],
		"chispa": ["agua_estrella", 0, -1, 18.0, 0.6, 0.2],
		"particulas": "cae", "efecto": "empuje",
	},
	"tierra": {
		"orbe": ["tierra_roca", 0, 2, 3.0, 0.75, 0.0], "gira": true,
		"tajo": ["tierra_estallido", 1, 3, 20.0, 0.55, 0.0],
		"impacto": ["tierra_estallido", 0, -1, 16.0, 0.8, 0.0], "impacto_abajo": true,
		"pilar": ["tierra_pilar", 0, 3, 16.0, 1.0, 0.0], "pilar_bucle": [3, 3],
		"suelo": ["tierra_estallido", 0, -1, 16.0, 0.6, 0.0],
		"estela": ["tierra_ola", 0, 0, 1.0, 0.45, 0.0],
		"chispa": ["tierra_polvo", 0, 0, 6.0, 0.35, 0.0],
		"particulas": "cae", "efecto": "empuje",
	},
	"rayo": {
		"brilla": true,
		"orbe": ["rayo_orbe", 3, 7, 18.0, 0.8, 0.4],
		"tajo": ["rayo_tajo", 2, 7, 30.0, 0.8, 0.4],
		"impacto": ["rayo_chispas", 2, -1, 22.0, 0.8, 0.4],
		"pilar": ["rayo_zigzag", 0, 4, 24.0, 1.0, 0.5], "pilar_bucle": [5, 7], "pilar_giro": -PI / 4.0,
		"suelo": ["rayo_descarga", 0, -1, 24.0, 0.7, 0.4],
		"estela": [],
		"chispa": ["rayo_chispas", 0, 5, 24.0, 0.7, 0.4],
		"particulas": "chispa", "efecto": "aturdir",
	},
	"curacion": {
		"brilla": true,
		"orbe": ["curacion_orbe", 0, 4, 10.0, 0.8, 0.12], "gira": false,
		"tajo": ["curacion_hojas", 0, -1, 20.0, 0.7, 0.06],
		"impacto": ["curacion_aura", 0, -1, 18.0, 0.7, 0.09],
		"pilar": ["curacion_pilar", 0, 3, 14.0, 1.0, 0.09], "pilar_bucle": [2, 4],
		"suelo": ["curacion_ola", 0, -1, 16.0, 0.6, 0.09],
		"estela": ["curacion_hojas", 5, 5, 1.0, 1.0, 0.06],
		"chispa": ["curacion_aura", 0, -1, 20.0, 0.5, 0.09],
		"particulas": "sube", "efecto": "curar",
	},
	"sonido": {
		"orbe": ["sonido_pulso", 0, -1, 14.0, 0.8, 0.0], "orientado": true,
		"tajo": ["sonido_eco", 0, -1, 24.0, 0.8, 0.0],
		"impacto": ["sonido_estallido", 0, -1, 20.0, 0.75, 0.0], "impacto_abajo": true,
		"pilar": ["sonido_resonancia", 0, 3, 16.0, 1.0, 0.0], "pilar_bucle": [3, 7], "pilar_giro": -PI / 2.0,
		"suelo": ["sonido_cresta", 0, -1, 18.0, 0.65, 0.0],
		"estela": [],
		"chispa": ["sonido_anillo", 0, -1, 22.0, 0.6, 0.0],
		"particulas": "flota", "efecto": "empuje",
	},
	"metal": {
		"orbe": ["metal_sierra", 0, 4, 20.0, 0.7, 0.0], "gira": true,
		"tajo": ["metal_arco", 0, -1, 28.0, 0.9, 0.2],
		"impacto": ["metal_destello", 0, -1, 22.0, 0.5, 0.1],
		"pilar": ["metal_pilar", 0, 6, 18.0, 1.0, 0.0], "pilar_bucle": [6, 6],
		"suelo": ["metal_pincho", 0, -1, 22.0, 0.6, 0.0],
		"estela": [],
		"chispa": ["metal_destello", 0, 2, 22.0, 0.55, 0.3],
		"particulas": "chispa", "efecto": "perforar",
	},
	"vapor": {
		"orbe": ["vapor_nucleo", 4, 8, 14.0, 0.75, 0.0], "gira": false,
		"tajo": ["vapor_anillo", 0, -1, 22.0, 0.55, 0.0],
		"impacto": ["vapor_bocanada", 0, -1, 16.0, 0.75, 0.0], "impacto_abajo": true,
		"pilar": ["vapor_chorro", 0, 4, 16.0, 1.0, 0.0], "pilar_bucle": [5, 7],
		"suelo": ["vapor_nube", 0, -1, 16.0, 0.55, 0.0],
		"estela": ["vapor_rayo", 0, 0, 1.0, 0.5, 0.0],
		"chispa": ["vapor_anillo", 0, -1, 22.0, 0.5, 0.0],
		"particulas": "sube", "efecto": "quemadura",
	},
	"magma": {
		"brilla": true,
		"orbe": ["magma_orbe", 0, 0, 1.0, 0.7, 0.35], "gira": true,
		"tajo": ["magma_chorro", 0, 0, 1.0, 0.45, 0.35],
		"impacto": ["magma_impacto", 0, -1, 12.0, 0.8, 0.3], "impacto_abajo": true,
		"pilar": ["magma_pilar", 0, 3, 12.0, 1.0, 0.25], "pilar_bucle": [3, 3],
		"suelo": ["magma_erupcion", 0, -1, 16.0, 0.6, 0.3],
		"estela": ["magma_chorro", 0, 0, 1.0, 0.7, 0.35],
		"chispa": ["magma_impacto", 1, 1, 6.0, 0.6, 0.3],
		"particulas": "sube", "efecto": "quemadura",
	},
	"gravedad": {
		"brilla": true,
		"orbe": ["gravedad_singular", 0, -1, 14.0, 0.75, 0.3], "gira": true,
		"tajo": ["gravedad_aplastar", 0, -1, 24.0, 0.7, 0.3],
		"impacto": ["gravedad_campo", 0, -1, 16.0, 0.6, 0.2], "impacto_abajo": true,
		"pilar": ["gravedad_escombros", 0, 2, 14.0, 1.0, 0.2], "pilar_bucle": [3, 5],
		"suelo": ["gravedad_aplastar", 0, -1, 20.0, 0.5, 0.3],
		"estela": [],
		"chispa": ["gravedad_singular", 0, -1, 20.0, 0.5, 0.3],
		"particulas": "gira", "efecto": "atraer",
	},
	"hielo": {
		"orbe": ["hielo_orbe", 0, -1, 8.0, 0.7, 0.06], "gira": true,
		"tajo": ["hielo_tajo", 0, -1, 26.0, 0.8, 0.06],
		"impacto": ["hielo_estallido", 0, -1, 16.0, 0.7, 0.06], "impacto_abajo": true,
		"pilar": ["hielo_pincho", 0, 3, 16.0, 1.0, 0.06], "pilar_bucle": [3, 3],
		"suelo": ["hielo_nova", 3, -1, 18.0, 0.6, 0.06],
		"estela": ["hielo_carambano", 5, 5, 1.0, 0.8, 0.06],
		"chispa": ["hielo_estallido", 0, 2, 20.0, 0.45, 0.06],
		"particulas": "cae", "efecto": "congelar",
	},
	"luz": {
		"brilla": true,
		"orbe": ["luz_motas", 0, -1, 12.0, 1.0, 0.15],
		"tajo": ["luz_estrella", 0, -1, 24.0, 0.8, 0.15],
		"impacto": ["luz_pulso", 0, -1, 18.0, 0.6, 0.0], "impacto_abajo": true,
		"pilar": ["luz_escudo", 0, 2, 14.0, 1.0, 0.0], "pilar_bucle": [2, 4], "apilar": true,
		"suelo": ["luz_pulso", 0, -1, 20.0, 0.6, 0.15],
		"estela": [],
		"chispa": ["luz_estrella", 0, -1, 24.0, 0.6, 0.15],
		"particulas": "sube", "efecto": "perforar",
	},
	"oscuridad": {
		"orbe": ["oscuridad_orbe", 0, 1, 8.0, 0.9, 0.0], "gira": true,
		"tajo": ["oscuridad_tajo", 0, -1, 20.0, 0.7, 0.0],
		"impacto": ["oscuridad_impacto", 0, -1, 10.0, 0.6, 0.0], "impacto_abajo": true,
		"pilar": ["oscuridad_pincho", 0, 3, 18.0, 1.0, 0.0], "pilar_bucle": [3, 3], "pilar_fin": [4, 5],
		"suelo": ["oscuridad_pincho", 0, 3, 22.0, 0.5, 0.0],
		"estela": ["oscuridad_humo", 0, 0, 1.0, 0.6, 0.0],
		"chispa": ["oscuridad_singular", 0, -1, 22.0, 0.6, 0.0],
		"particulas": "oscuro", "efecto": "quemadura",
	},
	"cosmico": {
		"brilla": true,
		"orbe": ["cosmico_orbe", 0, 4, 12.0, 0.8, 0.3], "gira": true,
		"tajo": ["cosmico_estrella", 0, -1, 26.0, 0.8, 0.4],
		"impacto": ["cosmico_pulso", 0, -1, 22.0, 0.7, 0.4],
		"pilar": ["cosmico_meteoro", 0, -1, 14.0, 1.0, 0.4], "lluvia": true,
		"suelo": ["cosmico_estrella", 0, -1, 24.0, 0.6, 0.4],
		"estela": ["cosmico_rayo", 0, 0, 1.0, 0.6, 0.4],
		"chispa": ["cosmico_galaxia", 0, -1, 18.0, 0.5, 0.3],
		"particulas": "gira", "efecto": "perforar",
	},
}


static func tiene(elem: String) -> bool:
	return ESTILOS.has(elem)


static func de(elem: String) -> Dictionary:
	return ESTILOS.get(elem, {})


## Reproduce un papel del elemento (orbe, tajo, impacto...). Devuelve null si el elemento no lo tiene.
static func fx(padre: Node, elem: String, papel: String, pos: Vector2, bucle: bool = false, escala: float = 1.0, abajo: bool = false) -> AnimatedSprite2D:
	var s: Array = de(elem).get(papel, [])
	if s.is_empty():
		return null
	var a := VFX.anim(padre, s[0], pos, s[3], bucle, s[1], s[2], s[4] * escala, abajo, s[5])
	return a


static func color(elem: String) -> Color:
	return Datos.COLORES.get(elem, Color.WHITE)


## Golpe al enemigo con la esencia del elemento.
static func golpe(mundo: Node, punto: Vector2, desde: Vector2, elem: String) -> void:
	var abajo: bool = de(elem).get("impacto_abajo", false)
	var a := fx(mundo, elem, "impacto", punto + (Vector2(0, 12) if abajo else Vector2.ZERO), false, 0.75, abajo)
	if a and not abajo:
		a.rotation = randf_range(-0.3, 0.3)
	VFX.estallido(mundo, punto, color(elem), 7, 90, 0.4, 1.5)


## Destello en la mano al lanzar una técnica.
static func mano(mundo: Node, pos: Vector2, mirando: int, elem: String) -> void:
	var a := fx(mundo, elem, "chispa", pos)
	if a:
		a.flip_h = mirando < 0
	VFX.estallido(mundo, pos, color(elem), 10, 110, 0.32, 1.8)


## Trazo del combo de magia (o del arma conjurada).
static func trazo(mundo: Node, pos: Vector2, mirando: int, combo: int, escala: float = 1.0) -> AnimatedSprite2D:
	var elem := Datos.elemento_activo
	return trazo_de(mundo, elem, pos, mirando, combo, escala)


static func trazo_de(mundo: Node, elem: String, pos: Vector2, mirando: int, combo: int, escala: float = 1.0) -> AnimatedSprite2D:
	var a := fx(mundo, elem, "tajo", pos, false, escala)
	if a == null:
		return null
	a.flip_h = mirando < 0
	a.rotation = [0.0, -0.25, 0.25, 0.0][clampi(combo, 0, 3)] * mirando
	a.z_index = 8
	var s: Array = de(elem)["tajo"]
	if s[1] == s[2]:
		# un solo dibujo: se estira y se desvanece para que no quede quieto
		a.scale.x *= 0.4
		var tw := a.create_tween()
		tw.tween_property(a, "scale:x", a.scale.x / 0.4, 0.08)
		tw.tween_property(a, "modulate:a", 0.0, 0.16)
		tw.tween_callback(a.queue_free)
	return a


## Al morir un bandido: el impacto del elemento en grande.
static func muerte(mundo: Node, pos: Vector2, elem: String) -> void:
	var abajo: bool = de(elem).get("impacto_abajo", false)
	fx(mundo, elem, "impacto", pos + (Vector2(0, 2) if abajo else Vector2(0, -20)), false, 1.2, abajo)
	var p := fx(mundo, elem, "pilar", pos + Vector2(0, 2), false, 0.6, true)
	if p and de(elem).get("lluvia", false):
		p.queue_free()


## Al cambiar de elemento: destello grande sobre el personaje.
static func cambio(mundo: Node, pos: Vector2, elem: String) -> void:
	fx(mundo, elem, "chispa", pos, false, 1.5)


## Altura (en píxeles del juego) del dibujo del pilar, para escalarlo a la cortina.
static func alto_pilar(elem: String) -> float:
	var s: Array = de(elem)["pilar"]
	var t := VFX.tam_fx(s[0])
	if de(elem).has("pilar_giro") and absf(de(elem)["pilar_giro"]) > 1.0:
		return t.x
	return t.y


## Columna del elemento que sube del suelo y luego se queda viva (bucle) hasta que la quitan.
## Si el dibujo es una pieza (los escudos de luz), se apilan piezas a su tamaño en vez de estirarla.
static func pilar(padre: Node, elem: String, pos: Vector2, alto: float, ancho: float = 1.0) -> Node2D:
	var e := de(elem)
	var s: Array = e["pilar"]
	if e.get("apilar", false):
		var torre := Node2D.new()
		torre.position = pos
		padre.add_child(torre)
		var t := VFX.tam_fx(s[0])
		var n := maxi(1, int(round(alto / (t.y * 0.85))))
		for k in n:
			var pieza := VFX.anim(torre, s[0], Vector2(0, -k * t.y * 0.85), s[3], false, s[1], s[2], 1.0, true, s[5])
			pieza.visible = false
			var b: Array = e.get("pilar_bucle", [])
			pieza.animation_finished.disconnect(pieza.queue_free)
			pieza.animation_finished.connect(func():
				if is_instance_valid(pieza) and not b.is_empty():
					pieza.sprite_frames = VFX._sprite_frames(s[0], b[0], b[1], 8.0, true)
					pieza.play("default"))
			# cada pieza aparece un poco después de la de abajo: el muro "sube"
			var tw := pieza.create_tween()
			tw.tween_interval(k * 0.05)
			tw.tween_callback(func(): pieza.visible = true; pieza.frame = 0)
		return torre
	var giro: float = e.get("pilar_giro", 0.0)
	# dibujos pequeños (escudos, pinchos) no se estiran más del doble: se verían borrosos
	var esc := minf(alto / maxf(1.0, alto_pilar(elem)), 1.8)
	var a := VFX.anim(padre, s[0], pos, s[3], false, s[1], s[2], 1.0, giro == 0.0, s[5])
	a.scale = Vector2(esc * ancho, esc) if giro == 0.0 else Vector2(esc, esc * ancho)
	if giro != 0.0:
		a.rotation = giro
		a.position.y -= alto * 0.5
	var bucle: Array = e.get("pilar_bucle", [])
	a.animation_finished.disconnect(a.queue_free)
	if bucle.is_empty():
		a.animation_finished.connect(a.queue_free)
	else:
		a.animation_finished.connect(func():
			if is_instance_valid(a):
				a.sprite_frames = VFX._sprite_frames(s[0], bucle[0], bucle[1], maxf(6.0, s[3] * 0.6), true)
				a.play("default"))
	return a


## Quita un pilar: si el elemento tiene fotogramas de final (oscuridad se deshace) los usa; si no, se apaga.
static func apagar_pilar(a: Node2D, elem: String) -> void:
	if not is_instance_valid(a):
		return
	var fin: Array = de(elem).get("pilar_fin", [])
	if not fin.is_empty() and a is AnimatedSprite2D:
		a.sprite_frames = VFX._sprite_frames(de(elem)["pilar"][0], fin[0], fin[1], 12.0, false)
		a.play("default")
		if not a.animation_finished.is_connected(a.queue_free):
			a.animation_finished.connect(a.queue_free)
	var tw := a.create_tween()
	tw.tween_property(a, "modulate:a", 0.0, 0.3)
	tw.tween_callback(a.queue_free)


## Lluvia desde el cielo (cósmico: meteoros que caen en diagonal y estallan).
static func caida(mundo: Node, elem: String, destino: Vector2, retraso: float, escala: float = 1.0) -> void:
	var s: Array = de(elem)["pilar"]
	# el meteoro está dibujado cayendo hacia abajo a la izquierda: sale de arriba a la derecha
	var a := VFX.anim(mundo, s[0], destino + Vector2(70, -120), s[3], true, s[1], s[2], s[4] * escala, false, s[5])
	a.visible = false
	var tw := a.create_tween()
	tw.tween_interval(retraso)
	tw.tween_callback(func(): a.visible = true)
	tw.tween_property(a, "position", destino + Vector2(0, -8), 0.18).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		golpe(mundo, a.global_position, a.global_position, elem)
		VFX.sacudir(1.5))
	tw.tween_callback(a.queue_free)
