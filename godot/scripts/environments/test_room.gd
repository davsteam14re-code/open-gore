class_name TestRoom
extends Node3D
## MAPA 01 - TEST ROOM: laboratorio industrial de simulacao fisica.
## Zonas: simulacao principal, observacao, armazenamento, personagens, colisao,
## equipamentos, personalizacao + mezanino e painel de controle funcional.

const SPAWN_PADS := [
	Vector3(-7, 0.06, 2), Vector3(-4, 0.06, 2), Vector3(-1, 0.06, 2),
	Vector3(-7, 0.06, -1), Vector3(-4, 0.06, -1), Vector3(-1, 0.06, -1),
]

var player: Player
var hud: HUD
var dummies: Array[Humanoid] = []
var selected_dummy: Humanoid
var props: Array[Node3D] = []
var _panel_ui: ControlPanelUI
var _main_lights: Array[Light3D] = []
var _booth_lights: Array[Light3D] = []
var _spawn_index := 0
var _gravity := 9.8


func _ready() -> void:
	_build_environment()
	_build_shell()
	_build_observation()
	_build_storage()
	_build_mezzanine()
	_build_equipment()
	_build_collision_area()
	_build_customization()
	_build_lighting()
	_build_zone_markings()
	_build_console()
	_spawn_props()
	_spawn_player()
	_spawn_hud()
	GoreManager.bind_world(self)
	AudioManager.play_ambient("ambient", -20.0)
	_spawn_dummy(SPAWN_PADS[0])


func _process(_delta: float) -> void:
	for d in dummies:
		if is_instance_valid(d) and player:
			d.set_look_target(player.global_position + Vector3(0, 1.5, 0))


# ================================================================== ambiente

func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("08080b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("39414c")
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.08
	env.fog_enabled = true
	env.fog_light_color = Color("161a20")
	env.fog_light_energy = 0.6
	env.fog_density = 0.006
	env.fog_height = 2.5
	env.fog_height_density = 0.12
	we.environment = env
	add_child(we)


# ================================================================== estrutura

func _wall_segment(a: Vector3, b: Vector3, height: float, y0: float = 0.0, mat: String = "wall_dark") -> void:
	var center := (a + b) * 0.5 + Vector3(0, y0 + height * 0.5, 0)
	var dir := b - a
	var length := dir.length()
	if length < 0.01:
		return
	var ang := atan2(-dir.z, dir.x)
	MeshKit.static_box(self, Vector3(length, height, 0.25), center, mat, Vector3(0, rad_to_deg(ang), 0), "Wall")


func _build_shell() -> void:
	MeshKit.static_box(self, Vector3(34, 0.5, 22), Vector3(0, -0.25, 0), "floor_tile", Vector3.ZERO, "Floor")
	MeshKit.static_box(self, Vector3(34, 0.3, 22), Vector3(0, 6.65, 0), "concrete", Vector3.ZERO, "Ceiling")
	_wall_segment(Vector3(-17, 0, -11), Vector3(17, 0, -11), 6.5)
	_wall_segment(Vector3(-17, 0, 11), Vector3(-0.9, 0, 11), 6.5)
	_wall_segment(Vector3(0.9, 0, 11), Vector3(17, 0, 11), 6.5)
	_wall_segment(Vector3(-0.9, 0, 11), Vector3(0.9, 0, 11), 4.0, 2.5)

	var door := Door.new()
	door.name = "EntranceDoor"
	door.configure(1.8, 2.5, 1.0, 1.0, "wood_dark")
	door.position = Vector3(0, 0, 11)
	add_child(door)

	# janelas altas laterais
	_window_wall(17.0)
	_window_wall(-17.0)

	# rodape/faixa de acento
	MeshKit.box(self, Vector3(33.6, 0.1, 0.05), Vector3(0, 0.12, -10.83), "accent")
	MeshKit.box(self, Vector3(33.6, 0.06, 0.05), Vector3(0, 0.28, -10.83), "metal_dark")
	MeshKit.box(self, Vector3(0.05, 0.1, 21.4), Vector3(16.83, 0.12, 0), "accent")
	MeshKit.box(self, Vector3(0.05, 0.1, 21.4), Vector3(-16.83, 0.12, 0), "accent")

	# vigas e pilares
	for i in 6:
		var z := -10.0 + i * 4.0
		MeshKit.box(self, Vector3(34, 0.22, 0.22), Vector3(0, 6.35, z), "metal_dark")
	for i in 5:
		var x := -14.0 + i * 7.0
		MeshKit.static_box(self, Vector3(0.35, 6.5, 0.35), Vector3(x, 3.25, -10.7), "metal_dark", Vector3.ZERO, "Pillar")
		MeshKit.static_box(self, Vector3(0.35, 6.5, 0.35), Vector3(x, 3.25, 10.7), "metal_dark", Vector3.ZERO, "Pillar")

	# placas de sinalizacao / grade de ventilacao na parede norte
	MeshKit.box(self, Vector3(4.0, 1.6, 0.06), Vector3(0, 4.6, -10.84), "metal_dark")
	for i in 7:
		MeshKit.box(self, Vector3(3.6, 0.06, 0.08), Vector3(0, 3.95 + i * 0.2, -10.8), "metal")
	_label("LAB 07  •  ADVANCED PHYSICS SANDBOX", Vector3(0, 5.5, -10.7), Vector3(0, 0, 0), 40)


func _window_wall(x: float) -> void:
	MeshKit.static_box(self, Vector3(0.3, 3.2, 22), Vector3(x, 1.6, 0), "wall_dark", Vector3.ZERO, "WindowWall")
	MeshKit.static_box(self, Vector3(0.3, 1.2, 22), Vector3(x, 5.9, 0), "wall_dark", Vector3.ZERO, "WindowTop")
	MeshKit.box(self, Vector3(0.05, 2.35, 21.7), Vector3(x, 4.32, 0), "glass")
	for i in 9:
		var z := -10.0 + i * 2.5
		MeshKit.box(self, Vector3(0.16, 2.4, 0.09), Vector3(x, 4.32, z), "metal_dark")
	MeshKit.box(self, Vector3(0.16, 0.1, 21.9), Vector3(x, 3.22, 0), "metal_dark")
	MeshKit.box(self, Vector3(0.16, 0.1, 21.9), Vector3(x, 5.42, 0), "metal_dark")
	# luz externa fria atras do vidro
	for i in 4:
		var z := -7.5 + i * 5.0
		MeshKit.box(self, Vector3(0.06, 0.35, 1.4), Vector3(x + (0.4 if x > 0 else -0.4), 4.3, z), "tv_screen")


# ================================================================== observacao

func _build_observation() -> void:
	var zone := Vector3(-12.4, 0, -7.0)
	MeshKit.static_box(self, Vector3(9.0, 0.2, 7.4), zone + Vector3(0, 0.1, 0), "floor_tile", Vector3.ZERO, "BoothFloor")
	MeshKit.static_box(self, Vector3(9.0, 0.2, 7.4), zone + Vector3(0, 3.55, 0), "concrete", Vector3.ZERO, "BoothCeiling")

	# parede lateral solida com janela
	MeshKit.static_box(self, Vector3(0.25, 1.2, 7.4), Vector3(-8.1, 0.6, -7.0), "wall_dark", Vector3.ZERO, "BoothSideLow")
	MeshKit.box(self, Vector3(0.05, 2.0, 7.2), Vector3(-8.1, 2.3, -7.0), "glass")
	MeshKit.static_box(self, Vector3(0.25, 0.4, 7.4), Vector3(-8.1, 3.35, -7.0), "wall_dark", Vector3.ZERO, "BoothSideTop")
	for i in 4:
		MeshKit.box(self, Vector3(0.15, 2.05, 0.08), Vector3(-8.1, 2.3, -9.8 + i * 1.9), "metal_dark")

	# frente de vidro com porta
	_glass_wall(Vector3(-16.9, 0, -3.4), Vector3(-12.0, 0, -3.4))
	_glass_wall(Vector3(-10.8, 0, -3.4), Vector3(-8.1, 0, -3.4))
	var door := Door.new()
	door.name = "BoothDoor"
	door.configure(1.2, 2.3, -1.0, 1.0, "metal_dark")
	door.position = Vector3(-11.4, 0.2, -3.4)
	add_child(door)

	# interior
	_desk(Vector3(-13.0, 0.2, -9.7), 0.0, 2.6)
	_monitor(Vector3(-13.7, 0.2, -9.8), 0.0)
	_monitor(Vector3(-12.6, 0.2, -9.8), 0.0)
	_chair(Vector3(-13.0, 0.2, -8.8), 180.0)
	_chair(Vector3(-14.2, 0.2, -8.8), 160.0)

	MeshKit.static_box(self, Vector3(2.4, 0.9, 0.5), Vector3(-15.7, 0.65, -6.2), "metal_dark", Vector3.ZERO, "Cabinet")
	MeshKit.box(self, Vector3(2.3, 0.04, 0.46), Vector3(-15.7, 1.12, -6.2), "wood_dark")
	MeshKit.box(self, Vector3(1.4, 0.8, 0.06), Vector3(-14.6, 2.2, -10.6), "tv_screen")
	MeshKit.box(self, Vector3(1.6, 0.95, 0.05), Vector3(-14.6, 2.2, -10.64), "metal_dark")
	MeshKit.cylinder(self, 0.18, 0.4, Vector3(-9.4, 0.4, -9.6), "ceramic", Vector3.ZERO, "Pot")
	MeshKit.sphere(self, 0.35, Vector3(-9.4, 0.85, -9.6), "plant", "Bush", Vector3(1.0, 1.2, 1.0))

	var warm := MeshKit.omni(self, Vector3(-12.4, 3.1, -7.0), Color(1.0, 0.35, 0.3), 2.2, 9.0, false)
	_booth_lights.append(warm)
	MeshKit.omni(self, Vector3(-13.5, 2.6, -8.6), Color(1.0, 0.85, 0.65), 1.6, 7.0, false)
	_label("OBSERVAÇÃO", Vector3(-11.4, 2.8, -3.2), Vector3.ZERO, 42)


func _glass_wall(a: Vector3, b: Vector3) -> void:
	var center := (a + b) * 0.5
	var len := a.distance_to(b)
	MeshKit.box(self, Vector3(len, 2.5, 0.05), center + Vector3(0, 1.45, 0), "glass")
	MeshKit.static_box(self, Vector3(len, 0.2, 0.12), center + Vector3(0, 0.1, 0), "metal_dark", Vector3.ZERO, "GlassFrame")
	MeshKit.static_box(self, Vector3(len, 0.15, 0.1), center + Vector3(0, 2.75, 0), "metal_dark", Vector3.ZERO, "GlassTop")
	for i in 4:
		var t := float(i) / 3.0
		var p := a.lerp(b, t)
		MeshKit.box(self, Vector3(0.08, 2.5, 0.1), Vector3(p.x, 1.45, p.z), "metal_dark")


# ================================================================== armazenamento

func _build_storage() -> void:
	for s in 3:
		var x := 10.5 + s * 2.2
		_shelf(Vector3(x, 0, -9.8))
	# conteiner e caixas
	MeshKit.static_box(self, Vector3(2.2, 1.6, 1.4), Vector3(15.5, 0.8, -6.5), "metal_dark", Vector3.ZERO, "Container")
	MeshKit.box(self, Vector3(2.25, 0.08, 1.45), Vector3(15.5, 1.58, -6.5), "accent")
	_label("ARMAZENAMENTO", Vector3(13.5, 3.1, -8.5), Vector3.ZERO, 40)


func _shelf(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	for x in [-1.0, 1.0]:
		for z in [-0.3, 0.3]:
			MeshKit.static_box(root, Vector3(0.06, 2.4, 0.06), Vector3(x, 1.2, z), "metal_dark")
	for i in 4:
		MeshKit.static_box(root, Vector3(2.1, 0.06, 0.65), Vector3(0, 0.3 + i * 0.65, 0), "metal")
	# itens nas prateleiras
	for i in 8:
		var y := 0.36 + (i % 4) * 0.65
		var x := -0.7 + (i / 4) * 1.2
		if i % 3 == 0:
			MeshKit.rigid_cylinder(root, 0.12, 0.28, Vector3(x, y + 0.14, 0), "can", 2.0, Vector3.ZERO, "Canister")
		else:
			MeshKit.box(root, Vector3(0.35, 0.28, 0.35), Vector3(x, y + 0.14, 0), "cardboard")


# ================================================================== mezanino

func _build_mezzanine() -> void:
	MeshKit.static_box(self, Vector3(14.0, 0.3, 3.2), Vector3(0, 3.1, -9.4), "metal_dark", Vector3.ZERO, "Mezzanine")
	for i in 8:
		var x := -6.8 + i * 1.95
		MeshKit.box(self, Vector3(0.06, 1.0, 0.06), Vector3(x, 3.75, -7.85), "metal")
	MeshKit.box(self, Vector3(14.0, 0.07, 0.07), Vector3(0, 4.25, -7.85), "accent")
	MeshKit.box(self, Vector3(14.0, 0.05, 0.05), Vector3(0, 3.7, -7.85), "metal")

	# escada visivel + rampa de colisao invisivel
	var x0 := 8.6
	for i in 10:
		MeshKit.box(self, Vector3(1.6, 0.31, 0.42), Vector3(x0, 0.155 + i * 0.31, -3.9 - i * 0.4), "metal")
	MeshKit.static_box(self, Vector3(1.7, 0.2, 5.1), Vector3(x0, 1.55, -5.9), "metal_dark", Vector3(rad_to_deg(atan2(3.1, 4.0)), 0, 0), "StairRamp", false)
	MeshKit.box(self, Vector3(0.06, 1.0, 4.6), Vector3(x0 - 0.82, 2.1, -5.9), "metal", Vector3(-36, 0, 0))

	MeshKit.rigid_box(self, Vector3(0.6, 0.5, 0.6), Vector3(-2.5, 3.6, -9.2), "cardboard", 5.0)
	MeshKit.box(self, Vector3(1.0, 0.7, 0.05), Vector3(3.0, 3.75, -10.7), "tv_screen")
	_label("MEZANINO", Vector3(0, 4.7, -8.0), Vector3.ZERO, 38)


# ================================================================== equipamentos

func _build_equipment() -> void:
	for i in 3:
		var z := 1.0 + i * 1.2
		MeshKit.static_box(self, Vector3(0.8, 2.2, 0.8), Vector3(16.3, 1.1, z), "metal_dark", Vector3.ZERO, "ServerRack")
		MeshKit.box(self, Vector3(0.05, 0.35, 0.5), Vector3(15.88, 1.6, z), "tv_screen")
		for j in 4:
			var c := "accent" if (i + j) % 3 == 0 else ("good" if false else "brass")
			MeshKit.box(self, Vector3(0.04, 0.04, 0.06), Vector3(15.88, 0.8 + j * 0.22, z + 0.2), c)

	# tubulacao
	MeshKit.cylinder(self, 0.13, 33.0, Vector3(0, 5.75, -10.6), "metal_dark", Vector3(0, 0, 90), "Pipe", 10)
	MeshKit.cylinder(self, 0.09, 33.0, Vector3(0, 5.35, -10.6), "can", Vector3(0, 0, 90), "PipeRed", 10)
	MeshKit.cylinder(self, 0.13, 21.0, Vector3(16.6, 5.75, 0), "metal_dark", Vector3(90, 0, 0), "Pipe", 10)

	# extintor
	MeshKit.cylinder(self, 0.09, 0.45, Vector3(2.6, 0.55, 10.5), "can", Vector3.ZERO, "Extinguisher", 10)
	MeshKit.box(self, Vector3(0.05, 0.12, 0.05), Vector3(2.6, 0.85, 10.5), "metal_dark")
	_label("EQUIPAMENTOS", Vector3(15.3, 3.2, 2.5), Vector3(0, -90, 0), 38)

	# quadro eletrico
	MeshKit.static_box(self, Vector3(1.4, 1.8, 0.3), Vector3(9.5, 1.6, -10.5), "metal_dark")
	MeshKit.box(self, Vector3(0.5, 0.35, 0.02), Vector3(9.2, 2.0, -10.33), "tv_screen")


# ================================================================== colisao

func _build_collision_area() -> void:
	MeshKit.static_box(self, Vector3(4.0, 0.25, 4.0), Vector3(6.0, 0.0, -3.0), "metal_dark", Vector3(0, 12, 0), "Ramp", true)
	MeshKit.static_box(self, Vector3(3.0, 0.3, 3.0), Vector3(6.0, 1.2, -3.0), "metal", Vector3(0, -8, 0), "Platform")
	MeshKit.static_box(self, Vector3(0.3, 2.2, 0.3), Vector3(4.8, 1.1, -4.2), "metal_dark")
	MeshKit.static_box(self, Vector3(0.3, 2.2, 0.3), Vector3(7.2, 1.1, -1.8), "metal_dark")
	# rampa inclinada real
	MeshKit.static_box(self, Vector3(2.0, 0.2, 4.0), Vector3(9.8, 0.55, -3.0), "metal", Vector3(15, 0, 0), "TiltRamp")

	for i in 3:
		_track(MeshKit.rigid_sphere(self, 0.32, Vector3(5.0 + i * 0.8, 2.2 + i * 0.4, -1.5), "metal", 8.0, "TestBall"))
	_label("TESTE DE COLISÃO", Vector3(6.0, 3.0, -5.2), Vector3.ZERO, 38)


# ================================================================== personalizacao

func _build_customization() -> void:
	MeshKit.box(self, Vector3(0.12, 2.9, 2.5), Vector3(16.7, 1.9, 6.5), "metal_dark")
	MeshKit.box(self, Vector3(0.04, 2.6, 2.2), Vector3(16.62, 1.9, 6.5), "mirror")
	for i in 6:
		MeshKit.box(self, Vector3(0.06, 0.25, 0.25), Vector3(16.58, 0.75 + i * 0.42, 5.35), "lamp")
	MeshKit.cylinder(self, 0.9, 0.16, Vector3(14.8, 0.08, 6.5), "metal_dark", Vector3.ZERO, "Pedestal", 20)
	MeshKit.cylinder(self, 0.7, 0.18, Vector3(14.8, 0.2, 6.5), "accent", Vector3.ZERO, "PedestalRing", 20)
	MeshKit.omni(self, Vector3(15.4, 3.0, 6.5), Color(1.0, 0.8, 0.55), 1.8, 6.0, false)
	_label("PERSONALIZAÇÃO", Vector3(16.2, 3.5, 6.5), Vector3(0, -90, 0), 38)


# ================================================================== luzes

func _build_lighting() -> void:
	for i in 4:
		var x := -12.0 + i * 8.0
		var sp := MeshKit.spot(self, Vector3(x, 6.25, 2.0), Vector3(-90, 0, 0), Color(1.0, 0.93, 0.82), 5.0, 19.0, 64.0, true)
		_main_lights.append(sp)
		MeshKit.box(self, Vector3(3.2, 0.07, 0.32), Vector3(x, 6.18, 2.0), "lamp")
		MeshKit.box(self, Vector3(3.3, 0.12, 0.4), Vector3(x, 6.25, 2.0), "metal_dark")
	var fill := MeshKit.omni(self, Vector3(0, 5.0, 6.0), Color(1.0, 0.9, 0.78), 2.2, 24.0, false)
	_main_lights.append(fill)
	MeshKit.omni(self, Vector3(-12.0, 2.8, 4.0), Color(1.0, 0.25, 0.2), 1.4, 8.0, false)
	MeshKit.omni(self, Vector3(12.0, 3.2, -6.0), Color(0.55, 0.7, 1.0), 1.2, 10.0, false)

	var sw := LightSwitch.new()
	sw.configure(_main_lights, true)
	sw.position = Vector3(2.5, 1.4, 10.82)
	sw.rotation_degrees = Vector3(0, 0, 0)
	add_child(sw)

	var sw2 := LightSwitch.new()
	sw2.configure(_booth_lights, true)
	sw2.position = Vector3(-8.0, 1.5, -5.0)
	sw2.rotation_degrees = Vector3(0, -90, 0)
	add_child(sw2)


# ================================================================== marcacoes

func _build_zone_markings() -> void:
	# borda da zona de simulacao principal
	var c := Color("ff5a3c")
	MeshKit.box(self, Vector3(12.0, 0.012, 0.08), Vector3(0, 0.008, -4.0), "accent")
	MeshKit.box(self, Vector3(12.0, 0.012, 0.08), Vector3(0, 0.008, 4.0), "accent")
	MeshKit.box(self, Vector3(0.08, 0.012, 8.0), Vector3(-6.0, 0.008, 0), "accent")
	MeshKit.box(self, Vector3(0.08, 0.012, 8.0), Vector3(6.0, 0.008, 0), "accent")
	# faixas de perigo na entrada
	for i in 10:
		MeshKit.box(self, Vector3(0.5, 0.012, 1.4), Vector3(-2.75 + i * 0.55, 0.008, 9.3), "accent" if i % 2 == 0 else "boots")
	# pads de personagem
	for i in SPAWN_PADS.size():
		var p: Vector3 = SPAWN_PADS[i]
		MeshKit.cylinder(self, 0.85, 0.03, Vector3(p.x, 0.015, p.z), "metal_dark", Vector3.ZERO, "Pad", 24)
		MeshKit.cylinder(self, 0.76, 0.035, Vector3(p.x, 0.02, p.z), "accent", Vector3.ZERO, "PadRing", 24)
		MeshKit.cylinder(self, 0.66, 0.04, Vector3(p.x, 0.022, p.z), "concrete", Vector3.ZERO, "PadInner", 24)
	_label("SIMULAÇÃO PRINCIPAL", Vector3(0, 2.6, 0), Vector3.ZERO, 46)
	_label("PERSONAGENS", Vector3(-4, 2.4, 2), Vector3.ZERO, 40)


# ================================================================== console

func _build_console() -> void:
	var cp := ControlPanel.new()
	cp.room = self
	cp.position = Vector3(4.5, 0, 7.2)
	cp.rotation_degrees = Vector3(0, 180, 0)
	add_child(cp)
	_desk(Vector3(4.5, 0, 8.3), 180.0, 2.2)
	_chair(Vector3(4.5, 0, 9.3), 0.0)


# ================================================================== props

func _spawn_props() -> void:
	_track(BreakableProp.create(self, Vector3(0.6, 0.6, 0.6), Vector3(-2.0, 0.4, 6.0), "cardboard", 5.0, 25.0))
	_track(BreakableProp.create(self, Vector3(0.6, 0.6, 0.6), Vector3(-1.2, 1.1, 6.0), "cardboard", 5.0, 25.0, Vector3(0, 20, 0)))
	_track(BreakableProp.create(self, Vector3(0.45, 0.5, 0.45), Vector3(6.5, 0.4, 6.0), "ceramic", 3.0, 15.0))
	_track(MeshKit.rigid_cylinder(self, 0.12, 0.3, Vector3(1.5, 0.2, 6.2), "can", 1.5, Vector3.ZERO, "Can"))
	_track(MeshKit.rigid_cylinder(self, 0.12, 0.3, Vector3(1.9, 0.2, 6.4), "can", 1.5, Vector3.ZERO, "Can"))
	_track(MeshKit.rigid_box(self, Vector3(0.5, 0.5, 0.5), Vector3(-6.0, 0.4, 6.0), "wood", 4.0))
	_track(MeshKit.rigid_box(self, Vector3(0.3, 0.3, 0.3), Vector3(2.8, 0.3, 4.8), "metal", 8.0, Vector3(0, 35, 0)))
	# cones
	for i in 3:
		var cone := MeshKit.cone(self, 0.18, 0.55, Vector3(-5.6 + i * 0.7, 0.3, 5.6), "accent", Vector3.ZERO, "Cone")
		_track(cone)


func _track(n: Node3D) -> Node3D:
	props.append(n)
	return n


func _desk(pos: Vector3, rot_y: float = 0.0, width: float = 1.6) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y
	add_child(root)
	MeshKit.static_box(root, Vector3(width, 0.07, 0.8), Vector3(0, 0.76, 0), "wood_dark")
	for x in [-width * 0.45, width * 0.45]:
		for z in [-0.32, 0.32]:
			MeshKit.static_box(root, Vector3(0.06, 0.72, 0.06), Vector3(x, 0.36, z), "metal_dark")
	MeshKit.box(root, Vector3(width - 0.2, 0.02, 0.5), Vector3(0, 0.78, 0), "metal_dark")


func _monitor(pos: Vector3, rot_y: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y
	add_child(root)
	MeshKit.box(root, Vector3(0.55, 0.33, 0.04), Vector3(0, 1.12, 0), "metal_dark")
	MeshKit.box(root, Vector3(0.5, 0.28, 0.02), Vector3(0, 1.12, -0.025), "tv_screen")
	MeshKit.box(root, Vector3(0.06, 0.18, 0.06), Vector3(0, 0.88, 0.02), "metal_dark")
	MeshKit.box(root, Vector3(0.3, 0.02, 0.2), Vector3(0, 0.79, 0.02), "metal_dark")
	MeshKit.box(root, Vector3(0.34, 0.03, 0.12), Vector3(0, 0.8, -0.28), "plastic")


func _chair(pos: Vector3, rot_y: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y
	add_child(root)
	MeshKit.box(root, Vector3(0.46, 0.06, 0.46), Vector3(0, 0.48, 0), "fabric_dark")
	MeshKit.box(root, Vector3(0.46, 0.55, 0.06), Vector3(0, 0.76, 0.2), "fabric_dark")
	MeshKit.cylinder(root, 0.04, 0.4, Vector3(0, 0.25, 0), "metal_dark", Vector3.ZERO, "Post", 8)
	for i in 5:
		var a := TAU * i / 5.0
		MeshKit.box(root, Vector3(0.3, 0.04, 0.05), Vector3(cos(a) * 0.15, 0.05, sin(a) * 0.15), "metal_dark", Vector3(0, rad_to_deg(a), 0))


func _label(text: String, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, size: int = 40) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = Color("ff5a3c")
	l.outline_size = 10
	l.outline_modulate = Color(0, 0, 0, 0.85)
	l.position = pos
	l.rotation_degrees = rot_deg
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = false
	l.double_sided = true
	add_child(l)
	return l


# ================================================================== player / hud

func _spawn_player() -> void:
	var scene: PackedScene = load("res://scenes/characters/player.tscn")
	player = scene.instantiate()
	player.position = Vector3(0, 0.1, 8.5)
	add_child(player)


func _spawn_hud() -> void:
	var scene: PackedScene = load("res://scenes/interfaces/hud.tscn")
	hud = scene.instantiate()
	add_child(hud)


func _spawn_dummy(pos: Vector3) -> Humanoid:
	var h := Humanoid.new()
	h.name = "Dummy_%d" % Time.get_ticks_msec()
	var cfg := GameState.character_config.duplicate()
	cfg["name"] = "MANEQUIM"
	cfg["skin"] = "b8a08a"
	cfg["hair"] = "3a2a1a"
	cfg["shirt"] = "2b4a66"
	cfg["jacket"] = "3a3f4a"
	cfg["pants"] = "22262c"
	h.config = cfg
	h.max_health = 120.0
	h.health = 120.0
	h.position = pos
	add_child(h)

	var hitbox := StaticBody3D.new()
	hitbox.name = "Hitbox"
	hitbox.collision_layer = 8
	hitbox.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.27
	cap.height = 1.55
	cs.shape = cap
	cs.position = Vector3(0, 0.85, 0)
	hitbox.add_child(cs)
	h.add_child(hitbox)
	h.ragdoll_changed.connect(func(active: bool) -> void:
		hitbox.collision_layer = 0 if active else 8
	)
	h.died.connect(func() -> void: GameState.notify("Manequim abatido"))

	dummies.append(h)
	if selected_dummy == null:
		selected_dummy = h
	return h


# ================================================================== painel de controle

func open_panel() -> void:
	if _panel_ui == null:
		_panel_ui = ControlPanelUI.new()
		add_child(_panel_ui)
	_panel_ui.open(self)
	if player:
		player.process_mode = Node.PROCESS_MODE_DISABLED


func close_panel() -> void:
	if _panel_ui:
		_panel_ui.visible = false
	if player:
		player.process_mode = Node.PROCESS_MODE_INHERIT
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func get_dummies() -> Array:
	var out: Array = []
	for d in dummies:
		if is_instance_valid(d):
			out.append(d)
	return out


func select_dummy(d: Humanoid) -> void:
	selected_dummy = d


func spawn_character() -> void:
	if get_dummies().size() >= 6:
		GameState.notify("Limite de 6 personagens")
		return
	var pad: Vector3 = SPAWN_PADS[_spawn_index % SPAWN_PADS.size()]
	_spawn_index += 1
	_spawn_dummy(pad)
	GameState.notify("Personagem criado")


func clear_characters() -> void:
	for d in dummies:
		if is_instance_valid(d):
			d.queue_free()
	dummies.clear()
	selected_dummy = null


func clear_objects() -> void:
	for p in props:
		if is_instance_valid(p):
			p.queue_free()
	props.clear()


func reset_simulation() -> void:
	clear_characters()
	clear_objects()
	GoreManager.clear_world_gore()
	_spawn_props()
	_spawn_dummy(SPAWN_PADS[0])
	set_gravity(9.8)
	GameState.notify("Simulação reiniciada")


func set_dummy_animation(speed: float) -> void:
	if selected_dummy and is_instance_valid(selected_dummy):
		selected_dummy.set_locomotion(speed)


func set_dummy_expression(emotion: String) -> void:
	if selected_dummy and is_instance_valid(selected_dummy):
		selected_dummy.set_expression(emotion, 1.0, 4.0)


func toggle_dummy_ragdoll() -> void:
	if selected_dummy and is_instance_valid(selected_dummy):
		selected_dummy.toggle_ragdoll()


func set_camera(kind: String) -> void:
	if player == null:
		return
	match kind:
		"first": player.camera_rig.set_mode(CameraController.Mode.FIRST)
		"third": player.camera_rig.set_mode(CameraController.Mode.THIRD)
		"free": player.camera_rig.set_mode(CameraController.Mode.FREE)


func set_gravity(v: float) -> void:
	_gravity = v
	if player:
		player.set_world_gravity(v)
	_apply_gravity(self, v)


func _apply_gravity(node: Node, v: float) -> void:
	for c in node.get_children():
		if c is RigidBody3D:
			c.gravity_scale = v / 9.8
		elif c is PhysicalBone3D:
			c.gravity_scale = v / 9.8
		_apply_gravity(c, v)


func get_gravity() -> float:
	return _gravity


func add_object(kind: String) -> void:
	var pos := Vector3(2.5, 2.4, 2.0)
	match kind:
		"sphere":
			_track(MeshKit.rigid_sphere(self, 0.28, pos, "metal", 4.0, "SpawnedSphere"))
		"box":
			_track(MeshKit.rigid_box(self, Vector3(0.5, 0.5, 0.5), pos, "wood", 3.0))
		"barrel":
			_track(MeshKit.rigid_cylinder(self, 0.28, 0.8, pos, "can", 6.0, Vector3.ZERO, "Barrel"))
	AudioManager.play_3d("pickup", pos, -6.0)


func get_stats() -> Dictionary:
	var bodies := 0
	for p in props:
		if is_instance_valid(p):
			bodies += 1
	for d in get_dummies():
		if d.ragdoll and d.ragdoll.active:
			bodies += 16
	return {
		"fps": Engine.get_frames_per_second(),
		"bodies": bodies,
		"characters": get_dummies().size(),
		"selected": selected_dummy,
	}
