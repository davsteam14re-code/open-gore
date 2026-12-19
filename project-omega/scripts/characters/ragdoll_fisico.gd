class_name RagdollFisico
extends RefCounted
## Corpo físico (ragdoll) do Humanoide: PhysicalBoneSimulator3D + um PhysicalBone3D
## por segmento do corpo (pelve, tronco, pescoço, cabeça, braços, antebraços, mãos,
## coxas, pernas e pés) com juntas em cone limitadas, amortecimento, atrito e
## auto-colisão controlada (exceções entre ossos vizinhos/sobrepostos).
##
## A influência 0..1 do simulador mistura a pose animada com a pose física
## (0 = animação, 1 = física) - transições graduais animação <-> física.

## Camadas que os ossos do ragdoll enxergam: mundo, jogador, npc, objetos.
const MASCARA_FISICA := RoomBuilder.CAMADA_MUNDO | RoomBuilder.CAMADA_JOGADOR | RoomBuilder.CAMADA_NPC | RoomBuilder.CAMADA_OBJETOS

## Segmentos físicos.
## forma: "capsula" (raio/altura) ou "caixa" (tamanho); centro = deslocamento no
## espaço do osso; massa em kg; swing/twist = limites do cone em graus.
const SEGMENTOS := [
	{"osso": "hips", "forma": "caixa", "tamanho": Vector3(0.26, 0.16, 0.18), "centro": Vector3(0, 0.0, 0), "massa": 10.0},
	{"osso": "spine", "forma": "capsula", "raio": 0.10, "altura": 0.24, "centro": Vector3(0, 0.07, 0), "massa": 9.0, "swing": 30.0, "twist": 30.0},
	{"osso": "chest", "forma": "capsula", "raio": 0.125, "altura": 0.30, "centro": Vector3(0, 0.10, 0), "massa": 12.0, "swing": 30.0, "twist": 30.0},
	{"osso": "neck", "forma": "capsula", "raio": 0.05, "altura": 0.14, "centro": Vector3(0, 0.06, 0), "massa": 1.0, "swing": 40.0, "twist": 35.0},
	{"osso": "head", "forma": "capsula", "raio": 0.10, "altura": 0.22, "centro": Vector3(0, 0.11, 0.01), "massa": 5.0, "swing": 45.0, "twist": 40.0},
	{"osso": "upper_arm_l", "forma": "capsula", "raio": 0.05, "altura": 0.30, "centro": Vector3(0, -0.14, 0), "massa": 2.0, "swing": 70.0, "twist": 60.0},
	{"osso": "upper_arm_r", "forma": "capsula", "raio": 0.05, "altura": 0.30, "centro": Vector3(0, -0.14, 0), "massa": 2.0, "swing": 70.0, "twist": 60.0},
	{"osso": "forearm_l", "forma": "capsula", "raio": 0.045, "altura": 0.28, "centro": Vector3(0, -0.13, 0), "massa": 1.5, "swing": 120.0, "twist": 30.0},
	{"osso": "forearm_r", "forma": "capsula", "raio": 0.045, "altura": 0.28, "centro": Vector3(0, -0.13, 0), "massa": 1.5, "swing": 120.0, "twist": 30.0},
	{"osso": "hand_l", "forma": "caixa", "tamanho": Vector3(0.08, 0.13, 0.05), "centro": Vector3(0, -0.055, 0), "massa": 0.5, "swing": 50.0, "twist": 30.0},
	{"osso": "hand_r", "forma": "caixa", "tamanho": Vector3(0.08, 0.13, 0.05), "centro": Vector3(0, -0.055, 0), "massa": 0.5, "swing": 50.0, "twist": 30.0},
	{"osso": "thigh_l", "forma": "capsula", "raio": 0.075, "altura": 0.44, "centro": Vector3(0, -0.21, 0), "massa": 7.0, "swing": 60.0, "twist": 40.0},
	{"osso": "thigh_r", "forma": "capsula", "raio": 0.075, "altura": 0.44, "centro": Vector3(0, -0.21, 0), "massa": 7.0, "swing": 60.0, "twist": 40.0},
	{"osso": "shin_l", "forma": "capsula", "raio": 0.06, "altura": 0.45, "centro": Vector3(0, -0.215, 0), "massa": 3.5, "swing": 60.0, "twist": 20.0},
	{"osso": "shin_r", "forma": "capsula", "raio": 0.06, "altura": 0.45, "centro": Vector3(0, -0.215, 0), "massa": 3.5, "swing": 60.0, "twist": 20.0},
	{"osso": "foot_l", "forma": "caixa", "tamanho": Vector3(0.10, 0.07, 0.24), "centro": Vector3(0, -0.035, -0.08), "massa": 1.2, "swing": 35.0, "twist": 20.0},
	{"osso": "foot_r", "forma": "caixa", "tamanho": Vector3(0.10, 0.07, 0.24), "centro": Vector3(0, -0.035, -0.08), "massa": 1.2, "swing": 35.0, "twist": 20.0},
]

## Dobradiças com limite exato (graus, em torno do X local do osso pai):
## cotovelos (flexão para frente), joelhos (flexão para trás) e tornozelos.
const DOBRADICAS := {
	"forearm_l": {"min": -5.0, "max": 140.0},
	"forearm_r": {"min": -5.0, "max": 140.0},
	"shin_l": {"min": -145.0, "max": 3.0},
	"shin_r": {"min": -145.0, "max": 3.0},
	"foot_l": {"min": -50.0, "max": 25.0},
	"foot_r": {"min": -50.0, "max": 25.0},
}

var humanoide: Humanoide = null
var esqueleto: Skeleton3D = null
var simulador: PhysicalBoneSimulator3D = null
var corpos := {}

var _simulando := false
var _posicao_anterior := {}
## Última altura sem penetração de cada osso (guarda do anti-atravessamento).
var _y_seguro := {}
## Correções de anti-atravessamento aplicadas (telemetria).
var correcoes := 0


func configurar(humanoide_ref: Humanoide) -> void:
	humanoide = humanoide_ref
	esqueleto = humanoide_ref.esqueleto


## Cria o simulador e um PhysicalBone3D por segmento (idempotente).
func construir() -> void:
	if simulador != null or esqueleto == null:
		return
	simulador = PhysicalBoneSimulator3D.new()
	simulador.name = "SimuladorFisico"
	esqueleto.add_child(simulador)
	for segmento in SEGMENTOS:
		_criar_corpo(segmento)
	_configurar_excecoes()


func _criar_corpo(segmento: Dictionary) -> void:
	var osso := String(segmento["osso"])
	var idx := esqueleto.find_bone(osso)
	if idx < 0:
		return
	var pb := PhysicalBone3D.new()
	pb.name = "pb_" + osso
	pb.joint_type = PhysicalBone3D.JOINT_TYPE_CONE
	# Twist do cone no eixo do osso (Y local) - o eixo do cone é X por padrão.
	# A rotação e o nome do osso são definidos ANTES de entrar na árvore: a
	# junta é criada quando o osso é vinculado ao esqueleto.
	pb.joint_rotation = Vector3(0, 0, deg_to_rad(90))
	pb.bone_name = osso
	simulador.add_child(pb)
	pb.set("joint_constraints/swing_span", float(segmento.get("swing", 60.0)))
	pb.set("joint_constraints/twist_span", float(segmento.get("twist", 40.0)))
	pb.mass = float(segmento["massa"])
	pb.friction = 0.8
	pb.bounce = 0.0
	pb.linear_damp = 0.2
	pb.angular_damp = 1.2
	pb.can_sleep = false
	pb.collision_layer = RoomBuilder.CAMADA_NPC
	pb.collision_mask = MASCARA_FISICA
	pb.transform = esqueleto.get_bone_global_rest(idx)

	var colisao := CollisionShape3D.new()
	colisao.name = "Colisao"
	if String(segmento["forma"]) == "capsula":
		var capsula := CapsuleShape3D.new()
		capsula.radius = float(segmento["raio"])
		capsula.height = float(segmento["altura"])
		colisao.shape = capsula
	else:
		var caixa := BoxShape3D.new()
		caixa.size = segmento["tamanho"]
		colisao.shape = caixa
	colisao.position = segmento["centro"]
	pb.add_child(colisao)
	corpos[osso] = pb


## Cria exceções de colisão entre pares próximos (para não haver tremor) e mantém
## a colisão entre os demais (braços não atravessam o tronco).
func _configurar_excecoes() -> void:
	var lista: Array = corpos.values()
	for i in lista.size():
		for j in range(i + 1, lista.size()):
			var a: PhysicalBone3D = lista[i]
			var b: PhysicalBone3D = lista[j]
			if _geracao(a.bone_name, b.bone_name) <= 2 or _formas_se_tocam(a, b):
				a.add_collision_exception_with(b)
				b.add_collision_exception_with(a)


## Distância na hierarquia de ossos (999 se não houver ancestral comum direto).
func _geracao(osso_a: StringName, osso_b: StringName) -> int:
	var alvo := esqueleto.find_bone(osso_a)
	var atual := esqueleto.find_bone(osso_b)
	var passo := 0
	while atual >= 0:
		if atual == alvo:
			return passo
		atual = esqueleto.get_bone_parent(atual)
		passo += 1
	alvo = esqueleto.find_bone(osso_b)
	atual = esqueleto.find_bone(osso_a)
	passo = 0
	while atual >= 0:
		if atual == alvo:
			return passo
		atual = esqueleto.get_bone_parent(atual)
		passo += 1
	return 999


func _formas_se_tocam(a: PhysicalBone3D, b: PhysicalBone3D) -> bool:
	var ea := _extremos_forma(a)
	var eb := _extremos_forma(b)
	return _distancia_segmentos(ea[0], ea[1], eb[0], eb[1]) < ea[2] + eb[2] + 0.02


## Retorna [inicio, fim, raio] da forma no mundo (caixas viram segmento curto
## com raio conservador).
func _extremos_forma(pb: PhysicalBone3D) -> Array:
	var segmento := _segmento_do_osso(String(pb.bone_name))
	var xf := pb.global_transform
	var centro: Vector3 = xf * Vector3(segmento["centro"])
	if String(segmento["forma"]) == "capsula":
		var raio := float(segmento["raio"])
		var meia := maxf(float(segmento["altura"]) * 0.5 - raio, 0.0)
		var eixo := (xf.basis * Vector3.UP).normalized()
		return [centro - eixo * meia, centro + eixo * meia, raio]
	var tam: Vector3 = segmento["tamanho"]
	var meia_caixa := minf(tam.x, minf(tam.y, tam.z)) * 0.5
	var eixo2 := (xf.basis * Vector3.UP).normalized()
	return [centro - eixo2 * maxf(tam.y * 0.5 - meia_caixa, 0.0), centro + eixo2 * maxf(tam.y * 0.5 - meia_caixa, 0.0), meia_caixa]


func _segmento_do_osso(osso: String) -> Dictionary:
	for segmento in SEGMENTOS:
		if String(segmento["osso"]) == osso:
			return segmento
	return {}


## Distância mínima entre dois segmentos de reta (algoritmo clássico).
static func _distancia_segmentos(p1: Vector3, q1: Vector3, p2: Vector3, q2: Vector3) -> float:
	var d1 := q1 - p1
	var d2 := q2 - p2
	var r := p1 - p2
	var a := d1.dot(d1)
	var e := d2.dot(d2)
	var f := d2.dot(r)
	var s := 0.0
	var t := 0.0
	if a <= 0.000001 and e <= 0.000001:
		return r.length()
	if a <= 0.000001:
		t = clampf(f / e, 0.0, 1.0)
	else:
		var c := d1.dot(r)
		if e <= 0.000001:
			s = clampf(-c / a, 0.0, 1.0)
		else:
			var b := d1.dot(d2)
			var denom := a * e - b * b
			if denom != 0.0:
				s = clampf((b * f - c * e) / denom, 0.0, 1.0)
			t = (b * s + f) / e
			if t < 0.0:
				t = 0.0
				s = clampf(-c / a, 0.0, 1.0)
			elif t > 1.0:
				t = 1.0
				s = clampf((b - c) / a, 0.0, 1.0)
	var c1 := p1 + d1 * s
	var c2 := p2 + d2 * t
	return c1.distance_to(c2)


# ============================================================== SIMULAÇÃO

func iniciar() -> bool:
	if simulador == null or _simulando:
		return _simulando
	simulador.set_influence(0.0)
	simulador.physical_bones_start_simulation()
	_simulando = true
	return true


func parar() -> void:
	if simulador == null or not _simulando:
		return
	simulador.physical_bones_stop_simulation()
	_simulando = false


func simulando() -> bool:
	return _simulando


func definir_influencia(valor: float) -> void:
	if simulador != null:
		simulador.set_influence(clampf(valor, 0.0, 1.0))


func influencia() -> float:
	return simulador.get_influence() if simulador != null else 0.0


func obter_corpo(osso: String) -> PhysicalBone3D:
	return corpos.get(osso, null)


func ossos() -> Array:
	return corpos.keys()


func massa_total() -> float:
	var total := 0.0
	for osso in corpos:
		total += (corpos[osso] as PhysicalBone3D).mass
	return total


func centro_massa() -> Vector3:
	var soma := Vector3.ZERO
	var massa := 0.0
	for osso in corpos:
		var pb: PhysicalBone3D = corpos[osso]
		soma += pb.global_position * pb.mass
		massa += pb.mass
	return soma / maxf(massa, 0.001)


func velocidade_centro_massa() -> Vector3:
	var soma := Vector3.ZERO
	var massa := 0.0
	for osso in corpos:
		var pb: PhysicalBone3D = corpos[osso]
		soma += pb.linear_velocity * pb.mass
		massa += pb.mass
	return soma / maxf(massa, 0.001)


## Aplica um impulso em um osso (reação a empurrões/tiros).
func empurrar(forca: Vector3, osso := "chest") -> void:
	var pb := obter_corpo(osso)
	if pb != null:
		pb.apply_central_impulse(forca)


## Pose atual dos corpos físicos em espaço de mundo (osso -> Transform3D).
func capturar_pose() -> Dictionary:
	var poses := {}
	for osso in corpos:
		var idx := esqueleto.find_bone(osso)
		poses[osso] = esqueleto.global_transform * esqueleto.get_bone_global_pose(idx)
	return poses


## Pose em pé (repouso do esqueleto) deslocada - usada para levantar.
func pose_em_pe(deslocamento := Vector3.ZERO) -> Dictionary:
	var poses := {}
	var base := esqueleto.global_transform
	for osso in corpos:
		var idx := esqueleto.find_bone(osso)
		var t: Transform3D = base * esqueleto.get_bone_global_rest(idx)
		t.origin += deslocamento
		poses[osso] = t
	return poses


## Corpo deitado/caído (peito inclinado ou cabeça abaixo do quadril).
func tombado() -> bool:
	var peito := obter_corpo("chest")
	var cabeca := obter_corpo("head")
	var quadril := obter_corpo("hips")
	if peito == null or cabeca == null or quadril == null:
		return false
	var inclinacao := peito.global_transform.basis.y.normalized().dot(Vector3.UP)
	return inclinacao < 0.55 or cabeca.global_position.y < quadril.global_position.y + 0.12


# ============================================================== LIMITES

## Corpo físico do ancestral mais próximo.
func corpo_pai(osso: String) -> PhysicalBone3D:
	var idx := esqueleto.find_bone(osso)
	if idx < 0:
		return null
	idx = esqueleto.get_bone_parent(idx)
	while idx >= 0:
		var nome := String(esqueleto.get_bone_name(idx))
		if corpos.has(nome):
			return corpos[nome]
		idx = esqueleto.get_bone_parent(idx)
	return null


## Ângulo assinado da dobradiça (graus em torno do X local do osso pai).
## Positivo = flexão para frente (cotovelo); joelho flexiona no negativo.
func angulo_dobradica(osso: String) -> float:
	var pb := obter_corpo(osso)
	var pai := corpo_pai(osso)
	if pb == null or pai == null:
		return 0.0
	var qa := pai.global_transform.basis.get_rotation_quaternion()
	var qb := pb.global_transform.basis.get_rotation_quaternion()
	var q := qa.inverse() * qb
	var twist := Quaternion(q.x, 0, 0, q.w)
	if twist.length_squared() < 0.000001:
		return 0.0
	twist = twist.normalized()
	var angulo := rad_to_deg(2.0 * atan2(twist.x, twist.w))
	if angulo > 180.0:
		angulo -= 360.0
	elif angulo < -180.0:
		angulo += 360.0
	return angulo


## Corrige em nível de velocidade as dobras que passam dos limites exatos:
## clampa a flexão em X e o desvio fora do plano (swing), mantendo cotovelos e
## joelhos como dobradiças sem torção.
func aplicar_limites(_delta: float) -> void:
	if not _simulando:
		return
	const SWING_MAX := 12.0
	for osso in DOBRADICAS:
		var pb := obter_corpo(osso)
		var pai := corpo_pai(osso)
		if pb == null or pai == null:
			continue
		var qa := pai.global_transform.basis.get_rotation_quaternion()
		var qb := pb.global_transform.basis.get_rotation_quaternion()
		var q := qa.inverse() * qb
		var twist := Quaternion(q.x, 0, 0, q.w)
		var tem_twist := twist.length_squared() > 0.000001
		var ang_x := 0.0
		var swing := Quaternion.IDENTITY
		if tem_twist:
			twist = twist.normalized()
			ang_x = rad_to_deg(2.0 * atan2(twist.x, twist.w))
			if ang_x > 180.0:
				ang_x -= 360.0
			elif ang_x < -180.0:
				ang_x += 360.0
			swing = q * twist.inverse()
		var eixo_s := swing.get_axis()
		var ang_s := rad_to_deg(swing.get_angle())
		if ang_s > 180.0:
			ang_s = 360.0 - ang_s
			eixo_s = -eixo_s
		var limite: Dictionary = DOBRADICAS[osso]
		var cor_x := clampf(ang_x, float(limite["min"]), float(limite["max"])) - ang_x
		var cor_s := minf(ang_s, SWING_MAX) - ang_s
		if absf(cor_x) < 0.5 and absf(cor_s) < 0.5:
			continue
		var eixo_x := (qa * Vector3.RIGHT).normalized()
		var w_pai := pai.angular_velocity
		var w_rel := pb.angular_velocity - w_pai
		# Flexão (X): remove a componente que aprofunda a violação e restaura devagar.
		if absf(cor_x) > 0.5:
			var vx := w_rel.dot(eixo_x)
			if vx * signf(cor_x) < 0.0:
				w_rel -= eixo_x * vx
			w_rel += eixo_x * clampf(cor_x * 4.0, -3.0, 3.0)
		# Desvio fora do plano (swing).
		if absf(cor_s) > 0.5:
			var eixo_sw := (qa * eixo_s).normalized()
			var vs := w_rel.dot(eixo_sw)
			if vs * signf(cor_s) < 0.0:
				w_rel -= eixo_sw * vs
			w_rel += eixo_sw * clampf(cor_s * 4.0, -3.0, 3.0)
		pb.angular_velocity = w_pai + w_rel


## Trava de segurança: limita as velocidades dos ossos para o ragdoll nunca
## explodir nem atravessar o chão.
func limitar_velocidades(linear_max := 12.0, angular_max := 25.0) -> void:
	if not _simulando:
		return
	for osso in corpos:
		var pb: PhysicalBone3D = corpos[osso]
		var v := pb.linear_velocity
		if v.length() > linear_max:
			pb.linear_velocity = v.limit_length(linear_max)
		var w := pb.angular_velocity
		if w.length() > angular_max:
			pb.angular_velocity = w.limit_length(angular_max)


## Anti-atravessamento por varredura: se um osso passou de um lado ao outro de
## uma superfície no último passo físico, ele é devolvido para cima dela com a
## velocidade normal zerada. Deve rodar uma vez por frame físico, antes de
## guardar as posições.
func corrigir_atravessamento() -> void:
	if not _simulando or humanoide == null:
		return
	var espaco := humanoide.get_world_3d().direct_space_state
	for osso in corpos:
		var pb: PhysicalBone3D = corpos[osso]
		var atual := pb.global_position
		var anterior: Vector3 = _posicao_anterior.get(osso, atual)
		if anterior.distance_to(atual) < 0.02:
			continue
		var consulta := PhysicsRayQueryParameters3D.create(anterior + Vector3(0, 0.04, 0), atual, RoomBuilder.CAMADA_MUNDO)
		var acerto := espaco.intersect_ray(consulta)
		if not acerto.is_empty():
			var normal: Vector3 = acerto["normal"]
			if normal.y >= 0.3:
				var ponto: Vector3 = acerto["position"]
				pb.global_position = ponto + normal * 0.06
				_zerar_normal(pb, normal)
				# Corpos rígidos não se reposicionam pelo transform: empurra.
				pb.linear_velocity = Vector3(pb.linear_velocity.x, maxf(pb.linear_velocity.y, 3.0), pb.linear_velocity.z)
				correcoes += 1
				continue
		# Já estava abaixo da superfície: procura o topo do chão acima e puxa de
		# volta para cima - só se o osso já esteve acima dessa superfície antes
		# (evita "teleportar" para cima de mesas sob as quais ele está).
		var topo := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(
			atual + Vector3(0, 2.0, 0), atual + Vector3(0, 0.05, 0), RoomBuilder.CAMADA_MUNDO))
		var penetrou := false
		if not topo.is_empty():
			var topo_y := float(topo["position"].y)
			if topo_y > atual.y + 0.03 and topo_y - atual.y < 1.6 and float(_y_seguro.get(osso, -1000.0)) >= topo_y - 0.05:
				var profundidade := topo_y - atual.y
				pb.linear_velocity = Vector3(pb.linear_velocity.x, clampf(profundidade * 12.0, 3.0, 12.0), pb.linear_velocity.z)
				correcoes += 1
				penetrou = true
		if not penetrou:
			_y_seguro[osso] = atual.y


func _zerar_normal(pb: PhysicalBone3D, normal: Vector3) -> void:
	var velocidade := pb.linear_velocity
	var normal_vel := velocidade.dot(normal)
	if normal_vel < 0.0:
		pb.linear_velocity = velocidade - normal * normal_vel


## Guarda as posições para a varredura do próximo frame.
func guardar_posicoes() -> void:
	if not _simulando:
		return
	_posicao_anterior.clear()
	for osso in corpos:
		_posicao_anterior[osso] = (corpos[osso] as PhysicalBone3D).global_position
