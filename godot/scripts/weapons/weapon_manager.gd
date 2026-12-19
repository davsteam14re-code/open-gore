class_name WeaponManager
extends Node
## Arsenal: equipa/solta armas na mao do personagem, mira por raycast, dispara,
## recarrega, golpeia com melee, gera flash/trilha/capsulas e alimenta a HUD.
## Modelo em terceira pessoa + viewmodel em primeira pessoa.

signal weapon_changed(id: String, mag: int, reserve: int)
signal ammo_changed(mag: int, reserve: int)
signal recoil_fired(amount: float)
signal shot_fired

var player: CharacterBody3D
var humanoid: Humanoid
var camera: CameraController

var current_id := ""
var mags: Dictionary = {}
var reserves: Dictionary = {}

var _holder: Node3D
var _vm_holder: Node3D
var _model: Node3D
var _vm_model: Node3D
var _muzzle: Marker3D
var _vm_muzzle: Marker3D

var _cooldown := 0.0
var _busy := 0.0
var _reloading := false
var _reload_timer := 0.0
var _vm_base := Vector3(0.26, -0.22, -0.42)
var _sway := Vector2.ZERO
var _kick := 0.0
var _time := 0.0
var _last_yaw := 0.0
var _last_pitch := 0.0
var _shell_count := 0


func setup(p: CharacterBody3D, h: Humanoid, c: CameraController) -> void:
	player = p
	humanoid = h
	camera = c
	_holder = Node3D.new()
	_holder.name = "WeaponHolder"
	h.get_hand_attachment().add_child(_holder)
	_holder.position = Vector3(0, -0.045, -0.03)
	_vm_holder = Node3D.new()
	_vm_holder.name = "ViewModelHolder"
	c.get_viewmodel_camera().add_child(_vm_holder)
	_vm_holder.position = _vm_base
	_vm_holder.rotation_degrees = Vector3(3, -8, 0)
	c.mode_changed.connect(func(_m: int) -> void: _update_visibility())
	var start_id: String = GameState.equipped_weapon
	if not ItemDatabase.has_item(start_id):
		start_id = "pistol_9mm"
	equip(start_id)


func _process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	_busy = maxf(0.0, _busy - delta)
	if _reloading:
		_reload_timer -= delta
		if _reload_timer <= 0.0:
			_finish_reload()
	_time += delta
	_kick = move_toward(_kick, 0.0, delta * 2.6)
	if _vm_holder == null:
		return
	if camera:
		var dy := camera.yaw - _last_yaw
		var dp := camera.pitch - _last_pitch
		_last_yaw = camera.yaw
		_last_pitch = camera.pitch
		_sway.x = lerpf(_sway.x, clampf(dy * 1.2, -0.035, 0.035), 1.0 - exp(-delta * 12.0))
		_sway.y = lerpf(_sway.y, clampf(dp * 0.0018, -0.025, 0.025), 1.0 - exp(-delta * 12.0))
	var bob := Vector3.ZERO
	if player and player.velocity.length() > 0.6 and player.is_on_floor():
		bob = Vector3(sin(_time * 9.0) * 0.006, absf(cos(_time * 9.0)) * 0.007, 0)
	_vm_holder.position = _vm_base + Vector3(_sway.x, _sway.y, 0) + bob + Vector3(0, 0, _kick * 0.09)
	_vm_holder.rotation_degrees = Vector3(3.0 + _kick * 9.0, -8.0 + _sway.x * 220.0, _sway.y * 120.0)


# ------------------------------------------------------------------ equip

func equip(id: String) -> void:
	if not ItemDatabase.has_item(id):
		return
	if GameState.inventory and not GameState.inventory.has(id):
		return
	var def := ItemDatabase.get_item(id)
	if not mags.has(id):
		mags[id] = int(def.get("mag", 0))
		reserves[id] = int(def.get("reserve", 0))
	current_id = id
	GameState.equipped_weapon = id
	_rebuild_models()
	if humanoid:
		humanoid.set_weapon_equipped(true)
	AudioManager.play_2d("pickup", -12.0, 1.1)
	_emit_weapon()


func cycle(dir: int) -> void:
	var ids := _weapon_ids()
	if ids.is_empty():
		return
	var idx := ids.find(current_id)
	idx = (idx + dir + ids.size()) % ids.size()
	equip(ids[idx])


func _weapon_ids() -> Array:
	var out: Array = []
	if GameState.inventory == null:
		return ["pistol_9mm", "shotgun_12g", "smg_vector", "machete", "crowbar", "bat"]
	for id in GameState.inventory.get_ids():
		var def := ItemDatabase.get_item(id)
		if def.has("model"):
			out.append(id)
	return out


func _rebuild_models():
	if _model:
		_model.queue_free()
	if _vm_model:
		_vm_model.queue_free()
	var def := ItemDatabase.get_item(current_id)
	var model_id: String = def.get("model", "pistol")
	_model = WeaponFactory.build(model_id)
	_holder.add_child(_model)
	_muzzle = _model.get_node_or_null("Muzzle")
	_vm_model = WeaponFactory.build(model_id)
	_vm_holder.add_child(_vm_model)
	_vm_muzzle = _vm_model.get_node_or_null("Muzzle")
	_update_visibility()


func _update_visibility() -> void:
	if camera == null:
		return
	var fp := camera.mode == CameraController.Mode.FIRST
	if _model:
		_model.visible = not fp
	if _vm_model:
		_vm_model.visible = fp


func _emit_weapon() -> void:
	var mag: int = mags.get(current_id, 0)
	var res: int = reserves.get(current_id, 0)
	weapon_changed.emit(current_id, mag, res)
	ammo_changed.emit(mag, res)


# ------------------------------------------------------------------ tiro

func handle_trigger(pressed: bool, just_pressed: bool) -> void:
	var def := current_def()
	if def.is_empty():
		return
	if bool(def.get("auto", false)):
		if pressed:
			try_fire()
	elif just_pressed:
		try_fire()


func try_fire() -> void:
	if _cooldown > 0.0 or _busy > 0.0 or _reloading:
		return
	var def := current_def()
	if def.is_empty():
		return
	if bool(def.get("melee", false)):
		_melee(def)
		return
	if int(mags.get(current_id, 0)) <= 0:
		AudioManager.play_2d("gun_empty", -6.0)
		_cooldown = 0.25
		return
	mags[current_id] = int(mags[current_id]) - 1
	_cooldown = 1.0 / maxf(0.1, float(def.get("fire_rate", 4.0)))
	GameState.stats["shots"] += 1
	var spread: float = def.get("spread", 0.01)
	var pellets: int = def.get("pellets", 1)
	for i in pellets:
		_shoot_ray(def, spread)
	_effects(def)
	recoil_fired.emit(float(def.get("recoil", 1.0)))
	shot_fired.emit()
	ammo_changed.emit(int(mags.get(current_id, 0)), int(reserves.get(current_id, 0)))


func _shoot_ray(def: Dictionary, spread: float) -> void:
	var cam := camera.get_camera()
	if cam == null:
		return
	var from := cam.global_position
	var dir := -cam.global_basis.z
	dir = dir.rotated(cam.global_basis.x, randf_range(-spread, spread))
	dir = dir.rotated(cam.global_basis.y, randf_range(-spread, spread))
	var dist: float = def.get("range", 100.0)
	var to := from + dir * dist
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 4 | 8 | 16)
	q.exclude = [player.get_rid()]
	var hit := cam.get_world_3d().direct_space_state.intersect_ray(q)
	var end := to
	if hit:
		end = hit["position"]
		var col: Object = hit["collider"]
		var target := _find_damageable(col)
		if target:
			target.apply_damage(float(def.get("damage", 10.0)), end, dir)
		elif col is RigidBody3D:
			var body: RigidBody3D = col
			body.apply_impulse(dir * float(def.get("force", 2.0)) * maxf(1.0, body.mass * 0.4), end - body.global_position)
		else:
			GoreManager.spawn_bullet_impact(end, hit["normal"])
	_tracer(_muzzle_position(), end)


func _find_damageable(node: Object) -> Node:
	var cur := node as Node
	while cur:
		if cur.has_method("apply_damage"):
			return cur
		cur = cur.get_parent()
	return null


func _muzzle_position() -> Vector3:
	var m := _vm_muzzle if camera and camera.is_first_person() else _muzzle
	if m:
		return m.global_position
	return player.global_position - player.global_basis.z * 0.6


func _effects(def: Dictionary) -> void:
	AudioManager.play_3d(str(def.get("sound", "gun_pistol")), _muzzle_position(), 0.0, randf_range(0.94, 1.06))
	var pos := _muzzle_position()
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.68, 0.32)
	light.light_energy = 3.6
	light.omni_range = 4.5
	light.shadow_enabled = false
	get_tree().current_scene.add_child(light)
	light.global_position = pos
	var tw := light.create_tween()
	tw.tween_property(light, "light_energy", 0.0, 0.08)
	tw.tween_callback(light.queue_free)
	_kick = 1.0
	_eject_shell()


func _eject_shell() -> void:
	var scene := get_tree().current_scene
	if scene == null or _shell_count > 14:
		return
	var shell := RigidBody3D.new()
	shell.mass = 0.02
	shell.collision_layer = 4
	shell.collision_mask = 1
	shell.continuous_cd = false
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.008
	sh.height = 0.024
	cs.shape = sh
	shell.add_child(cs)
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.008
	mesh.bottom_radius = 0.008
	mesh.height = 0.024
	mi.mesh = mesh
	mi.material_override = MaterialLibrary.get_mat("brass")
	shell.add_child(mi)
	scene.add_child(shell)
	var cam := camera.get_camera()
	shell.global_position = _muzzle_position() + cam.global_basis.x * 0.12
	shell.apply_central_impulse((cam.global_basis.x + Vector3.UP * 1.2) * 0.05)
	shell.angular_velocity = Vector3(randf_range(-12, 12), randf_range(-12, 12), randf_range(-12, 12))
	_shell_count += 1
	get_tree().create_timer(4.0).timeout.connect(func() -> void:
		_shell_count = maxi(0, _shell_count - 1)
		if is_instance_valid(shell):
			shell.queue_free()
	)


func _tracer(from: Vector3, to: Vector3) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var dist := from.distance_to(to)
	if dist < 0.05:
		return
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.003
	mesh.bottom_radius = 0.003
	mesh.height = dist
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.78, 0.4, 0.7)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.7, 0.3)
	mat.emission_energy_multiplier = 2.0
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(mi)
	mi.global_position = (from + to) * 0.5
	mi.global_basis = Basis(Quaternion(Vector3.UP, (to - from).normalized()))
	get_tree().create_timer(0.045).timeout.connect(mi.queue_free)


# ------------------------------------------------------------------ melee

func _melee(def: Dictionary) -> void:
	_busy = 0.35
	_cooldown = 1.0 / maxf(0.1, float(def.get("fire_rate", 1.2)))
	AudioManager.play_3d("melee_swing", player.global_position, -4.0, randf_range(0.9, 1.1))
	if _model:
		var tw := _model.create_tween()
		tw.tween_property(_model, "rotation_degrees:x", -85.0, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_model, "rotation_degrees:x", 0.0, 0.22)
	if _vm_model:
		var tw2 := _vm_model.create_tween()
		tw2.tween_property(_vm_model, "rotation_degrees:x", -70.0, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw2.tween_property(_vm_model, "rotation_degrees:x", 0.0, 0.22)
	get_tree().create_timer(0.1).timeout.connect(_melee_hit.bind(def))


func _melee_hit(def: Dictionary) -> void:
	if player == null or not is_instance_valid(player):
		return
	var cam := camera.get_camera()
	var from := cam.global_position
	var dir := -cam.global_basis.z
	var reach: float = def.get("range", 2.4)
	var hits: Array = []
	for off in [Vector3.ZERO, Vector3(0.18, -0.08, 0), Vector3(-0.18, -0.08, 0)]:
		var offv: Vector3 = off
		var d: Vector3 = (dir + cam.global_basis * offv).normalized()
		var q := PhysicsRayQueryParameters3D.create(from, from + d * reach, 1 | 4 | 8 | 16)
		q.exclude = [player.get_rid()]
		var hit := cam.get_world_3d().direct_space_state.intersect_ray(q)
		if hit and not hits.any(func(h: Dictionary) -> bool: return h["collider"] == hit["collider"]):
			hits.append(hit)
	for hit in hits:
		var col: Object = hit["collider"]
		var target := _find_damageable(col)
		if target:
			target.apply_damage(float(def.get("damage", 30.0)), hit["position"], dir)
		elif col is RigidBody3D:
			var body: RigidBody3D = col
			body.apply_impulse(dir * float(def.get("force", 5.0)) * 2.5, hit["position"] - body.global_position)
		else:
			AudioManager.play_3d("hit_wall", hit["position"], -5.0)
	if hits.is_empty():
		return
	AudioManager.play_3d("flesh_hit", hits[0]["position"], -2.0, randf_range(0.85, 1.1))


# ------------------------------------------------------------------ recarga

func reload() -> void:
	var def := current_def()
	if def.is_empty() or bool(def.get("melee", false)) or _reloading:
		return
	var mag_size: int = def.get("mag", 0)
	if int(mags.get(current_id, 0)) >= mag_size:
		return
	if int(reserves.get(current_id, 0)) <= 0:
		AudioManager.play_2d("gun_empty", -6.0)
		return
	_reloading = true
	_reload_timer = 1.1
	AudioManager.play_2d("reload", -4.0)


func _finish_reload() -> void:
	_reloading = false
	var def := current_def()
	var mag_size: int = def.get("mag", 0)
	var need := mag_size - int(mags.get(current_id, 0))
	var available: int = reserves.get(current_id, 0)
	var take := mini(need, available)
	mags[current_id] = int(mags.get(current_id, 0)) + take
	reserves[current_id] = available - take
	_emit_weapon()


func refill_all() -> void:
	for id in ItemDatabase.ITEMS.keys():
		var def := ItemDatabase.get_item(id)
		if def.has("mag") and int(def.get("mag", 0)) > 0:
			mags[id] = int(def.get("mag", 0))
			reserves[id] = int(def.get("reserve", 0)) * 2
	_emit_weapon()


func current_def() -> Dictionary:
	return ItemDatabase.get_item(current_id)


func is_melee() -> bool:
	return bool(current_def().get("melee", false))


func ammo_text() -> String:
	var def := current_def()
	if def.is_empty() or bool(def.get("melee", false)):
		return "∞"
	return "%d / %d" % [int(mags.get(current_id, 0)), int(reserves.get(current_id, 0))]
