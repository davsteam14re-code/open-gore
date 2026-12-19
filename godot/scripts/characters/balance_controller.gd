class_name BalanceController
extends Node
## Hibrido animacao <-> fisica: desequilibrio -> influencia fisica gradual ->
## ragdoll -> recuperacao -> volta a animacao. Usa PhysicalBoneSimulator3D.influence
## para misturar o ragdoll com a animacao sem troca brusca.

signal state_changed(state: int)

enum State { ANIMATED, STAGGERING, RAGDOLL, RECOVERING }

var humanoid: Humanoid
var state := State.ANIMATED
var influence := 0.0
var auto_recover := true

var _timer := 0.0
var _phase_time := 0.0
var _max_influence := 1.0
var _full_ragdoll := true
var _settle := 0.0
var _ignore_signal := false


func setup(h: Humanoid) -> void:
	humanoid = h
	humanoid.ragdoll_changed.connect(_on_ragdoll_changed)


func lose_balance(strength: float = 1.0, dir: Vector3 = Vector3.FORWARD) -> void:
	if state != State.ANIMATED:
		return
	strength = clampf(strength, 0.35, 2.0)
	_full_ragdoll = strength >= 0.8
	_max_influence = clampf(0.45 + strength * 0.4, 0.45, 1.0)
	_phase_time = clampf(0.35 + strength * 0.15, 0.35, 0.6)
	_timer = _phase_time
	state = State.STAGGERING
	if not humanoid.ragdoll.active:
		_ignore_signal = true
		humanoid.ragdoll.activate()
		_ignore_signal = false
	_set_influence(0.02)
	var push := dir.normalized() + Vector3.UP * 0.15
	humanoid.ragdoll.apply_impulse(humanoid.get_bone_global_position("chest"), push, 4.5 * strength)
	humanoid.set_expression("surprise" if strength > 1.2 else "fear", 0.8, 1.5)
	humanoid.play_action("hit", 0.5)
	state_changed.emit(state)


func start_recover() -> void:
	if state == State.RAGDOLL or state == State.STAGGERING:
		_start_recover(0.8)


func _start_recover(duration: float) -> void:
	state = State.RECOVERING
	_phase_time = duration
	_timer = duration
	humanoid.set_expression("pain", 0.6, 1.2)
	state_changed.emit(state)


func _process(delta: float) -> void:
	if humanoid == null:
		return
	match state:
		State.STAGGERING:
			_timer -= delta
			var t := 1.0 - clampf(_timer / _phase_time, 0.0, 1.0)
			_set_influence(lerpf(0.02, _max_influence, t))
			if _timer <= 0.0:
				if _full_ragdoll:
					state = State.RAGDOLL
					_settle = 0.0
				else:
					_start_recover(0.55)
				state_changed.emit(state)
		State.RAGDOLL:
			_settle += delta
			if auto_recover and (_settle > 2.4 or (_settle > 0.8 and humanoid.ragdoll.is_settled())):
				start_recover()
		State.RECOVERING:
			_timer -= delta
			var t := 1.0 - clampf(_timer / _phase_time, 0.0, 1.0)
			_set_influence(lerpf(_max_influence, 0.0, t))
			if _timer <= 0.0:
				_finish_recover()


func _finish_recover() -> void:
	_set_influence(0.0)
	humanoid.ragdoll.recover()
	state = State.ANIMATED
	humanoid.set_locomotion(0.0)
	humanoid.set_expression("pain", 0.4, 0.8)
	state_changed.emit(state)


func _set_influence(v: float) -> void:
	influence = clampf(v, 0.0, 1.0)
	if humanoid and humanoid.ragdoll and humanoid.ragdoll.simulator:
		humanoid.ragdoll.simulator.set("influence", influence)


func _on_ragdoll_changed(active: bool) -> void:
	if _ignore_signal:
		return
	if active and state == State.ANIMATED:
		state = State.RAGDOLL
		_settle = 0.0
		_set_influence(1.0)
	elif not active and state != State.ANIMATED:
		state = State.ANIMATED
		_set_influence(0.0)


func state_name() -> String:
	return ["ANIMATED", "STAGGERING", "RAGDOLL", "RECOVERING"][state]
