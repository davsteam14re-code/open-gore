extends StaticBody3D
class_name NPC
## NPC humanoide: esqueleto com roupas, ragdoll físico (PhysicalBone3D) e
## animação idle procedural. A tecla G (via jogador) alterna ragdoll/levantar.
## Cores sorteadas a cada instância para não repetir o jogador.

enum Estado { VIVO, RAGDOLL, MORTO }

## Especificação dos ossos: nome, pai, posição local (rest), tamanho visual,
## deslocamento da malha, tipo de material e massa do physical bone.
const OSSOS := [
	{"nome": "hips", "pai": "", "pos": Vector3(0, 1.0, 0), "tam": Vector3(0.3, 0.16, 0.2), "off": Vector3(0, 0, 0), "tipo": "calca", "massa": 9.0},
	{"nome": "spine", "pai": "hips", "pos": Vector3(0, 0.1, 0), "tam": Vector3(0.3, 0.22, 0.19), "off": Vector3(0, 0.09, 0), "tipo": "camisa", "massa": 6.0},
	{"nome": "chest", "pai": "spine", "pos": Vector3(0, 0.2, 0), "tam": Vector3(0.36, 0.3, 0.21), "off": Vector3(0, 0.1, 0), "tipo": "camisa", "massa": 8.0},
	{"nome": "neck", "pai": "chest", "pos": Vector3(0, 0.18, 0), "tam": Vector3(0.09, 0.09, 0.09), "off": Vector3(0, 0.03, 0), "tipo": "pele", "massa": 1.0},
	{"nome": "head", "pai": "neck", "pos": Vector3(0, 0.09, 0), "tam": Vector3(0.22, 0.24, 0.22), "off": Vector3(0, 0.11, 0), "tipo": "pele", "massa": 2.0},
	{"nome": "upper_arm_l", "pai": "chest", "pos": Vector3(0.18, 0.12, 0), "tam": Vector3(0.26, 0.09, 0.09), "off": Vector3(0.13, 0, 0), "tipo": "camisa", "massa": 2.0},
	{"nome": "lower_arm_l", "pai": "upper_arm_l", "pos": Vector3(0.26, 0, 0), "tam": Vector3(0.24, 0.08, 0.08), "off": Vector3(0.12, 0, 0), "tipo": "pele", "massa": 1.5},
	{"nome": "hand_l", "pai": "lower_arm_l", "pos": Vector3(0.24, 0, 0), "tam": Vector3(0.09, 0.09, 0.09), "off": Vector3(0.045, 0, 0), "tipo": "pele", "massa": 0.5},
	{"nome": "upper_arm_r", "pai": "chest", "pos": Vector3(-0.18, 0.12, 0), "tam": Vector3(0.26, 0.09, 0.09), "off": Vector3(-0.13, 0, 0), "tipo": "camisa", "massa": 2.0},
	{"nome": "lower_arm_r", "pai": "upper_arm_r", "pos": Vector3(-0.26, 0, 0), "tam": Vector3(0.24, 0.08, 0.08), "off": Vector3(-0.12, 0, 0), "tipo": "pele", "massa": 1.5},
	{"nome": "hand_r", "pai": "lower_arm_r", "pos": Vector3(-0.24, 0, 0), "tam": Vector3(0.09, 0.09, 0.09), "off": Vector3(-0.045, 0, 0), "tipo": "pele", "massa": 0.5},
	{"nome": "upper_leg_l", "pai": "hips", "pos": Vector3(0.09, -0.06, 0), "tam": Vector3(0.13, 0.4, 0.13), "off": Vector3(0, -0.2, 0), "tipo": "calca", "massa": 4.0},
	{"nome": "lower_leg_l", "pai": "upper_leg_l", "pos": Vector3(0, -0.44, 0), "tam": Vector3(0.11, 0.38, 0.11), "off": Vector3(0, -0.19, 0), "tipo": "calca", "massa": 3.0},
	{"nome": "foot_l", "pai": "lower_leg_l", "pos": Vector3(0, -0.4, 0), "tam": Vector3(0.11, 0.09, 0.24), "off": Vector3(0, -0.03, -0.06), "tipo": "sapato", "massa": 1.0},
	{"nome": "upper_leg_r", "pai": "hips", "pos": Vector3(-0.09, -0.06, 0), "tam": Vector3(0.13, 0.4, 0.13), "off": Vector3(0, -0.2, 0), "tipo": "calca", "massa": 4.0},
	{"nome": "lower_leg_r", "pai": "upper_leg_r", "pos": Vector3(0, -0.44, 0), "tam": Vector3(0.11, 0.38, 0.11), "off": Vector3(0, -0.19, 0), "tipo": "calca", "massa": 3.0},
	{"nome": "foot_r", "pai": "lower_leg_r", "pos": Vector3(0, -0.4, 0), "tam": Vector3(0.11, 0.09, 0.24), "off": Vector3(0, -0.03, -0.06), "tipo": "sapato", "massa": 1.0},
]

const PALETA_PELE := [Color(0.96, 0.76, 0.6), Color(0.79, 0.56, 0.42), Color(0.56, 0.38, 0.26), Color(0.36, 0.24, 0.16)]
const PALETA_CAMISA := [Color(0.6, 0.12, 0.12), Color(0.12, 0.3, 0.6), Color(0.2, 0.45, 0.25), Color(0.55, 0.45, 0.15), Color(0.4, 0.2, 0.5), Color(0.82, 0.82, 0.78)]
const PALETA_CALCA := [Color(0.15, 0.18, 0.25), Color(0.28, 0.22, 0.16), Color(0.12, 0.12, 0.14), Color(0.35, 0.32, 0.28)]
const PALETA_CABELO := [Color(0.1, 0.08, 0.06), Color(0.35, 0.22, 0.1), Color(0.7, 0.55, 0.3), Color(0.5, 0.1, 0.08), Color(0.85, 0.85, 0.85)]

@export var vida_max := 100

var vida := 100
var estado: Estado = Estado.VIVO

var esqueleto: Skeleton3D
var simulador: PhysicalBoneSimulator3D

var _corpo_vivo: CollisionShape3D
var _fisicas: Array[PhysicalBone3D] = []
var _ossos_idx := {}
var _cores := {}
var _materiais := {}
var _tempo := 0.0
var _pos_inicial := Vector3.ZERO


func _ready() -> void:
	add_to_group("npc")
	_pos_inicial = global_position
	vida = vida_max
	_corpo_vivo = get_node_or_null("CorpoVivo") as CollisionShape3D
	_sortear_cores()
	_construir_esqueleto()
	_construir_visual()
	_construir_fisicas()
	_aplicar_pose_idle(0.0)


func _process(delta: float) -> void:
	if estado != Estado.VIVO:
		return
	_tempo += delta
	_aplicar_pose_idle(_tempo)


# --- Construção -----------------------------------------------------------

func _sortear_cores() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_cores = {
		"pele": PALETA_PELE[rng.randi() % PALETA_PELE.size()],
		"camisa": PALETA_CAMISA[rng.randi() % PALETA_CAMISA.size()],
		"calca": PALETA_CALCA[rng.randi() % PALETA_CALCA.size()],
		"cabelo": PALETA_CABELO[rng.randi() % PALETA_CABELO.size()],
		"sapato": Color(0.12, 0.1, 0.09),
	}


func _cor_do_tipo(tipo: String) -> Color:
	return _cores.get(tipo, Color(0.8, 0.8, 0.8))


func _material(cor: Color) -> StandardMaterial3D:
	var chave := cor.to_html()
	if _materiais.has(chave) and is_instance_valid(_materiais[chave]):
		return _materiais[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.85
	_materiais[chave] = m
	return m


func _construir_esqueleto() -> void:
	esqueleto = Skeleton3D.new()
	esqueleto.name = "Esqueleto"
	add_child(esqueleto)
	for o in OSSOS:
		var idx := esqueleto.add_bone(String(o["nome"]))
		if String(o["pai"]) != "":
			esqueleto.set_bone_parent(idx, _ossos_idx[o["pai"]])
		esqueleto.set_bone_rest(idx, Transform3D(Basis(), o["pos"]))
		_ossos_idx[o["nome"]] = idx


func _construir_visual() -> void:
	for o in OSSOS:
		var att := BoneAttachment3D.new()
		att.name = "att_" + String(o["nome"])
		att.bone_name = String(o["nome"])
		esqueleto.add_child(att)
		_malha_osso(att, o["tam"], o["off"], _cor_do_tipo(o["tipo"]))
	# Cabelo e olhos na cabeça.
	var att_cabeca := esqueleto.get_node("att_head") as BoneAttachment3D
	if att_cabeca != null:
		_malha_osso(att_cabeca, Vector3(0.24, 0.07, 0.24), Vector3(0, 0.245, 0.01), _cores["cabelo"])
		_malha_osso(att_cabeca, Vector3(0.04, 0.03, 0.02), Vector3(0.055, 0.12, -0.115), Color(0.05, 0.05, 0.05))
		_malha_osso(att_cabeca, Vector3(0.04, 0.03, 0.02), Vector3(-0.055, 0.12, -0.115), Color(0.05, 0.05, 0.05))


func _malha_osso(pai: Node3D, tam: Vector3, off: Vector3, cor: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	bm.material = _material(cor)
	mi.mesh = bm
	mi.position = off
	pai.add_child(mi)


func _construir_fisicas() -> void:
	simulador = PhysicalBoneSimulator3D.new()
	simulador.name = "Simulador"
	esqueleto.add_child(simulador)
	for o in OSSOS:
		var pb := PhysicalBone3D.new()
		pb.name = "pb_" + String(o["nome"])
		esqueleto.add_child(pb)
		pb.bone_name = String(o["nome"])
		pb.joint_type = PhysicalBone3D.JOINT_TYPE_PIN
		pb.mass = o["massa"]
		pb.collision_layer = RoomBuilder.CAMADA_NPC
		# Colide com mundo, jogador e objetos - não com os próprios ossos.
		pb.collision_mask = RoomBuilder.CAMADA_MUNDO | RoomBuilder.CAMADA_JOGADOR | RoomBuilder.CAMADA_OBJETOS
		pb.linear_damp = 0.6
		pb.angular_damp = 1.2
		pb.friction = 0.9
		pb.set_meta("npc", self)
		var col := CollisionShape3D.new()
		var forma := BoxShape3D.new()
		forma.size = (o["tam"] as Vector3) * 0.9
		col.shape = forma
		col.position = o["off"]
		pb.add_child(col)
		pb.transform = esqueleto.get_bone_global_rest(_ossos_idx[o["nome"]])
		_fisicas.append(pb)


# --- Animação idle --------------------------------------------------------

func _pose(nome: String, euler: Vector3) -> void:
	var idx: int = _ossos_idx.get(nome, -1)
	if idx < 0:
		return
	esqueleto.set_bone_pose_rotation(idx, Quaternion.from_euler(euler))


func _aplicar_pose_idle(t: float) -> void:
	var resp := sin(t * 1.7) * 0.025
	var braco := sin(t * 1.3) * 0.03
	_pose("spine", Vector3(resp * 0.5, 0, 0))
	_pose("chest", Vector3(resp, 0, 0))
	_pose("head", Vector3(sin(t * 0.8) * 0.04, sin(t * 0.45) * 0.12, 0))
	_pose("upper_arm_l", Vector3(braco, 0, -1.15))
	_pose("upper_arm_r", Vector3(braco, 0, 1.15))
	_pose("lower_arm_l", Vector3(-0.15, 0, -0.2))
	_pose("lower_arm_r", Vector3(-0.15, 0, 0.2))
	_pose("upper_leg_l", Vector3(0, 0, -0.04))
	_pose("upper_leg_r", Vector3(0, 0, 0.04))


# --- Ragdoll --------------------------------------------------------------

## Alterna entre ragdoll e em pé (também revive NPCs caídos).
func alternar_ragdoll() -> void:
	match estado:
		Estado.VIVO:
			_derrubar(false)
		Estado.RAGDOLL, Estado.MORTO:
			levantar()


func _derrubar(morto: bool) -> void:
	if estado == Estado.RAGDOLL or estado == Estado.MORTO:
		return
	estado = Estado.MORTO if morto else Estado.RAGDOLL
	if _corpo_vivo != null:
		_corpo_vivo.set_deferred("disabled", true)
	_iniciar_simulacao()
	AudioManager.tocar("ragdoll", -10.0)
	SaveManager.registrar_estatistica("ragdolls")


func levantar() -> void:
	if estado == Estado.VIVO:
		return
	# Reposiciona o NPC no chão, abaixo de onde o quadril caiu.
	if not _fisicas.is_empty() and is_instance_valid(_fisicas[0]):
		var p := _fisicas[0].global_position
		global_position = Vector3(p.x, 0.0, p.z)
	_parar_simulacao()
	if _corpo_vivo != null:
		_corpo_vivo.set_deferred("disabled", false)
	estado = Estado.VIVO
	vida = maxi(vida, int(vida_max * 0.5))
	_tempo = 0.0
	for nome in _ossos_idx:
		esqueleto.reset_bone_pose(_ossos_idx[nome])
	_aplicar_pose_idle(0.0)


func _iniciar_simulacao() -> void:
	if simulador != null and simulador.has_method("physical_bones_start_simulation"):
		simulador.physical_bones_start_simulation()
	elif esqueleto.has_method("physical_bones_start_simulation"):
		esqueleto.physical_bones_start_simulation()
	else:
		DebugManager.aviso("[NPC] Sem suporte a simulação de physical bones.")


func _parar_simulacao() -> void:
	if simulador != null and simulador.has_method("physical_bones_stop_simulation"):
		simulador.physical_bones_stop_simulation()
	elif esqueleto.has_method("physical_bones_stop_simulation"):
		esqueleto.physical_bones_stop_simulation()


# --- Dano -----------------------------------------------------------------

## Chamado pelo jogador (e por qualquer arma futura).
func receber_tiro(ponto: Vector3, normal: Vector3, dano: int) -> void:
	BloodSystem.spawn_sangue(get_tree().current_scene, ponto, normal)
	vida -= dano
	match estado:
		Estado.VIVO:
			if vida <= 0:
				_derrubar(true)
		Estado.RAGDOLL:
			_empurrar_osso(ponto, -normal, dano * 0.2)
			if vida <= 0:
				estado = Estado.MORTO
		Estado.MORTO:
			_empurrar_osso(ponto, -normal, dano * 0.2)


func _empurrar_osso(ponto: Vector3, direcao: Vector3, forca: float) -> void:
	var melhor: PhysicalBone3D = null
	var menor := INF
	for pb in _fisicas:
		if not is_instance_valid(pb):
			continue
		var d := pb.global_position.distance_to(ponto)
		if d < menor:
			menor = d
			melhor = pb
	if melhor != null and menor < 1.2:
		melhor.apply_impulse(direcao * forca, ponto - melhor.global_position)


## Também pode ser acionado com E pelo jogador.
func interagir() -> void:
	alternar_ragdoll()
