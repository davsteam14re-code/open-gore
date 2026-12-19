class_name ControlPanel
extends Interactable
## Console 3D do Test Room. Ao interagir, abre o painel de controle da simulacao.

var room: Node
var _blink: Array[MeshInstance3D] = []
var _t := 0.0


func _ready() -> void:
	add_to_group("interactable")
	prompt = "Usar painel de controle"
	_build()


func _process(delta: float) -> void:
	_t += delta
	for i in _blink.size():
		if is_instance_valid(_blink[i]):
			_blink[i].visible = fmod(_t * (0.7 + i * 0.27) + i * 0.31, 1.0) > 0.42


func interact(_player: Node) -> void:
	if room and room.has_method("open_panel"):
		room.open_panel()


func _build() -> void:
	MeshKit.box(self, Vector3(1.5, 0.9, 0.7), Vector3(0, 0.45, 0), "metal_dark")
	MeshKit.box(self, Vector3(1.52, 0.06, 0.72), Vector3(0, 0.9, 0), "metal")
	MeshKit.box(self, Vector3(1.4, 0.08, 0.6), Vector3(0, 0.96, 0.05), "plastic", Vector3(-12, 0, 0))
	MeshKit.box(self, Vector3(1.0, 0.52, 0.06), Vector3(0, 1.2, -0.18), "metal_dark", Vector3(-28, 0, 0))
	MeshKit.box(self, Vector3(0.9, 0.44, 0.02), Vector3(0, 1.2, -0.215), "tv_screen", Vector3(-28, 0, 0))
	MeshKit.box(self, Vector3(0.9, 0.04, 0.3), Vector3(0, 1.0, 0.24), "plastic")
	for i in 10:
		var x := -0.4 + (i % 5) * 0.2
		var z := 0.18 - (i / 5) * 0.12
		MeshKit.box(self, Vector3(0.12, 0.015, 0.06), Vector3(x, 1.025, z), "metal_dark")
	for i in 6:
		var b := MeshKit.box(self, Vector3(0.06, 0.025, 0.02), Vector3(-0.3 + i * 0.12, 1.02, -0.28), "accent" if i % 2 == 0 else "brass")
		_blink.append(b)
	for i in 5:
		MeshKit.box(self, Vector3(0.9, 0.03, 0.02), Vector3(0, 0.3 + i * 0.08, 0.36), "metal")
	MeshKit.box(self, Vector3(0.2, 0.12, 0.02), Vector3(0, 0.72, 0.36), "accent")

	var body := StaticBody3D.new()
	body.collision_layer = 16
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.5, 1.6, 0.8)
	cs.shape = shape
	cs.position = Vector3(0, 0.8, 0)
	body.add_child(cs)
	add_child(body)

	var l := Label3D.new()
	l.text = "PAINEL DE CONTROLE"
	l.font_size = 26
	l.pixel_size = 0.002
	l.modulate = Color("ff5a3c")
	l.outline_size = 8
	l.outline_modulate = Color(0, 0, 0, 0.8)
	l.position = Vector3(0, 1.72, 0)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(l)
