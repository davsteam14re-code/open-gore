class_name ExpressionController
extends Node
## Controla o rosto por ossos (palpebras, sobrancelhas, mandibula, labios, olhos).
## Emocoes: neutral, fear, pain, anger, surprise + piscar e olhar procedural.

const PRESETS := {
	"neutral":  {"brow_lift": 0.0,   "brow_angle": 0.0,  "lid": 1.0,  "jaw": 0.0,  "corner_y": 0.0,   "corner_angle": 0.0,  "lip": 0.0},
	"fear":     {"brow_lift": 0.013, "brow_angle": -9.0, "lid": 1.0,  "jaw": 0.55, "corner_y": -0.005, "corner_angle": -6.0, "lip": 0.003},
	"pain":     {"brow_lift": -0.004,"brow_angle": 9.0,  "lid": 0.32, "jaw": 0.4,  "corner_y": -0.007, "corner_angle": 8.0,  "lip": 0.002},
	"anger":    {"brow_lift": -0.011,"brow_angle": 13.0, "lid": 0.72, "jaw": 0.16, "corner_y": -0.009, "corner_angle": 11.0, "lip": -0.001},
	"surprise": {"brow_lift": 0.017, "brow_angle": -4.0, "lid": 1.0,  "jaw": 0.85, "corner_y": 0.004,  "corner_angle": -3.0, "lip": 0.004},
}

var skeleton: Skeleton3D
var look_target := Vector3.ZERO
var has_look_target := false

var _emotion := "neutral"
var _intensity := 0.0
var _hold := 0.0
var _cur := PRESETS["neutral"].duplicate()
var _blink := 0.0
var _blink_timer := 2.5
var _blink_phase := -1.0
var _rest := {}


func setup(skel: Skeleton3D) -> void:
	skeleton = skel
	for bone in ["brow_l", "brow_r", "eyelid_up_l", "eyelid_up_r", "jaw", "lip_upper", "lip_lower", "lip_corner_l", "lip_corner_r", "eye_l", "eye_r"]:
		var idx := skeleton.find_bone(bone)
		if idx >= 0:
			_rest[bone] = skeleton.get_bone_rest(idx).origin


func set_emotion(emotion: String, intensity: float = 1.0, duration: float = 2.5) -> void:
	if not PRESETS.has(emotion):
		return
	_emotion = emotion
	_intensity = clampf(intensity, 0.0, 1.0)
	_hold = duration


func _process(delta: float) -> void:
	if skeleton == null:
		return
	if _hold > 0.0:
		_hold -= delta
	elif _intensity > 0.0:
		_intensity = move_toward(_intensity, 0.0, delta * 1.2)

	_blink_timer -= delta
	if _blink_timer <= 0.0 and _blink_phase < 0.0:
		_blink_phase = 0.0
		_blink_timer = randf_range(2.2, 5.0)
	if _blink_phase >= 0.0:
		_blink_phase += delta / 0.13
		_blink = sin(PI * clampf(_blink_phase, 0.0, 1.0))
		if _blink_phase >= 1.0:
			_blink_phase = -1.0
			_blink = 0.0

	var target: Dictionary = PRESETS[_emotion]
	var neutral: Dictionary = PRESETS["neutral"]
	var k := 1.0 - exp(-delta * 11.0)
	for key in _cur.keys():
		var wanted: float = lerpf(neutral[key], target[key], _intensity)
		_cur[key] = lerpf(_cur[key], wanted, k)
	_apply()


func _apply() -> void:
	var openness: float = clampf(_cur["lid"] * (1.0 - _blink * 0.94), 0.06, 1.0)
	var lid_scale: float = lerpf(2.6, 1.0, openness)
	_scale("eyelid_up_l", Vector3(1.0, lid_scale, 1.0))
	_scale("eyelid_up_r", Vector3(1.0, lid_scale, 1.0))

	var lift: float = _cur["brow_lift"]
	var bang: float = _cur["brow_angle"]
	_pose_pos("brow_l", Vector3(0, lift, 0))
	_pose_pos("brow_r", Vector3(0, lift, 0))
	_pose_rot("brow_l", Quaternion(Vector3.BACK, deg_to_rad(bang)))
	_pose_rot("brow_r", Quaternion(Vector3.BACK, deg_to_rad(-bang)))

	_pose_rot("jaw", Quaternion(Vector3.RIGHT, deg_to_rad(22.0 * float(_cur["jaw"]))))

	var corner_y: float = _cur["corner_y"]
	var ca: float = _cur["corner_angle"]
	_pose_pos("lip_corner_l", Vector3(0, corner_y, 0))
	_pose_pos("lip_corner_r", Vector3(0, corner_y, 0))
	_pose_rot("lip_corner_l", Quaternion(Vector3.BACK, deg_to_rad(ca)))
	_pose_rot("lip_corner_r", Quaternion(Vector3.BACK, deg_to_rad(-ca)))
	var lip: float = _cur["lip"]
	_pose_pos("lip_upper", Vector3(0, lip, 0))
	_pose_pos("lip_lower", Vector3(0, -lip - float(_cur["jaw"]) * 0.006, 0))

	# olhar
	var yaw := 0.0
	var pitch := 0.0
	if has_look_target:
		var head_idx := skeleton.find_bone("head")
		var head_xf := skeleton.global_transform * skeleton.get_bone_global_pose(head_idx)
		var dir := (look_target - head_xf.origin).normalized()
		var local := head_xf.basis.inverse() * dir
		yaw = clampf(atan2(-local.x, -local.z), deg_to_rad(-35), deg_to_rad(35))
		pitch = clampf(asin(clampf(local.y, -1.0, 1.0)), deg_to_rad(-25), deg_to_rad(25))
	var eye_q := Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.RIGHT, pitch)
	_pose_rot("eye_l", eye_q)
	_pose_rot("eye_r", eye_q)


func _pose_pos(bone: String, offset: Vector3) -> void:
	var idx := skeleton.find_bone(bone)
	if idx < 0 or not _rest.has(bone):
		return
	skeleton.set_bone_pose_position(idx, _rest[bone] + offset)


func _pose_rot(bone: String, q: Quaternion) -> void:
	var idx := skeleton.find_bone(bone)
	if idx >= 0:
		skeleton.set_bone_pose_rotation(idx, q)


func _scale(bone: String, s: Vector3) -> void:
	var idx := skeleton.find_bone(bone)
	if idx >= 0:
		skeleton.set_bone_pose_scale(idx, s)
