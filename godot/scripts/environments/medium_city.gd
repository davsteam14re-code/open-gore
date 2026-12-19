class_name MediumCity
extends Node3D
## MAPA 02 - MEDIUM CITY: cidade exploravel, otimizada para GPU integrada.
## Otimizacao real: occlusion culling por BoxOccluder, LOD/visibility ranges,
## MultiMesh instancing (arvores/faixas), culling por distancia de luzes e objetos,
## physics freeze de props distantes, sombras apenas no sol.

const HALF := 70.0

var player: Player
var hud: HUD
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var day_night: DayNightCycle

var street_lights: Array = []
var interior_lights: Array = []
var window_materials: Array = []

var _managed: Array = []
var _cull_timer := 0.0
var _facade_mats: Dictionary = {}
var _tree_trunks: Array = []
var _tree_crowns: Array = []
var _white_marks: Array = []
var _yellow_marks: Array = []
var _dynamic_props: Array = []


func _ready() -> void:
	_setup_environment()
	_build_ground()
	_build_roads()
	_build_city_blocks()
	_build_street_furniture()
	_build_park()
	_build_parking()
	_flush_multimeshes()
	_spawn_player()
	_spawn_hud()
	GoreManager.bind_world(self)
	AudioManager.play_ambient("ambient", -22.0)
	day_night = DayNightCycle.new()
	day_night.name = "DayNightCycle"
	add_child(day_night)
	day_night.setup(env, sky_mat, sun, street_lights, window_materials, interior_lights)


func _process(delta: float) -> void:
	_cull_timer -= delta
	if _cull_timer > 0.0:
		return
	_cull_timer = 0.45
	if player == null:
		return
	var p := player.global_position
	for m in _managed:
		var n: Node = m.get("node")
		if not is_instance_valid(n):
			continue
		var mpos: Vector3 = m["pos"]
		var d := p.distance_to(mpos)
		var near: bool = d < float(m["range"])
		if n is Light3D:
			(n as Light3D).visible = near
		elif n is GeometryInstance3D:
			(n as GeometryInstance3D).visible = near
		var body = m.get("body")
		if body and is_instance_valid(body):
			body.freeze = not near


func _manage(node: Node3D, range_m: float, body: RigidBody3D = null) -> void:
	_managed.append({"node": node, "pos": node.global_position, "range": range_m, "body": body})


# ================================================================== ambiente

func _setup_environment() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("3a6a9a")
	sky_mat.sky_horizon_color = Color("a8c0d8")
	sky_mat.sky_curve = 0.2
	sky_mat.ground_bottom_color = Color("0a0a0c")
	sky_mat.ground_horizon_color = Color("5a6470")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.fog_enabled = true
	env.fog_light_color = Color("8a96a6")
	env.fog_density = 0.006
	env.fog_height = 4.0
	env.fog_height_density = 0.05
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 90.0
	sun.light_energy = 1.2
	sun.rotation_degrees = Vector3(50, 30, 0)
	add_child(sun)


# ================================================================== chao/ruas

func _build_ground() -> void:
	MeshKit.static_box(self, Vector3(HALF * 2.0, 0.4, HALF * 2.0), Vector3(0, -0.2, 0), "asphalt", Vector3.ZERO, "Ground")


func _build_roads() -> void:
	# calcadas principais (geometria visual; piso de colisao plano evita travar em meio-fio)
	for sz in [-1.0, 1.0]:
		for sx in [-1.0, 1.0]:
			MeshKit.box(self, Vector3(36.0, 0.1, 3.0), Vector3(sx * 27.0, 0.05, sz * 9.5), "sidewalk")
			MeshKit.box(self, Vector3(3.0, 0.1, 34.0), Vector3(sx * 7.5, 0.05, sz * 27.0), "sidewalk")
	# meio-fios visuais
	for sz in [-1.0, 1.0]:
		for sx in [-1.0, 1.0]:
			MeshKit.box(self, Vector3(36.0, 0.16, 0.22), Vector3(sx * 27.0, 0.08, sz * 8.05), "concrete")
			MeshKit.box(self, Vector3(0.22, 0.16, 34.0), Vector3(sx * 5.95, 0.08, sz * 27.0), "concrete")

	# anel viario externo
	for sz in [-1.0, 1.0]:
		MeshKit.box(self, Vector3(140.0, 0.02, 8.0), Vector3(0, 0.011, sz * 50.0), "asphalt")
	for sx in [-1.0, 1.0]:
		MeshKit.box(self, Vector3(8.0, 0.02, 140.0), Vector3(sx * 50.0, 0.011, 0), "asphalt")

	# faixas centrais
	for x in range(-66, 67, 6):
		if absi(x) > 10:
			_white_mark(Vector3(x, 0.012, 0), Vector3(3.2, 0.012, 0.18))
			_white_mark(Vector3(x, 0.012, 50.0), Vector3(3.2, 0.012, 0.18))
			_white_mark(Vector3(x, 0.012, -50.0), Vector3(3.2, 0.012, 0.18))
	for z in range(-66, 67, 6):
		if absi(z) > 10:
			_white_mark(Vector3(0, 0.012, z), Vector3(0.18, 0.012, 3.2))
			_white_mark(Vector3(50.0, 0.012, z), Vector3(0.18, 0.012, 3.2))
			_white_mark(Vector3(-50.0, 0.012, z), Vector3(0.18, 0.012, 3.2))

	# faixas de pedestre
	for xx in [-10.5, 10.5]:
		for i in 13:
			_white_mark(Vector3(xx, 0.012, -6.6 + i * 1.1), Vector3(2.6, 0.012, 0.5))
	for zz in [-10.5, 10.5]:
		for i in 11:
			_white_mark(Vector3(-5.5 + i * 1.1, 0.012, zz), Vector3(0.5, 0.012, 2.6))

	# setas e linhas de pare
	_yellow_mark(Vector3(-14.0, 0.012, 4.0), Vector3(3.0, 0.012, 0.18))
	_yellow_mark(Vector3(14.0, 0.012, -4.0), Vector3(3.0, 0.012, 0.18))
	_yellow_mark(Vector3(4.0, 0.012, 14.0), Vector3(0.18, 0.012, 3.0))
	_yellow_mark(Vector3(-4.0, 0.012, -14.0), Vector3(0.18, 0.012, 3.0))

	# bueiros
	for p in [Vector3(-3, 0.015, 3), Vector3(6, 0.015, -12), Vector3(-18, 0.015, 8)]:
		MeshKit.cylinder(self, 0.5, 0.02, p, "metal_dark", Vector3.ZERO, "Manhole", 18)


func _white_mark(pos: Vector3, size: Vector3) -> void:
	_white_marks.append(Transform3D(Basis.IDENTITY.scaled(size), pos))


func _yellow_mark(pos: Vector3, size: Vector3) -> void:
	_yellow_marks.append(Transform3D(Basis.IDENTITY.scaled(size), pos))


# ================================================================== quarteiroes

func _build_city_blocks() -> void:
	# NOROESTE - residencial
	_building(Vector3(-32, 0, -18), 14, 11, 2, "house", Vector3(0, 0, 1), true, "house", "CASA 12")
	_building(Vector3(-15, 0, -18), 12, 11, 2, "house", Vector3(0, 0, 1), false, "", "")
	_building(Vector3(-34, 0, -36), 12, 11, 2, "house", Vector3(0, 0, 1), false, "", "")
	_building(Vector3(-17, 0, -36), 12, 11, 2, "house", Vector3(0, 0, 1), false, "", "")

	# NORDESTE - comercial
	_building(Vector3(20, 0, -18), 14, 11, 2, "shop", Vector3(0, 0, 1), true, "shop", "MERCADO 24H")
	_building(Vector3(36, 0, -18), 13, 11, 3, "office", Vector3(0, 0, 1), false, "", "ESCRITÓRIOS")
	_building(Vector3(20, 0, -36), 13, 12, 4, "apartment", Vector3(0, 0, 1), false, "", "EDIFÍCIO CENTRAL")
	_building(Vector3(36, 0, -36), 13, 12, 3, "shop", Vector3(0, 0, 1), false, "", "CAFÉ DO BECO")

	# SUDESTE - industrial
	_building(Vector3(21, 0, 18), 20, 14, 1, "warehouse", Vector3(0, 0, -1), true, "warehouse", "OFICINA")
	_building(Vector3(40, 0, 18), 12, 12, 2, "office", Vector3(0, 0, -1), false, "", "")
	_building(Vector3(20, 0, 36), 16, 12, 2, "warehouse", Vector3(0, 0, -1), false, "", "DEPÓSITO")

	# fundo / céu da cidade
	_building(Vector3(-30, 0, -62), 18, 11, 3, "apartment", Vector3(0, 0, 1))
	_building(Vector3(0, 0, -63), 20, 12, 5, "office", Vector3(0, 0, 1))
	_building(Vector3(30, 0, -62), 18, 11, 4, "apartment", Vector3(0, 0, 1))
	_building(Vector3(-62, 0, 0), 11, 18, 4, "shop", Vector3(1, 0, 0))
	_building(Vector3(62, 0, 0), 11, 18, 3, "office", Vector3(-1, 0, 0))
	_building(Vector3(-30, 0, 62), 18, 11, 3, "house", Vector3(0, 0, -1))
	_building(Vector3(30, 0, 62), 18, 11, 4, "apartment", Vector3(0, 0, -1))


func _building(center: Vector3, w: float, d: float, floors: int, style: String, front: Vector3, enterable: bool = false, interior_type: String = "", sign_text: String = "") -> void:
	if enterable:
		_building_enterable(center, w, d, floors, style, front, interior_type, sign_text)
	else:
		_building_solid(center, w, d, floors, style, front, sign_text)


func _building_solid(center: Vector3, w: float, d: float, floors: int, style: String, front: Vector3, sign_text: String) -> void:
	var h := floors * 3.0 + 0.4
	var wall_mat := _style_mat(style)
	MeshKit.static_box(self, Vector3(w, h, d), center + Vector3(0, h * 0.5, 0), wall_mat, Vector3.ZERO, "Building")
	MeshKit.static_box(self, Vector3(w + 0.5, 0.3, d + 0.5), center + Vector3(0, h + 0.15, 0), "concrete", Vector3.ZERO, "Roof")
	# parapeito
	MeshKit.box(self, Vector3(w + 0.5, 0.5, 0.2), center + Vector3(0, h + 0.45, d * 0.5), "concrete")
	MeshKit.box(self, Vector3(w + 0.5, 0.5, 0.2), center + Vector3(0, h + 0.45, -d * 0.5), "concrete")
	_facade_all(center, w, d, h, style, Vector3.ZERO)
	_roof_details(center, w, d, h, style, floors)
	_add_occluder(center + Vector3(0, h * 0.5, 0), Vector3(w - 1.0, h - 1.0, d - 1.0))
	_style_details(center, w, d, h, style, front, sign_text, false)


func _building_enterable(center: Vector3, w: float, d: float, floors: int, style: String, front: Vector3, interior_type: String, sign_text: String) -> void:
	var wall_mat := _style_mat(style)
	var h := 3.4 + maxf(0.0, float(floors - 1)) * 3.0
	var hw := w * 0.5
	var hd := d * 0.5
	var t := 0.3

	MeshKit.box(self, Vector3(w - 0.3, 0.06, d - 0.3), center + Vector3(0, 0.03, 0), "floor_wood" if style == "house" else "floor_tile")
	MeshKit.static_box(self, Vector3(w, 0.25, d), center + Vector3(0, 3.35, 0), "concrete", Vector3.ZERO, "InteriorCeiling")

	if absf(front.z) > 0.5:
		MeshKit.static_box(self, Vector3(w, 3.4, t), center + Vector3(0, 1.7, -front.z * hd), wall_mat, Vector3.ZERO, "WallBack")
		MeshKit.static_box(self, Vector3(t, 3.4, d), center + Vector3(hw, 1.7, 0), wall_mat, Vector3.ZERO, "WallSide")
		MeshKit.static_box(self, Vector3(t, 3.4, d), center + Vector3(-hw, 1.7, 0), wall_mat, Vector3.ZERO, "WallSide")
		var seg := hw - 0.8
		MeshKit.static_box(self, Vector3(seg, 3.4, t), center + Vector3(-(0.8 + seg * 0.5), 1.7, front.z * hd), wall_mat, Vector3.ZERO, "WallFront")
		MeshKit.static_box(self, Vector3(seg, 3.4, t), center + Vector3(0.8 + seg * 0.5, 1.7, front.z * hd), wall_mat, Vector3.ZERO, "WallFront")
		MeshKit.static_box(self, Vector3(1.6, 1.1, t), center + Vector3(0, 2.85, front.z * hd), wall_mat, Vector3.ZERO, "WallHeader")
	else:
		MeshKit.static_box(self, Vector3(t, 3.4, d), center + Vector3(-front.x * hw, 1.7, 0), wall_mat, Vector3.ZERO, "WallBack")
		MeshKit.static_box(self, Vector3(w, 3.4, t), center + Vector3(0, 1.7, hd), wall_mat, Vector3.ZERO, "WallSide")
		MeshKit.static_box(self, Vector3(w, 3.4, t), center + Vector3(0, 1.7, -hd), wall_mat, Vector3.ZERO, "WallSide")
		var seg := hd - 0.8
		MeshKit.static_box(self, Vector3(t, 3.4, seg), center + Vector3(front.x * hw, 1.7, -(0.8 + seg * 0.5)), wall_mat, Vector3.ZERO, "WallFront")
		MeshKit.static_box(self, Vector3(t, 3.4, seg), center + Vector3(front.x * hw, 1.7, 0.8 + seg * 0.5), wall_mat, Vector3.ZERO, "WallFront")
		MeshKit.static_box(self, Vector3(t, 1.1, 1.6), center + Vector3(front.x * hw, 2.85, 0), wall_mat, Vector3.ZERO, "WallHeader")

	if floors > 1:
		var uh := h - 3.4
		MeshKit.static_box(self, Vector3(w, uh, d), center + Vector3(0, 3.4 + uh * 0.5, 0), wall_mat, Vector3.ZERO, "UpperFloors")
	MeshKit.static_box(self, Vector3(w + 0.5, 0.3, d + 0.5), center + Vector3(0, h + 0.15, 0), "concrete", Vector3.ZERO, "Roof")

	_facade_all(center, w, d, h, style, front)
	_facade_front_split(center, w, d, h, style, front)
	_add_occluder(center + Vector3(0, h * 0.5, 0), Vector3(w - 1.0, h - 1.0, d - 1.0))

	var door := Door.new()
	door.configure(1.6, 2.3, 1.0, 1.0, "wood_dark" if style == "house" else "metal_dark")
	var face_off := hd if absf(front.z) > 0.5 else hw
	door.position = center + front * face_off + Vector3(0, 0.02, 0)
	door.rotation_degrees.y = rad_to_deg(atan2(front.x, front.z))
	add_child(door)

	var lights: Array = []
	match interior_type:
		"house": lights = CityInteriors.house(self, center, w, d, front)
		"shop": lights = CityInteriors.shop(self, center, w, d, front)
		"office": lights = CityInteriors.office(self, center, w, d, front)
		"warehouse": lights = CityInteriors.warehouse(self, center, w, d, front)
	for l in lights:
		interior_lights.append(l)
		_manage(l, 45.0)

	var porch := MeshKit.omni(self, center + front * (face_off + 0.8) + Vector3(0, 3.0, 0), Color(1.0, 0.8, 0.55), 0.9, 6.0, false)
	interior_lights.append(porch)

	_style_details(center, w, d, h, style, front, sign_text, true)


func _facade_all(center: Vector3, w: float, d: float, h: float, style: String, skip_front: Vector3) -> void:
	var faces := [
		[Vector3(0, 0, 1), w, d],
		[Vector3(0, 0, -1), w, d],
		[Vector3(1, 0, 0), d, w],
		[Vector3(-1, 0, 0), d, w],
	]
	for f in faces:
		var face: Vector3 = f[0]
		if skip_front != Vector3.ZERO and face.is_equal_approx(skip_front):
			continue
		var span: float = f[1]
		var half: float = f[2] * 0.5
		_facade_quad(center + face * (half + 0.03) + Vector3(0, h * 0.5, 0), Vector2(span - 0.4, h - 0.5), face, style)


func _facade_quad(pos: Vector3, size: Vector2, face: Vector3, style: String) -> void:
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	mi.mesh = quad
	mi.material_override = _facade_material(style)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = Transform3D(Basis(Quaternion(Vector3.BACK, face)), pos)
	add_child(mi)


func _facade_front_split(center: Vector3, w: float, d: float, h: float, style: String, front: Vector3) -> void:
	var along_z := absf(front.z) > 0.5
	var span := w if along_z else d
	var half := (d if along_z else w) * 0.5
	var tangent := Vector3(1, 0, 0) if along_z else Vector3(0, 0, 1)
	var base := center + front * (half + 0.03) + Vector3(0, h * 0.5, 0)
	var seg := span * 0.5 - 0.9
	if seg > 0.3:
		_facade_quad(base + tangent * (0.8 + seg * 0.5), Vector2(seg, h - 0.5), front, style)
		_facade_quad(base - tangent * (0.8 + seg * 0.5), Vector2(seg, h - 0.5), front, style)
	var top_h := h - 2.45
	if top_h > 0.3:
		_facade_quad(center + front * (half + 0.03) + Vector3(0, 2.45 + top_h * 0.5, 0), Vector2(1.6, top_h), front, style)


func _facade_material(style: String) -> StandardMaterial3D:
	if _facade_mats.has(style):
		return _facade_mats[style]
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(_make_facade(style, false))
	m.emission_enabled = true
	m.emission_texture = ImageTexture.create_from_image(_make_facade(style, true))
	m.emission = Color(1.0, 0.78, 0.5)
	m.emission_energy_multiplier = 0.0
	m.roughness = 0.78
	m.metallic = 0.05
	_facade_mats[style] = m
	window_materials.append(m)
	return m


func _make_facade(style: String, emission: bool) -> Image:
	var img := Image.create(512, 512, false, Image.FORMAT_RGBA8)
	var base := Color("8a7a68")
	var frame := Color("5a4a3c")
	var glass := Color("2a3038")
	match style:
		"house":
			base = Color("9a6a52")
			frame = Color("d8d0c4")
			glass = Color("2a3038")
		"shop":
			base = Color("b8a888")
			frame = Color("6a5a44")
			glass = Color("26303a")
		"office":
			base = Color("7a828a")
			frame = Color("4a5058")
			glass = Color("1a2632")
		"apartment":
			base = Color("6a4a42")
			frame = Color("3a2a26")
			glass = Color("222a34")
		"warehouse":
			base = Color("6a7268")
			frame = Color("3a403a")
			glass = Color("20282a")
	if emission:
		img.fill(Color(0, 0, 0, 1))
	else:
		img.fill(base)
		var rng0 := RandomNumberGenerator.new()
		rng0.seed = hash(style)
		for i in 90:
			var px := rng0.randi_range(0, 511)
			var py := rng0.randi_range(0, 511)
			img.set_pixel(px, py, base.darkened(rng0.randf_range(0.0, 0.18)))

	var rng := RandomNumberGenerator.new()
	rng.seed = hash(style) + 7
	var cols := 6
	var rows := 5
	for r in rows:
		for c in cols:
			var rect := Rect2i(18 + c * 82, 22 + r * 96, 50, 60)
			if emission:
				if rng.randf() < 0.42:
					img.fill_rect(rect, Color(1.0, 0.8, 0.52, 1.0))
			else:
				img.fill_rect(rect.grow(4), frame)
				img.fill_rect(rect, glass)
				img.fill_rect(Rect2i(rect.position + Vector2i(5, 5), Vector2i(12, rect.size.y - 10)), glass.lightened(0.22))
				img.fill_rect(Rect2i(rect.position + Vector2i(rect.size.x / 2 - 1, 0), Vector2i(2, rect.size.y)), frame)
	# pavimento terreo: vitrine/faixa
	if not emission:
		img.fill_rect(Rect2i(0, 448, 512, 64), base.darkened(0.28))
		img.fill_rect(Rect2i(0, 444, 512, 5), frame)
	return img


func _style_mat(style: String) -> String:
	match style:
		"house": return "brick"
		"shop": return "wall"
		"office": return "concrete"
		"apartment": return "brick_dark"
		"warehouse": return "concrete"
	return "wall"


func _roof_details(center: Vector3, w: float, d: float, h: float, style: String, floors: int = 3) -> void:
	if style == "house" and floors <= 2:
		for sx in [-1.0, 1.0]:
			MeshKit.box(self, Vector3(w * 0.58, 0.16, d + 1.0), center + Vector3(sx * w * 0.23, h + 0.7, 0), "roof_tile", Vector3(0, 0, sx * 24.0))
		MeshKit.box(self, Vector3(w + 1.0, 0.14, 0.36), center + Vector3(0, h + 1.18, 0), "roof_tile")
	else:
		MeshKit.box(self, Vector3(2.0, 1.0, 1.6), center + Vector3(w * 0.22, h + 0.8, 0), "metal_dark")
		MeshKit.cylinder(self, 0.8, 1.8, center + Vector3(-w * 0.22, h + 1.2, 0), "rust", Vector3.ZERO, "WaterTank", 12)
		MeshKit.box(self, Vector3(1.2, 0.06, 1.0), center + Vector3(w * 0.15, h + 1.32, 0), "metal")


func _style_details(center: Vector3, w: float, d: float, h: float, style: String, front: Vector3, sign_text: String, enterable: bool) -> void:
	var face_off := d * 0.5 if absf(front.z) > 0.5 else w * 0.5
	var base := center + front * face_off
	match style:
		"shop":
			MeshKit.box(self, Vector3(3.6, 0.14, 1.2), base + Vector3(0, 2.9, 0) + front * 0.5, "shirt")
			MeshKit.box(self, Vector3(3.2, 1.6, 0.06), base + front * 0.08 + Vector3(0, 1.7, 0), "window_dark")
		"office":
			MeshKit.box(self, Vector3(2.4, 1.8, 0.06), base + front * 0.08 + Vector3(0, 1.8, 0), "window_lit")
		"house":
			MeshKit.box(self, Vector3(2.2, 0.12, 1.0), base + front * 0.5 + Vector3(0, 2.6, 0), "wood_dark")
			for i in 5:
				MeshKit.box(self, Vector3(0.06, 0.8, 0.06), center + front * (face_off + 1.2) + Vector3(-2.0 + i, 0.4, 0), "metal_dark")
		"warehouse":
			MeshKit.box(self, Vector3(3.2, 2.4, 0.1), base + front * 0.08 + Vector3(-2.0, 1.2, 0), "rust")

	if sign_text != "":
		var l := Label3D.new()
		l.text = sign_text
		l.font_size = 44
		l.pixel_size = 0.0035
		l.modulate = Color("ffd9c0")
		l.outline_size = 10
		l.outline_modulate = Color(0, 0, 0, 0.9)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position = base + front * 0.25 + Vector3(0, 3.4 if not enterable else 3.0, 0)
		add_child(l)

	if not enterable:
		# vitrine iluminada no terreo para nao parecer fachada morta
		var vit := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(minf(4.0, w * 0.5), 1.8)
		vit.mesh = q
		vit.material_override = MaterialLibrary.get_mat("window_lit")
		vit.transform = Transform3D(Basis(Quaternion(Vector3.BACK, front)), base + front * 0.1 + Vector3(0, 1.6, 0))
		add_child(vit)


func _add_occluder(center: Vector3, size: Vector3) -> void:
	var occ := BoxOccluder3D.new()
	occ.size = size
	var oi := OccluderInstance3D.new()
	oi.occluder = occ
	oi.position = center
	add_child(oi)


# ================================================================== rua

func _build_street_furniture() -> void:
	for side in [-1.0, 1.0]:
		for i in 6:
			var x := -42.0 + i * 14.0
			_street_lamp(Vector3(x, 0, side * 10.6), 180.0 if side > 0 else 0.0)
			_tree(Vector3(x + 6.0, 0, side * 10.4), randf_range(0.85, 1.15))
		for i in 3:
			var z := -30.0 + i * 20.0
			_street_lamp(Vector3(side * 8.6, 0, z), 90.0 if side > 0 else -90.0)
	# bancos e lixeiras
	for p in [Vector3(-14, 0, 10.4), Vector3(14, 0, 10.4), Vector3(-14, 0, -10.4), Vector3(14, 0, -10.4), Vector3(-8.6, 0, 20), Vector3(8.6, 0, -20)]:
		_bench(p)
	for p in [Vector3(-11, 0, 10.4), Vector3(11, 0, -10.4), Vector3(-8.6, 0, 12), Vector3(8.6, 0, -12)]:
		_trash_can(p)
	_hydrant(Vector3(6.8, 0, 10.4))
	# semaforos
	_traffic_light(Vector3(-8.8, 0, -8.8), 0.0, true)
	_traffic_light(Vector3(8.8, 0, 8.8), 180.0, false)
	_traffic_light(Vector3(8.8, 0, -8.8), 90.0, false)
	# carros estacionados
	_car(Vector3(-26, 0, 6.4), 0.0, "jacket")
	_car(Vector3(-40, 0, -6.4), 0.0, "shirt")
	_car(Vector3(24, 0, 6.4), 0.0, "pants")
	_car(Vector3(38, 0, -6.4), 0.0, "can")
	_car(Vector3(6.4, 0, 24), 90.0, "plant")
	_car(Vector3(-6.4, 0, -28), 90.0, "metal_dark")


func _street_lamp(pos: Vector3, rot_y: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y
	add_child(root)
	MeshKit.static_cylinder(root, 0.09, 4.6, Vector3(0, 2.3, 0), "metal_dark", Vector3.ZERO, "LampPole")
	MeshKit.box(root, Vector3(0.08, 0.08, 1.3), Vector3(0, 4.45, 0.6), "metal_dark")
	MeshKit.box(root, Vector3(0.42, 0.14, 0.7), Vector3(0, 4.36, 1.2), "metal_dark")
	MeshKit.box(root, Vector3(0.32, 0.06, 0.55), Vector3(0, 4.28, 1.2), "lamp")
	var light := MeshKit.omni(root, Vector3(0, 4.1, 1.2), Color(1.0, 0.82, 0.55), 2.4, 15.0, false)
	street_lights.append(light)
	_manage(light, 50.0)


func _tree(pos: Vector3, s: float = 1.0) -> void:
	var b := Basis.IDENTITY.scaled(Vector3.ONE * s)
	_tree_trunks.append(Transform3D(b, pos + Vector3(0, 1.1 * s, 0)))
	for i in 3:
		var off := Vector3(randf_range(-0.5, 0.5) * s, (2.4 + i * 0.55) * s, randf_range(-0.5, 0.5) * s)
		_tree_crowns.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * s * (1.0 - i * 0.18)), pos + off))
	MeshKit.static_box(self, Vector3(0.4, 2.2, 0.4), pos + Vector3(0, 1.1, 0), "wood_dark", Vector3.ZERO, "TreeCollision", false)


func _bench(pos: Vector3) -> void:
	MeshKit.static_box(self, Vector3(1.9, 0.09, 0.55), pos + Vector3(0, 0.45, 0), "wood")
	MeshKit.box(self, Vector3(1.9, 0.5, 0.08), pos + Vector3(0, 0.7, 0.24), "wood")
	for x in [-0.8, 0.8]:
		MeshKit.box(self, Vector3(0.08, 0.45, 0.5), pos + Vector3(x, 0.22, 0), "metal_dark")


func _trash_can(pos: Vector3) -> void:
	MeshKit.static_cylinder(self, 0.3, 0.9, pos + Vector3(0, 0.45, 0), "metal_dark", Vector3.ZERO, "TrashCan")
	MeshKit.cylinder(self, 0.32, 0.06, pos + Vector3(0, 0.92, 0), "metal", Vector3.ZERO, "Lid", 16)


func _hydrant(pos: Vector3) -> void:
	MeshKit.static_cylinder(self, 0.16, 0.7, pos + Vector3(0, 0.35, 0), "can", Vector3.ZERO, "Hydrant")
	MeshKit.sphere(self, 0.15, pos + Vector3(0, 0.72, 0), "can", "HydrantTop")
	MeshKit.cylinder(self, 0.06, 0.45, pos + Vector3(0, 0.5, 0), "metal_dark", Vector3(0, 0, 90), "HydrantArm", 8)


func _traffic_light(pos: Vector3, rot_y: float, green: bool) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y
	add_child(root)
	MeshKit.static_cylinder(root, 0.08, 4.0, Vector3(0, 2.0, 0), "metal_dark", Vector3.ZERO, "TrafficPole")
	MeshKit.box(root, Vector3(0.36, 0.95, 0.3), Vector3(0, 3.9, 0), "metal_dark")
	MeshKit.sphere(root, 0.11, Vector3(0, 4.18, -0.17), "traffic_red" if not green else "boots", "TrafficRed")
	MeshKit.sphere(root, 0.11, Vector3(0, 3.9, -0.17), "traffic_green" if green else "boots", "TrafficGreen")
	MeshKit.sphere(root, 0.11, Vector3(0, 3.62, -0.17), "boots", "TrafficAmber")


func _car(pos: Vector3, rot_y: float, color_mat: String) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y
	add_child(root)
	MeshKit.static_box(root, Vector3(4.0, 1.0, 1.8), Vector3(0, 0.6, 0), color_mat, Vector3.ZERO, "CarBody")
	MeshKit.box(root, Vector3(2.0, 0.65, 1.6), Vector3(-0.2, 1.35, 0), "glass")
	MeshKit.box(root, Vector3(1.9, 0.1, 1.65), Vector3(-0.2, 1.7, 0), color_mat)
	for x in [-1.4, 1.4]:
		for z in [-0.85, 0.85]:
			MeshKit.cylinder(root, 0.35, 0.25, Vector3(x, 0.35, z), "boots", Vector3(90, 0, 0), "Wheel", 12)
	for z in [-0.55, 0.55]:
		MeshKit.box(root, Vector3(0.08, 0.18, 0.35), Vector3(2.0, 0.7, z), "lamp")
		MeshKit.box(root, Vector3(0.08, 0.16, 0.32), Vector3(-2.0, 0.7, z), "traffic_red")
	MeshKit.box(root, Vector3(0.1, 0.12, 1.2), Vector3(2.02, 0.5, 0), "metal_dark")


# ================================================================== praca

func _build_park() -> void:
	var c := Vector3(-28, 0, 28)
	MeshKit.box(self, Vector3(36, 0.04, 34), c + Vector3(0, 0.02, 0), "grass")
	# caminhos
	MeshKit.box(self, Vector3(34, 0.05, 3.0), c + Vector3(0, 0.03, 0), "sidewalk")
	MeshKit.box(self, Vector3(3.0, 0.05, 32), c + Vector3(0, 0.03, 0), "sidewalk")
	# fonte
	MeshKit.static_cylinder(self, 3.2, 0.7, c + Vector3(0, 0.35, 0), "concrete", Vector3.ZERO, "FountainBase")
	MeshKit.cylinder(self, 2.9, 0.5, c + Vector3(0, 0.45, 0), "water", Vector3.ZERO, "FountainWater", 24)
	MeshKit.cylinder(self, 0.5, 1.6, c + Vector3(0, 1.2, 0), "marble", Vector3.ZERO, "FountainColumn", 12)
	MeshKit.sphere(self, 0.7, c + Vector3(0, 2.2, 0), "marble", "FountainTop")
	for i in 8:
		var a := TAU * i / 8.0
		_tree(c + Vector3(cos(a) * 13.0, 0, sin(a) * 13.0), randf_range(0.9, 1.3))
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		_bench(c + Vector3(cos(a) * 6.0, 0, sin(a) * 6.0))
	for i in 2:
		_street_lamp(c + Vector3(-12.0 + i * 24.0, 0, 10.0), 180.0)
	_trash_can(c + Vector3(5, 0, -5))
	var pl := MeshKit.omni(self, c + Vector3(0, 2.5, 0), Color(0.6, 0.85, 1.0), 0.8, 10.0, false)
	street_lights.append(pl)
	_manage(pl, 45.0)


func _build_parking() -> void:
	var c := Vector3(37, 0, 35)
	MeshKit.box(self, Vector3(16, 0.03, 11), c + Vector3(0, 0.015, 0), "asphalt")
	for i in 5:
		_white_mark(c + Vector3(-6.0 + i * 3.0, 0.03, 0), Vector3(0.12, 0.012, 8.0))
	_car(c + Vector3(-4.5, 0, -1.5), 0.0, "jacket")
	_car(c + Vector3(1.5, 0, -1.5), 0.0, "can")
	_car(c + Vector3(4.5, 0, 1.8), 180.0, "plant")
	var kiosk := MeshKit.static_box(self, Vector3(2.0, 2.2, 1.5), c + Vector3(7.0, 1.1, -4.0), "wall", Vector3.ZERO, "Kiosk")
	MeshKit.box(self, Vector3(2.2, 0.1, 1.7), c + Vector3(7.0, 2.25, -4.0), "accent")


# ================================================================== instancing

func _flush_multimeshes() -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.14
	trunk.bottom_radius = 0.2
	trunk.height = 2.2
	trunk.radial_segments = 8
	_multimesh("TreeTrunks", trunk, "wood_dark", _tree_trunks, 90.0, true)

	var crown := SphereMesh.new()
	crown.radius = 1.35
	crown.height = 2.7
	crown.radial_segments = 10
	crown.rings = 5
	_multimesh("TreeCrowns", crown, "leaves", _tree_crowns, 90.0, false)

	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	_multimesh("WhiteMarks", unit, "paint_white", _white_marks, 140.0, false)
	_multimesh("YellowMarks", unit, "paint_yellow", _yellow_marks, 140.0, false)


func _multimesh(nm: String, mesh: Mesh, mat: String, transforms: Array, vis_range: float, shadows: bool) -> void:
	if transforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nm
	mmi.multimesh = mm
	mmi.material_override = MaterialLibrary.get_mat(mat)
	mmi.visibility_range_end = vis_range
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


# ================================================================== player/hud

func _spawn_player() -> void:
	var scene: PackedScene = load("res://scenes/characters/player.tscn")
	player = scene.instantiate()
	player.position = Vector3(4.0, 0.1, 6.5)
	add_child(player)


func _spawn_hud() -> void:
	var scene: PackedScene = load("res://scenes/interfaces/hud.tscn")
	hud = scene.instantiate()
	add_child(hud)
