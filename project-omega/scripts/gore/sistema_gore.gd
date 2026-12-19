class_name SistemaGore
extends Node3D
## Coordenador do ULTRA GORE SYSTEM: instancia e liga os módulos (ImpactSystem,
## BloodVisualSystem, ParticleManager, DecalManager, AudioImpactManager,
## PerformanceManager) numa única API de cena.
##
##   gore.impacto(ponto, normal, corpo, intensidade)
##   gore.sangue_em(ponto, normal, corpo, intensidade)

var config: EffectsConfiguration
var desempenho: PerformanceManager
var particulas: ParticleManager
var decalques: DecalManager
var sangue: BloodVisualSystem
var impactos: ImpactSystem
var audio: AudioImpactManager
var alvo: Node3D


func _ready() -> void:
	add_to_group("sistema_gore")
	particulas = ParticleManager.new()
	particulas.name = "Particulas"
	add_child(particulas)
	decalques = DecalManager.new()
	decalques.name = "Decalques"
	add_child(decalques)
	audio = AudioImpactManager.new()
	audio.name = "AudioImpactos"
	add_child(audio)
	sangue = BloodVisualSystem.new()
	sangue.name = "Sangue"
	add_child(sangue)
	impactos = ImpactSystem.new()
	impactos.name = "Impactos"
	add_child(impactos)
	desempenho = PerformanceManager.new()
	desempenho.name = "Desempenho"
	add_child(desempenho)
	sangue.configurar(particulas, decalques)
	impactos.configurar(alvo, particulas, decalques, audio, desempenho.config)
	for no in [self, particulas, decalques, sangue, impactos]:
		desempenho.registrar(no)
	desempenho.reaplicar()


## Alvo de referência (jogador) para o LOD dos efeitos.
func configurar_alvo(no: Node3D) -> void:
	alvo = no
	if particulas != null:
		particulas.alvo = no
	if impactos != null:
		impactos.alvo = no


func aplicar_configuracao(cfg: EffectsConfiguration) -> void:
	config = cfg
	if particulas != null:
		particulas.aplicar_configuracao(cfg)
	if decalques != null:
		decalques.configurar(cfg)
	if sangue != null:
		sangue.aplicar_configuracao(cfg)
	if impactos != null:
		impactos.aplicar_configuracao(cfg)


## Impacto completo: por superfície, com sangue quando atinge carne.
func impacto(ponto: Vector3, normal: Vector3, corpo: Object = null, intensidade := 1.0) -> Dictionary:
	if impactos == null:
		return {}
	var resultado := impactos.impacto(ponto, normal, corpo, intensidade)
	if resultado.is_empty():
		return resultado
	if int(resultado.get("superficie", -1)) == SurfaceDetection.Superficie.CARNE:
		sangue.acertar(ponto, normal, corpo, intensidade)
	return resultado


func sangue_em(ponto: Vector3, normal: Vector3, corpo: Node = null, intensidade := 1.0) -> void:
	if sangue != null:
		sangue.acertar(ponto, normal, corpo, intensidade)


func metricas() -> Dictionary:
	return {
		"perfil": config.perfil if config != null else "",
		"particulas_ativas": particulas.ativas() if particulas != null else 0,
		"particulas_emitidas": particulas.emitidas if particulas != null else 0,
		"particulas_ignoradas": particulas.ignoradas if particulas != null else 0,
		"manchas_ativas": decalques.ativas() if decalques != null else 0,
		"manchas_criadas": decalques.total_criadas if decalques != null else 0,
		"detritos_ativos": impactos.detritos_ativos if impactos != null else 0,
		"impactos": impactos.impactos if impactos != null else 0,
		"sons": audio.tocados if audio != null else 0,
		"sons_ignorados": audio.ignorados if audio != null else 0,
		"acertos": sangue.total_acertos if sangue != null else 0,
	}


## Procura o SistemaGore da cena atual (para integrações opcionais).
static func da_arvore(no: Node) -> SistemaGore:
	if no == null or not no.is_inside_tree():
		return null
	var encontrado := no.get_tree().get_first_node_in_group("sistema_gore")
	return encontrado as SistemaGore
