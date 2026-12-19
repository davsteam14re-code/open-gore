class_name Humanoide
extends Node3D
## Personagem humanoide procedural do PROJECT OMEGA.
## Constrói em código: Skeleton3D com rig humano (tronco, rosto, mãos com dedos,
## pernas), malhas com materiais PBR, AnimationPlayer + AnimationTree e as
## "regiões" do corpo que as roupas modulares escondem ao cobrir.
## Nenhum asset externo é usado.

signal esqueleto_pronto

## Ossos do corpo: [nome, pai, posição no mundo em repouso].
const OSSOS := [
	["root", "", Vector3(0, 0, 0)],
	["hips", "root", Vector3(0, 0.98, 0)],
	["spine", "hips", Vector3(0, 1.10, 0)],
	["chest", "spine", Vector3(0, 1.26, 0)],
	["neck", "chest", Vector3(0, 1.48, 0)],
	["head", "neck", Vector3(0, 1.56, 0)],
	["jaw", "head", Vector3(0, 1.615, -0.005)],
	["eye_l", "head", Vector3(0.033, 1.693, -0.076)],
	["eye_r", "head", Vector3(-0.033, 1.693, -0.076)],
	["eyelid_up_l", "head", Vector3(0.033, 1.700, -0.078)],
	["eyelid_up_r", "head", Vector3(-0.033, 1.700, -0.078)],
	["brow_l", "head", Vector3(0.034, 1.726, -0.086)],
	["brow_r", "head", Vector3(-0.034, 1.726, -0.086)],
	["lip_upper", "head", Vector3(0, 1.641, -0.096)],
	["lip_lower", "head", Vector3(0, 1.629, -0.096)],
	["lip_corner_l", "head", Vector3(0.025, 1.634, -0.093)],
	["lip_corner_r", "head", Vector3(-0.025, 1.634, -0.093)],
	["shoulder_l", "chest", Vector3(0.15, 1.44, 0)],
	["upper_arm_l", "shoulder_l", Vector3(0.20, 1.44, 0)],
	["forearm_l", "upper_arm_l", Vector3(0.20, 1.16, 0)],
	["hand_l", "forearm_l", Vector3(0.20, 0.90, 0)],
	["shoulder_r", "chest", Vector3(-0.15, 1.44, 0)],
	["upper_arm_r", "shoulder_r", Vector3(-0.20, 1.44, 0)],
	["forearm_r", "upper_arm_r", Vector3(-0.20, 1.16, 0)],
	["hand_r", "forearm_r", Vector3(-0.20, 0.90, 0)],
	["thigh_l", "hips", Vector3(0.09, 0.94, 0)],
	["shin_l", "thigh_l", Vector3(0.09, 0.52, 0)],
	["foot_l", "shin_l", Vector3(0.09, 0.09, 0)],
	["toe_l", "foot_l", Vector3(0.09, 0.03, -0.12)],
	["thigh_r", "hips", Vector3(-0.09, 0.94, 0)],
	["shin_r", "thigh_r", Vector3(-0.09, 0.52, 0)],
	["foot_r", "shin_r", Vector3(-0.09, 0.09, 0)],
	["toe_r", "foot_r", Vector3(-0.09, 0.03, -0.12)],
]

## Dedos (posições no mundo relativas ao punho, lado esquerdo; o direito espelha).
const DEDOS := [
	{"nome": "thumb", "base": Vector2(0.042, 0.872), "z": -0.018, "segmentos": [0.032, 0.028]},
	{"nome": "index", "base": Vector2(0.024, 0.812), "z": -0.012, "segmentos": [0.032, 0.028, 0.024]},
	{"nome": "middle", "base": Vector2(0.004, 0.808), "z": -0.014, "segmentos": [0.036, 0.032, 0.026]},
	{"nome": "ring", "base": Vector2(-0.016, 0.812), "z": -0.012, "segmentos": [0.032, 0.028, 0.024]},
	{"nome": "pinky", "base": Vector2(-0.034, 0.82), "z": -0.008, "segmentos": [0.026, 0.023, 0.02]},
]

## Regiões do corpo que roupas podem cobrir.
const REGIOES := [
	"torso", "hips", "upper_arm_l", "upper_arm_r", "forearm_l", "forearm_r",
	"thigh_l", "thigh_r", "shin_l", "shin_r", "feet", "hands", "dedos",
]

var esqueleto: Skeleton3D
var animador: AnimationPlayer
var arvore: AnimationTree
## Física opcional (ragdoll/active ragdoll/equilíbrio) - criada sob demanda.
var fisica: FisicaHumanoide

var _anexos := {}
var _mundo_ossos := {}
var _materiais := {}
var _regioes := {}
var _estado := ""
var _tempo_retorno := 0.0


func _ready() -> void:
	_construir_esqueleto()
	_construir_animacao()
	_construir_corpo()
	_pose_base()
	esqueleto_pronto.emit()


func _process(delta: float) -> void:
	if _tempo_retorno > 0.0:
		_tempo_retorno -= delta
		if _tempo_retorno <= 0.0:
			definir_estado("idle")


## Cria (uma vez) e devolve o sistema de física do personagem.
func obter_fisica() -> FisicaHumanoide:
	if fisica == null:
		fisica = FisicaHumanoide.new()
		fisica.name = "Fisica"
		add_child(fisica)
		fisica.configurar(self)
	return fisica


# ============================================================== ESQUELETO

func _definicoes_ossos() -> Array:
	var defs: Array = []
	for o in OSSOS:
		defs.append(o)
	for lado in [["l", 1.0], ["r", -1.0]]:
		var sufixo: String = lado[0]
		var s: float = lado[1]
		for dedo in DEDOS:
			var pai := "hand_" + sufixo
			var pos := Vector3(s * (0.20 + dedo["base"].x), dedo["base"].y, dedo["z"])
			var segmentos: Array = dedo["segmentos"]
			for j in segmentos.size():
				var nome: String = "%s_%02d_%s" % [dedo["nome"], j + 1, sufixo]
				defs.append([nome, pai, pos])
				pai = nome
				pos += Vector3(0, -segmentos[j], 0)
	return defs


func _construir_esqueleto() -> void:
	esqueleto = Skeleton3D.new()
	esqueleto.name = "Esqueleto"
	add_child(esqueleto)
	var mundo := {}
	for entrada in _definicoes_ossos():
		var nome: String = entrada[0]
		var pai: String = entrada[1]
		var pos_mundo: Vector3 = entrada[2]
		var idx := esqueleto.add_bone(nome)
		if pai != "":
			esqueleto.set_bone_parent(idx, esqueleto.find_bone(pai))
		var pos_pai: Vector3 = mundo.get(pai, Vector3.ZERO)
		var local := pos_mundo - pos_pai
		esqueleto.set_bone_rest(idx, Transform3D(Basis.IDENTITY, local))
		esqueleto.set_bone_pose_position(idx, local)
		_mundo_ossos[nome] = pos_mundo
		mundo[nome] = pos_mundo


func _anexar(osso: String) -> BoneAttachment3D:
	if _anexos.has(osso) and is_instance_valid(_anexos[osso]):
		return _anexos[osso]
	var anexo := BoneAttachment3D.new()
	anexo.name = "A_" + osso
	esqueleto.add_child(anexo)
	anexo.bone_name = osso
	_anexos[osso] = anexo
	return anexo


## Cria um nó vazio preso ao osso (as roupas penduram suas malhas aqui).
func criar_suporte(osso: String) -> Node3D:
	var suporte := Node3D.new()
	suporte.name = "Suporte_" + osso
	_anexar(osso).add_child(suporte)
	return suporte


func obter_anexo(osso: String) -> BoneAttachment3D:
	return _anexos.get(osso, null)


func posicao_mundo_osso(osso: String) -> Vector3:
	return _mundo_ossos.get(osso, Vector3.ZERO)


# ============================================================== MATERIAIS

func _material(id: String) -> StandardMaterial3D:
	if _materiais.has(id) and is_instance_valid(_materiais[id]):
		return _materiais[id]
	var m: StandardMaterial3D = BibliotecaMateriais.obter(id).duplicate()
	_materiais[id] = m
	return m


## Material de roupa/acessório já com a cor aplicada.
func criar_material_roupa(id: String, cor: Color) -> StandardMaterial3D:
	return BibliotecaMateriais.colorido(id, cor)


func definir_cor_pele(cor: Color) -> void:
	_material("pele").albedo_color = cor


func definir_cor_cabelo(cor: Color) -> void:
	_material("cabelo").albedo_color = cor


# ============================================================== CORPO

func _regiao(nome: String, mi: MeshInstance3D) -> MeshInstance3D:
	if not _regioes.has(nome):
		_regioes[nome] = []
	_regioes[nome].append(mi)
	return mi


func definir_regiao_visivel(nome: String, visivel: bool) -> void:
	for mi in _regioes.get(nome, []):
		if is_instance_valid(mi):
			mi.visible = visivel


func regiao_visivel(nome: String) -> bool:
	var lista: Array = _regioes.get(nome, [])
	for mi in lista:
		if is_instance_valid(mi):
			return mi.visible
	return true


func _esfera(osso: String, raio: float, desloc: Vector3, mat_id: String, escala: Vector3, nome: String) -> MeshInstance3D:
	var mi := KitMalhas.esfera(_anexar(osso), raio, desloc, _material(mat_id), escala, nome)
	return mi


func _membro(de_osso: String, para_osso: String, raio: float, mat_id: String, sobreposicao := 0.02, nome := "Membro") -> MeshInstance3D:
	var a: Vector3 = _mundo_ossos[de_osso]
	var b: Vector3 = _mundo_ossos[para_osso]
	var direcao := b - a
	var meio := (a + b) * 0.5
	var comprimento := direcao.length() + sobreposicao
	var mi := KitMalhas.capsula(_anexar(de_osso), raio, comprimento, Vector3.ZERO, _material(mat_id), Vector3.ZERO, nome)
	mi.transform = Transform3D(Basis(Quaternion(Vector3.UP, direcao.normalized())), meio - a)
	return mi


func _construir_corpo() -> void:
	# Quadril, tronco e ombros (regiões cobertas por calça/camisa).
	_regiao("hips", _esfera("hips", 0.125, Vector3(0, 0.02, 0), "pele", Vector3(1.12, 0.82, 0.8), "Pelvis"))
	_regiao("torso", _esfera("spine", 0.135, Vector3(0, 0.06, 0), "pele", Vector3(1.0, 0.95, 0.72), "Abdomen"))
	_regiao("torso", _esfera("chest", 0.15, Vector3(0, 0.09, 0), "pele", Vector3(1.12, 0.92, 0.72), "Peitoral"))

	# Pescoço e cabeça.
	KitMalhas.cilindro(_anexar("neck"), 0.045, 0.13, Vector3(0, 0.04, 0), _material("pele"), Vector3.ZERO, "Pescoco")
	_construir_cabeca()

	# Braços e mãos.
	for lado in ["l", "r"]:
		var s := 1.0 if lado == "l" else -1.0
		_regiao("torso", _esfera("shoulder_" + lado, 0.058, Vector3.ZERO, "pele", Vector3(1.1, 1.0, 1.0), "Ombro"))
		_regiao("upper_arm_" + lado, _membro("upper_arm_" + lado, "forearm_" + lado, 0.052, "pele", 0.03, "BracoSuperior"))
		_regiao("forearm_" + lado, _esfera("forearm_" + lado, 0.046, Vector3.ZERO, "pele", Vector3.ONE, "Cotovelo"))
		_regiao("forearm_" + lado, _membro("forearm_" + lado, "hand_" + lado, 0.045, "pele", 0.03, "Antebraco"))
		var mao := _anexar("hand_" + lado)
		_regiao("hands", KitMalhas.caixa(mao, Vector3(0.072, 0.085, 0.03), Vector3(0, -0.04, 0), _material("pele"), Vector3.ZERO, "Palma"))
		_regiao("hands", KitMalhas.esfera(mao, 0.028, Vector3(0, -0.082, 0), _material("pele"), Vector3(1.2, 0.6, 0.7), "BaseMao"))
		_construir_dedos(lado)
		# Pulso.
		_regiao("hands", KitMalhas.cilindro(mao, 0.036, 0.05, Vector3(0, 0.01, 0), _material("pele"), Vector3.ZERO, "Pulso"))

	# Pernas e pés.
	for lado in ["l", "r"]:
		_regiao("thigh_" + lado, _membro("thigh_" + lado, "shin_" + lado, 0.085, "pele", 0.03, "Coxa"))
		_regiao("shin_" + lado, _esfera("shin_" + lado, 0.066, Vector3.ZERO, "pele", Vector3.ONE, "Joelho"))
		_regiao("shin_" + lado, _membro("shin_" + lado, "foot_" + lado, 0.062, "pele", 0.03, "Panturrilha"))
		var pe := _anexar("foot_" + lado)
		_regiao("feet", KitMalhas.caixa(pe, Vector3(0.1, 0.06, 0.22), Vector3(0, -0.05, -0.05), _material("pele"), Vector3.ZERO, "Pe"))
		_regiao("feet", KitMalhas.esfera(pe, 0.05, Vector3(0, -0.055, -0.15), _material("pele"), Vector3(0.9, 0.45, 1.0), "DedosPe"))


func _construir_dedos(lado: String) -> void:
	for dedo in DEDOS:
		var segmentos: Array = dedo["segmentos"]
		for j in segmentos.size():
			var osso: String = "%s_%02d_%s" % [dedo["nome"], j + 1, lado]
			var proximo := ""
			if j + 1 < segmentos.size():
				proximo = "%s_%02d_%s" % [dedo["nome"], j + 2, lado]
			var a: Vector3 = _mundo_ossos[osso]
			var b: Vector3 = _mundo_ossos[proximo] if proximo != "" else a + Vector3(0, -0.02, 0)
			var direcao := b - a
			var meio := (a + b) * 0.5
			var raio := 0.011 if dedo["nome"] == "thumb" else 0.0085
			var mi := KitMalhas.capsula(_anexar(osso), raio, direcao.length() + 0.008, Vector3.ZERO, _material("pele"), Vector3.ZERO, "Dedo")
			mi.transform = Transform3D(Basis(Quaternion(Vector3.UP, direcao.normalized())), meio - a)
			_regiao("dedos", mi)


func _construir_cabeca() -> void:
	var cabeca := _anexar("head")
	# Crânio + face + maxilar.
	KitMalhas.esfera(cabeca, 0.104, Vector3(0, 0.12, 0.012), _material("pele"), Vector3(0.95, 1.12, 1.0), "Cranio")
	KitMalhas.esfera(cabeca, 0.086, Vector3(0, 0.115, -0.03), _material("pele"), Vector3(0.88, 1.0, 0.65), "Face")
	KitMalhas.esfera(cabeca, 0.075, Vector3(0, 0.085, -0.025), _material("pele"), Vector3(0.92, 0.75, 0.72), "Mandibula")
	var queixo := _anexar("jaw")
	KitMalhas.esfera(queixo, 0.04, Vector3(0, -0.018, -0.026), _material("pele"), Vector3(1.0, 0.5, 0.7), "Queixo")

	# Orelhas, nariz e boca.
	for sx in [1.0, -1.0]:
		KitMalhas.esfera(cabeca, 0.03, Vector3(0.096 * sx, 0.118, 0.008), _material("pele"), Vector3(0.32, 0.75, 0.5), "Orelha")
	KitMalhas.cone(cabeca, 0.013, 0.032, Vector3(0, 0.112, -0.098), _material("pele"), Vector3(-90, 0, 0), "Nariz")
	KitMalhas.esfera(cabeca, 0.012, Vector3(0, 0.103, -0.112), _material("pele"), Vector3(1.3, 0.8, 0.7), "PontaNariz")
	KitMalhas.sem_sombra(KitMalhas.caixa(cabeca, Vector3(0.05, 0.014, 0.01), Vector3(0, 0.075, -0.092), _material("labios"), Vector3.ZERO, "Boca"))
	KitMalhas.sem_sombra(KitMalhas.caixa(cabeca, Vector3(0.042, 0.006, 0.006), Vector3(0, 0.081, -0.096), _material("dentes"), Vector3.ZERO, "DentesSup"))
	KitMalhas.sem_sombra(KitMalhas.caixa(cabeca, Vector3(0.036, 0.005, 0.006), Vector3(0, 0.069, -0.096), _material("dentes"), Vector3.ZERO, "DentesInf"))

	# Olhos, pálpebras, sobrancelhas e lábios (ossos próprios para animar).
	for lado in ["l", "r"]:
		var olho := _anexar("eye_" + lado)
		KitMalhas.sem_sombra(KitMalhas.esfera(olho, 0.019, Vector3.ZERO, _material("olho_branco"), Vector3(1.0, 1.0, 0.55), "GloboOcular"))
		KitMalhas.sem_sombra(KitMalhas.esfera(olho, 0.009, Vector3(0, 0, -0.01), _material("iris"), Vector3(1.0, 1.0, 0.4), "Iris"))
		KitMalhas.sem_sombra(KitMalhas.esfera(olho, 0.0045, Vector3(0, 0, -0.014), _material("pupila"), Vector3(1.0, 1.0, 0.4), "Pupila"))
		var palpebra := _anexar("eyelid_up_" + lado)
		KitMalhas.esfera(palpebra, 0.021, Vector3(0, 0.006, -0.001), _material("pele"), Vector3(1.05, 0.38, 0.55), "Palpebra")
		var sobrancelha := _anexar("brow_" + lado)
		KitMalhas.sem_sombra(KitMalhas.caixa(sobrancelha, Vector3(0.044, 0.008, 0.012), Vector3.ZERO, _material("cabelo"), Vector3.ZERO, "Sobrancelha"))
		var canto := _anexar("lip_corner_" + lado)
		KitMalhas.sem_sombra(KitMalhas.esfera(canto, 0.008, Vector3.ZERO, _material("labios"), Vector3(1.2, 0.6, 0.6), "CantoLabio"))
	KitMalhas.sem_sombra(KitMalhas.esfera(_anexar("lip_upper"), 0.014, Vector3.ZERO, _material("labios"), Vector3(1.7, 0.4, 0.5), "LabioSup"))
	KitMalhas.sem_sombra(KitMalhas.esfera(_anexar("lip_lower"), 0.013, Vector3.ZERO, _material("labios"), Vector3(1.6, 0.45, 0.5), "LabioInf"))


## Curvatura leve dos dedos para a mão não ficar "de boneco".
func _pose_base() -> void:
	for lado in ["l", "r"]:
		for dedo in DEDOS:
			var segmentos: Array = dedo["segmentos"]
			for j in segmentos.size():
				var osso: String = "%s_%02d_%s" % [dedo["nome"], j + 1, lado]
				var idx := esqueleto.find_bone(osso)
				if idx < 0:
					continue
				var curva := deg_to_rad(8.0 + j * 10.0)
				esqueleto.set_bone_pose_rotation(idx, Quaternion(Vector3.RIGHT, curva))


# ============================================================== ANIMAÇÃO

func _construir_animacao() -> void:
	animador = AnimationPlayer.new()
	animador.name = "Animador"
	add_child(animador)
	animador.add_animation_library("", FabricaAnimacoes.construir(esqueleto))
	arvore = AnimationTree.new()
	arvore.name = "Arvore"
	add_child(arvore)
	arvore.anim_player = NodePath("../Animador")
	arvore.tree_root = FabricaAnimacoes.construir_maquina()
	arvore.active = true
	animador.play("idle")


func obter_playback() -> AnimationNodeStateMachinePlayback:
	if arvore == null:
		return null
	# O caminho do parâmetro depende do nome do nó raiz da máquina; procura.
	for prop in arvore.get_property_list():
		var nome := String(prop.get("name", ""))
		if nome == "playback" or nome.ends_with("/playback"):
			var valor: Variant = arvore.get(nome)
			if valor is AnimationNodeStateMachinePlayback:
				return valor
	return null


func estado_atual() -> String:
	var playback := obter_playback()
	if playback == null:
		return ""
	return String(playback.get_current_node())


func definir_estado(nome: String) -> void:
	if nome != "levantar":
		_tempo_retorno = 0.0
	if nome == _estado:
		return
	var playback := obter_playback()
	if playback == null:
		return
	_estado = nome
	playback.travel(nome)


## Toca a reação de impacto e volta à locomoção ao terminar.
func tocar_atingido() -> void:
	definir_estado("atingido")
	_tempo_retorno = 0.45


## Decide a animação de locomoção a partir do movimento (chamado pelo jogador).
func definir_locomocao(velocidade: float, no_chao: bool, vel_vertical: float, agachado: bool) -> void:
	# Enquanto "levantar"/"atingido" toca, a locomoção não atropela a animação.
	if _estado in ["levantar", "atingido"] and _tempo_retorno > 0.0:
		return
	if not no_chao:
		definir_estado("pular" if vel_vertical > 0.5 else "cair")
	elif agachado:
		definir_estado("agachar")
	elif velocidade > 4.2:
		definir_estado("correr")
	elif velocidade > 0.2:
		definir_estado("andar")
	else:
		definir_estado("idle")


## Toca a animação de levantar e volta ao idle ao terminar.
func tocar_levantar() -> void:
	definir_estado("levantar")
	_tempo_retorno = 1.25
