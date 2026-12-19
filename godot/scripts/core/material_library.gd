class_name MaterialLibrary
extends RefCounted
## Central de materiais PBR. Tudo procedural: nenhum asset externo.
## Texturas sao NoiseTexture2D geradas a partir de FastNoiseLite (leves e sem download).

static var _cache: Dictionary = {}


static func get_mat(id: String) -> StandardMaterial3D:
	if _cache.has(id):
		return _cache[id]
	var m := _build(id)
	_cache[id] = m
	return m


static func _build(id: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	match id:
		"wall":
			m.albedo_color = Color("d9d2c7")
			m.albedo_texture = _noise(11, 5.0, 4, Color("b8b0a4"), Color("ece6dc"))
			m.roughness = 0.94
			m.uv1_scale = Vector3(2.0, 2.0, 2.0)
		"wall_dark":
			m.albedo_color = Color("3a353d")
			m.albedo_texture = _noise(12, 4.0, 4, Color("2a262c"), Color("50484f"))
			m.roughness = 0.9
		"concrete":
			m.albedo_color = Color("8a8580")
			m.albedo_texture = _noise(13, 6.0, 5, Color("6d6862"), Color("a8a39c"))
			m.roughness = 0.96
			m.uv1_scale = Vector3(3.0, 3.0, 3.0)
		"floor_wood":
			m.albedo_color = Color("9a6a3e")
			m.albedo_texture = _noise(14, 3.5, 5, Color("5a3a1e"), Color("c08f58"))
			m.roughness = 0.5
			m.metallic = 0.05
			m.uv1_scale = Vector3(3.0, 1.0, 3.0)
		"floor_tile":
			m.albedo_color = Color("b8b2aa")
			m.albedo_texture = _noise(15, 10.0, 3, Color("8f8a84"), Color("d6d0c8"))
			m.roughness = 0.35
			m.metallic = 0.1
			m.uv1_scale = Vector3(4.0, 4.0, 4.0)
		"rug":
			m.albedo_color = Color("5c1f22")
			m.albedo_texture = _noise(16, 18.0, 4, Color("3a1416"), Color("8a3236"))
			m.roughness = 1.0
			m.uv1_scale = Vector3(2.0, 1.0, 2.0)
		"wood":
			m.albedo_color = Color("6f4a2a")
			m.albedo_texture = _noise(17, 4.0, 4, Color("4a2d14"), Color("95704a"))
			m.roughness = 0.55
		"wood_dark":
			m.albedo_color = Color("3b2a20")
			m.albedo_texture = _noise(18, 4.5, 4, Color("241811"), Color("5a4030"))
			m.roughness = 0.5
		"fabric_sofa":
			m.albedo_color = Color("3d4b52")
			m.albedo_texture = _noise(19, 30.0, 3, Color("2a3438"), Color("55666e"))
			m.roughness = 1.0
		"fabric_dark":
			m.albedo_color = Color("24242a")
			m.albedo_texture = _noise(20, 35.0, 3, Color("151519"), Color("36363e"))
			m.roughness = 1.0
		"leather":
			m.albedo_color = Color("2b1d18")
			m.albedo_texture = _noise(21, 12.0, 4, Color("1a100c"), Color("4a3228"))
			m.roughness = 0.4
		"metal":
			m.albedo_color = Color("9aa0a8")
			m.metallic = 0.95
			m.roughness = 0.28
		"metal_dark":
			m.albedo_color = Color("34373d")
			m.metallic = 0.9
			m.roughness = 0.4
		"gunmetal":
			m.albedo_color = Color("23252a")
			m.metallic = 0.92
			m.roughness = 0.32
		"brass":
			m.albedo_color = Color("c9a227")
			m.metallic = 1.0
			m.roughness = 0.25
		"ceramic":
			m.albedo_color = Color("e8e4de")
			m.roughness = 0.15
			m.metallic = 0.05
		"glass":
			m.albedo_color = Color(0.65, 0.78, 0.85, 0.18)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.03
			m.metallic = 0.25
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		"mirror":
			m.albedo_color = Color("c8d0d4")
			m.metallic = 1.0
			m.roughness = 0.05
		"tv_screen":
			m.albedo_color = Color("070a12")
			m.emission_enabled = true
			m.emission = Color("2f6fa8")
			m.emission_energy_multiplier = 1.6
			m.roughness = 0.1
			m.metallic = 0.3
		"lamp":
			m.albedo_color = Color("fff2d0")
			m.emission_enabled = true
			m.emission = Color("ffd9a0")
			m.emission_energy_multiplier = 3.0
			m.roughness = 0.6
		"skin":
			m.albedo_color = Color("c98d6b")
			m.albedo_texture = _noise(22, 40.0, 3, Color("b87a58"), Color("d9a586"))
			m.roughness = 0.62
			m.uv1_scale = Vector3(2.0, 2.0, 2.0)
		"skin_dark":
			m.albedo_color = Color("5b3a2c")
			m.roughness = 0.62
		"hair":
			m.albedo_color = Color("221913")
			m.roughness = 0.7
		"eye_white":
			m.albedo_color = Color("e8e6e0")
			m.roughness = 0.15
		"iris":
			m.albedo_color = Color("4a7c59")
			m.roughness = 0.1
		"pupil":
			m.albedo_color = Color("050505")
			m.roughness = 0.1
		"lips":
			m.albedo_color = Color("9c5a52")
			m.roughness = 0.5
		"teeth":
			m.albedo_color = Color("e6e0d2")
			m.roughness = 0.3
		"shirt":
			m.albedo_color = Color("6d2530")
			m.albedo_texture = _noise(23, 30.0, 3, Color("4d1820"), Color("8a3542"))
			m.roughness = 1.0
		"jacket":
			m.albedo_color = Color("26282e")
			m.albedo_texture = _noise(24, 14.0, 4, Color("17181c"), Color("3a3d45"))
			m.roughness = 0.85
		"pants":
			m.albedo_color = Color("2c2e33")
			m.albedo_texture = _noise(25, 28.0, 3, Color("1c1d21"), Color("41444b"))
			m.roughness = 0.9
		"boots":
			m.albedo_color = Color("15130f")
			m.roughness = 0.35
			m.metallic = 0.1
		"gloves":
			m.albedo_color = Color("1b1a18")
			m.roughness = 0.5
		"blood":
			m.albedo_color = Color("5e0b0b")
			m.roughness = 0.25
			m.metallic = 0.05
		"accent":
			m.albedo_color = Color("ff5a3c")
			m.emission_enabled = true
			m.emission = Color("ff3a1e")
			m.emission_energy_multiplier = 1.4
			m.roughness = 0.4
		"paper":
			m.albedo_color = Color("e5ded0")
			m.roughness = 0.9
		"cardboard":
			m.albedo_color = Color("9c7a4e")
			m.roughness = 1.0
		"plastic":
			m.albedo_color = Color("2a2d33")
			m.roughness = 0.45
		"can":
			m.albedo_color = Color("8f1d1d")
			m.metallic = 0.7
			m.roughness = 0.3
		"plant":
			m.albedo_color = Color("2c512c")
			m.roughness = 0.8
		"water":
			m.albedo_color = Color(0.1, 0.3, 0.35, 0.6)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.02
		"bed":
			m.albedo_color = Color("d8d2c8")
			m.albedo_texture = _noise(26, 25.0, 3, Color("bdb6ab"), Color("f2ede5"))
			m.roughness = 1.0
		"brick":
			m.albedo_color = Color("8a4a3a")
			m.albedo_texture = _noise(31, 8.0, 4, Color("5e3027"), Color("b06a52"))
			m.roughness = 0.95
			m.uv1_scale = Vector3(3.0, 3.0, 3.0)
		"brick_dark":
			m.albedo_color = Color("4a2a24")
			m.albedo_texture = _noise(32, 9.0, 4, Color("301a16"), Color("6a3a30"))
			m.roughness = 0.95
			m.uv1_scale = Vector3(3.0, 3.0, 3.0)
		"asphalt":
			m.albedo_color = Color("34363a")
			m.albedo_texture = _noise(33, 12.0, 5, Color("24262a"), Color("4a4d52"))
			m.roughness = 1.0
			m.uv1_scale = Vector3(8.0, 8.0, 8.0)
		"sidewalk":
			m.albedo_color = Color("a8a49c")
			m.albedo_texture = _noise(34, 8.0, 4, Color("8a867e"), Color("c4c0b8"))
			m.roughness = 0.9
			m.uv1_scale = Vector3(4.0, 1.0, 4.0)
		"grass":
			m.albedo_color = Color("3f6b33")
			m.albedo_texture = _noise(35, 14.0, 5, Color("2a4a22"), Color("5d8a4a"))
			m.roughness = 1.0
			m.uv1_scale = Vector3(6.0, 1.0, 6.0)
		"roof_tile":
			m.albedo_color = Color("5a2a22")
			m.albedo_texture = _noise(36, 10.0, 4, Color("3a1a14"), Color("7a3a2c"))
			m.roughness = 0.85
		"window_dark":
			m.albedo_color = Color("1a2430")
			m.metallic = 0.6
			m.roughness = 0.15
		"window_lit":
			m.albedo_color = Color("2a2418")
			m.emission_enabled = true
			m.emission = Color("ffcf8a")
			m.emission_energy_multiplier = 1.5
			m.roughness = 0.2
		"paint_white":
			m.albedo_color = Color("d8d8d0")
			m.roughness = 0.8
		"paint_yellow":
			m.albedo_color = Color("d8b040")
			m.roughness = 0.8
		"traffic_red":
			m.albedo_color = Color("3a0808")
			m.emission_enabled = true
			m.emission = Color("ff2010")
			m.emission_energy_multiplier = 3.0
		"traffic_green":
			m.albedo_color = Color("083a10")
			m.emission_enabled = true
			m.emission = Color("20ff60")
			m.emission_energy_multiplier = 3.0
		"rust":
			m.albedo_color = Color("7a4a2a")
			m.metallic = 0.4
			m.roughness = 0.8
		"leaves":
			m.albedo_color = Color("3a6a30")
			m.roughness = 0.9
		"wallpaper":
			m.albedo_color = Color("6a5a4a")
			m.albedo_texture = _noise(37, 20.0, 3, Color("4a3e32"), Color("8a7a68"))
			m.roughness = 0.95
		"marble":
			m.albedo_color = Color("d8d4cc")
			m.roughness = 0.2
			m.metallic = 0.05
		_:
			m.albedo_color = Color.MAGENTA
			m.roughness = 0.8
	return m


static func _noise(seed_val: int, frequency: float, octaves: int, c0: Color, c1: Color, size: int = 256) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.seed = seed_val
	n.frequency = frequency
	n.fractal_octaves = octaves
	var grad := Gradient.new()
	grad.set_color(0, c0)
	grad.set_color(1, c1)
	var tex := NoiseTexture2D.new()
	tex.width = size
	tex.height = size
	tex.seamless = true
	tex.noise = n
	tex.color_ramp = grad
	return tex


static func clear_cache() -> void:
	_cache.clear()
