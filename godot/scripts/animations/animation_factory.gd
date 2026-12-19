class_name AnimationFactory
extends RefCounted
## Gera clipes de animacao (idle/walk/run/hit) em codigo para o AnimationPlayer.
## Os clipes NAO animam cabeca, pescoco, mao, dedos ou rosto: esses ossos recebem
## overlays procedurais (olhar, expressao, empunhadura) sem conflito de trilhas.

const PATH := "Skeleton3D:%s"


static func build_library(skeleton: Skeleton3D) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	lib.add_animation("idle", _idle(skeleton))
	lib.add_animation("walk", _walk(skeleton))
	lib.add_animation("run", _run(skeleton))
	lib.add_animation("hit", _hit(skeleton))
	lib.add_animation("sit", _pose_clip(skeleton, 1.0, {
		"thigh_l": Quaternion(Vector3.RIGHT, deg_to_rad(85)), "thigh_r": Quaternion(Vector3.RIGHT, deg_to_rad(85)),
		"shin_l": Quaternion(Vector3.RIGHT, deg_to_rad(-85)), "shin_r": Quaternion(Vector3.RIGHT, deg_to_rad(-85)),
		"foot_l": Quaternion(Vector3.RIGHT, deg_to_rad(10)), "foot_r": Quaternion(Vector3.RIGHT, deg_to_rad(10)),
		"spine": Quaternion(Vector3.RIGHT, deg_to_rad(5)), "chest": Quaternion(Vector3.RIGHT, deg_to_rad(3)),
	}, Vector3(0, -0.42, 0)))
	lib.add_animation("kneel", _pose_clip(skeleton, 1.0, {
		"thigh_l": Quaternion(Vector3.RIGHT, deg_to_rad(18)), "thigh_r": Quaternion(Vector3.RIGHT, deg_to_rad(18)),
		"shin_l": Quaternion(Vector3.RIGHT, deg_to_rad(-115)), "shin_r": Quaternion(Vector3.RIGHT, deg_to_rad(-115)),
		"foot_l": Quaternion(Vector3.RIGHT, deg_to_rad(35)), "foot_r": Quaternion(Vector3.RIGHT, deg_to_rad(35)),
		"spine": Quaternion(Vector3.RIGHT, deg_to_rad(10)), "chest": Quaternion(Vector3.RIGHT, deg_to_rad(4)),
	}, Vector3(0, -0.36, 0)))
	lib.add_animation("lie", _pose_clip(skeleton, 1.0, {
		"hips": Quaternion(Vector3.RIGHT, deg_to_rad(-90)),
		"thigh_l": Quaternion(Vector3.RIGHT, deg_to_rad(4)), "thigh_r": Quaternion(Vector3.RIGHT, deg_to_rad(4)),
		"shin_l": Quaternion(Vector3.RIGHT, deg_to_rad(-8)), "shin_r": Quaternion(Vector3.RIGHT, deg_to_rad(-8)),
		"spine": Quaternion(Vector3.RIGHT, deg_to_rad(3)), "chest": Quaternion(Vector3.RIGHT, deg_to_rad(2)),
	}, Vector3(0, -0.74, 0)))
	lib.add_animation("crouch", _pose_clip(skeleton, 1.0, {
		"thigh_l": Quaternion(Vector3.RIGHT, deg_to_rad(72)), "thigh_r": Quaternion(Vector3.RIGHT, deg_to_rad(72)),
		"shin_l": Quaternion(Vector3.RIGHT, deg_to_rad(-102)), "shin_r": Quaternion(Vector3.RIGHT, deg_to_rad(-102)),
		"foot_l": Quaternion(Vector3.RIGHT, deg_to_rad(28)), "foot_r": Quaternion(Vector3.RIGHT, deg_to_rad(28)),
		"spine": Quaternion(Vector3.RIGHT, deg_to_rad(16)), "chest": Quaternion(Vector3.RIGHT, deg_to_rad(6)),
	}, Vector3(0, -0.34, 0)))
	lib.add_animation("jump", _pose_clip(skeleton, 0.6, {
		"thigh_l": Quaternion(Vector3.RIGHT, deg_to_rad(28)), "thigh_r": Quaternion(Vector3.RIGHT, deg_to_rad(20)),
		"shin_l": Quaternion(Vector3.RIGHT, deg_to_rad(-40)), "shin_r": Quaternion(Vector3.RIGHT, deg_to_rad(-30)),
		"spine": Quaternion(Vector3.RIGHT, deg_to_rad(-6)),
		"upper_arm_l": Quaternion(Vector3.RIGHT, deg_to_rad(-45)),
	}, Vector3.ZERO, false))
	return lib


static func _pose_clip(skeleton: Skeleton3D, duration: float, poses: Dictionary, hips_offset: Vector3 = Vector3.ZERO, loop: bool = true) -> Animation:
	var a := _new(duration, loop)
	for bone in poses:
		var tr := _rot_track(a, bone)
		var q: Quaternion = poses[bone]
		_key_rot_q(a, tr, 0.0, q)
		_key_rot_q(a, tr, duration, q)
	if hips_offset != Vector3.ZERO:
		var hp := _pos_track(a, "hips")
		var rest := _rest_pos(skeleton, "hips")
		_key_pos(a, hp, 0.0, rest, hips_offset)
		_key_pos(a, hp, duration, rest, hips_offset)
	return a


# ------------------------------------------------------------------ infra

static func _new(length: float, loop: bool = true) -> Animation:
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	return a


static func _rot_track(a: Animation, bone: String) -> int:
	var tr := a.add_track(Animation.TYPE_ROTATION_3D)
	a.track_set_path(tr, NodePath(PATH % bone))
	return tr


static func _pos_track(a: Animation, bone: String) -> int:
	var tr := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(tr, NodePath(PATH % bone))
	return tr


static func _key_rot(a: Animation, track: int, t: float, axis: Vector3, deg: float) -> void:
	a.rotation_track_insert_key(track, t, Quaternion(axis, deg_to_rad(deg)))


static func _key_rot_q(a: Animation, track: int, t: float, q: Quaternion) -> void:
	a.rotation_track_insert_key(track, t, q)


static func _key_pos(a: Animation, track: int, t: float, rest: Vector3, offset: Vector3) -> void:
	a.position_track_insert_key(track, t, rest + offset)


static func _rest_pos(skeleton: Skeleton3D, bone: String) -> Vector3:
	var idx := skeleton.find_bone(bone)
	if idx < 0:
		return Vector3.ZERO
	return skeleton.get_bone_rest(idx).origin


# ------------------------------------------------------------------ clipes

static func _idle(skeleton: Skeleton3D) -> Animation:
	var a := _new(4.0)
	var spine := _rot_track(a, "spine")
	var chest := _rot_track(a, "chest")
	var arm_l := _rot_track(a, "upper_arm_l")
	var arm_l_fore := _rot_track(a, "forearm_l")
	var hips_rot := _rot_track(a, "hips")
	var hips_pos := _pos_track(a, "hips")
	var hip_rest := _rest_pos(skeleton, "hips")
	var steps := 8
	for i in steps + 1:
		var t := float(i) / steps * 4.0
		var ph := float(i) / steps * TAU
		var breath := sin(ph)
		_key_rot(a, spine, t, Vector3.RIGHT, 1.2 * breath)
		_key_rot_q(a, chest, t, Quaternion(Vector3.RIGHT, deg_to_rad(1.6 * breath)) * Quaternion(Vector3.BACK, deg_to_rad(0.5 * breath)))
		_key_rot(a, arm_l, t, Vector3.RIGHT, 1.8 * sin(ph + 0.5))
		_key_rot(a, arm_l_fore, t, Vector3.RIGHT, 4.0 + 1.5 * sin(ph + 0.9))
		_key_rot(a, hips_rot, t, Vector3.BACK, 0.8 * sin(ph + 1.2))
		_key_pos(a, hips_pos, t, hip_rest, Vector3(0, 0.006 * breath, 0))
	return a


static func _walk(skeleton: Skeleton3D) -> Animation:
	var a := _new(1.0)
	var tracks := {}
	for bone in ["thigh_l", "shin_l", "foot_l", "thigh_r", "shin_r", "foot_r", "hips", "spine", "chest", "upper_arm_l", "forearm_l"]:
		tracks[bone] = _rot_track(a, bone)
	var hips_pos := _pos_track(a, "hips")
	var hip_rest := _rest_pos(skeleton, "hips")
	var steps := 16
	for i in steps + 1:
		var t := float(i) / steps
		var ph := t * TAU
		var tl := sin(ph) * 30.0
		var tr := sin(ph + PI) * 30.0
		var kl := -maxf(0.0, sin(ph + 2.5)) * 58.0
		var kr := -maxf(0.0, sin(ph + PI + 2.5)) * 58.0
		_key_rot(a, tracks["thigh_l"], t, Vector3.RIGHT, tl)
		_key_rot(a, tracks["thigh_r"], t, Vector3.RIGHT, tr)
		_key_rot(a, tracks["shin_l"], t, Vector3.RIGHT, kl)
		_key_rot(a, tracks["shin_r"], t, Vector3.RIGHT, kr)
		_key_rot(a, tracks["foot_l"], t, Vector3.RIGHT, -(tl + kl) * 0.5)
		_key_rot(a, tracks["foot_r"], t, Vector3.RIGHT, -(tr + kr) * 0.5)
		_key_rot_q(a, tracks["hips"], t, Quaternion(Vector3.UP, deg_to_rad(sin(ph) * 4.0)) * Quaternion(Vector3.BACK, deg_to_rad(cos(ph) * 3.0)))
		_key_rot(a, tracks["spine"], t, Vector3.RIGHT, 4.0 + sin(ph * 2.0) * 1.0)
		_key_rot_q(a, tracks["chest"], t, Quaternion(Vector3.RIGHT, deg_to_rad(2.0)) * Quaternion(Vector3.UP, deg_to_rad(-sin(ph) * 7.0)))
		_key_rot(a, tracks["upper_arm_l"], t, Vector3.RIGHT, -sin(ph) * 24.0)
		_key_rot(a, tracks["forearm_l"], t, Vector3.RIGHT, 18.0 + maxf(0.0, -sin(ph)) * 18.0)
		_key_pos(a, hips_pos, t, hip_rest, Vector3(cos(ph) * 0.008, -absf(sin(ph)) * 0.022, 0))
	return a


static func _run(skeleton: Skeleton3D) -> Animation:
	var a := _new(0.7)
	var tracks := {}
	for bone in ["thigh_l", "shin_l", "foot_l", "thigh_r", "shin_r", "foot_r", "hips", "spine", "chest", "upper_arm_l", "forearm_l"]:
		tracks[bone] = _rot_track(a, bone)
	var hips_pos := _pos_track(a, "hips")
	var hip_rest := _rest_pos(skeleton, "hips")
	var steps := 14
	for i in steps + 1:
		var t := float(i) / steps
		var ph := t * TAU
		var tl := sin(ph) * 48.0
		var tr := sin(ph + PI) * 48.0
		var kl := -maxf(0.0, sin(ph + 2.2)) * 85.0 - 15.0
		var kr := -maxf(0.0, sin(ph + PI + 2.2)) * 85.0 - 15.0
		_key_rot(a, tracks["thigh_l"], t, Vector3.RIGHT, tl)
		_key_rot(a, tracks["thigh_r"], t, Vector3.RIGHT, tr)
		_key_rot(a, tracks["shin_l"], t, Vector3.RIGHT, kl)
		_key_rot(a, tracks["shin_r"], t, Vector3.RIGHT, kr)
		_key_rot(a, tracks["foot_l"], t, Vector3.RIGHT, -(tl + kl) * 0.35)
		_key_rot(a, tracks["foot_r"], t, Vector3.RIGHT, -(tr + kr) * 0.35)
		_key_rot_q(a, tracks["hips"], t, Quaternion(Vector3.UP, deg_to_rad(sin(ph) * 7.0)) * Quaternion(Vector3.BACK, deg_to_rad(cos(ph) * 5.0)))
		_key_rot(a, tracks["spine"], t, Vector3.RIGHT, 13.0 + sin(ph * 2.0) * 1.5)
		_key_rot_q(a, tracks["chest"], t, Quaternion(Vector3.RIGHT, deg_to_rad(4.0)) * Quaternion(Vector3.UP, deg_to_rad(-sin(ph) * 9.0)))
		_key_rot(a, tracks["upper_arm_l"], t, Vector3.RIGHT, -sin(ph) * 38.0 - 10.0)
		_key_rot(a, tracks["forearm_l"], t, Vector3.RIGHT, 55.0 + maxf(0.0, -sin(ph)) * 25.0)
		_key_pos(a, hips_pos, t, hip_rest, Vector3(cos(ph) * 0.012, -absf(sin(ph)) * 0.045, 0))
	return a


static func _hit(skeleton: Skeleton3D) -> Animation:
	var a := _new(0.55, false)
	var spine := _rot_track(a, "spine")
	var chest := _rot_track(a, "chest")
	var arm_l := _rot_track(a, "upper_arm_l")
	var arm_fore := _rot_track(a, "forearm_l")
	_key_rot(a, chest, 0.0, Vector3.RIGHT, 0.0)
	_key_rot(a, chest, 0.08, Vector3.RIGHT, -10.0)
	_key_rot(a, chest, 0.28, Vector3.RIGHT, 5.0)
	_key_rot(a, chest, 0.55, Vector3.RIGHT, 0.0)
	_key_rot(a, spine, 0.0, Vector3.RIGHT, 4.0)
	_key_rot(a, spine, 0.08, Vector3.RIGHT, -3.0)
	_key_rot(a, spine, 0.55, Vector3.RIGHT, 4.0)
	_key_rot(a, arm_l, 0.0, Vector3.RIGHT, 0.0)
	_key_rot(a, arm_l, 0.1, Vector3.RIGHT, -30.0)
	_key_rot(a, arm_l, 0.55, Vector3.RIGHT, 0.0)
	_key_rot(a, arm_fore, 0.0, Vector3.RIGHT, 18.0)
	_key_rot(a, arm_fore, 0.1, Vector3.RIGHT, 55.0)
	_key_rot(a, arm_fore, 0.55, Vector3.RIGHT, 18.0)
	return a
