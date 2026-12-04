extends Node2D
## Mueve las armas conjuradas alrededor del héroe mientras no están atacando.

var t := 0.0


func _process(delta: float) -> void:
	t += delta
	var n := get_child_count()
	var h = get_parent()
	for i in n:
		var a: Node2D = get_child(i)
		if a.has_meta("tajo"):
			continue
		var obj := Vector2(cos(t * 2.2 + TAU * i / max(1, n)) * 16.0, sin(t * 2.2 + TAU * i / max(1, n)) * 6.0 - 4.0)
		if n <= 2:
			obj = Vector2(h.mirando * (10 + i * 8), -2 + sin(t * 4.0 + i) * 2.0)
		a.position = a.position.lerp(obj, min(1.0, delta * 12.0))
		a.rotation = lerp_angle(a.rotation, (PI / 2.0 if h.mirando > 0 else -PI / 2.0) * 0.6, delta * 8.0)
