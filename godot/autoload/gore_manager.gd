extends Node
## Autoload: sangue, marcas persistentes, particulas e gibs.
## Renderer Compatibility (OpenGL/Intel) nao suporta Decal, entao as marcas de sangue
## sao quads alpha persistentes alinhados a superficie - mesmo efeito visual.
## Texturas de sangue sao geradas proceduralmente (Image) e as marcas sao recicladas.

var _splat_tex: ImageTexture
var _hole_tex: ImageTexture
var _marks_root: Node3D
var _marks: Array[MeshInstance3D] = []
var _ttl: Array[float] = []
var _lifetime := 60.0
var _max_marks := 48
var _gib_count := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_splat_tex = _make_splat(1337)
	_hole_tex = _make_hole()


func _process(delta: float) -> void:
	var i := _marks.size() - 1
	while i >= 0:
		if not is_instance_valid(_marks[i]):
			_marks.remove_at(i)
			_ttl.remove_at(i)
			i -= 1
			continue
		_ttl[i] += delta
		var t: float = _ttl[i]
		if t > _lifetime:
			_marks[i].queue_free()
			_marks.remove_at(i)
			_ttl.remove_at(i)
		elif t > _lifetime - 6.0:
			_marks[i].transparency = clampf((t - (_lifetime - 6.0)) / 6.0, 0.0, 1.0)
		i -= 1


func bind_world(root: Node3D) -> void:
	_marks.clear()
	_ttl.clear()
	_marks_root = Node3D.new()
	_marks_root.name = "GoreMarks"
	root.add_child(_marks_root)
	_lifetime = [30.0, 60.0, 120.0, 180.0][clampi(Settings.graphics_preset, 0, 3)]
	_max_marks = [24, 48, 96, 160][clampi(Settings.graphics_preset, 0, 3)]


func _particle_amount(base: int) -> int:
	return int(base * [0.5, 1.0, 1.6, 2.2][clampi(Settings.graphics_preset, 0, 3)])


# ------------------------------------------------------------------ API

func spawn_blood(pos: Vector3, normal: Vector3, amount: float = 1.0) -> void:
	GameState.stats["gore_events"] += 1
	var scale_mul := clampf(0.55 + amount * 0.45, 0.5, 2.2)
	_spawn_mark(pos, normal, scale_mul, _splat_tex, 0.92)
	_spawn_particles(pos, normal, _particle_amount(int(18.0 * amount)), Color(0.48, 0.02, 0.02, 1.0), _splat_tex, 0.10)
	AudioManager.play_3d("gore_splat", pos, -3.0, randf_range(0.85, 1.15))


func spawn_blood_pool(pos: Vector3) -> void:
	_spawn_mark(pos, Vector3.UP, randf_range(1.2, 2.0), _splat_tex, 0.8)


func spawn_bullet_impact(pos: Vector3, normal: Vector3) -> void:
	_spawn_mark(pos, normal, randf_range(0.35, 0.6), _hole_tex, 0.95)
	_spawn_particles(pos, normal, _particle_amount(10), Color(1.0, 0.75, 0.35, 1.0), null, 0.045)
	AudioManager.play_3d("hit_wall", pos, -6.0, randf_range(0.9, 1.2))


func spawn_gibs(pos: Vector3, dir: Vector3, count: int = 3) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var n := mini(count, 24 - _gib_count)
	for i in n:
		var offset := Vector3(randf_range(-0.1, 0.1), randf_range(0.0, 0.15), randf_range(-0.1, 0.1))
		var size := Vector3(randf_range(0.06, 0.14), randf_range(0.05, 0.1), randf_range(0.06, 0.14))
		var body := MeshKit.rigid_box(scene, size, pos + offset, "blood", randf_range(0.2, 0.7), Vector3(randf_range(0, 360), randf_range(0, 360), randf_range(0, 360)))
		body.collision_layer = 4
		body.collision_mask = 1 | 4
		body.apply_central_impulse((dir.normalized() * randf_range(1.0, 2.5) + Vector3.UP * randf_range(0.5, 1.6)) * body.mass)
		_gib_count += 1
		get_tree().create_timer(18.0).timeout.connect(func() -> void:
			_gib_count = maxi(0, _gib_count - 1)
			if is_instance_valid(body):
				body.queue_free()
		)


func clear_world_gore() -> void:
	if _marks_root and is_instance_valid(_marks_root):
		for c in _marks_root.get_children():
			c.queue_free()
	_marks.clear()
	_ttl.clear()


# ------------------------------------------------------------------ internos

func _spawn_mark(pos: Vector3, normal: Vector3, scale_mul: float, tex: Texture2D, alpha: float) -> void:
	if _marks_root == null or not is_instance_valid(_marks_root):
		return
	var mi: MeshInstance3D
	var mat: StandardMaterial3D
	if _marks.size() < _max_marks:
		mi = MeshInstance3D.new()
		mat = StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.no_depth_test = false
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var quad := QuadMesh.new()
		quad.size = Vector2(0.55, 0.55) * scale_mul
		mi.mesh = quad
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_marks_root.add_child(mi)
		_marks.append(mi)
		_ttl.append(0.0)
	else:
		mi = _marks[0]
		_marks.remove_at(0)
		_ttl.remove_at(0)
		_marks.append(mi)
		_ttl.append(0.0)
		mi.get_mesh().size = Vector2(0.55, 0.55) * scale_mul
		mat = mi.material_override as StandardMaterial3D
	mat.albedo_texture = tex
	mat.albedo_color = Color(1, 1, 1, alpha)
	mi.transparency = 0.0
	var n := normal.normalized()
	var basis := Basis(Quaternion(Vector3.BACK, n))
	basis = Basis(n, randf_range(0.0, TAU)) * basis
	mi.global_transform = Transform3D(basis, pos + n * 0.012)


func _spawn_particles(pos: Vector3, normal: Vector3, amount: int, color: Color, tex: Texture2D, size: float) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var p := GPUParticles3D.new()
	p.amount = maxi(4, amount)
	p.lifetime = 1.1
	p.one_shot = true
	p.explosiveness = 0.92
	p.local_coords = false
	p.position = pos
	p.visibility_aabb = AABB(Vector3(-6, -6, -6), Vector3(12, 12, 12))

	var pm := ParticleProcessMaterial.new()
	pm.direction = normal.normalized()
	pm.spread = 55.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 3.2
	pm.gravity = Vector3(0, -15.0, 0)
	pm.scale_min = 0.3
	pm.scale_max = 0.9
	pm.damping_min = 2.5
	pm.damping_max = 5.5
	pm.color = color
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.08
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	p.process_material = pm

	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var mat := StandardMaterial3D.new()
	if tex:
		mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = color
	quad.material = mat
	p.draw_pass_1 = quad

	scene.add_child(p)
	p.emitting = true
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)


func _make_splat(seed_val: int) -> ImageTexture:
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var center := Vector2(size * 0.5, size * 0.5)
	var base_r := size * 0.22
	var phase := rng.randf_range(0.0, TAU)
	for y in size:
		for x in size:
			var v := Vector2(x, y) - center
			var dist := v.length()
			var ang := v.angle()
			var wobble := 0.72 + 0.22 * sin(ang * 3.0 + phase) + 0.12 * sin(ang * 7.0 - phase * 1.7)
			var edge := base_r * wobble
			var a := clampf((edge - dist) / 14.0, 0.0, 1.0)
			if a > 0.0:
				var shade := 0.55 + 0.45 * clampf(1.0 - dist / edge, 0.0, 1.0)
				img.set_pixel(x, y, Color(0.42 * shade, 0.015, 0.02, a * 0.95))
	for k in 60:
		var ang := rng.randf_range(0.0, TAU)
		var dist := base_r * rng.randf_range(0.9, 2.4)
		var c := center + Vector2(cos(ang), sin(ang)) * dist
		var r := rng.randf_range(0.8, 5.0) * (1.0 - (dist / (base_r * 2.6)) * 0.5)
		var a := rng.randf_range(0.4, 0.95)
		for y in range(maxi(0, int(c.y - r)), mini(size, int(c.y + r) + 1)):
			for x in range(maxi(0, int(c.x - r)), mini(size, int(c.x + r) + 1)):
				var d := Vector2(x, y).distance_to(c)
				if d <= r:
					var alpha := (1.0 - d / r) * a
					var prev := img.get_pixel(x, y)
					img.set_pixel(x, y, Color(0.4, 0.012, 0.018, maxf(prev.a, alpha)))
	for k in 5:
		var sx := center.x + rng.randf_range(-base_r * 0.8, base_r * 0.8)
		var sy := center.y
		var length := rng.randf_range(15.0, 55.0)
		var width := rng.randf_range(1.5, 4.0)
		for j in length:
			var yy := sy + j
			if yy >= size:
				break
			var ww := width * (1.0 - j / length)
			for x in range(int(sx - ww), int(sx + ww) + 1):
				if x >= 0 and x < size:
					var prev := img.get_pixel(x, int(yy))
					img.set_pixel(x, int(yy), Color(0.35, 0.01, 0.015, maxf(prev.a, 0.5 * (1.0 - j / length))))
	return ImageTexture.create_from_image(img)


func _make_hole() -> ImageTexture:
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var center := Vector2(size * 0.5, size * 0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for y in size:
		for x in size:
			var d := Vector2(x, y).distance_to(center)
			var a := clampf((9.0 - d) / 6.0, 0.0, 1.0)
			if a > 0.0:
				img.set_pixel(x, y, Color(0.03, 0.02, 0.02, a))
	for k in 10:
		var ang := rng.randf_range(0.0, TAU)
		var length := rng.randf_range(8.0, 22.0)
		for j in length:
			var px := int(center.x + cos(ang) * j)
			var py := int(center.y + sin(ang) * j)
			if px >= 0 and px < size and py >= 0 and py < size:
				img.set_pixel(px, py, Color(0.02, 0.015, 0.015, 0.7 * (1.0 - j / length)))
	return ImageTexture.create_from_image(img)
