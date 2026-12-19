class_name CicloDiaNoite
extends Node
## Ciclo dia/noite universal (ETAPA 8): hora do dia, posição do sol e da lua,
## sombras, iluminação artificial (postes, veículos) à noite e transição suave.
## A hora avança com o tempo (0..24) e pode ser definida manualmente.

signal mudou_periodo(noite: bool)

var sol: DirectionalLight3D = null
var lua: DirectionalLight3D = null
var ambiente: Environment = null
var luzes_publicas: Array = []

## Hora do dia (0..24).
var hora := 10.0
## Horas por segundo real.
var velocidade := 0.5
var pausado := false
## Elevação do sol (-1 noite .. 1 meio-dia), consulta de teste.
var elevacao := 0.0
## É noite?
var noite := false
## Fator de luz aplicado pelo clima (1 = limpo).
var fator_clima := 1.0


func configurar(sol_ref: DirectionalLight3D, ambiente_ref: Environment, luzes_ref := [], lua_ref: DirectionalLight3D = null) -> void:
	sol = sol_ref
	ambiente = ambiente_ref
	luzes_publicas = luzes_ref
	lua = lua_ref
	_aplicar()


## Substitui a lista de luzes que acendem à noite (postes, veículos...).
func registrar_luzes(lista: Array) -> void:
	luzes_publicas = lista
	_aplicar()


func _process(delta: float) -> void:
	if pausado:
		return
	hora = fposmod(hora + delta * velocidade, 24.0)
	_aplicar()


## Define a hora manualmente (teste) e aplica.
func definir_hora(nova: float) -> void:
	hora = fposmod(nova, 24.0)
	_aplicar()


## Avança no tempo do jogo (horas), útil em testes.
func avancar(horas: float) -> void:
	definir_hora(hora + horas)


func eh_dia() -> bool:
	return elevacao > 0.05


func hora_formatada() -> String:
	return "%02d:%02d" % [int(hora), int(fposmod(hora, 1.0) * 60.0)]


func _aplicar() -> void:
	if hora >= 6.0 and hora <= 18.0:
		elevacao = sin((hora - 6.0) / 12.0 * PI)
	else:
		elevacao = -0.6
	if sol != null:
		sol.rotation_degrees = Vector3(-clampf(elevacao, 0.0, 1.0) * 80.0 - 5.0, hora / 24.0 * 360.0, 0)
		# Transição suave ao amanhecer/anoitecer.
		sol.light_energy = clampf(elevacao * 1.4, 0.0, 1.2) * fator_clima
		var quente := 1.0 - clampf(elevacao * 2.0, 0.0, 1.0)
		sol.light_color = Color(1.0, 0.95 - quente * 0.25, 0.85 - quente * 0.4)
		sol.shadow_enabled = elevacao > 0.1
	if lua != null:
		lua.rotation_degrees = Vector3(clampf(-elevacao, 0.0, 1.0) * 60.0 - 10.0, hora / 24.0 * 360.0 + 180.0, 0)
		lua.light_energy = clampf(-elevacao * 0.35, 0.0, 0.35)
	if ambiente != null:
		ambiente.ambient_light_energy = clampf(0.18 + maxf(elevacao, 0.0) * 0.65, 0.15, 0.85)
		var noite_cor := Color(0.03, 0.03, 0.06)
		var dia_cor := Color(0.55, 0.62, 0.75)
		ambiente.background_color = noite_cor.lerp(dia_cor, clampf(elevacao, 0.0, 1.0))
		ambiente.ambient_light_color = Color(0.5, 0.52, 0.6).lerp(Color(0.75, 0.72, 0.68), clampf(elevacao, 0.0, 1.0))
	var agora_noite := elevacao < 0.05
	for luz in luzes_publicas:
		if luz is Light3D and is_instance_valid(luz):
			(luz as Light3D).visible = agora_noite
	if agora_noite != noite:
		noite = agora_noite
		mudou_periodo.emit(noite)
