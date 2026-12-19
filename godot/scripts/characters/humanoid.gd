class_name Humanoid
extends Node3D
## Personagem humanoide procedural: Skeleton3D com proporcoes anatomicas, maos com
## dedos, rosto expressivo, AnimationPlayer, overlays procedurais e ragdoll.
## Nenhum modelo externo: toda a geometria usa primitivas com materiais PBR.

signal health_changed(hp: float, max_hp: float)
signal died
signal ragdoll_changed(active: bool)

const BONE_DEFS := {
	"root": ["", Vector3(0, 0, 0)],
	"hips": ["root", Vector3(0, 0.98, 0)],
	"spine": ["hips", Vector3(0, 1.10, 0)],
	"chest": ["spine", Vector3(0, 1.26, 0)],
	"neck": ["chest", Vector3(0, 1.48, 0)],
	"head": ["neck", Vector3(0, 1.56, 0)],
	"jaw": ["head", Vector3(0, 1.615, -0.005)],
	"eye_l": ["head", Vector3(0.033, 1.695, -0.078)],
	"eye_r": ["head", Vector3(-0.033, 1.695, -0.078)],
	"eyelid_up_l": ["head", Vector3(0.033, 1.701, -0.08)],
	"eyelid_up_r": ["head", Vector3(-0.033, 1.701, -0.08)],
	"brow_l": ["head", Vector3(0.034, 1.727, -0.088)],
	"brow_r": ["head", Vector3(-0.034, 1.727, -0.088)],
	"lip_upper": ["head", Vector3(0, 1.641, -0.098)],
	"lip_lower": ["head", Vector3(0, 1.629, -0.098)],
	"lip_corner_l": ["head", Vector3(0.025, 1.634, -0.095)],
	"lip_corner_r": ["head", Vector3(-0.025, 1.634, -0.095)],
	"shoulder_l": ["chest", Vector3(0.15, 1.44, 0)],
	"upper_arm_l": ["shoulder_l", Vector3(0.20, 1.44, 0)],
	"forearm_l": ["upper_arm_l", Vector3(0.20, 1.16, 0)],
	"hand_l": ["forearm_l", Vector3(0.20, 0.90, 0)],
	"shoulder_r": ["chest", Vector3(-0.15, 1.44, 0)],
	"upper_arm_r": ["shoulder_r", Vector3(-0.20, 1.44, 0)],
	"forearm_r": ["upper_arm_r", Vector3(-0.20, 1.16, 0)],
	"hand_r": ["forearm_r", Vector3(-0.20, 0.90, 0)],
	"thigh_l": ["hips", Vector3(0.09, 0.94, 0)],
	"shin_l": ["thigh_l", Vector3(0.09, 0.52, 0)],
	"foot_l": ["shin_l", Vector3(0.09, 0.09, 0)],
	"toe_l": ["foot_l", Vector3(0.09, 0.03, -0.12)],
	"thigh_r": ["hips", Vector3(-0.09, 0.94, 0)],
	"shin_r": ["thigh_r", Vector3(-0.09, 0.52, 0)],
	"foot_r": ["shin_r", Vector3(-0.09, 0.09, 0)],
	"toe_r": ["foot_r", Vector3(-0.09, 0.03, -0.12)],
}

const FINGERS := [
	{"name": "thumb", "base": Vector2(0.042, 0.872), "z": -0.018, "segments": [0.032, 0.028]},
	{"name": "index", "base": Vector2(0.024, 0.812), "z": -0.012, "segments": [0.032, 0.028, 0.024]},
	{"name": "middle", "base": Vector2(0.004, 0.808), "z": -0.014, "segments": [0.036, 0.032, 0.026]},
	{"name": "ring", "base": Vector2(-0.016, 0.812), "z": -0.012, "segments": [0.032, 0.028, 0.024]},
	{"name": "pinky", "base": Vector2(-0.034, 0.82), "z": -0.008, "segments": [0.026, 0.023, 0.02]},
]

var skeleton: Skeleton3D
var anim_player: AnimationPlayer
var ragdoll: RagdollController
var expression: ExpressionController
var config: Dictionary = {}
var health := 100.0
var max_health := 100.0
var is_dead := false
var is_player := false

var _attachments: Dictionary = {}
var _mats: Dictionary = {}
var _bone_world: Dictionary = {}
var _head_attachment: BoneAttachment3D
var _head_parts: Array[Node] = []
var _look_target := Vector3.ZERO
var _has_look := false
var _weapon_equipped := false
var _anim_name := ""
var _loco_speed := 0.0
var _hit_timer := 0.0
var _grip := 0.0
var outfit: OutfitManager
var balance: BalanceController
var outfit_preset := "default"
var _region_parts: Dictionary = {}
var _crouched := false
var _xray := false
var _organs: Array[MeshInstance3D] = []
var _blood_stains: Array = []


func _ready() -> void:
	if config.is_empty():
		config = GameState.character_config.duplicate()
	_build_materials()
	_build_skeleton()
	_build_animation()
	_build_meshes()
	ragdoll = RagdollController.new()
	ragdoll.name = "Ragdoll"
	add_child(ragdoll)
	ragdoll.setup(self)
	ragdoll.ragdoll_toggled.connect(func(active: bool) -> void: ragdoll_changed.emit(active))
	expression = ExpressionController.new()
	expression.name = "ExpressionController"
	add_child(expression)
	expression.setup(skeleton)
	set_expression("neutral", 1.0, 0.1)
	outfit = OutfitManager.new()
	outfit.name = "Outfit"
	add_child(outfit)
	outfit.setup(self, outfit_preset)
	balance = BalanceController.new()
	balance.name = "Balance"
	add_child(balance)
	balance.setup(self)


func _process(delta: float) -> void:
	if skeleton == null:
		return
	_apply_head_look()
	_apply_right_arm()
	_apply_grip()
	if _hit_timer > 0.0:
		_hit_timer -= delta
		if _hit_timer <= 0.0:
			_anim_name = ""
			set_locomotion(_loco_speed)


# ================================================================== BUILD

func _build_materials() -> void:
	_mats["skin"] = _custom_mat("skin", config.get("skin", "c98d6b"))
	_mats["hair"] = _custom_mat("hair", config.get("hair", "221913"))
	_mats["jacket"] = _custom_mat("jacket", config.get("jacket", "26282e"))
	_mats["shirt"] = _custom_mat("shirt", config.get("shirt", "6d2530"))
	_mats["pants"] = _custom_mat("pants", config.get("pants", "2c2e33"))


func _custom_mat(base_id: String, hex: String) -> StandardMaterial3D:
	var m: StandardMaterial3D = MaterialLibrary.get_mat(base_id).duplicate()
	m.albedo_color = Color(hex)
	if base_id == "skin":
		m.rim_enabled = true
		m.rim = 0.22
		m.rim_tint = 0.55
		m.roughness = 0.58
	return m


func _mat(id: String) -> Material:
	if _mats.has(id):
		return _mats[id]
	return MaterialLibrary.get_mat(id)


func set_config(cfg: Dictionary) -> void:
	config = cfg.duplicate()
	if _mats.is_empty():
		return
	_mats["skin"].albedo_color = Color(str(cfg.get("skin", "c98d6b")))
	_mats["hair"].albedo_color = Color(str(cfg.get("hair", "221913")))
	_mats["jacket"].albedo_color = Color(str(cfg.get("jacket", "26282e")))
	_mats["shirt"].albedo_color = Color(str(cfg.get("shirt", "6d2530")))
	_mats["pants"].albedo_color = Color(str(cfg.get("pants", "2c2e33")))


func _build_skeleton() -> void:
	skeleton = Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	add_child(skeleton)

	var defs: Array = []
	for bone in BONE_DEFS:
		defs.append([bone, BONE_DEFS[bone][0], BONE_DEFS[bone][1]])

	for side in [["l", 1.0], ["r", -1.0]]:
		var suffix: String = side[0]
		var s: float = side[1]
		for finger in FINGERS:
			var parent := "hand_" + suffix
			var base := Vector3(s * (0.20 + finger["base"].x), finger["base"].y, finger["z"])
			var pos := base
			var segments: Array = finger["segments"]
			for j in segments.size():
				var fname: String = "%s_%02d_%s" % [finger["name"], j + 1, suffix]
				defs.append([fname, parent, pos])
				parent = fname
				pos += Vector3(0, -segments[j], 0)

	_bone_world.clear()
	var world := {}
	for entry in defs:
		var nm: String = entry[0]
		var parent: String = entry[1]
		var wp: Vector3 = entry[2]
		var idx := skeleton.add_bone(nm)
		if parent != "":
			skeleton.set_bone_parent(idx, skeleton.find_bone(parent))
		var parent_pos: Vector3 = world.get(parent, Vector3.ZERO)
		var local := wp - parent_pos
		skeleton.set_bone_rest(idx, Transform3D(Basis.IDENTITY, local))
		skeleton.set_bone_pose_position(idx, local)
		_bone_world[nm] = wp
		world[nm] = wp


func _build_animation() -> void:
	anim_player = AnimationPlayer.new()
	anim_player.name = "AnimationPlayer"
	add_child(anim_player)
	var lib := AnimationFactory.build_library(skeleton)
	anim_player.add_animation_library("", lib)
	anim_player.play("idle")
	_anim_name = "idle"


func _attach(bone: String) -> BoneAttachment3D:
	if _attachments.has(bone):
		return _attachments[bone]
	var ba := BoneAttachment3D.new()
	ba.name = "A_" + bone
	skeleton.add_child(ba)
	ba.bone_name = bone
	_attachments[bone] = ba
	return ba


func _track_head(node: Node) -> void:
	_head_parts.append(node)


func _build_meshes() -> void:
	# corpo base em pele; roupas modulares cobrem por cima (OutfitManager)
	_region("hips", _ellipsoid("hips", 0.125, Vector3(0, 0.02, 0), "pants", Vector3(1.12, 0.82, 0.8), "Pelvis"))
	_region("torso", _ellipsoid("spine", 0.135, Vector3(0, 0.06, 0), "skin", Vector3(1.0, 0.95, 0.72), "Abdomen"))
	_region("torso", _ellipsoid("chest", 0.15, Vector3(0, 0.09, 0), "skin", Vector3(1.12, 0.92, 0.72), "Chest"))

	# pescoco e cabeca
	var neck := _attach("neck")
	_set_mat(MeshKit.cylinder(neck, 0.045, 0.13, Vector3(0, 0.04, 0), "skin", Vector3.ZERO, "Neck"), "skin")
	_head_attachment = _attach("head")
	_build_head_v2()

	# bracos
	for side in ["l", "r"]:
		var upper: String = "upper_arm_" + side
		var fore: String = "forearm_" + side
		var hand: String = "hand_" + side
		_region("upper_arm_" + side, _limb(upper, fore, 0.052, "skin", 0.03))
		_region("forearm_" + side, _limb(fore, hand, 0.045, "skin", 0.03))
		_region("torso", _ellipsoid("shoulder_" + side, 0.058, Vector3(0, 0, 0), "skin", Vector3(1.1, 1.0, 1.0), "Shoulder"))
		var att := _attach(hand)
		var palm := MeshKit.box(att, Vector3(0.072, 0.085, 0.03), Vector3(0, -0.04, 0), "skin", Vector3.ZERO, "Palm")
		_set_mat(palm, "skin")
		_region("hands", palm)
		_build_fingers(side)

	# pernas
	for side in ["l", "r"]:
		var thigh: String = "thigh_" + side
		var shin: String = "shin_" + side
		var foot: String = "foot_" + side
		_region("thigh_" + side, _limb(thigh, shin, 0.085, "skin", 0.03))
		_region("shin_" + side, _limb(shin, foot, 0.062, "skin", 0.03))
		var fatt := _attach(foot)
		_region("feet", MeshKit.box(fatt, Vector3(0.1, 0.06, 0.22), Vector3(0, -0.05, -0.05), "skin", Vector3.ZERO, "Foot"))


func _build_head() -> void:
	var head := _attach("head")
	var cranium := MeshKit.sphere(head, 0.106, Vector3(0, 0.12, 0.005), "skin", "Cranium", Vector3(1.0, 1.18, 1.1))
	_set_mat(cranium, "skin")
	_track_head(cranium)
	for sx in [1.0, -1.0]:
		var ear := MeshKit.sphere(head, 0.025, Vector3(0.105 * sx, 0.12, 0.0), "skin", "Ear", Vector3(0.55, 1.0, 0.8))
		_set_mat(ear, "skin")
		ear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_track_head(ear)
	var nose := MeshKit.cone(head, 0.022, 0.05, Vector3(0, 0.115, -0.10), "skin", Vector3(-90, 0, 0), "Nose")
	_set_mat(nose, "skin")
	_track_head(nose)

	# cabelo
	var hair_cap := MeshKit.sphere(head, 0.108, Vector3(0, 0.165, 0.012), "hair", "HairCap", Vector3(1.03, 0.8, 1.06))
	_set_mat(hair_cap, "hair")
	_track_head(hair_cap)
	var fringe := MeshKit.box(head, Vector3(0.16, 0.035, 0.03), Vector3(0, 0.205, -0.085), "hair", Vector3(12, 0, 0), "Fringe")
	_set_mat(fringe, "hair")
	_track_head(fringe)
	for sx in [1.0, -1.0]:
		var sideburn := MeshKit.box(head, Vector3(0.02, 0.06, 0.04), Vector3(0.098 * sx, 0.15, 0.012), "hair", Vector3.ZERO, "Sideburn")
		_set_mat(sideburn, "hair")
		_track_head(sideburn)

	# boca / cavidade / dentes
	var cavity := MeshKit.box(head, Vector3(0.062, 0.024, 0.012), Vector3(0, 0.073, -0.092), "boots", Vector3.ZERO, "MouthCavity")
	_track_head(cavity)
	var teeth_up := MeshKit.box(head, Vector3(0.052, 0.008, 0.008), Vector3(0, 0.081, -0.096), "teeth", Vector3.ZERO, "TeethUp")
	_track_head(teeth_up)
	var teeth_down := MeshKit.box(head, Vector3(0.046, 0.007, 0.008), Vector3(0, 0.065, -0.096), "teeth", Vector3.ZERO, "TeethDown")
	_track_head(teeth_down)

	# mandibula
	var jaw := _attach("jaw")
	var chin := MeshKit.sphere(jaw, 0.075, Vector3(0, -0.048, -0.025), "skin", "Chin", Vector3(1.02, 0.72, 0.92))
	_set_mat(chin, "skin")
	_track_head(chin)

	# olhos, palpebras, sobrancelhas, labios
	for side in ["l", "r"]:
		var eye := _attach("eye_" + side)
		var white := MeshKit.sphere(eye, 0.022, Vector3.ZERO, "eye_white", "EyeWhite", Vector3(1.0, 1.0, 0.6))
		white.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var iris := MeshKit.sphere(eye, 0.01, Vector3(0, 0, -0.015), "iris", "Iris", Vector3(1.0, 1.0, 0.4))
		iris.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pupil := MeshKit.sphere(eye, 0.005, Vector3(0, 0, -0.021), "pupil", "Pupil", Vector3(1.0, 1.0, 0.4))
		pupil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lid := _attach("eyelid_up_" + side)
		var lid_mesh := MeshKit.sphere(lid, 0.025, Vector3(0, 0.007, -0.001), "skin", "Eyelid", Vector3(1.02, 0.5, 0.6))
		_set_mat(lid_mesh, "skin")
		lid_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var brow := _attach("brow_" + side)
		var brow_mesh := MeshKit.box(brow, Vector3(0.055, 0.012, 0.018), Vector3.ZERO, "hair", Vector3.ZERO, "Brow")
		_set_mat(brow_mesh, "hair")
		brow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var corner := _attach("lip_corner_" + side)
		var corner_mesh := MeshKit.sphere(corner, 0.012, Vector3.ZERO, "lips", "LipCorner", Vector3(1.4, 0.6, 0.6))
		corner_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var lu := _attach("lip_upper")
	var lu_mesh := MeshKit.sphere(lu, 0.016, Vector3.ZERO, "lips", "LipUpper", Vector3(1.7, 0.5, 0.7))
	lu_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ll := _attach("lip_lower")
	var ll_mesh := MeshKit.sphere(ll, 0.015, Vector3.ZERO, "lips", "LipLower", Vector3(1.6, 0.55, 0.7))
	ll_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_fingers(side: String) -> void:
	for finger in FINGERS:
		var segments: Array = finger["segments"]
		for j in segments.size():
			var bone: String = "%s_%02d_%s" % [finger["name"], j + 1, side]
			var next_bone := ""
			if j + 1 < segments.size():
				next_bone = "%s_%02d_%s" % [finger["name"], j + 2, side]
			var a: Vector3 = _bone_world[bone]
			var b: Vector3 = _bone_world[next_bone] if next_bone != "" else a + Vector3(0, -0.02, 0)
			var dir := b - a
			var mid := (a + b) * 0.5
			var att := _attach(bone)
			var radius := 0.011 if finger["name"] == "thumb" else 0.0085
			var mi := MeshKit.capsule(att, radius, dir.length() + 0.008, mid - a, "skin")
			mi.transform = Transform3D(Basis(Quaternion(Vector3.UP, dir.normalized())), mid - a)
			_set_mat(mi, "skin")
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_region("hands", mi)


func _build_head_v2() -> void:
	var head := _attach("head")
	var cranium := MeshKit.sphere(head, 0.104, Vector3(0, 0.12, 0.01), "skin", "Cranium", Vector3(0.95, 1.12, 1.0))
	_set_mat(cranium, "skin")
	var face := MeshKit.sphere(head, 0.086, Vector3(0, 0.115, -0.03), "skin", "Face", Vector3(0.88, 1.0, 0.65))
	_set_mat(face, "skin")
	for sx in [1.0, -1.0]:
		var ear := _no_shadow(MeshKit.sphere(head, 0.03, Vector3(0.097 * sx, 0.12, 0.005), "skin", "Ear", Vector3(0.32, 0.75, 0.5)))
		_set_mat(ear, "skin")
	var nose := _no_shadow(MeshKit.cone(head, 0.014, 0.038, Vector3(0, 0.112, -0.1), "skin", Vector3(-90, 0, 0), "Nose"))
	_set_mat(nose, "skin")

	# cabelo: topo, nuca e franja
	var hair_cap := MeshKit.sphere(head, 0.107, Vector3(0, 0.168, 0.015), "hair", "HairCap", Vector3(1.0, 0.72, 1.02))
	_set_mat(hair_cap, "hair")
	_region("hair", hair_cap)
	var hair_back := MeshKit.sphere(head, 0.098, Vector3(0, 0.125, 0.055), "hair", "HairBack", Vector3(0.96, 1.0, 0.72))
	_set_mat(hair_back, "hair")
	_region("hair", hair_back)
	var fringe := MeshKit.box(head, Vector3(0.15, 0.032, 0.032), Vector3(0, 0.198, -0.078), "hair", Vector3(16, 0, 0), "Fringe")
	_set_mat(fringe, "hair")
	_region("hair", fringe)
	for sx in [1.0, -1.0]:
		var sideburn := MeshKit.box(head, Vector3(0.016, 0.05, 0.03), Vector3(0.094 * sx, 0.148, 0.012), "hair", Vector3.ZERO, "Sideburn")
		_set_mat(sideburn, "hair")
		_region("hair", sideburn)

	# boca / dentes
	var cavity := _no_shadow(MeshKit.box(head, Vector3(0.05, 0.014, 0.01), Vector3(0, 0.075, -0.094), "boots", Vector3.ZERO, "MouthCavity"))
	var teeth_up := _no_shadow(MeshKit.box(head, Vector3(0.042, 0.006, 0.006), Vector3(0, 0.081, -0.098), "teeth", Vector3.ZERO, "TeethUp"))
	var teeth_down := _no_shadow(MeshKit.box(head, Vector3(0.036, 0.005, 0.006), Vector3(0, 0.069, -0.098), "teeth", Vector3.ZERO, "TeethDown"))

	# mandibula discreta (segue o osso jaw)
	var jaw := _attach("jaw")
	var jaw_mesh := _no_shadow(MeshKit.sphere(jaw, 0.04, Vector3(0, -0.018, -0.026), "skin", "Jaw", Vector3(1.0, 0.45, 0.65)))
	_set_mat(jaw_mesh, "skin")

	# olhos, palpebras, sobrancelhas, labios
	for side in ["l", "r"]:
		var eye := _attach("eye_" + side)
		var white := _no_shadow(MeshKit.sphere(eye, 0.019, Vector3.ZERO, "eye_white", "EyeWhite", Vector3(1.0, 1.0, 0.55)))
		var iris := _no_shadow(MeshKit.sphere(eye, 0.009, Vector3(0, 0, -0.01), "iris", "Iris", Vector3(1.0, 1.0, 0.4)))
		var pupil := _no_shadow(MeshKit.sphere(eye, 0.0045, Vector3(0, 0, -0.014), "pupil", "Pupil", Vector3(1.0, 1.0, 0.4)))
		var lid := _attach("eyelid_up_" + side)
		var lid_mesh := _no_shadow(MeshKit.sphere(lid, 0.021, Vector3(0, 0.006, -0.001), "skin", "Eyelid", Vector3(1.05, 0.38, 0.55)))
		_set_mat(lid_mesh, "skin")
		var brow := _attach("brow_" + side)
		var brow_mesh := _no_shadow(MeshKit.box(brow, Vector3(0.044, 0.008, 0.012), Vector3.ZERO, "hair", Vector3.ZERO, "Brow"))
		_set_mat(brow_mesh, "hair")
		var corner := _attach("lip_corner_" + side)
		var corner_mesh := _no_shadow(MeshKit.sphere(corner, 0.008, Vector3.ZERO, "lips", "LipCorner", Vector3(1.2, 0.6, 0.6)))

	var lu := _attach("lip_upper")
	var lu_mesh := _no_shadow(MeshKit.sphere(lu, 0.014, Vector3.ZERO, "lips", "LipUpper", Vector3(1.7, 0.4, 0.5)))
	var ll := _attach("lip_lower")
	var ll_mesh := _no_shadow(MeshKit.sphere(ll, 0.013, Vector3.ZERO, "lips", "LipLower", Vector3(1.6, 0.45, 0.5)))


func _no_shadow(mi: MeshInstance3D) -> MeshInstance3D:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _ellipsoid(bone: String, radius: float, offset: Vector3, mat_id: String, scl: Vector3, nm: String) -> MeshInstance3D:
	var att := _attach(bone)
	var mi := MeshKit.sphere(att, radius, offset, mat_id, nm, scl)
	_set_mat(mi, mat_id)
	return mi


func _limb(from_bone: String, to_bone: String, radius: float, mat_id: String, overlap: float = 0.02) -> MeshInstance3D:
	var a: Vector3 = _bone_world[from_bone]
	var b: Vector3 = _bone_world[to_bone]
	var dir := b - a
	var mid := (a + b) * 0.5
	var att := _attach(from_bone)
	var mi := MeshKit.capsule(att, radius, dir.length() + overlap, mid - a, mat_id)
	mi.transform = Transform3D(Basis(Quaternion(Vector3.UP, dir.normalized())), mid - a)
	_set_mat(mi, mat_id)
	return mi


func _region(region: String, mi: MeshInstance3D) -> MeshInstance3D:
	if not _region_parts.has(region):
		_region_parts[region] = []
	_region_parts[region].append(mi)
	return mi


func get_bone_world(bone: String) -> Vector3:
	return _bone_world.get(bone, Vector3.ZERO)


func set_region_visible(region: String, v: bool) -> void:
	for mi in _region_parts.get(region, []):
		if is_instance_valid(mi):
			mi.visible = v


func create_piece_holder(bone: String) -> Node3D:
	var att := _attach(bone)
	var holder := Node3D.new()
	holder.name = "Outfit_" + bone
	att.add_child(holder)
	return holder


func make_cloth_material(base_id: String, color_hex: String, rough: float = -1.0, metal: float = -1.0) -> StandardMaterial3D:
	var m: StandardMaterial3D = MaterialLibrary.get_mat(base_id).duplicate()
	m.albedo_color = Color(color_hex)
	if rough >= 0.0:
		m.roughness = rough
	if metal >= 0.0:
		m.metallic = metal
	return m


func _set_mat(mi: MeshInstance3D, id: String) -> void:
	mi.material_override = _mat(id)


# ================================================================== OVERLAYS

func _apply_head_look() -> void:
	if not _has_look:
		return
	var head_idx := skeleton.find_bone("head")
	var neck_idx := skeleton.find_bone("neck")
	if head_idx < 0:
		return
	var head_xf := skeleton.global_transform * skeleton.get_bone_global_pose(head_idx)
	var dir := (_look_target - head_xf.origin).normalized()
	var local := head_xf.basis.inverse() * dir
	var yaw := clampf(atan2(-local.x, -local.z), deg_to_rad(-55), deg_to_rad(55))
	var pitch := clampf(asin(clampf(local.y, -1.0, 1.0)), deg_to_rad(-30), deg_to_rad(30))
	skeleton.set_bone_pose_rotation(head_idx, Quaternion(Vector3.UP, yaw * 0.65) * Quaternion(Vector3.RIGHT, pitch * 0.65))
	if neck_idx >= 0:
		skeleton.set_bone_pose_rotation(neck_idx, Quaternion(Vector3.UP, yaw * 0.35) * Quaternion(Vector3.RIGHT, pitch * 0.35))


func _apply_right_arm() -> void:
	var up_idx := skeleton.find_bone("upper_arm_r")
	var fore_idx := skeleton.find_bone("forearm_r")
	if up_idx < 0 or fore_idx < 0:
		return
	if _weapon_equipped:
		skeleton.set_bone_pose_rotation(up_idx, Quaternion(Vector3.RIGHT, deg_to_rad(18)) * Quaternion(Vector3.BACK, deg_to_rad(-10)))
		skeleton.set_bone_pose_rotation(fore_idx, Quaternion(Vector3.RIGHT, deg_to_rad(48)))
		var hand_idx := skeleton.find_bone("hand_r")
		if hand_idx >= 0:
			skeleton.set_bone_pose_rotation(hand_idx, Quaternion(Vector3.RIGHT, deg_to_rad(-66)))
	else:
		var phase := 0.0
		if anim_player and anim_player.current_animation in ["walk", "run"]:
			var length := anim_player.current_animation_length
			if length > 0.01:
				phase = anim_player.current_animation_position / length * TAU
		var amp := 24.0 if anim_player and anim_player.current_animation == "walk" else 38.0
		if anim_player and anim_player.current_animation == "idle":
			amp = 2.0
		skeleton.set_bone_pose_rotation(up_idx, Quaternion(Vector3.RIGHT, deg_to_rad(sin(phase) * amp)))
		skeleton.set_bone_pose_rotation(fore_idx, Quaternion(Vector3.RIGHT, deg_to_rad(18.0 + maxf(0.0, sin(phase)) * 15.0)))
		var hand_idx := skeleton.find_bone("hand_r")
		if hand_idx >= 0:
			skeleton.set_bone_pose_rotation(hand_idx, Quaternion.IDENTITY)


func _apply_grip() -> void:
	var target := 0.6 if _weapon_equipped else 0.0
	_grip = move_toward(_grip, target, get_process_delta_time() * 4.0)
	if _grip <= 0.001:
		return
	for side in ["l", "r"]:
		for finger in FINGERS:
			var segments: Array = finger["segments"]
			for j in segments.size():
				var bone: String = "%s_%02d_%s" % [finger["name"], j + 1, side]
				var idx := skeleton.find_bone(bone)
				if idx < 0:
					continue
				var curl := (28.0 + j * 22.0) * _grip
				skeleton.set_bone_pose_rotation(idx, Quaternion(Vector3.RIGHT, deg_to_rad(curl)))


# ================================================================== API

func set_look_target(world_pos: Vector3) -> void:
	_look_target = world_pos
	_has_look = true
	if expression:
		expression.look_target = world_pos
		expression.has_look_target = true


func clear_look_target() -> void:
	_has_look = false
	if expression:
		expression.has_look_target = false


func set_locomotion(speed: float) -> void:
	_loco_speed = speed
	if _hit_timer > 0.0:
		return
	if ragdoll and ragdoll.active:
		return
	var name := "idle"
	var ref := 1.0
	if speed > 4.2:
		name = "run"
		ref = 5.2
	elif speed > 0.15:
		name = "walk"
		ref = 1.6
	if name != _anim_name:
		_anim_name = name
		anim_player.play(name, 0.22)
	if name == "idle":
		anim_player.speed_scale = 1.0
	else:
		anim_player.speed_scale = clampf(speed / ref, 0.55, 1.9)


func set_expression(emotion: String, intensity: float = 1.0, duration: float = 2.5) -> void:
	if expression:
		expression.set_emotion(emotion, intensity, duration)


func set_weapon_equipped(has_weapon: bool) -> void:
	_weapon_equipped = has_weapon


func get_hand_attachment() -> BoneAttachment3D:
	return _attach("hand_r")


func get_head_world_position() -> Vector3:
	var idx := skeleton.find_bone("head") if skeleton else -1
	if idx < 0:
		return global_position + Vector3(0, 1.65, 0)
	return (skeleton.global_transform * skeleton.get_bone_global_pose(idx)).origin + Vector3(0, 0.1, 0)


func set_head_visible(v: bool) -> void:
	const FACE_BONES := ["head", "jaw", "eye_l", "eye_r", "eyelid_up_l", "eyelid_up_r", "brow_l", "brow_r", "lip_upper", "lip_lower", "lip_corner_l", "lip_corner_r"]
	for bone in FACE_BONES:
		if _attachments.has(bone):
			_attachments[bone].visible = v


func play_hit() -> void:
	if ragdoll and ragdoll.active:
		return
	anim_player.play("hit", 0.08)
	_hit_timer = 0.55


func apply_damage(amount: float, hit_pos: Vector3, dir: Vector3) -> void:
	if is_dead:
		return
	health = maxf(0.0, health - amount)
	health_changed.emit(health, max_health)
	set_expression("pain", clampf(amount / 30.0, 0.4, 1.0), 1.2)
	GoreManager.spawn_blood(hit_pos, -dir.normalized(), clampf(amount / 25.0, 0.6, 2.0))
	add_blood_stain(hit_pos, clampf(amount / 35.0, 0.7, 1.8))
	if amount > 30.0:
		GoreManager.spawn_gibs(hit_pos, dir, 2)
	if ragdoll and ragdoll.active:
		ragdoll.apply_impulse(hit_pos, dir, amount * 0.25)
	else:
		play_hit()
	if health <= 0.0:
		die()


func die() -> void:
	if is_dead:
		return
	is_dead = true
	set_expression("fear", 0.85, 5.0)
	ragdoll.activate()
	died.emit()


func revive() -> void:
	health = max_health
	is_dead = false
	if ragdoll:
		ragdoll.recover()
	health_changed.emit(health, max_health)
	set_expression("neutral", 1.0, 0.1)


func toggle_ragdoll() -> void:
	if ragdoll.active:
		revive()
	else:
		ragdoll.activate()
		set_expression("fear", 0.8, 3.0)


func request_ragdoll() -> void:
	if ragdoll.active:
		if balance:
			balance.start_recover()
		else:
			toggle_ragdoll()
	else:
		if balance:
			balance.lose_balance(1.2, -global_basis.z)
		else:
			toggle_ragdoll()


func get_bone_global_position(bone: String) -> Vector3:
	if skeleton == null:
		return global_position + Vector3(0, 1.2, 0)
	var idx := skeleton.find_bone(bone)
	if idx < 0:
		return global_position + Vector3(0, 1.2, 0)
	return (skeleton.global_transform * skeleton.get_bone_global_pose(idx)).origin


func add_blood_stain(world_pos: Vector3, size: float) -> void:
	var best: BoneAttachment3D = null
	var best_d := INF
	for bone in _attachments:
		var att: BoneAttachment3D = _attachments[bone]
		if not is_instance_valid(att):
			continue
		var d := att.global_position.distance_squared_to(world_pos)
		if d < best_d:
			best_d = d
			best = att
	if best == null:
		return
	var local := best.to_local(world_pos)
	var stain := BloodStain.create(best, local + Vector3(randf_range(-0.03, 0.03), randf_range(-0.03, 0.03), 0.01), size)
	_blood_stains.append(stain)
	if _blood_stains.size() > 14:
		var old = _blood_stains.pop_front()
		if is_instance_valid(old):
			old.queue_free()


func play_action(name: String, duration: float) -> void:
	if anim_player == null:
		return
	anim_player.play(name, 0.1)
	_hit_timer = duration


func force_pose(name: String) -> void:
	if anim_player == null:
		return
	anim_player.play(name, 0.3)
	_hit_timer = 1.0e9


func clear_pose() -> void:
	_hit_timer = 0.0
	set_locomotion(_loco_speed)


func set_xray(on: bool) -> void:
	if _organs.is_empty():
		_build_organs()
	for o in _organs:
		if is_instance_valid(o):
			o.visible = on
	var t := 0.82 if on else 0.0
	_set_transparency_recursive(self, t)
	_xray = on


func is_xray() -> bool:
	return _xray


func _set_transparency_recursive(n: Node, v: float) -> void:
	for c in n.get_children():
		if c is MeshInstance3D and not c.has_meta("organ"):
			(c as MeshInstance3D).transparency = v
		_set_transparency_recursive(c, v)


func _build_organs() -> void:
	var organ_mat_red := StandardMaterial3D.new()
	organ_mat_red.albedo_color = Color(0.65, 0.04, 0.07)
	organ_mat_red.emission_enabled = true
	organ_mat_red.emission = Color(0.9, 0.08, 0.1)
	organ_mat_red.emission_energy_multiplier = 1.3
	organ_mat_red.cull_mode = BaseMaterial3D.CULL_DISABLED
	organ_mat_red.no_depth_test = true
	var organ_mat_pink := organ_mat_red.duplicate()
	organ_mat_pink.albedo_color = Color(0.85, 0.35, 0.38)
	organ_mat_pink.emission = Color(1.0, 0.3, 0.35)
	var organ_mat_brain := organ_mat_red.duplicate()
	organ_mat_brain.albedo_color = Color(0.85, 0.6, 0.55)
	organ_mat_brain.emission = Color(1.0, 0.55, 0.5)
	var bone_mat := StandardMaterial3D.new()
	bone_mat.albedo_color = Color(0.92, 0.88, 0.78)
	bone_mat.emission_enabled = true
	bone_mat.emission = Color(0.75, 0.8, 0.85)
	bone_mat.emission_energy_multiplier = 0.9
	bone_mat.no_depth_test = true

	var chest := _attach("chest")
	_add_organ(chest, 0.045, Vector3(0.0, 0.065, -0.045), organ_mat_red, Vector3(1.0, 1.25, 1.0))
	_add_organ(chest, 0.06, Vector3(0.06, 0.08, 0.0), organ_mat_pink, Vector3(0.75, 1.2, 0.8))
	_add_organ(chest, 0.06, Vector3(-0.06, 0.08, 0.0), organ_mat_pink, Vector3(0.75, 1.2, 0.8))
	var spine := _attach("spine")
	_add_organ(spine, 0.05, Vector3(0.03, 0.04, -0.03), organ_mat_pink, Vector3(1.2, 0.7, 0.9))
	_add_organ(spine, 0.045, Vector3(-0.04, 0.02, -0.02), organ_mat_pink, Vector3(1.0, 0.8, 0.8))
	var head := _attach("head")
	_add_organ(head, 0.06, Vector3(0, 0.13, 0.01), organ_mat_brain, Vector3(1.0, 0.9, 1.0))

	# ossatura simplificada (raio-X)
	_add_bone_marker(spine, 0.014, 0.32, Vector3(0, -0.02, 0.07), bone_mat)
	for i in 3:
		var torus := TorusMesh.new()
		torus.inner_radius = 0.085
		torus.outer_radius = 0.1
		torus.rings = 14
		torus.ring_segments = 6
		var mi := _mi_organ(chest, torus, bone_mat, Vector3(0, 0.02 + i * 0.045, 0.0))
		mi.scale = Vector3(1.2, 0.75, 1.0)
		mi.rotation_degrees = Vector3(90, 0, 0)
	_add_bone_marker(head, 0.07, 0.02, Vector3(0, 0.13, 0.02), bone_mat)
	_add_bone_marker(_attach("thigh_l"), 0.012, 0.38, Vector3(0, -0.19, 0), bone_mat)
	_add_bone_marker(_attach("thigh_r"), 0.012, 0.38, Vector3(0, -0.19, 0), bone_mat)
	_add_bone_marker(_attach("shin_l"), 0.011, 0.36, Vector3(0, -0.19, 0), bone_mat)
	_add_bone_marker(_attach("shin_r"), 0.011, 0.36, Vector3(0, -0.19, 0), bone_mat)


func _mi_organ(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.set_meta("organ", true)
	mi.visible = false
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	_organs.append(mi)
	return mi


func _add_bone_marker(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 8
	_mi_organ(parent, cm, mat, pos)


func _add_organ(parent: Node3D, radius: float, pos: Vector3, mat: Material, scl: Vector3) -> void:
	var mi := MeshKit.sphere(parent, radius, pos, "blood", "Organ", scl)
	mi.material_override = mat
	mi.set_meta("organ", true)
	mi.visible = false
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_organs.append(mi)


func heal(amount: float) -> void:
	health = minf(max_health, health + amount)
	health_changed.emit(health, max_health)
	set_expression("surprise", 0.4, 0.5)
