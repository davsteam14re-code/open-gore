class_name FabricaAnimacoes
extends RefCounted
## Gera os clipes de animação do humanoide em código e monta a máquina de
## estados usada pelo AnimationTree (transições suaves entre idle/andar/correr/
## pular/cair/levantar/agachar).
##
## Cada clipe escreve chaves de TODOS os ossos animados em cada amostra
## (pose completa): assim as transições nunca herdam rotação "presa" de outro
## clipe. Ossos do rosto e dedos ficam de fora para não conflitar com overlays.

const OSSOS_ANIMADOS := [
	"hips", "spine", "chest", "neck", "head",
	"shoulder_l", "upper_arm_l", "forearm_l", "hand_l",
	"shoulder_r", "upper_arm_r", "forearm_r", "hand_r",
	"thigh_l", "shin_l", "foot_l", "toe_l",
	"thigh_r", "shin_r", "foot_r", "toe_r",
]

const ESTADOS := ["idle", "andar", "correr", "pular", "cair", "levantar", "agachar", "atingido"]


static func construir(esqueleto: Skeleton3D) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	lib.add_animation("idle", _idle(esqueleto))
	lib.add_animation("andar", _andar(esqueleto))
	lib.add_animation("correr", _correr(esqueleto))
	lib.add_animation("pular", _pular(esqueleto))
	lib.add_animation("cair", _cair(esqueleto))
	lib.add_animation("levantar", _levantar(esqueleto))
	lib.add_animation("agachar", _agachar(esqueleto))
	lib.add_animation("atingido", _atingido(esqueleto))
	return lib


static func construir_maquina() -> AnimationNodeStateMachine:
	var sm := AnimationNodeStateMachine.new()
	for nome in ESTADOS:
		var no := AnimationNodeAnimation.new()
		no.animation = nome
		sm.add_node(nome, no)
	_conectar(sm, "idle", "andar", 0.25)
	_conectar(sm, "andar", "idle", 0.25)
	_conectar(sm, "andar", "correr", 0.20)
	_conectar(sm, "correr", "andar", 0.25)
	for origem in ["idle", "andar", "correr"]:
		_conectar(sm, origem, "pular", 0.10)
	_conectar(sm, "pular", "cair", 0.15)
	_conectar(sm, "cair", "idle", 0.25)
	_conectar(sm, "cair", "levantar", 0.20)
	_conectar(sm, "levantar", "idle", 0.25)
	_conectar(sm, "idle", "agachar", 0.20)
	_conectar(sm, "agachar", "idle", 0.25)
	_conectar(sm, "andar", "agachar", 0.20)
	_conectar(sm, "agachar", "andar", 0.25)
	# Reação de impacto (volta ao idle sozinha).
	for origem in ["idle", "andar", "correr", "agachar"]:
		_conectar(sm, origem, "atingido", 0.06)
	_conectar(sm, "atingido", "idle", 0.25)
	return sm


static func _conectar(sm: AnimationNodeStateMachine, de: String, para: String, tempo: float) -> void:
	var t := AnimationNodeStateMachineTransition.new()
	t.xfade_time = tempo
	sm.add_transition(de, para, t)


# ============================================================== INFRA

static func _nova(duracao: float, laco := true) -> Animation:
	var a := Animation.new()
	a.length = duracao
	a.loop_mode = Animation.LOOP_LINEAR if laco else Animation.LOOP_NONE
	return a


static func _trilhas(a: Animation) -> Dictionary:
	var mapa := {}
	for osso in OSSOS_ANIMADOS:
		var tr := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(tr, NodePath("Esqueleto:" + osso))
		mapa["r:" + osso] = tr
	var tp := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(tp, NodePath("Esqueleto:hips"))
	mapa["p:hips"] = tp
	return mapa


static func _chave(a: Animation, trilhas: Dictionary, t: float, poses: Dictionary, desloc_quadril := Vector3.ZERO, quadril_repouso := Vector3(0, 0.98, 0)) -> void:
	for osso in OSSOS_ANIMADOS:
		var q: Quaternion = poses.get(osso, Quaternion.IDENTITY)
		a.rotation_track_insert_key(trilhas["r:" + osso], t, q)
	a.position_track_insert_key(trilhas["p:hips"], t, quadril_repouso + desloc_quadril)


static func _qx(graus: float) -> Quaternion:
	return Quaternion(Vector3.RIGHT, deg_to_rad(graus))


static func _qy(graus: float) -> Quaternion:
	return Quaternion(Vector3.UP, deg_to_rad(graus))


static func _qz(graus: float) -> Quaternion:
	return Quaternion(Vector3.BACK, deg_to_rad(graus))


# ============================================================== CLIPES

static func _idle(esqueleto: Skeleton3D) -> Animation:
	var a := _nova(4.0)
	var tr := _trilhas(a)
	var repouso := _repouso_quadril(esqueleto)
	var passos := 8
	for i in passos + 1:
		var t := float(i) / passos * 4.0
		var ph := float(i) / passos * TAU
		var resp := sin(ph)
		var poses := {
			"spine": _qx(0.8 * resp),
			"chest": _qx(1.5 * resp),
			"neck": _qx(-0.5 * resp),
			"head": _qx(sin(ph * 0.5) * 1.2) * _qy(sin(ph * 0.35) * 4.0),
			"upper_arm_l": _qx(sin(ph + 0.5) * 2.0) * _qz(8.0),
			"upper_arm_r": _qx(sin(ph + 0.5) * 2.0) * _qz(-8.0),
			"forearm_l": _qx(4.0 + sin(ph + 0.9) * 1.5),
			"forearm_r": _qx(4.0 + sin(ph + 0.9) * 1.5),
			"hips": _qz(0.8 * sin(ph + 1.2)),
			"thigh_l": _qz(-1.0),
			"thigh_r": _qz(1.0),
		}
		_chave(a, tr, t, poses, Vector3(0, 0.006 * resp, 0), repouso)
	return a


static func _andar(esqueleto: Skeleton3D) -> Animation:
	var a := _nova(1.0)
	var tr := _trilhas(a)
	var repouso := _repouso_quadril(esqueleto)
	var passos := 16
	for i in passos + 1:
		var t := float(i) / passos
		var ph := t * TAU
		var tl := sin(ph) * 30.0
		var trr := sin(ph + PI) * 30.0
		var kl := -maxf(0.0, sin(ph + 2.5)) * 58.0
		var kr := -maxf(0.0, sin(ph + PI + 2.5)) * 58.0
		var poses := {
			"thigh_l": _qx(tl),
			"thigh_r": _qx(trr),
			"shin_l": _qx(kl),
			"shin_r": _qx(kr),
			"foot_l": _qx(-(tl + kl) * 0.45),
			"foot_r": _qx(-(trr + kr) * 0.45),
			"toe_l": _qx(maxf(0.0, -sin(ph)) * 18.0),
			"toe_r": _qx(maxf(0.0, -sin(ph + PI)) * 18.0),
			"hips": _qy(sin(ph) * 4.0) * _qz(cos(ph) * 3.0),
			"spine": _qx(4.0 + sin(ph * 2.0) * 1.0),
			"chest": _qx(2.0) * _qy(-sin(ph) * 7.0),
			"neck": _qy(sin(ph) * 2.0),
			"head": _qy(sin(ph) * 2.5),
			"upper_arm_l": _qx(-sin(ph) * 24.0) * _qz(8.0),
			"forearm_l": _qx(18.0 + maxf(0.0, -sin(ph)) * 18.0),
			"upper_arm_r": _qx(-sin(ph + PI) * 24.0) * _qz(-8.0),
			"forearm_r": _qx(18.0 + maxf(0.0, -sin(ph + PI)) * 18.0),
		}
		_chave(a, tr, t, poses, Vector3(cos(ph) * 0.008, -absf(sin(ph)) * 0.022, 0), repouso)
	return a


static func _correr(esqueleto: Skeleton3D) -> Animation:
	var a := _nova(0.7)
	var tr := _trilhas(a)
	var repouso := _repouso_quadril(esqueleto)
	var passos := 14
	for i in passos + 1:
		var t := float(i) / passos
		var ph := t * TAU
		var tl := sin(ph) * 48.0
		var trr := sin(ph + PI) * 48.0
		var kl := -maxf(0.0, sin(ph + 2.2)) * 85.0 - 15.0
		var kr := -maxf(0.0, sin(ph + PI + 2.2)) * 85.0 - 15.0
		var poses := {
			"thigh_l": _qx(tl),
			"thigh_r": _qx(trr),
			"shin_l": _qx(kl),
			"shin_r": _qx(kr),
			"foot_l": _qx(-(tl + kl) * 0.35),
			"foot_r": _qx(-(trr + kr) * 0.35),
			"toe_l": _qx(maxf(0.0, -sin(ph)) * 25.0),
			"toe_r": _qx(maxf(0.0, -sin(ph + PI)) * 25.0),
			"hips": _qy(sin(ph) * 7.0) * _qz(cos(ph) * 5.0),
			"spine": _qx(13.0 + sin(ph * 2.0) * 1.5),
			"chest": _qx(4.0) * _qy(-sin(ph) * 9.0),
			"neck": _qx(-6.0),
			"head": _qx(-4.0) * _qy(sin(ph) * 3.0),
			"upper_arm_l": _qx(-sin(ph) * 38.0 - 10.0) * _qz(8.0),
			"forearm_l": _qx(55.0 + maxf(0.0, -sin(ph)) * 25.0),
			"upper_arm_r": _qx(-sin(ph + PI) * 38.0 - 10.0) * _qz(-8.0),
			"forearm_r": _qx(55.0 + maxf(0.0, -sin(ph + PI)) * 25.0),
		}
		_chave(a, tr, t, poses, Vector3(cos(ph) * 0.012, -absf(sin(ph)) * 0.045, 0), repouso)
	return a


static func _pular(esqueleto: Skeleton3D) -> Animation:
	var a := _nova(0.6, false)
	var tr := _trilhas(a)
	var repouso := _repouso_quadril(esqueleto)
	# t / poses
	_chave(a, tr, 0.0, {
		"thigh_l": _qx(35.0), "thigh_r": _qx(35.0),
		"shin_l": _qx(-55.0), "shin_r": _qx(-55.0),
		"foot_l": _qx(25.0), "foot_r": _qx(25.0),
		"spine": _qx(12.0), "chest": _qx(6.0),
		"upper_arm_l": _qx(-25.0) * _qz(8.0), "upper_arm_r": _qx(-25.0) * _qz(-8.0),
		"forearm_l": _qx(10.0), "forearm_r": _qx(10.0),
	}, Vector3(0, -0.12, 0), repouso)
	_chave(a, tr, 0.15, {
		"thigh_l": _qx(-6.0), "thigh_r": _qx(-6.0),
		"shin_l": _qx(-4.0), "shin_r": _qx(-4.0),
		"foot_l": _qx(-18.0), "foot_r": _qx(-18.0),
		"spine": _qx(-4.0),
		"upper_arm_l": _qx(115.0) * _qz(8.0), "upper_arm_r": _qx(115.0) * _qz(-8.0),
		"forearm_l": _qx(10.0), "forearm_r": _qx(10.0),
	}, Vector3(0, 0.04, 0), repouso)
	_chave(a, tr, 0.35, {
		"thigh_l": _qx(42.0), "thigh_r": _qx(30.0),
		"shin_l": _qx(-70.0), "shin_r": _qx(-55.0),
		"foot_l": _qx(20.0), "foot_r": _qx(15.0),
		"spine": _qx(6.0), "chest": _qx(3.0),
		"upper_arm_l": _qx(70.0) * _qz(14.0), "upper_arm_r": _qx(70.0) * _qz(-14.0),
		"forearm_l": _qx(30.0), "forearm_r": _qx(30.0),
	}, Vector3(0, 0.02, 0), repouso)
	_chave(a, tr, 0.6, {
		"thigh_l": _qx(55.0), "thigh_r": _qx(45.0),
		"shin_l": _qx(-90.0), "shin_r": _qx(-80.0),
		"foot_l": _qx(30.0), "foot_r": _qx(25.0),
		"spine": _qx(8.0), "chest": _qx(4.0),
		"upper_arm_l": _qx(40.0) * _qz(20.0), "upper_arm_r": _qx(40.0) * _qz(-20.0),
		"forearm_l": _qx(45.0), "forearm_r": _qx(45.0),
	}, Vector3.ZERO, repouso)
	return a


static func _cair(esqueleto: Skeleton3D) -> Animation:
	var a := _nova(0.8)
	var tr := _trilhas(a)
	var repouso := _repouso_quadril(esqueleto)
	var passos := 8
	for i in passos + 1:
		var t := float(i) / passos
		var ph := t * TAU
		var osc := sin(ph) * 6.0
		var poses := {
			"thigh_l": _qx(18.0 + osc), "thigh_r": _qx(-8.0 - osc),
			"shin_l": _qx(-32.0), "shin_r": _qx(-20.0),
			"foot_l": _qx(12.0), "foot_r": _qx(8.0),
			"spine": _qx(-4.0), "chest": _qx(-3.0),
			"neck": _qx(4.0), "head": _qx(6.0),
			"upper_arm_l": _qx(-35.0 + osc) * _qz(55.0),
			"upper_arm_r": _qx(-35.0 - osc) * _qz(-55.0),
			"forearm_l": _qx(25.0), "forearm_r": _qx(25.0),
			"hand_l": _qx(-10.0), "hand_r": _qx(-10.0),
		}
		_chave(a, tr, t, poses, Vector3(0, 0.01 * sin(ph), 0), repouso)
	return a


static func _levantar(esqueleto: Skeleton3D) -> Animation:
	var a := _nova(1.2, false)
	var tr := _trilhas(a)
	var repouso := _repouso_quadril(esqueleto)
	# Deitado no chão.
	_chave(a, tr, 0.0, {
		"hips": _qx(-90.0),
		"thigh_l": _qx(4.0), "thigh_r": _qx(4.0),
		"shin_l": _qx(-8.0), "shin_r": _qx(-8.0),
		"foot_l": _qx(6.0), "foot_r": _qx(6.0),
		"spine": _qx(3.0), "chest": _qx(2.0),
		"upper_arm_l": _qx(-20.0) * _qz(12.0), "upper_arm_r": _qx(-20.0) * _qz(-12.0),
		"forearm_l": _qx(15.0), "forearm_r": _qx(15.0),
	}, Vector3(0, -0.74, 0), repouso)
	# Apoiando os braços, joelhos dobrados.
	_chave(a, tr, 0.35, {
		"hips": _qx(-70.0),
		"thigh_l": _qx(48.0), "thigh_r": _qx(48.0),
		"shin_l": _qx(-72.0), "shin_r": _qx(-72.0),
		"foot_l": _qx(20.0), "foot_r": _qx(20.0),
		"spine": _qx(14.0), "chest": _qx(6.0),
		"upper_arm_l": _qx(35.0) * _qz(10.0), "upper_arm_r": _qx(35.0) * _qz(-10.0),
		"forearm_l": _qx(40.0), "forearm_r": _qx(40.0),
	}, Vector3(0, -0.62, 0), repouso)
	# Agachado.
	_chave(a, tr, 0.7, {
		"hips": _qx(-30.0),
		"thigh_l": _qx(72.0), "thigh_r": _qx(72.0),
		"shin_l": _qx(-102.0), "shin_r": _qx(-102.0),
		"foot_l": _qx(30.0), "foot_r": _qx(30.0),
		"spine": _qx(22.0), "chest": _qx(8.0),
		"upper_arm_l": _qx(20.0) * _qz(10.0), "upper_arm_r": _qx(20.0) * _qz(-10.0),
		"forearm_l": _qx(25.0), "forearm_r": _qx(25.0),
	}, Vector3(0, -0.34, 0), repouso)
	# Quase em pé.
	_chave(a, tr, 1.0, {
		"hips": _qx(-8.0),
		"thigh_l": _qx(24.0), "thigh_r": _qx(24.0),
		"shin_l": _qx(-36.0), "shin_r": _qx(-36.0),
		"foot_l": _qx(12.0), "foot_r": _qx(12.0),
		"spine": _qx(10.0), "chest": _qx(4.0),
		"upper_arm_l": _qz(8.0), "upper_arm_r": _qz(-8.0),
		"forearm_l": _qx(12.0), "forearm_r": _qx(12.0),
	}, Vector3(0, -0.06, 0), repouso)
	# Em pé.
	_chave(a, tr, 1.2, {
		"upper_arm_l": _qz(8.0), "upper_arm_r": _qz(-8.0),
		"forearm_l": _qx(4.0), "forearm_r": _qx(4.0),
	}, Vector3.ZERO, repouso)
	return a


static func _agachar(esqueleto: Skeleton3D) -> Animation:
	var a := _nova(1.0)
	var tr := _trilhas(a)
	var repouso := _repouso_quadril(esqueleto)
	var passos := 4
	for i in passos + 1:
		var t := float(i) / passos
		var ph := t * TAU
		var resp := sin(ph)
		var poses := {
			"thigh_l": _qx(72.0), "thigh_r": _qx(72.0),
			"shin_l": _qx(-102.0), "shin_r": _qx(-102.0),
			"foot_l": _qx(30.0), "foot_r": _qx(30.0),
			"spine": _qx(16.0 + resp * 0.8), "chest": _qx(6.0),
			"neck": _qx(-8.0), "head": _qx(-10.0),
			"upper_arm_l": _qx(22.0) * _qz(10.0), "upper_arm_r": _qx(22.0) * _qz(-10.0),
			"forearm_l": _qx(30.0), "forearm_r": _qx(30.0),
		}
		_chave(a, tr, t, poses, Vector3(0, -0.34 + 0.004 * resp, 0), repouso)
	return a


## Reação de impacto: recuo curto do tronco/cabeça/braços (não robótico).
static func _atingido(esqueleto: Skeleton3D) -> Animation:
	var a := _nova(0.45, false)
	var tr := _trilhas(a)
	var repouso := _repouso_quadril(esqueleto)
	_chave(a, tr, 0.0, {
		"spine": _qx(-6.0), "chest": _qx(-8.0), "neck": _qx(-10.0), "head": _qx(-14.0),
		"upper_arm_l": _qx(-30.0) * _qz(20.0), "upper_arm_r": _qx(-30.0) * _qz(-20.0),
		"forearm_l": _qx(35.0), "forearm_r": _qx(35.0),
	}, Vector3.ZERO, repouso)
	_chave(a, tr, 0.15, {
		"spine": _qx(-12.0), "chest": _qx(-14.0), "neck": _qx(-16.0), "head": _qx(-24.0),
		"upper_arm_l": _qx(-45.0) * _qz(28.0), "upper_arm_r": _qx(-45.0) * _qz(-28.0),
		"forearm_l": _qx(55.0), "forearm_r": _qx(55.0),
		"thigh_l": _qx(8.0), "thigh_r": _qx(-6.0), "shin_l": _qx(-12.0),
	}, Vector3(0, -0.05, 0.03), repouso)
	_chave(a, tr, 0.3, {
		"spine": _qx(4.0), "chest": _qx(3.0), "head": _qx(6.0),
		"upper_arm_l": _qx(10.0) * _qz(12.0), "upper_arm_r": _qx(10.0) * _qz(-12.0),
		"forearm_l": _qx(20.0), "forearm_r": _qx(20.0),
	}, Vector3(0, 0.01, -0.01), repouso)
	_chave(a, tr, 0.45, {}, Vector3.ZERO, repouso)
	return a


static func _repouso_quadril(esqueleto: Skeleton3D) -> Vector3:
	var idx := esqueleto.find_bone("hips")
	if idx < 0:
		return Vector3(0, 0.98, 0)
	return esqueleto.get_bone_rest(idx).origin
