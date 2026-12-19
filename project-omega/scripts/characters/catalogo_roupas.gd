class_name CatalogoRoupas
extends RefCounted
## Catálogo modular de roupas e acessórios do PROJECT OMEGA.
## Cada peça é construída presa aos ossos do Humanoide (BoneAttachment3D), pode
## ser equipada/removida por categoria e declara quais REGIÕES do corpo cobre -
## o gerenciador de traje esconde a pele dessas regiões para não haver interseção.

const CATEGORIAS := [
	{"id": "camiseta", "rotulo": "CAMISETAS"},
	{"id": "moletom", "rotulo": "MOLETONS"},
	{"id": "jaqueta", "rotulo": "JAQUETAS"},
	{"id": "calca", "rotulo": "CALÇAS"},
	{"id": "calcado", "rotulo": "CALÇADOS"},
	{"id": "luvas", "rotulo": "LUVAS"},
	{"id": "mascara", "rotulo": "MÁSCARAS"},
	{"id": "oculos", "rotulo": "ÓCULOS"},
	{"id": "cabelo", "rotulo": "CABELOS"},
	{"id": "acessorio", "rotulo": "ACESSÓRIOS"},
]

## Categorias que disputam o mesmo espaço no corpo (só uma por grupo).
const GRUPOS_CONFLITO := {
	"camiseta": "superior",
	"moletom": "superior",
	"jaqueta": "superior",
}

const PECAS := {
	# --- camisetas
	"camiseta_basica": {"categoria": "camiseta", "nome": "Camiseta Básica", "cor": "#2f7d4f", "grupo_cor": "superior", "cobre": ["torso"], "descricao": "Algodão leve com gola redonda."},
	"camiseta_estampada": {"categoria": "camiseta", "nome": "Camiseta Estampada", "cor": "#8a2f3d", "grupo_cor": "superior", "cobre": ["torso"], "descricao": "Estampa geométrica no peito."},
	"camiseta_regata": {"categoria": "camiseta", "nome": "Regata", "cor": "#d8d4cc", "grupo_cor": "superior", "cobre": ["torso"], "descricao": "Sem mangas, para o calor."},
	# --- moletons
	"moletom_capuz": {"categoria": "moletom", "nome": "Moletom com Capuz", "cor": "#26262c", "grupo_cor": "superior", "cobre": ["torso", "upper_arm_l", "upper_arm_r", "forearm_l", "forearm_r"], "descricao": "Tecido pesado, capuz caído e cordões."},
	"moletom_liso": {"categoria": "moletom", "nome": "Moletom Liso", "cor": "#4a4e58", "grupo_cor": "superior", "cobre": ["torso", "upper_arm_l", "upper_arm_r", "forearm_l", "forearm_r"], "descricao": "Moletom básico de gola alta."},
	# --- jaquetas
	"jaqueta_couro": {"categoria": "jaqueta", "nome": "Jaqueta de Couro", "cor": "#3a2a22", "grupo_cor": "superior", "cobre": ["torso", "upper_arm_l", "upper_arm_r", "forearm_l", "forearm_r"], "descricao": "Couro envelhecido com zíper metálico."},
	"jaqueta_tatica": {"categoria": "jaqueta", "nome": "Jaqueta Tática", "cor": "#2a3026", "grupo_cor": "superior", "cobre": ["torso", "upper_arm_l", "upper_arm_r", "forearm_l", "forearm_r"], "descricao": "Bolsos e tiras de ajuste."},
	# --- calças
	"calca_jeans": {"categoria": "calca", "nome": "Jeans", "cor": "#2b3d5c", "grupo_cor": "inferior", "cobre": ["hips", "thigh_l", "thigh_r", "shin_l", "shin_r"], "descricao": "Costura aparente e bolsos traseiros."},
	"calca_cargo": {"categoria": "calca", "nome": "Calça Cargo", "cor": "#2a2a30", "grupo_cor": "inferior", "cobre": ["hips", "thigh_l", "thigh_r", "shin_l", "shin_r"], "descricao": "Bolsos laterais e cinto."},
	"calca_esportiva": {"categoria": "calca", "nome": "Calça Esportiva", "cor": "#1e2228", "grupo_cor": "inferior", "cobre": ["hips", "thigh_l", "thigh_r", "shin_l", "shin_r"], "descricao": "Leve, com faixa lateral clara."},
	# --- calçados
	"tenis": {"categoria": "calcado", "nome": "Tênis", "cor": "#1e1e22", "grupo_cor": "calcado", "cobre": ["feet"], "descricao": "Solado claro e detalhe vermelho."},
	"coturno": {"categoria": "calcado", "nome": "Coturno", "cor": "#161410", "grupo_cor": "calcado", "cobre": ["feet"], "descricao": "Couro com cadarço alto."},
	# --- luvas
	"luvas_taticas": {"categoria": "luvas", "nome": "Luvas Táticas", "cor": "#1b1a1e", "grupo_cor": "extra", "cobre": ["hands", "dedos"], "descricao": "Dedos reforçados em couro."},
	"luvas_sem_dedos": {"categoria": "luvas", "nome": "Luvas sem Dedos", "cor": "#22201e", "grupo_cor": "extra", "cobre": ["hands"], "descricao": "Curtas, deixam os dedos livres."},
	# --- máscaras
	"mascara_tatica": {"categoria": "mascara", "nome": "Máscara Tática", "cor": "#1a1a1e", "grupo_cor": "extra", "cobre": [], "descricao": "Tecido com filtro metálico."},
	"mascara_cirurgica": {"categoria": "mascara", "nome": "Máscara Cirúrgica", "cor": "#cfe0e8", "grupo_cor": "extra", "cobre": [], "descricao": "Descartável, com elástico."},
	# --- óculos
	"oculos_escuros": {"categoria": "oculos", "nome": "Óculos Escuros", "cor": "#111116", "grupo_cor": "extra", "cobre": [], "descricao": "Lentes escuras com armação metálica."},
	"oculos_redondos": {"categoria": "oculos", "nome": "Óculos Redondos", "cor": "#8a6a30", "grupo_cor": "extra", "cobre": [], "descricao": "Armação dourada estilo vintage."},
	# --- cabelos
	"cabelo_curto": {"categoria": "cabelo", "nome": "Cabelo Curto", "cor": "#3a2a1d", "grupo_cor": "cabelo", "cobre": [], "descricao": "Corte curto com franja."},
	"cabelo_medio": {"categoria": "cabelo", "nome": "Cabelo Médio", "cor": "#241812", "grupo_cor": "cabelo", "cobre": [], "descricao": "Cai até a nuca."},
	"cabelo_preso": {"categoria": "cabelo", "nome": "Cabelo Preso", "cor": "#5a3a1e", "grupo_cor": "cabelo", "cobre": [], "descricao": "Coque alto, sem franja."},
	# --- acessórios
	"mochila": {"categoria": "acessorio", "nome": "Mochila", "cor": "#2e3028", "grupo_cor": "extra", "cobre": [], "descricao": "Tecido com alças e bolsos."},
	"cinto": {"categoria": "acessorio", "nome": "Cinto Tático", "cor": "#1a1816", "grupo_cor": "extra", "cobre": [], "descricao": "Fivela metálica e bolsas."},
}

static var _estampa: ImageTexture = null


# ============================================================== CONSULTAS

static func peca(id: String) -> Dictionary:
	return PECAS.get(id, {})


static func ids_da_categoria(cat: String) -> Array:
	var out: Array = []
	for id in PECAS:
		if PECAS[id]["categoria"] == cat:
			out.append(id)
	return out


static func rotulo_categoria(cat: String) -> String:
	for c in CATEGORIAS:
		if c["id"] == cat:
			return c["rotulo"]
	return cat.to_upper()


static func grupo_conflito(categoria: String) -> String:
	return GRUPOS_CONFLITO.get(categoria, categoria)


# ============================================================== CONSTRUÇÃO

## Constrói a peça no humanoide e devolve os nós criados (para remover depois).
static func construir(h: Humanoide, id: String, cor: Color) -> Array:
	match id:
		"camiseta_basica": return _camiseta(h, cor, false, false)
		"camiseta_estampada": return _camiseta(h, cor, true, false)
		"camiseta_regata": return _camiseta(h, cor, false, true)
		"moletom_capuz": return _moletom(h, cor, true)
		"moletom_liso": return _moletom(h, cor, false)
		"jaqueta_couro": return _jaqueta(h, cor, false)
		"jaqueta_tatica": return _jaqueta(h, cor, true)
		"calca_jeans": return _calca(h, cor, "jeans")
		"calca_cargo": return _calca(h, cor, "cargo")
		"calca_esportiva": return _calca(h, cor, "esportiva")
		"tenis": return _tenis(h, cor)
		"coturno": return _coturno(h, cor)
		"luvas_taticas": return _luvas(h, cor, false)
		"luvas_sem_dedos": return _luvas(h, cor, true)
		"mascara_tatica": return _mascara_tatica(h, cor)
		"mascara_cirurgica": return _mascara_cirurgica(h, cor)
		"oculos_escuros": return _oculos(h, cor, false)
		"oculos_redondos": return _oculos(h, cor, true)
		"cabelo_curto": return _cabelo(h, cor, "curto")
		"cabelo_medio": return _cabelo(h, cor, "medio")
		"cabelo_preso": return _cabelo(h, cor, "preso")
		"mochila": return _mochila(h, cor)
		"cinto": return _cinto(h, cor)
	return []


static func _mat(h: Humanoide, base: String, cor: Color, rug := -1.0, metal := -1.0) -> StandardMaterial3D:
	var m := h.criar_material_roupa(base, cor)
	if rug >= 0.0:
		m.roughness = rug
	if metal >= 0.0:
		m.metallic = metal
	return m


# ============================================================== SUPERIOR

static func _camiseta(h: Humanoide, cor: Color, estampada: bool, regata: bool) -> Array:
	var out: Array = []
	var mat := _mat(h, "tecido", cor, 0.96)
	var peito := h.criar_suporte("chest")
	out.append(peito)
	KitMalhas.esfera(peito, 0.154, Vector3(0, 0.09, 0), mat, Vector3(1.1, 0.98, 0.76), "CamisetaPeito")
	KitMalhas.toro(peito, 0.04, 0.055, Vector3(0, 0.17, -0.01), mat, Vector3(90, 0, 0), "Gola")
	var abd := h.criar_suporte("spine")
	out.append(abd)
	KitMalhas.esfera(abd, 0.14, Vector3(0, 0.055, 0), mat, Vector3(0.98, 0.92, 0.74), "CamisetaAbdomen")
	if estampada:
		var est := KitMalhas.quad(peito, Vector2(0.16, 0.16), Vector3(0, 0.1, -0.122), _material_estampa(), Vector3.ZERO, "Estampa")
		KitMalhas.sem_sombra(est)
	for lado in ["l", "r"]:
		var sx := 1.0 if lado == "l" else -1.0
		if regata:
			KitMalhas.capsula(peito, 0.018, 0.16, Vector3(0.075 * sx, 0.13, -0.02), mat, Vector3(0, 0, 18 * sx), "Alca")
		else:
			var braco := h.criar_suporte("upper_arm_" + lado)
			out.append(braco)
			KitMalhas.capsula(braco, 0.058, 0.16, Vector3(0, -0.065, 0), mat, Vector3.ZERO, "MangaCurta")
	return out


static func _material_estampa() -> StandardMaterial3D:
	if _estampa == null:
		var img := Image.create(96, 96, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for y in 96:
			for x in 96:
				var dx := (x - 48) / 48.0
				var dy := (y - 48) / 48.0
				if dx * dx + dy * dy <= 1.0:
					var anel := int((sqrt(dx * dx + dy * dy) * 5.0)) % 2
					var cor := Color(0.95, 0.35, 0.2) if anel == 0 else Color(0.1, 0.1, 0.12)
					img.set_pixel(x, y, cor)
		_estampa = ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _estampa
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.9
	return m


static func _moletom(h: Humanoide, cor: Color, capuz: bool) -> Array:
	var out: Array = []
	var mat := _mat(h, "tecido_escuro", cor, 0.97)
	var peito := h.criar_suporte("chest")
	out.append(peito)
	KitMalhas.capsula(peito, 0.148, 0.46, Vector3(0, -0.03, 0), mat, Vector3.ZERO, "MoletomPeito")
	KitMalhas.caixa(peito, Vector3(0.18, 0.06, 0.02), Vector3(0, -0.06, -0.122), mat, Vector3.ZERO, "Bolso")
	KitMalhas.toro(peito, 0.045, 0.06, Vector3(0, 0.17, 0.0), mat, Vector3(90, 0, 0), "Gola")
	for sx in [1.0, -1.0]:
		KitMalhas.cilindro(peito, 0.005, 0.12, Vector3(0.035 * sx, -0.01, -0.125), _mat(h, "tecido", Color("d8d0c0"), 0.9), Vector3(0, 0, 6 * sx), "Cordao", 6)
	var abd := h.criar_suporte("spine")
	out.append(abd)
	KitMalhas.esfera(abd, 0.138, Vector3(0, 0.02, 0), mat, Vector3(1.0, 0.85, 0.74), "MoletomAbdomen")
	if capuz:
		var pescoco := h.criar_suporte("neck")
		out.append(pescoco)
		KitMalhas.esfera(pescoco, 0.08, Vector3(0, 0.01, 0.075), mat, Vector3(1.5, 0.6, 0.9), "Capuz")
	for lado in ["l", "r"]:
		var braco := h.criar_suporte("upper_arm_" + lado)
		out.append(braco)
		KitMalhas.capsula(braco, 0.058, 0.3, Vector3(0, -0.14, 0), mat, Vector3.ZERO, "MangaMoletom")
		var antebraco := h.criar_suporte("forearm_" + lado)
		out.append(antebraco)
		KitMalhas.esfera(antebraco, 0.052, Vector3.ZERO, mat, Vector3.ONE, "CotoveloMoletom")
		KitMalhas.capsula(antebraco, 0.05, 0.27, Vector3(0, -0.13, 0), mat, Vector3.ZERO, "MangaMoletomBaixa")
		KitMalhas.cilindro(antebraco, 0.048, 0.04, Vector3(0, -0.25, 0), mat, Vector3.ZERO, "PunhoMoletom")
	return out


static func _jaqueta(h: Humanoide, cor: Color, tatica: bool) -> Array:
	var out: Array = []
	var couro := _mat(h, "couro" if not tatica else "tecido_escuro", cor, 0.42 if not tatica else 0.95)
	var detalhe := _mat(h, "metal_escuro", Color("3a3a42"), 0.4, 0.9)
	var peito := h.criar_suporte("chest")
	out.append(peito)
	KitMalhas.esfera(peito, 0.156, Vector3(0, 0.09, 0), couro, Vector3(1.1, 1.0, 0.78), "JaquetaPeito")
	KitMalhas.caixa(peito, Vector3(0.012, 0.26, 0.012), Vector3(0, 0.05, -0.12), detalhe, Vector3.ZERO, "Ziper")
	for sx in [1.0, -1.0]:
		KitMalhas.caixa(peito, Vector3(0.06, 0.16, 0.02), Vector3(0.07 * sx, 0.11, -0.118), couro, Vector3(0, 0, 18 * sx), "Gola")
		if tatica:
			KitMalhas.caixa(peito, Vector3(0.08, 0.07, 0.03), Vector3(0.08 * sx, -0.01, -0.12), _mat(h, "tecido_escuro", cor, 1.0), Vector3.ZERO, "BolsoTatico")
	KitMalhas.caixa(peito, Vector3(0.26, 0.04, 0.18), Vector3(0, 0.16, 0), couro, Vector3.ZERO, "GolaTraseira")
	var abd := h.criar_suporte("spine")
	out.append(abd)
	KitMalhas.esfera(abd, 0.14, Vector3(0, 0.055, 0), couro, Vector3(0.98, 0.95, 0.76), "JaquetaAbdomen")
	for lado in ["l", "r"]:
		var braco := h.criar_suporte("upper_arm_" + lado)
		out.append(braco)
		KitMalhas.capsula(braco, 0.057, 0.3, Vector3(0, -0.14, 0), couro, Vector3.ZERO, "MangaJaqueta")
		var antebraco := h.criar_suporte("forearm_" + lado)
		out.append(antebraco)
		KitMalhas.esfera(antebraco, 0.052, Vector3.ZERO, couro, Vector3.ONE, "CotoveloJaqueta")
		KitMalhas.capsula(antebraco, 0.049, 0.27, Vector3(0, -0.13, 0), couro, Vector3.ZERO, "MangaJaquetaBaixa")
		KitMalhas.cilindro(antebraco, 0.05, 0.04, Vector3(0, -0.25, 0), couro, Vector3.ZERO, "PunhoJaqueta")
		if tatica:
			KitMalhas.caixa(braco, Vector3(0.09, 0.06, 0.02), Vector3(0.05 * (1.0 if lado == "l" else -1.0), -0.08, -0.05), detalhe, Vector3.ZERO, "Remendo")
	return out


# ============================================================== INFERIOR

static func _calca(h: Humanoide, cor: Color, estilo: String) -> Array:
	var out: Array = []
	var base := "jeans" if estilo == "jeans" else "tecido_escuro"
	var mat := _mat(h, base, cor, 0.92)
	var escuro := _mat(h, base, cor.darkened(0.22), 0.92)
	var quadril := h.criar_suporte("hips")
	out.append(quadril)
	KitMalhas.esfera(quadril, 0.142, Vector3(0, 0.03, 0), mat, Vector3(1.12, 0.85, 0.82), "CalcaQuadril")
	KitMalhas.caixa(quadril, Vector3(0.29, 0.05, 0.22), Vector3(0, 0.085, 0), _mat(h, "couro", Color("1a1410"), 0.5), Vector3.ZERO, "Cinto")
	KitMalhas.caixa(quadril, Vector3(0.04, 0.04, 0.015), Vector3(0, 0.085, -0.115), _mat(h, "latao", Color("c9a227"), 0.25, 1.0), Vector3.ZERO, "Fivela")
	for lado in ["l", "r"]:
		var sx := 1.0 if lado == "l" else -1.0
		var coxa := h.criar_suporte("thigh_" + lado)
		out.append(coxa)
		KitMalhas.capsula(coxa, 0.092, 0.44, Vector3(0, -0.21, 0), mat, Vector3.ZERO, "CalcaCoxa")
		var canela := h.criar_suporte("shin_" + lado)
		out.append(canela)
		KitMalhas.esfera(canela, 0.075, Vector3.ZERO, mat, Vector3.ONE, "CalcaJoelho")
		KitMalhas.capsula(canela, 0.07, 0.44, Vector3(0, -0.21, 0), mat, Vector3.ZERO, "CalcaCanela")
		KitMalhas.cilindro(canela, 0.073, 0.05, Vector3(0, -0.41, 0), escuro, Vector3.ZERO, "Barra")
		match estilo:
			"jeans":
				KitMalhas.caixa(coxa, Vector3(0.01, 0.36, 0.02), Vector3(0.097 * sx, -0.2, 0), _mat(h, "tecido", Color("c8a060"), 0.9), Vector3.ZERO, "Costura")
				KitMalhas.caixa(canela, Vector3(0.05, 0.08, 0.03), Vector3(0, -0.18, -0.06), escuro, Vector3.ZERO, "Remendo")
			"cargo":
				KitMalhas.caixa(coxa, Vector3(0.045, 0.13, 0.13), Vector3(0.095 * sx, -0.18, 0), escuro, Vector3.ZERO, "BolsoCargo")
				KitMalhas.caixa(coxa, Vector3(0.05, 0.02, 0.14), Vector3(0.098 * sx, -0.12, 0), mat, Vector3.ZERO, "AbaBolso")
			"esportiva":
				KitMalhas.caixa(coxa, Vector3(0.012, 0.4, 0.03), Vector3(0.097 * sx, -0.2, 0), _mat(h, "tecido", Color("d8d8d0"), 1.0), Vector3.ZERO, "Faixa")
				KitMalhas.caixa(canela, Vector3(0.012, 0.38, 0.03), Vector3(0.075 * sx, -0.2, 0), _mat(h, "tecido", Color("d8d8d0"), 1.0), Vector3.ZERO, "FaixaBaixa")
	return out


# ============================================================== PÉS E MÃOS

static func _tenis(h: Humanoide, cor: Color) -> Array:
	var out: Array = []
	var mat := _mat(h, "tecido_escuro", cor, 0.7)
	var sola := _mat(h, "ceramica", Color("d8d4cc"), 0.4)
	var vermelho := _mat(h, "tecido", Color("a02020"), 0.5)
	for lado in ["l", "r"]:
		var pe := h.criar_suporte("foot_" + lado)
		out.append(pe)
		KitMalhas.caixa(pe, Vector3(0.115, 0.06, 0.26), Vector3(0, -0.05, -0.06), mat, Vector3.ZERO, "Tenis")
		KitMalhas.caixa(pe, Vector3(0.12, 0.032, 0.27), Vector3(0, -0.086, -0.06), sola, Vector3.ZERO, "Solado")
		KitMalhas.caixa(pe, Vector3(0.121, 0.012, 0.272), Vector3(0, -0.105, -0.06), _mat(h, "borracha", Color("141216"), 0.6), Vector3.ZERO, "Borracha")
		KitMalhas.esfera(pe, 0.058, Vector3(0, -0.052, -0.17), mat, Vector3(0.95, 0.7, 0.85), "Bico")
		KitMalhas.esfera(pe, 0.054, Vector3(0, -0.052, 0.055), mat, Vector3(0.95, 0.75, 0.8), "Calcanhar")
		KitMalhas.caixa(pe, Vector3(0.118, 0.022, 0.09), Vector3(0, -0.05, -0.155), vermelho, Vector3.ZERO, "Detalhe")
		KitMalhas.caixa(pe, Vector3(0.1, 0.045, 0.09), Vector3(0, -0.02, 0.045), mat, Vector3.ZERO, "Tornozeleira")
		for i in 3:
			KitMalhas.caixa(pe, Vector3(0.06, 0.006, 0.012), Vector3(0, -0.026, -0.1 + i * 0.032), _mat(h, "tecido", Color("d8d0c0"), 0.8), Vector3.ZERO, "Cordao")
	return out


static func _coturno(h: Humanoide, cor: Color) -> Array:
	var out: Array = []
	var mat := _mat(h, "couro", cor, 0.5)
	var sola := _mat(h, "borracha", Color("121212"), 0.7)
	for lado in ["l", "r"]:
		var pe := h.criar_suporte("foot_" + lado)
		out.append(pe)
		KitMalhas.caixa(pe, Vector3(0.115, 0.07, 0.26), Vector3(0, -0.05, -0.06), mat, Vector3.ZERO, "Coturno")
		KitMalhas.caixa(pe, Vector3(0.122, 0.03, 0.275), Vector3(0, -0.09, -0.06), sola, Vector3.ZERO, "Solado")
		KitMalhas.caixa(pe, Vector3(0.115, 0.05, 0.1), Vector3(0, -0.02, 0.04), mat, Vector3.ZERO, "Cano")
		for i in 4:
			KitMalhas.caixa(pe, Vector3(0.07, 0.006, 0.012), Vector3(0, 0.0, -0.12 + i * 0.035), _mat(h, "tecido", Color("c8c0b0"), 0.85), Vector3.ZERO, "Cadaco")
		var canela := h.criar_suporte("shin_" + lado)
		out.append(canela)
		KitMalhas.cilindro(canela, 0.078, 0.15, Vector3(0, -0.33, 0), mat, Vector3.ZERO, "CanoAlto")
	return out


static func _luvas(h: Humanoide, cor: Color, sem_dedos: bool) -> Array:
	var out: Array = []
	var mat := _mat(h, "couro", cor, 0.55)
	var punho := _mat(h, "tecido_escuro", cor, 0.9)
	for lado in ["l", "r"]:
		var mao := h.criar_suporte("hand_" + lado)
		out.append(mao)
		KitMalhas.esfera(mao, 0.052, Vector3(0, -0.04, 0), mat, Vector3(0.82, 1.0, 0.42), "LuvaPalma")
		KitMalhas.caixa(mao, Vector3(0.07, 0.02, 0.036), Vector3(0, -0.075, 0), _mat(h, "metal_escuro", Color("2a2a30"), 0.4, 0.9), Vector3.ZERO, "Reforco")
		KitMalhas.cilindro(mao, 0.048, 0.035, Vector3(0, 0.008, 0), punho, Vector3.ZERO, "PunhoLuva")
		for dedo in Humanoide.DEDOS:
			var segmentos: Array = dedo["segmentos"]
			for j in segmentos.size():
				if sem_dedos and j > 0:
					continue
				var osso: String = "%s_%02d_%s" % [dedo["nome"], j + 1, lado]
				var pos := h.posicao_mundo_osso(osso) - h.posicao_mundo_osso("hand_" + lado)
				var raio := 0.012 if dedo["nome"] == "thumb" else 0.0095
				KitMalhas.esfera(mao, raio, pos, mat, Vector3(1.0, 1.6, 1.0), "LuvaDedo")
	return out


# ============================================================== CABEÇA

static func _mascara_tatica(h: Humanoide, cor: Color) -> Array:
	var out: Array = []
	var mat := _mat(h, "tecido_escuro", cor, 0.95)
	var cabeca := h.criar_suporte("head")
	out.append(cabeca)
	KitMalhas.esfera(cabeca, 0.075, Vector3(0, 0.058, -0.062), mat, Vector3(1.0, 0.62, 0.52), "Mascara")
	KitMalhas.cilindro(cabeca, 0.02, 0.014, Vector3(0, 0.05, -0.108), _mat(h, "metal_escuro", Color("303038"), 0.35, 0.9), Vector3(90, 0, 0), "Filtro", 10)
	KitMalhas.caixa(cabeca, Vector3(0.1, 0.012, 0.01), Vector3(0, 0.09, -0.085), mat, Vector3.ZERO, "TiraTesta")
	return out


static func _mascara_cirurgica(h: Humanoide, cor: Color) -> Array:
	var out: Array = []
	var mat := _mat(h, "tecido", cor, 0.98)
	var cabeca := h.criar_suporte("head")
	out.append(cabeca)
	KitMalhas.esfera(cabeca, 0.072, Vector3(0, 0.062, -0.064), mat, Vector3(0.98, 0.55, 0.45), "MascaraCirurgica")
	for sx in [1.0, -1.0]:
		KitMalhas.caixa(cabeca, Vector3(0.006, 0.09, 0.006), Vector3(0.083 * sx, 0.075, -0.01), mat, Vector3(0, 0, 12 * sx), "Elastico")
	KitMalhas.caixa(cabeca, Vector3(0.09, 0.004, 0.004), Vector3(0, 0.075, -0.1), _mat(h, "tecido", cor.darkened(0.3), 1.0), Vector3.ZERO, "Dobra")
	return out


static func _oculos(h: Humanoide, cor: Color, redondo: bool) -> Array:
	var out: Array = []
	var lente := _mat(h, "vidro", Color(cor.r, cor.g, cor.b, 0.55), 0.06, 0.7)
	var arco := _mat(h, "metal_escuro" if not redondo else "latao", cor if not redondo else Color("c9a227"), 0.3, 0.95)
	var cabeca := h.criar_suporte("head")
	out.append(cabeca)
	for sx in [1.0, -1.0]:
		if redondo:
			KitMalhas.toro(cabeca, 0.016, 0.026, Vector3(0.034 * sx, 0.135, -0.1), arco, Vector3(90, 0, 0), "Aro")
			KitMalhas.esfera(cabeca, 0.021, Vector3(0.034 * sx, 0.135, -0.1), lente, Vector3(1.0, 1.0, 0.15), "Lente")
		else:
			KitMalhas.caixa(cabeca, Vector3(0.042, 0.026, 0.008), Vector3(0.034 * sx, 0.135, -0.101), lente, Vector3.ZERO, "Lente")
			KitMalhas.caixa(cabeca, Vector3(0.046, 0.005, 0.01), Vector3(0.034 * sx, 0.15, -0.102), arco, Vector3.ZERO, "Arco")
		KitMalhas.caixa(cabeca, Vector3(0.005, 0.005, 0.1), Vector3(0.092 * sx, 0.138, -0.05), arco, Vector3.ZERO, "Haste")
	KitMalhas.caixa(cabeca, Vector3(0.02, 0.006, 0.008), Vector3(0, 0.14, -0.103), arco, Vector3.ZERO, "Ponte")
	return out


static func _cabelo(h: Humanoide, cor: Color, estilo: String) -> Array:
	var out: Array = []
	var mat := _mat(h, "cabelo", cor, 0.62)
	var cabeca := h.criar_suporte("head")
	out.append(cabeca)
	match estilo:
		"curto":
			KitMalhas.esfera(cabeca, 0.107, Vector3(0, 0.168, 0.015), mat, Vector3(1.0, 0.72, 1.02), "CabeloTopo")
			KitMalhas.esfera(cabeca, 0.098, Vector3(0, 0.125, 0.055), mat, Vector3(0.96, 1.0, 0.72), "CabeloNuca")
			KitMalhas.caixa(cabeca, Vector3(0.15, 0.032, 0.032), Vector3(0, 0.198, -0.078), mat, Vector3(16, 0, 0), "Franja")
			for sx in [1.0, -1.0]:
				KitMalhas.caixa(cabeca, Vector3(0.016, 0.05, 0.03), Vector3(0.094 * sx, 0.148, 0.012), mat, Vector3.ZERO, "Costeleta")
		"medio":
			KitMalhas.esfera(cabeca, 0.109, Vector3(0, 0.165, 0.02), mat, Vector3(1.02, 0.85, 1.05), "CabeloTopo")
			KitMalhas.esfera(cabeca, 0.1, Vector3(0, 0.11, 0.06), mat, Vector3(1.0, 1.35, 0.7), "CabeloNuca")
			KitMalhas.caixa(cabeca, Vector3(0.17, 0.05, 0.04), Vector3(0, 0.19, -0.075), mat, Vector3(14, 0, 0), "Franja")
			for sx in [1.0, -1.0]:
				KitMalhas.esfera(cabeca, 0.035, Vector3(0.095 * sx, 0.12, 0.02), mat, Vector3(0.5, 1.6, 0.8), "Lateral")
		"preso":
			KitMalhas.esfera(cabeca, 0.106, Vector3(0, 0.172, 0.02), mat, Vector3(1.0, 0.7, 1.0), "CabeloTopo")
			KitMalhas.esfera(cabeca, 0.055, Vector3(0, 0.22, 0.085), mat, Vector3(1.0, 1.0, 1.0), "Coque")
			KitMalhas.esfera(cabeca, 0.02, Vector3(0, 0.205, 0.045), _mat(h, "borracha", Color("1a1a1c"), 0.8), Vector3(1.4, 0.5, 0.6), "Prendedor")
			for sx in [1.0, -1.0]:
				KitMalhas.caixa(cabeca, Vector3(0.014, 0.04, 0.025), Vector3(0.093 * sx, 0.15, 0.015), mat, Vector3.ZERO, "Costeleta")
	return out


# ============================================================== ACESSÓRIOS

static func _mochila(h: Humanoide, cor: Color) -> Array:
	var out: Array = []
	var mat := _mat(h, "tecido_escuro", cor, 0.95)
	var alca := _mat(h, "tecido_escuro", cor.darkened(0.15), 0.98)
	var peito := h.criar_suporte("chest")
	out.append(peito)
	KitMalhas.caixa(peito, Vector3(0.28, 0.36, 0.14), Vector3(0, 0.02, 0.2), mat, Vector3.ZERO, "Mochila")
	KitMalhas.caixa(peito, Vector3(0.22, 0.12, 0.05), Vector3(0, -0.02, 0.28), mat, Vector3.ZERO, "BolsoMochila")
	KitMalhas.caixa(peito, Vector3(0.24, 0.03, 0.15), Vector3(0, 0.2, 0.2), alca, Vector3.ZERO, "AlcaTopo")
	for sx in [1.0, -1.0]:
		KitMalhas.caixa(peito, Vector3(0.045, 0.3, 0.02), Vector3(0.09 * sx, 0.03, -0.1), alca, Vector3(0, 0, 6 * sx), "AlcaOmbro")
		KitMalhas.caixa(peito, Vector3(0.04, 0.02, 0.04), Vector3(0.085 * sx, -0.09, 0.27), _mat(h, "latao", Color("c9a227"), 0.25, 1.0), Vector3.ZERO, "FivelaMochila")
	return out


static func _cinto(h: Humanoide, cor: Color) -> Array:
	var out: Array = []
	var mat := _mat(h, "couro", cor, 0.5)
	var quadril := h.criar_suporte("hips")
	out.append(quadril)
	KitMalhas.caixa(quadril, Vector3(0.315, 0.055, 0.235), Vector3(0, 0.085, 0), mat, Vector3.ZERO, "CintoTatico")
	KitMalhas.caixa(quadril, Vector3(0.07, 0.055, 0.025), Vector3(0, 0.085, -0.126), _mat(h, "latao", Color("c9a227"), 0.25, 1.0), Vector3.ZERO, "FivelaCinto")
	for sx in [1.0, -1.0]:
		KitMalhas.caixa(quadril, Vector3(0.06, 0.07, 0.04), Vector3(0.12 * sx, 0.06, -0.108), _mat(h, "tecido_escuro", cor, 0.95), Vector3.ZERO, "BolsaCinto")
	return out
