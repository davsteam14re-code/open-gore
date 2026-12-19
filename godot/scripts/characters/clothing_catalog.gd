class_name ClothingCatalog
extends RefCounted
## Catalogo modular de roupas/acessorios. Cada peca e construida sobre o
## Skeleton3D compartilhado do Humanoid (BoneAttachment3D), podendo ser
## equipada/removida por categoria sem recriar o personagem.
## Categorias: head, top, bottom, hands, feet, accessory.

const CATEGORIES := ["head", "top", "bottom", "hands", "feet", "accessory"]

const PIECES := {
	# -------- cabeca
	"head_hood": {"category": "head", "name": "Capuz", "name_en": "Hood", "color": "26262c", "covers": ["hair"], "desc": "Capuz de tecido com forro e abertura no rosto."},
	"head_cap": {"category": "head", "name": "Boné", "name_en": "Cap", "color": "1c1c22", "covers": ["hair"], "desc": "Boné escuro com aba curva."},
	"head_mask": {"category": "head", "name": "Máscara Tática", "name_en": "Tactical Mask", "color": "1a1a1e", "covers": [], "desc": "Máscara de tecido com filtro metálico."},
	"head_glasses": {"category": "head", "name": "Óculos Escuros", "name_en": "Dark Glasses", "color": "111116", "covers": [], "desc": "Lentes escuras com armação metálica."},
	"head_helmet": {"category": "head", "name": "Capacete de Motociclista", "name_en": "Rider Helmet", "color": "202026", "covers": ["hair"], "desc": "Capacete fictício com viseira fumê."},
	# -------- parte superior
	"top_skull_hoodie": {"category": "top", "name": "Moletom Caveira", "name_en": "Skull Hoodie", "color": "26262c", "covers": ["torso", "upper_arm_l", "upper_arm_r", "forearm_l", "forearm_r"], "desc": "Moletom com capuz e estampa gráfica de caveira."},
	"top_hoodie_black": {"category": "top", "name": "Moletom Preto", "name_en": "Black Hoodie", "color": "17171b", "covers": ["torso", "upper_arm_l", "upper_arm_r", "forearm_l", "forearm_r"], "desc": "Moletom liso, tecido pesado."},
	"top_hoodie_yellow": {"category": "top", "name": "Moletom Amarelo", "name_en": "Yellow Hoodie", "color": "c9a227", "covers": ["torso", "upper_arm_l", "upper_arm_r", "forearm_l", "forearm_r"], "desc": "Moletom amarelo com cordões pretos."},
	"top_jacket_tactical": {"category": "top", "name": "Jaqueta Tática", "name_en": "Tactical Jacket", "color": "2a3026", "covers": ["torso", "upper_arm_l", "upper_arm_r", "forearm_l", "forearm_r"], "desc": "Jaqueta fictícia com bolsos e tiras de ajuste."},
	"top_jacket_casual": {"category": "top", "name": "Jaqueta Casual", "name_en": "Casual Jacket", "color": "4a3a30", "covers": ["torso", "upper_arm_l", "upper_arm_r", "forearm_l", "forearm_r"], "desc": "Jaqueta de couro com gola e zíper."},
	"top_tshirt": {"category": "top", "name": "Camiseta Básica", "name_en": "Basic T-Shirt", "color": "8a2f3d", "covers": ["torso", "upper_arm_l", "upper_arm_r"], "desc": "Camiseta de algodão com mangas curtas."},
	# -------- parte inferior
	"bottom_cargo": {"category": "bottom", "name": "Calça Cargo", "name_en": "Cargo Pants", "color": "2a2a30", "covers": ["hips", "thigh_l", "thigh_r", "shin_l", "shin_r"], "desc": "Calça cargo com bolsos laterais e cinto."},
	"bottom_jeans": {"category": "bottom", "name": "Jeans", "name_en": "Jeans", "color": "2a3a55", "covers": ["hips", "thigh_l", "thigh_r", "shin_l", "shin_r"], "desc": "Jeans com costura e reforço nos joelhos."},
	"bottom_sport": {"category": "bottom", "name": "Calça Esportiva", "name_en": "Sport Pants", "color": "1e2228", "covers": ["hips", "thigh_l", "thigh_r", "shin_l", "shin_r"], "desc": "Calça leve com faixa lateral."},
	# -------- maos
	"hands_gloves": {"category": "hands", "name": "Luvas Táticas", "name_en": "Tactical Gloves", "color": "1b1a1e", "covers": ["hands"], "desc": "Luvas de couro com reforço nos dedos."},
	"hands_fingerless": {"category": "hands", "name": "Luvas Sem Dedos", "name_en": "Fingerless Gloves", "color": "22201e", "covers": [], "desc": "Luvas curtas que deixam os dedos livres."},
	# -------- pes
	"feet_sneakers": {"category": "feet", "name": "Tênis Escuro", "name_en": "Dark Sneakers", "color": "1e1e22", "covers": ["feet"], "desc": "Tênis com solado claro e detalhe vermelho."},
	"feet_boots": {"category": "feet", "name": "Coturno", "name_en": "Combat Boots", "color": "161410", "covers": ["feet"], "desc": "Coturno de couro com cadarço alto."},
	# -------- acessorios
	"acc_backpack": {"category": "accessory", "name": "Mochila", "name_en": "Backpack", "color": "2e3028", "covers": [], "desc": "Mochila de tecido com alças e bolsos."},
	"acc_belt": {"category": "accessory", "name": "Cinto Tático", "name_en": "Tactical Belt", "color": "1a1816", "covers": [], "desc": "Cinto com fivela metálica e bolsas."},
}

static var _skull_tex: ImageTexture


static func clear_cache() -> void:
	_skull_tex = null


static func get_piece(id: String) -> Dictionary:
	return PIECES.get(id, {})


static func ids_in_category(cat: String) -> Array:
	var out: Array = []
	for id in PIECES.keys():
		if PIECES[id]["category"] == cat:
			out.append(id)
	return out


static func display_name(id: String) -> String:
	var p := get_piece(id)
	if p.is_empty():
		return "Nenhum"
	return p.get("name_en" if Loc.language == "en" else "name", id)


static func category_label(cat: String) -> String:
	match cat:
		"head": return "CABEÇA"
		"top": return "PARTE SUPERIOR"
		"bottom": return "PARTE INFERIOR"
		"hands": return "MÃOS"
		"feet": return "PÉS"
		"accessory": return "ACESSÓRIOS"
	return cat.to_upper()


# ================================================================== build

static func build(h: Humanoid, id: String, color_hex: String) -> Array:
	match id:
		"head_hood": return _hood(h, color_hex)
		"head_cap": return _cap_hat(h, color_hex)
		"head_mask": return _mask(h, color_hex)
		"head_glasses": return _glasses(h, color_hex)
		"head_helmet": return _helmet(h, color_hex)
		"top_skull_hoodie": return _hoodie(h, color_hex, true, true)
		"top_hoodie_black": return _hoodie(h, color_hex, false, true)
		"top_hoodie_yellow": return _hoodie(h, color_hex, false, true)
		"top_jacket_tactical": return _jacket(h, color_hex, true)
		"top_jacket_casual": return _jacket(h, color_hex, false)
		"top_tshirt": return _tshirt(h, color_hex)
		"bottom_cargo": return _pants(h, color_hex, "cargo")
		"bottom_jeans": return _pants(h, color_hex, "jeans")
		"bottom_sport": return _pants(h, color_hex, "sport")
		"hands_gloves": return _gloves(h, color_hex, false)
		"hands_fingerless": return _gloves(h, color_hex, true)
		"feet_sneakers": return _sneakers(h, color_hex)
		"feet_boots": return _boots(h, color_hex)
		"acc_backpack": return _backpack(h, color_hex)
		"acc_belt": return _belt(h, color_hex)
	return []


# ================================================================== primitivas

static func _mi(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	return _mi(parent, bm, mat, pos, rot)


static func _sph(parent: Node3D, radius: float, pos: Vector3, mat: Material, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 16
	sm.rings = 8
	var mi := _mi(parent, sm, mat, pos)
	mi.scale = scl
	return mi


static func _cap(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var cm := CapsuleMesh.new()
	cm.radius = radius
	cm.height = maxf(height, radius * 2.0 + 0.001)
	cm.radial_segments = 12
	cm.rings = 4
	return _mi(parent, cm, mat, pos)


static func _cyl(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, seg: int = 12) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = seg
	return _mi(parent, cm, mat, pos, rot)


static func _cone(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 12
	return _mi(parent, cm, mat, pos, rot)


static func _m(h: Humanoid, base: String, color: String, rough: float = -1.0, metal: float = -1.0) -> StandardMaterial3D:
	return h.make_cloth_material(base, color, rough, metal)


# ================================================================== cabeca

static func _hood(h: Humanoid, color: String) -> Array:
	var out: Array = []
	var mat := _m(h, "fabric_dark", color, 0.95)
	var hd := h.create_piece_holder("head")
	out.append(hd)
	_sph(hd, 0.135, Vector3(0, 0.14, 0.05), mat, Vector3(1.03, 1.1, 1.0))
	var torus := TorusMesh.new()
	torus.inner_radius = 0.1
	torus.outer_radius = 0.138
	torus.rings = 20
	torus.ring_segments = 8
	_mi(hd, torus, mat, Vector3(0, 0.12, -0.062), Vector3(90, 0, 0))
	_cone(hd, 0.08, 0.12, Vector3(0, 0.2, 0.14), mat, Vector3(60, 0, 0))
	var nk := h.create_piece_holder("neck")
	out.append(nk)
	_sph(nk, 0.085, Vector3(0, 0.02, 0.03), mat, Vector3(1.55, 0.7, 1.15))
	return out


static func _cap_hat(h: Humanoid, color: String) -> Array:
	var out: Array = []
	var mat := _m(h, "fabric_dark", color, 0.9)
	var hd := h.create_piece_holder("head")
	out.append(hd)
	_sph(hd, 0.11, Vector3(0, 0.195, 0.008), mat, Vector3(1.05, 0.55, 1.05))
	_box(hd, Vector3(0.2, 0.016, 0.12), Vector3(0, 0.19, -0.115), mat, Vector3(-9, 0, 0))
	_box(hd, Vector3(0.06, 0.01, 0.03), Vector3(0, 0.225, -0.005), _m(h, "metal_dark", "2a2a30"))
	return out


static func _mask(h: Humanoid, color: String) -> Array:
	var out: Array = []
	var mat := _m(h, "fabric_dark", color, 0.95)
	var hd := h.create_piece_holder("head")
	out.append(hd)
	_sph(hd, 0.075, Vector3(0, 0.058, -0.062), mat, Vector3(1.0, 0.62, 0.52))
	_cyl(hd, 0.02, 0.014, Vector3(0, 0.05, -0.108), _m(h, "metal_dark", "303038"), Vector3(90, 0, 0), 10)
	_box(hd, Vector3(0.1, 0.012, 0.01), Vector3(0, 0.09, -0.085), mat)
	return out


static func _glasses(h: Humanoid, color: String) -> Array:
	var out: Array = []
	var lens := _m(h, "glass", color, 0.08, 0.7)
	var frame := _m(h, "metal_dark", "202024", 0.35, 0.9)
	var hd := h.create_piece_holder("head")
	out.append(hd)
	for sx in [1.0, -1.0]:
		_box(hd, Vector3(0.04, 0.026, 0.008), Vector3(0.034 * sx, 0.135, -0.102), lens)
		_box(hd, Vector3(0.044, 0.005, 0.01), Vector3(0.034 * sx, 0.15, -0.103), frame)
		_box(hd, Vector3(0.006, 0.005, 0.09), Vector3(0.096 * sx, 0.138, -0.06), frame)
	_box(hd, Vector3(0.02, 0.006, 0.008), Vector3(0, 0.14, -0.104), frame)
	return out


static func _helmet(h: Humanoid, color: String) -> Array:
	var out: Array = []
	var shell := _m(h, "metal_dark", color, 0.3, 0.6)
	var visor := _m(h, "glass", "0a0a10", 0.05, 0.9)
	var hd := h.create_piece_holder("head")
	out.append(hd)
	_sph(hd, 0.14, Vector3(0, 0.13, 0.035), shell, Vector3(1.02, 1.05, 1.0))
	_box(hd, Vector3(0.17, 0.075, 0.02), Vector3(0, 0.145, -0.095), visor, Vector3(-6, 0, 0))
	_box(hd, Vector3(0.2, 0.03, 0.04), Vector3(0, 0.09, -0.08), shell)
	_box(hd, Vector3(0.04, 0.02, 0.03), Vector3(0, 0.2, -0.02), shell)
	return out


# ================================================================== parte superior

static func _hoodie(h: Humanoid, color: String, skull: bool, hood: bool) -> Array:
	var out: Array = []
	var mat := _m(h, "fabric_dark", color, 0.95)
	var trim := _m(h, "fabric_dark", color, 0.98)
	var chest := h.create_piece_holder("chest")
	out.append(chest)
	_sph(chest, 0.158, Vector3(0, 0.09, 0), mat, Vector3(1.12, 1.0, 0.8))
	_box(chest, Vector3(0.2, 0.07, 0.02), Vector3(0, -0.015, -0.122), trim)
	_box(chest, Vector3(0.014, 0.28, 0.012), Vector3(0, 0.05, -0.122), _m(h, "metal_dark", "3a3a42"))
	for sx in [1.0, -1.0]:
		_cyl(chest, 0.005, 0.11, Vector3(0.035 * sx, -0.02, -0.128), MaterialLibrary.get_mat("paper"), Vector3(0, 0, 8 * sx), 6)
	var abd := h.create_piece_holder("spine")
	out.append(abd)
	_sph(abd, 0.142, Vector3(0, 0.055, 0), mat, Vector3(1.0, 0.95, 0.78))
	# dobras de tecido
	_cap(abd, 0.007, 0.09, Vector3(0.06, 0.03, -0.108), trim)
	_cap(abd, 0.006, 0.07, Vector3(-0.055, 0.06, -0.11), trim)
	for side in ["l", "r"]:
		var up := h.create_piece_holder("upper_arm_" + side)
		out.append(up)
		_cap(up, 0.058, 0.3, Vector3(0, -0.14, 0), mat)
		var fo := h.create_piece_holder("forearm_" + side)
		out.append(fo)
		_sph(fo, 0.052, Vector3(0, 0, 0), mat)
		_cap(fo, 0.05, 0.27, Vector3(0, -0.13, 0), mat)
		var wr := h.create_piece_holder("hand_" + side)
		out.append(wr)
		_cyl(wr, 0.05, 0.045, Vector3(0, 0.0, 0), trim)
	if hood:
		var nk := h.create_piece_holder("neck")
		out.append(nk)
		_sph(nk, 0.08, Vector3(0, 0.01, 0.075), mat, Vector3(1.5, 0.6, 0.9))
	if skull:
		var pr := h.create_piece_holder("chest")
		out.append(pr)
		var q := MeshKit.quad(pr, Vector2(0.18, 0.18), Vector3(0, 0.105, -0.125), "paper", Vector3(0, 180, 0))
		var pm := StandardMaterial3D.new()
		pm.albedo_texture = _skull_texture()
		pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pm.roughness = 0.9
		q.material_override = pm
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


static func _jacket(h: Humanoid, color: String, tactical: bool) -> Array:
	var out: Array = []
	var mat := _m(h, "leather" if not tactical else "fabric_dark", color, 0.55 if not tactical else 0.9)
	var chest := h.create_piece_holder("chest")
	out.append(chest)
	_sph(chest, 0.156, Vector3(0, 0.09, 0), mat, Vector3(1.1, 1.0, 0.78))
	_box(chest, Vector3(0.012, 0.26, 0.012), Vector3(0, 0.05, -0.12), _m(h, "metal_dark", "3a3a42"))
	for sx in [1.0, -1.0]:
		_box(chest, Vector3(0.06, 0.16, 0.02), Vector3(0.07 * sx, 0.11, -0.118), mat, Vector3(0, 0, 18 * sx))
		if tactical:
			_box(chest, Vector3(0.08, 0.07, 0.03), Vector3(0.08 * sx, -0.01, -0.12), _m(h, "fabric_dark", color, 1.0))
	_box(chest, Vector3(0.26, 0.04, 0.18), Vector3(0, 0.16, 0), _m(h, "fabric_dark", color))
	var abd := h.create_piece_holder("spine")
	out.append(abd)
	_sph(abd, 0.14, Vector3(0, 0.055, 0), mat, Vector3(0.98, 0.95, 0.76))
	for side in ["l", "r"]:
		var up := h.create_piece_holder("upper_arm_" + side)
		out.append(up)
		_cap(up, 0.057, 0.3, Vector3(0, -0.14, 0), mat)
		var fo := h.create_piece_holder("forearm_" + side)
		out.append(fo)
		_sph(fo, 0.052, Vector3(0, 0, 0), mat)
		_cap(fo, 0.049, 0.27, Vector3(0, -0.13, 0), mat)
		_cyl(fo, 0.05, 0.04, Vector3(0, 0.0, 0), mat)
	return out


static func _tshirt(h: Humanoid, color: String) -> Array:
	var out: Array = []
	var mat := _m(h, "fabric_sofa", color, 1.0)
	var chest := h.create_piece_holder("chest")
	out.append(chest)
	_sph(chest, 0.154, Vector3(0, 0.09, 0), mat, Vector3(1.1, 0.98, 0.76))
	var collar := TorusMesh.new()
	collar.inner_radius = 0.04
	collar.outer_radius = 0.055
	_mi(chest, collar, mat, Vector3(0, 0.17, -0.01), Vector3(90, 0, 0))
	var abd := h.create_piece_holder("spine")
	out.append(abd)
	_sph(abd, 0.14, Vector3(0, 0.055, 0), mat, Vector3(0.98, 0.92, 0.74))
	for side in ["l", "r"]:
		var up := h.create_piece_holder("upper_arm_" + side)
		out.append(up)
		_cap(up, 0.056, 0.16, Vector3(0, -0.06, 0), mat)
	return out


# ================================================================== parte inferior

static func _pants(h: Humanoid, color: String, style: String) -> Array:
	var out: Array = []
	var mat := _m(h, "pants", color, 0.95)
	var dark := _m(h, "pants", color, 0.95)
	dark.albedo_color = Color(color).darkened(0.22)
	var hips := h.create_piece_holder("hips")
	out.append(hips)
	_sph(hips, 0.142, Vector3(0, 0.03, 0), mat, Vector3(1.12, 0.85, 0.82))
	_box(hips, Vector3(0.29, 0.05, 0.22), Vector3(0, 0.085, 0), _m(h, "leather", "1a1410"))
	_box(hips, Vector3(0.05, 0.045, 0.02), Vector3(0, 0.085, -0.118), MaterialLibrary.get_mat("brass"))
	for side in ["l", "r"]:
		var sx := 1.0 if side == "l" else -1.0
		var th := h.create_piece_holder("thigh_" + side)
		out.append(th)
		_cap(th, 0.092, 0.44, Vector3(0, -0.21, 0), mat)
		var sh := h.create_piece_holder("shin_" + side)
		out.append(sh)
		_sph(sh, 0.075, Vector3(0, 0, 0), mat)
		_cap(sh, 0.07, 0.44, Vector3(0, -0.21, 0), mat)
		_cyl(sh, 0.073, 0.05, Vector3(0, -0.4, 0), dark)
		match style:
			"cargo":
				_box(th, Vector3(0.045, 0.13, 0.13), Vector3(0.095 * sx, -0.18, 0), dark)
				_box(th, Vector3(0.05, 0.02, 0.14), Vector3(0.098 * sx, -0.12, 0), mat)
			"jeans":
				_box(th, Vector3(0.01, 0.36, 0.02), Vector3(0.09 * sx, -0.2, 0), _m(h, "pants", "c8a060", 0.9))
				_box(sh, Vector3(0.05, 0.08, 0.03), Vector3(0, -0.18, -0.06), dark)
			"sport":
				_box(th, Vector3(0.012, 0.4, 0.03), Vector3(0.092 * sx, -0.2, 0), _m(h, "fabric_sofa", "d8d8d0", 1.0))
				_box(sh, Vector3(0.012, 0.38, 0.03), Vector3(0.072 * sx, -0.2, 0), _m(h, "fabric_sofa", "d8d8d0", 1.0))
	return out


# ================================================================== maos/pes

static func _gloves(h: Humanoid, color: String, fingerless: bool) -> Array:
	var out: Array = []
	var mat := _m(h, "leather", color, 0.6)
	var cuff := _m(h, "fabric_dark", color, 0.9)
	for side in ["l", "r"]:
		var hand := h.create_piece_holder("hand_" + side)
		out.append(hand)
		_sph(hand, 0.052, Vector3(0, -0.04, 0), mat, Vector3(0.82, 1.0, 0.42))
		_box(hand, Vector3(0.07, 0.02, 0.036), Vector3(0, -0.075, 0), _m(h, "metal_dark", "2a2a30"))
		_cyl(hand, 0.048, 0.035, Vector3(0, 0.008, 0), cuff)
		for finger in Humanoid.FINGERS:
			var segments: Array = finger["segments"]
			for j in segments.size():
				if fingerless and j > 0:
					continue
				var bone: String = "%s_%02d_%s" % [finger["name"], j + 1, side]
				var wp := h.get_bone_world(bone)
				var hp := h.get_bone_world("hand_" + side)
				var r := 0.012 if finger["name"] == "thumb" else 0.0095
				_sph(hand, r, wp - hp, mat, Vector3(1.0, 1.6, 1.0))
	return out


static func _sneakers(h: Humanoid, color: String) -> Array:
	var out: Array = []
	var mat := _m(h, "fabric_dark", color, 0.7)
	var sole := _m(h, "ceramic", "d8d4cc", 0.4)
	var red := _m(h, "shirt", "a02020", 0.5)
	for side in ["l", "r"]:
		var foot := h.create_piece_holder("foot_" + side)
		out.append(foot)
		_box(foot, Vector3(0.115, 0.06, 0.26), Vector3(0, -0.05, -0.06), mat)
		_box(foot, Vector3(0.12, 0.032, 0.27), Vector3(0, -0.086, -0.06), sole)
		_box(foot, Vector3(0.121, 0.012, 0.272), Vector3(0, -0.105, -0.06), _m(h, "boots", "141216", 0.6))
		_sph(foot, 0.058, Vector3(0, -0.052, -0.17), mat, Vector3(0.95, 0.7, 0.85))
		_sph(foot, 0.054, Vector3(0, -0.052, 0.055), mat, Vector3(0.95, 0.75, 0.8))
		_box(foot, Vector3(0.118, 0.022, 0.09), Vector3(0, -0.05, -0.155), red)
		_box(foot, Vector3(0.1, 0.045, 0.09), Vector3(0, -0.02, 0.045), mat)
		for i in 3:
			_box(foot, Vector3(0.06, 0.006, 0.012), Vector3(0, -0.026, -0.1 + i * 0.032), _m(h, "paper", "d8d0c0", 0.8))
	return out


static func _boots(h: Humanoid, color: String) -> Array:
	var out: Array = []
	var mat := _m(h, "leather", color, 0.55)
	var sole := _m(h, "boots", "121212", 0.7)
	for side in ["l", "r"]:
		var foot := h.create_piece_holder("foot_" + side)
		out.append(foot)
		_box(foot, Vector3(0.115, 0.07, 0.26), Vector3(0, -0.05, -0.06), mat)
		_box(foot, Vector3(0.122, 0.03, 0.275), Vector3(0, -0.09, -0.06), sole)
		_box(foot, Vector3(0.115, 0.05, 0.1), Vector3(0, -0.02, 0.04), mat)
		for i in 4:
			_box(foot, Vector3(0.07, 0.006, 0.012), Vector3(0, 0.0, -0.12 + i * 0.035), _m(h, "paper", "c8c0b0", 0.85))
		var shin := h.create_piece_holder("shin_" + side)
		out.append(shin)
		_cyl(shin, 0.078, 0.15, Vector3(0, -0.33, 0), mat)
	return out


static func _backpack(h: Humanoid, color: String) -> Array:
	var out: Array = []
	var mat := _m(h, "fabric_dark", color, 0.95)
	var strap := _m(h, "fabric_dark", color, 0.98)
	var ch := h.create_piece_holder("chest")
	out.append(ch)
	_box(ch, Vector3(0.28, 0.36, 0.14), Vector3(0, 0.02, 0.18), mat)
	_box(ch, Vector3(0.22, 0.12, 0.05), Vector3(0, -0.02, 0.26), mat)
	_box(ch, Vector3(0.24, 0.03, 0.15), Vector3(0, 0.2, 0.18), strap)
	for sx in [1.0, -1.0]:
		_box(ch, Vector3(0.045, 0.3, 0.02), Vector3(0.09 * sx, 0.03, -0.1), strap, Vector3(0, 0, 6 * sx))
		_box(ch, Vector3(0.04, 0.02, 0.04), Vector3(0.085 * sx, -0.09, 0.25), MaterialLibrary.get_mat("brass"))
	return out


static func _belt(h: Humanoid, color: String) -> Array:
	var out: Array = []
	var mat := _m(h, "leather", color, 0.6)
	var hips := h.create_piece_holder("hips")
	out.append(hips)
	_box(hips, Vector3(0.29, 0.04, 0.21), Vector3(0, 0.085, 0), mat)
	_box(hips, Vector3(0.06, 0.05, 0.02), Vector3(0, 0.085, -0.112), MaterialLibrary.get_mat("brass"))
	for sx in [1.0, -1.0]:
		_box(hips, Vector3(0.06, 0.07, 0.04), Vector3(0.11 * sx, 0.06, -0.1), _m(h, "fabric_dark", color, 0.95))
	return out


# ================================================================== estampa

static func _skull_texture() -> ImageTexture:
	if _skull_tex:
		return _skull_tex
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in size:
		for x in size:
			var px := float(x) - 64.0
			var py := float(y) - 56.0
			var col := Color(0, 0, 0, 0)
			var cranium := (px * px) / (34.0 * 34.0) + (py * py) / (40.0 * 40.0) <= 1.0
			var jaw := y > 78 and y < 104 and absf(px) < 24.0 - (y - 78) * 0.28
			if cranium or jaw:
				col = Color(0.9, 0.88, 0.82, 1.0)
			# olhos
			if (pow(px - 13.0, 2.0) / 64.0 + pow(py + 4.0, 2.0) / 110.0 <= 1.0) or (pow(px + 13.0, 2.0) / 64.0 + pow(py + 4.0, 2.0) / 110.0 <= 1.0):
				col.a = 0.0 if y < 78 else col.a
			# nariz
			if py > 8.0 and py < 24.0 and absf(px) < (24.0 - py) * 0.55:
				col.a = 0.0
			# dentes
			if y > 82 and y < 100 and absf(px) < 19.0 and (x % 7 == 0):
				col.a = 0.0
			img.set_pixel(x, y, col)
	_skull_tex = ImageTexture.create_from_image(img)
	return _skull_tex
