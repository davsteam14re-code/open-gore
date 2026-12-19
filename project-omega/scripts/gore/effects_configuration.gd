class_name EffectsConfiguration
extends RefCounted
## Configuração única do ULTRA GORE SYSTEM por perfil gráfico (LOW/MEDIUM/HIGH/
## ULTRA): limites de partículas, manchas, detritos, distância de efeitos e
## multiplicador de sangue. ULTRA usa os melhores efeitos; LOW continua jogável.

const PERFIS := {
	"baixo": {"max_particulas": 24, "max_decalques": 24, "max_destritos": 3, "distancia": 12.0, "sangue": 0.5, "sangue_escala": 0.6, "qualidade": 0},
	"medio": {"max_particulas": 60, "max_decalques": 48, "max_destritos": 6, "distancia": 20.0, "sangue": 0.75, "sangue_escala": 0.85, "qualidade": 1},
	"alto": {"max_particulas": 100, "max_decalques": 80, "max_destritos": 10, "distancia": 28.0, "sangue": 1.0, "sangue_escala": 1.0, "qualidade": 2},
	"ultra": {"max_particulas": 160, "max_decalques": 128, "max_destritos": 16, "distancia": 36.0, "sangue": 1.25, "sangue_escala": 1.15, "qualidade": 3},
}

const PERFIL_PADRAO := "medio"

var perfil := PERFIL_PADRAO
var max_particulas := 60
var max_decalques := 48
var max_destritos := 6
var distancia := 20.0
var sangue := 0.75
var sangue_escala := 0.85
var qualidade := 1


static func para_perfil(nome: String) -> EffectsConfiguration:
	var cfg := EffectsConfiguration.new()
	cfg.aplicar(nome)
	return cfg


func aplicar(nome: String) -> void:
	var dados: Dictionary = PERFIS.get(nome, PERFIS[PERFIL_PADRAO])
	perfil = nome
	max_particulas = int(dados["max_particulas"])
	max_decalques = int(dados["max_decalques"])
	max_destritos = int(dados["max_destritos"])
	distancia = float(dados["distancia"])
	sangue = float(dados["sangue"])
	sangue_escala = float(dados["sangue_escala"])
	qualidade = int(dados["qualidade"])


## Fator de LOD: 1 perto, caindo até 0 na distância máxima (efeitos leves longe).
func fator_distancia(dist: float) -> float:
	if dist <= distancia * 0.4:
		return 1.0
	if dist >= distancia:
		return 0.0
	return 1.0 - (dist - distancia * 0.4) / (distancia * 0.6)


func resumo() -> String:
	return "%s: partículas<=%d manchas<=%d detritos<=%d distância=%.0f sangue=%.2f" % [
		perfil, max_particulas, max_decalques, max_destritos, distancia, sangue]
