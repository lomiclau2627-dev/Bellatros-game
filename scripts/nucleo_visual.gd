extends Control
## Dibujo animado de un núcleo de Meditar.
## Mágico: espiral de energía multicolor que gira, con brillo pulsante, chispas y estrellas en órbita.
## Físico: constelación de estrellas (una por etapa) unidas por hilos de energía que laten en ondas.

var tipo := "magico"
var color := Color.WHITE
var etapa := 0
var _t := 0.0
var _evo := 0.0  # 1 -> 0 durante la animación de evolución
var _motas := []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 26:
		_motas.append([randf() * TAU, randf_range(0.55, 1.25), randf_range(0.3, 1.0), randf() * TAU])


func _process(delta: float) -> void:
	_t += delta
	_evo = maxf(0.0, _evo - delta * 0.6)
	queue_redraw()


## Animación especial al evolucionar: destello, onda expansiva y giro acelerado.
func evolucionar(nuevo_color: Color, nueva_etapa: int) -> void:
	_evo = 1.0
	color = nuevo_color
	etapa = nueva_etapa


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) * 0.32
	if tipo == "magico":
		_magico(c, r)
	else:
		_fisico(c, r)
	if _evo > 0.0:  # onda y destello de la evolución
		var e := 1.0 - _evo
		draw_arc(c, r * (0.4 + e * 2.2), 0, TAU, 48, Color(color.lightened(0.5), _evo), 2.0 + 3.0 * _evo)
		draw_circle(c, r * 1.4 * _evo, Color(1, 1, 1, _evo * 0.35))


func _magico(c: Vector2, r: float) -> void:
	var giro := _t * (0.8 + _evo * 6.0)
	var pulso := 0.85 + 0.15 * sin(_t * 2.4)
	for k in 6:  # halo
		draw_circle(c, r * (1.6 - k * 0.18) * pulso, Color(color, 0.05 + k * 0.025))
	for brazo in 3:  # espiral de tres brazos de colores
		var desfase := brazo * TAU / 3.0
		var prev := c
		for i in 40:
			var f := i / 39.0
			var ang := giro + desfase + f * 4.2
			var p := c + Vector2.from_angle(ang) * r * f * 1.15
			var tono := Color.from_hsv(fmod(f * 0.6 + brazo * 0.33 + _t * 0.05, 1.0), 0.6, 1.0)
			var col := tono.lerp(color, 0.45)
			col.a = (1.0 - f) * 0.9
			if i > 0:
				draw_line(prev, p, col, 3.0 * (1.0 - f) + 0.6)
			prev = p
	draw_circle(c, r * 0.28 * pulso, color.lightened(0.6))
	draw_circle(c, r * 0.14 * pulso, Color(1, 1, 1, 0.95))
	for m in _motas:  # partículas y estrellas en órbita
		var a: float = m[0] + giro * m[2]
		var p: Vector2 = c + Vector2.from_angle(a) * r * m[1] * (1.0 + 0.06 * sin(_t * 3.0 + m[3]))
		var brillo: float = 0.5 + 0.5 * sin(_t * 4.0 + m[3])
		_estrella(p, 1.2 + brillo * 1.4, Color(1, 0.95, 0.85, 0.4 + brillo * 0.6))


func _fisico(c: Vector2, r: float) -> void:
	# siete puntos en figura de constelación; se encienden tantos como estrellas tiene el núcleo
	var puntos := []
	for i in 7:
		var a := -PI / 2.0 + i * TAU / 7.0 + 0.25 * sin(i * 1.7)
		var d := r * (0.62 + 0.28 * sin(i * 2.3))
		puntos.append(c + Vector2.from_angle(a + sin(_t * 0.3) * 0.04) * d)
	puntos.append(c)
	var encendidas := etapa + 1
	draw_circle(c, r * 1.35, Color(color, 0.06))
	for i in 7:  # hilos de energía: una onda luminosa recorre cada conexión
		var a: Vector2 = puntos[i]
		var b: Vector2 = puntos[(i + 1) % 7]
		var viva := i < encendidas and (i + 1) % 7 < encendidas
		var base := Color(color, 0.55) if viva else Color(0.5, 0.5, 0.65, 0.18)
		draw_line(a, b, base, 1.4)
		draw_line(a, puntos[7], Color(base, base.a * 0.5), 1.0)
		if viva:
			var f := fmod(_t * 0.7 + i * 0.37, 1.0)
			draw_circle(a.lerp(b, f), 2.0, Color(1, 1, 1, 0.9))
	for i in 8:
		var on := i == 7 or i < encendidas
		var lat := 0.7 + 0.3 * sin(_t * 2.0 + i * 0.9)
		var tam := (5.0 if i == 7 else 3.4) * (lat if on else 0.7) * (1.0 + _evo)
		if on:
			draw_circle(puntos[i], tam * 2.4, Color(color, 0.18))
		_estrella(puntos[i], tam, color.lightened(0.5) if on else Color(0.45, 0.45, 0.6, 0.5))


func _estrella(p: Vector2, t: float, col: Color) -> void:
	draw_line(p - Vector2(t, 0), p + Vector2(t, 0), col, 1.0)
	draw_line(p - Vector2(0, t), p + Vector2(0, t), col, 1.0)
	draw_circle(p, t * 0.45, col)
