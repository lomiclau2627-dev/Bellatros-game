class_name FondoMeditar
extends Control
## Fondo vivo de Meditar: la imagen de Lomi (persona meditando bajo el árbol, de noche) en capas
## independientes, todas colocadas en píxeles de la imagen original (1376x768) y escaladas para cubrir:
##   base       imagen con shader: la luz de la noche respira, la hierba se mece y el cielo titila.
##   niebla     bruma baja que se desliza sobre la hierba (ruido, shader propio).
##   aura       contorno de la silueta con una luz que lo recorre en bucle y resplandor que respira.
##   destellos  las estrellas brillantes del cielo destellan cada una a su ritmo (cruz de luz).
##   fugaz      de vez en cuando cruza una estrella fugaz.
##   luciernagas motas de luz que flotan sobre la hierba.
##   hierba     briznas oscuras en primer plano que el viento dobla en rachas (profundidad).
## Recursos: tools/preparar_fondo_meditar.py. Uso: var f := FondoMeditar.new(); f.velo = 0.55; padre.add_child(f)

const IMAGEN := "res://assets/ui/meditacion_hd.png"
const AURA := "res://assets/ui/meditacion_aura.png"
const CAPAS := "res://assets/ui/meditacion_capas.json"
## Fondo en bucle perfecto (Lomi 14/12: «un GIF permanente» cuyo final empalma con el inicio). Lo entrega el
## área visual como fotogramas PNG numerados en esta carpeta (docs/REGISTRO_RECURSOS.md, «fondo_meditar_bucle»).
## Si hay fotogramas, se reproducen en bucle en lugar de las capas animadas por código, que son PROVISIONALES.
const BUCLE_DIR := "res://assets/ui/meditacion_bucle/"
## El mismo bucle en vídeo (Theora): pesa mucho menos en memoria que 120 texturas, así que se prefiere.
const BUCLE_VIDEO := "res://assets/meditar/fondo_bucle/fondo_meditar_bucle.ogv"
const BUCLE_FPS := 12.0

## 0 = fondo a plena luz; 1 = negro. En las pestañas de los núcleos se oscurece para que destaquen.
var velo := 0.0
var tinte_aura := Color(0.55, 0.8, 1.0)

static var _datos: Dictionary
static var _tex_base: Texture2D
static var _tex_aura: Texture2D

var _lienzo: Node2D
var _destellos: Node2D
var _fugaz: Node2D
var _hierba: Node2D
var _oscuro: ColorRect
var _t := 0.0
var _estrellas: Array = []  # [pos, brillo, fase, frecuencia]
var _briznas: Array = []  # [x, alto, ancho, fase, tono]
var _fugaz_t := -1.0  # progreso 0..1 de la estrella fugaz en curso (-1 = ninguna)
var _fugaz_espera := 3.0
var _fugaz_desde := Vector2.ZERO
var _fugaz_dir := Vector2.ZERO


static func _cargar() -> void:
	if _tex_base:
		return
	_datos = JSON.parse_string(FileAccess.get_file_as_string(CAPAS))
	var img: Image = (load(IMAGEN) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.generate_mipmaps()
	_tex_base = ImageTexture.create_from_image(img)
	_tex_aura = load(AURA)


func tamano_imagen() -> Vector2:
	return Vector2(_datos["tamano"][0], _datos["tamano"][1])


func _ready() -> void:
	_cargar()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_lienzo = Node2D.new()
	_lienzo.name = "lienzo"
	_lienzo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_lienzo)
	if _poner_bucle():
		return

	var base := Sprite2D.new()
	base.name = "base"
	base.centered = false
	base.texture = _tex_base
	var sh := ShaderMaterial.new()
	sh.shader = load("res://assets/ui/meditacion.gdshader")
	sh.set_shader_parameter("escala_px", 3.3)
	sh.set_shader_parameter("suelo", 0.74)
	base.material = sh
	_lienzo.add_child(base)

	var niebla := Sprite2D.new()
	niebla.name = "niebla"
	niebla.centered = false
	var tn := GradientTexture2D.new()  # lienzo blanco del tamaño de la banda; el shader pone el ruido
	tn.width = 4
	tn.height = 4
	niebla.texture = tn
	niebla.position = Vector2(0, 470)
	niebla.scale = Vector2(tamano_imagen().x / 4.0, 230.0 / 4.0)
	var mn := ShaderMaterial.new()
	mn.shader = load("res://assets/ui/meditacion_niebla.gdshader")
	var ruido := NoiseTexture2D.new()
	ruido.seamless = true
	ruido.width = 256
	ruido.height = 128
	var fn := FastNoiseLite.new()
	fn.frequency = 0.012
	fn.fractal_octaves = 3
	ruido.noise = fn
	mn.set_shader_parameter("ruido", ruido)
	niebla.material = mn
	_lienzo.add_child(niebla)

	var aura := Sprite2D.new()
	aura.name = "aura"
	aura.centered = false
	aura.texture = _tex_aura
	var r: Array = _datos["aura"]
	aura.position = Vector2(r[0], r[1])
	var ma := ShaderMaterial.new()
	ma.shader = load("res://assets/ui/meditacion_aura.gdshader")
	ma.set_shader_parameter("tinte", tinte_aura)
	aura.material = ma
	_lienzo.add_child(aura)

	_destellos = Node2D.new()
	_destellos.name = "destellos"
	_destellos.material = VFX.aditivo()
	_destellos.draw.connect(_dibujar_destellos)
	_lienzo.add_child(_destellos)
	for e in _datos["estrellas"]:
		_estrellas.append([Vector2(e[0], e[1]), float(e[2]), randf() * TAU, randf_range(0.5, 1.6)])

	_fugaz = Node2D.new()
	_fugaz.name = "fugaz"
	_fugaz.material = VFX.aditivo()
	_fugaz.draw.connect(_dibujar_fugaz)
	_lienzo.add_child(_fugaz)

	var luci := CPUParticles2D.new()
	luci.name = "luciernagas"
	luci.position = Vector2(690, 600)
	luci.amount = 16
	luci.lifetime = 6.0
	luci.preprocess = 6.0
	luci.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	luci.emission_rect_extents = Vector2(690, 90)
	luci.gravity = Vector2(0, -6)
	luci.initial_velocity_min = 4.0
	luci.initial_velocity_max = 14.0
	luci.spread = 180.0
	luci.texture = VFX.brillo()
	luci.scale_amount_min = 0.06
	luci.scale_amount_max = 0.13
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.75, 1, 0.6, 0), Color(0.8, 1, 0.65, 0.9), Color(0.75, 1, 0.6, 0)])
	g.offsets = PackedFloat32Array([0, 0.5, 1])
	luci.color_ramp = g
	luci.material = VFX.aditivo()
	_lienzo.add_child(luci)

	_hierba = Node2D.new()
	_hierba.name = "hierba"
	_hierba.draw.connect(_dibujar_hierba)
	_lienzo.add_child(_hierba)
	var x := -10.0
	while x < tamano_imagen().x + 10.0:
		# más altas y densas en las esquinas (primer plano), casi nada en el centro para no tapar la silueta
		var borde := absf(x / tamano_imagen().x - 0.5) * 2.0
		var alto := randf_range(20.0, 46.0) * lerpf(0.45, 1.6, borde * borde)
		_briznas.append([x, alto, randf_range(3.0, 6.0), randf() * TAU, randf()])
		x += randf_range(5.0, 11.0) * lerpf(1.8, 0.8, borde)

	_oscuro = ColorRect.new()
	_oscuro.name = "velo"
	_oscuro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_oscuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_oscuro.color = Color(0.005, 0.008, 0.02, velo)
	add_child(_oscuro)
	resized.connect(_colocar)
	_colocar()


## Fotogramas del fondo en bucle, si el área visual ya los entregó. Devuelve true si se usan.
func _poner_bucle() -> bool:
	if ResourceLoader.exists(BUCLE_VIDEO):
		var video := VideoStreamPlayer.new()
		video.name = "bucle"
		video.stream = load(BUCLE_VIDEO)
		video.loop = true
		video.expand = true
		video.autoplay = true
		video.mouse_filter = Control.MOUSE_FILTER_IGNORE
		video.size = tamano_imagen()
		_lienzo.add_child(video)
		return _terminar_bucle()
	var marcos := SpriteFrames.new()
	marcos.set_animation_loop("default", true)
	marcos.set_animation_speed("default", BUCLE_FPS)
	for f in ResourceLoader.list_directory(BUCLE_DIR) if DirAccess.dir_exists_absolute(BUCLE_DIR) else PackedStringArray():
		if f.get_extension() == "png":
			marcos.add_frame("default", load(BUCLE_DIR + f))
	if marcos.get_frame_count("default") == 0:
		return false
	var anim := AnimatedSprite2D.new()
	anim.name = "bucle"
	anim.centered = false
	anim.sprite_frames = marcos
	var t := marcos.get_frame_texture("default", 0)
	anim.scale = tamano_imagen() / t.get_size()
	_lienzo.add_child(anim)
	anim.play()
	return _terminar_bucle()


func _terminar_bucle() -> bool:
	_oscuro = ColorRect.new()
	_oscuro.name = "velo"
	_oscuro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_oscuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_oscuro.color = Color(0.005, 0.008, 0.02, velo)
	add_child(_oscuro)
	resized.connect(_colocar)
	_colocar()
	set_process(false)
	return true


## Cubre el control conservando la proporción de la imagen (como STRETCH_KEEP_ASPECT_COVERED).
func _colocar() -> void:
	var tam := tamano_imagen()
	var s := maxf(size.x / tam.x, size.y / tam.y)
	_lienzo.scale = Vector2(s, s)
	_lienzo.position = (size - tam * s) / 2.0


func poner_tinte_aura(c: Color) -> void:
	tinte_aura = c
	var aura := _lienzo.get_node_or_null("aura") as Sprite2D
	if aura:
		(aura.material as ShaderMaterial).set_shader_parameter("tinte", c)


func _process(delta: float) -> void:
	_t += delta
	_oscuro.color.a = velo
	if _fugaz_t < 0.0:
		_fugaz_espera -= delta
		if _fugaz_espera <= 0.0:
			_fugaz_t = 0.0
			_fugaz_desde = Vector2(randf_range(80.0, 620.0), randf_range(20.0, 140.0))
			_fugaz_dir = Vector2.from_angle(randf_range(0.25, 0.6)) * randf_range(260.0, 380.0)
	else:
		_fugaz_t += delta / 0.9
		if _fugaz_t >= 1.0:
			_fugaz_t = -1.0
			_fugaz_espera = randf_range(6.0, 12.0)
	_destellos.queue_redraw()
	_fugaz.queue_redraw()
	_hierba.queue_redraw()


func _dibujar_destellos() -> void:
	for e in _estrellas:
		var p: Vector2 = e[0]
		var b: float = e[1]
		# titileo suave + destello ocasional (cuando el seno lento pasa por su máximo)
		var tit := 0.5 + 0.5 * sin(_t * 2.2 * e[3] + e[2])
		var flash := pow(maxf(0.0, sin(_t * 0.35 * e[3] + e[2] * 1.7)), 24.0)
		var a := (0.12 + 0.25 * tit + 0.8 * flash) * b
		var largo := (3.0 + 3.0 * tit + 11.0 * flash) * (0.7 + b * 0.5)
		var col := Color(0.85, 0.92, 1.0, a)
		_destellos.draw_texture_rect(VFX.brillo(), Rect2(p - Vector2.ONE * largo * 0.6, Vector2.ONE * largo * 1.2), false, Color(col, a * 0.6))
		_destellos.draw_line(p - Vector2(largo, 0), p + Vector2(largo, 0), Color(col, a * 0.7), 1.2, true)
		_destellos.draw_line(p - Vector2(0, largo), p + Vector2(0, largo), Color(col, a * 0.7), 1.2, true)


func _dibujar_fugaz() -> void:
	if _fugaz_t < 0.0:
		return
	var cabeza := _fugaz_desde + _fugaz_dir * _fugaz_t
	var vida := sin(_fugaz_t * PI)
	var cola := _fugaz_dir.normalized() * 70.0 * vida
	_fugaz.draw_polyline_colors(PackedVector2Array([cabeza - cola, cabeza]),
		PackedColorArray([Color(0.7, 0.85, 1.0, 0.0), Color(0.95, 0.98, 1.0, 0.9 * vida)]), 1.6, true)
	_fugaz.draw_texture_rect(VFX.brillo(), Rect2(cabeza - Vector2(6, 6), Vector2(12, 12)), false, Color(0.9, 0.95, 1.0, vida))


func _dibujar_hierba() -> void:
	var alto_img := tamano_imagen().y
	for bz in _briznas:
		var x: float = bz[0]
		var alto: float = bz[1]
		# racha de viento que recorre la pantalla de izquierda a derecha + vaivén propio
		var racha := 0.5 + 0.5 * sin(_t * 0.9 - x * 0.006)
		var curva := (0.18 + 0.5 * racha) * alto * 0.5 + sin(_t * 2.1 + bz[3]) * alto * 0.06
		var pie := Vector2(x, alto_img + 2.0)
		var medio := pie + Vector2(curva * 0.35, -alto * 0.55)
		var punta := pie + Vector2(curva, -alto)
		var w: float = bz[2]
		var c := Color(0.012, 0.035, 0.045).lerp(Color(0.03, 0.08, 0.09), bz[4])
		_hierba.draw_colored_polygon(PackedVector2Array([pie - Vector2(w, 0), medio - Vector2(w * 0.45, 0), punta, medio + Vector2(w * 0.45, 0), pie + Vector2(w, 0)]), c)
		_hierba.draw_line(medio, punta, Color(0.25, 0.5, 0.5, 0.35 * bz[4]), 0.8, true)
