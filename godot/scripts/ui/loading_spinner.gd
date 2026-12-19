class_name LoadingSpinner
extends Control
## Indicador de carregamento desenhado (arco girando) - sem textura externa.

var _angle := 0.0
var _speed := 3.6


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(46, 46)


func _process(delta: float) -> void:
	_angle = fmod(_angle + delta * _speed, TAU)
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.38
	draw_arc(c, r, 0.0, TAU, 32, Color(1, 1, 1, 0.08), 3.0, true)
	draw_arc(c, r, _angle, _angle + PI * 1.25, 28, Color("ff5a3c"), 3.0, true)
	draw_circle(c, 2.0, Color("ff5a3c"))
