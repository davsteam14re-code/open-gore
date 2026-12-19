class_name PerformanceManager
extends Node
## Aplica a EffectsConfiguration do perfil gráfico atual aos subsistemas do
## ULTRA GORE SYSTEM e calcula o fator de LOD por distância. Também coleta
## métricas para o painel de diagnóstico.

var config: EffectsConfiguration
var sistemas: Array = []
var aplicacoes := 0


func _ready() -> void:
	SettingsManager.configuracoes_mudaram.connect(reaplicar)
	reaplicar()


func registrar(no: Node) -> void:
	if no != null and not sistemas.has(no):
		sistemas.append(no)


func reaplicar() -> void:
	config = EffectsConfiguration.para_perfil(SettingsManager.graficos)
	aplicacoes += 1
	for no in sistemas:
		if is_instance_valid(no) and no.has_method("aplicar_configuracao"):
			no.aplicar_configuracao(config)


## Fator de LOD (1 perto .. 0 longe) para uma posição.
func fator_lod(posicao: Vector3, referencia: Node3D) -> float:
	if referencia == null or config == null:
		return 1.0
	return config.fator_distancia(posicao.distance_to(referencia.global_position))


func resumo() -> String:
	return config.resumo() if config != null else "sem configuração"
