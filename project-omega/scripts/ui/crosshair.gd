extends Control
## Mira central desenhada com _draw (sem assets).


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c := size * 0.5
	var cor := Color(1, 1, 1, 0.85)
	for ang in [0.0, PI * 0.5, PI, PI * 1.5]:
		var d := Vector2(cos(ang), sin(ang))
		draw_line(c + d * 6.0, c + d * 13.0, cor, 2.0)
	draw_circle(c, 1.6, cor)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()
