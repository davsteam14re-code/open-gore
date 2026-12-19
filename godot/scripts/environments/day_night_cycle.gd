class_name DayNightCycle
extends Node
## Ciclo dia/noite: sol direcional, ceu procedural, luzes de rua e janelas acesas.
## T avanca 2 horas. Dia completo em ~5 minutos por padrao.

var sun: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var street_lights: Array = []
var interior_lights: Array = []
var window_materials: Array = []

var time_of_day := 16.0
var day_length := 300.0
var _street_base: Dictionary = {}
var _interior_base: Dictionary = {}


func setup(e: Environment, sky: ProceduralSkyMaterial, s: DirectionalLight3D, lights: Array, windows: Array, interiors: Array) -> void:
	env = e
	sky_mat = sky
	sun = s
	street_lights = lights
	window_materials = windows
	interior_lights = interiors
	for l in street_lights:
		if is_instance_valid(l):
			_street_base[l] = l.light_energy
	for l in interior_lights:
		if is_instance_valid(l):
			_interior_base[l] = l.light_energy
	_apply()


func _process(delta: float) -> void:
	time_of_day = fmod(time_of_day + delta * 24.0 / day_length, 24.0)
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_T:
		time_of_day = fmod(time_of_day + 2.0, 24.0)
		_apply()


func _apply() -> void:
	if sun == null:
		return
	var angle := (time_of_day - 6.0) / 24.0 * TAU
	var elevation := sin(angle) * 65.0
	sun.rotation_degrees = Vector3(elevation, time_of_day * 15.0, 0.0)
	var day := smoothstep(-8.0, 18.0, elevation)
	var dusk := clampf(1.0 - absf(elevation) / 16.0, 0.0, 1.0)
	sun.light_energy = 1.5 * day
	sun.light_color = Color(1.0, 0.55, 0.3).lerp(Color(1.0, 0.96, 0.9), clampf(elevation / 40.0, 0.0, 1.0))
	sun.visible = day > 0.01

	if sky_mat:
		var top := Color("05060f").lerp(Color("2f5f9a"), day)
		var hor := Color("10141e").lerp(Color("9ab8d8"), day)
		top = top.lerp(Color("3a2038"), dusk * 0.6)
		hor = hor.lerp(Color("e0703a"), dusk * 0.75)
		sky_mat.sky_top_color = top
		sky_mat.sky_horizon_color = hor
		sky_mat.ground_bottom_color = Color("0a0a0c")
		sky_mat.ground_horizon_color = hor.darkened(0.35)
	if env:
		env.ambient_light_energy = lerpf(0.16, 0.42, day)
		env.fog_light_color = Color("10141e").lerp(Color("8a96a6"), day)

	var night := 1.0 - smoothstep(-6.0, 6.0, elevation)
	for l in street_lights:
		if is_instance_valid(l):
			l.light_energy = float(_street_base.get(l, 1.0)) * night
	for m in window_materials:
		if m is StandardMaterial3D:
			m.emission_energy_multiplier = 1.7 * night
	for l in interior_lights:
		if is_instance_valid(l):
			l.light_energy = float(_interior_base.get(l, 1.0)) * (0.55 + 0.45 * night)
