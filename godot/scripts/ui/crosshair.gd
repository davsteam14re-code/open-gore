class_name Crosshair
extends Control
## Mira desenhada por codigo; expande com recuo e fica vermelha sobre alvo interativo.

var spread := 0.0
var color := Color(1, 1, 1, 0.85)
var interactive := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_spread(v: float) -> void:
	spread = clampf(v, 0.0, 1.0)
	queue_redraw()


func set_interactive(v: bool) -> void:
	if interactive != v:
		interactive = v
		queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var col := Color("ff5a3c") if interactive else color
	var gap := 6.0 + spread * 14.0
	var length := 7.0
	var thickness := 1.6
	for dir in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		draw_line(c + dir * gap, c + dir * (gap + length), col, thickness, true)
	draw_circle(c, 1.4, col)
	if interactive:
		draw_arc(c, gap + length + 5.0, 0, TAU, 20, Color(col, 0.35), 1.2, true)
