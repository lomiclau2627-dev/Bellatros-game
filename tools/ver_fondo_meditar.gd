extends Control
## Muestra solo el fondo vivo de Meditar. Con -- --capturas=dir guarda 60 fotogramas (para un GIF).
## Uso: xvfb-run godot --resolution 1440x810 res://tools/ver_fondo_meditar.tscn -- --capturas=dir

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var f := FondoMeditar.new()
	add_child(f)
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capturas="):
			dir = a.split("=")[1]
	if dir == "":
		return
	f._fugaz_espera = 1.0
	for i in 70:
		for k in 4:
			await get_tree().process_frame
		if i >= 10:
			get_viewport().get_texture().get_image().save_png("%s/f%03d.png" % [dir, i - 10])
	get_tree().quit()
