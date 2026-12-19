class_name NpcLod
extends RefCounted
## LOD de IA e física por distância do jogador:
##   nível 0 (perto, < 12 m): IA todo frame, física/animação completas;
##   nível 1 (médio, < 32 m): IA a cada 6 frames, física desligada;
##   nível 2 (longe): IA congelada, animação pausada.

const DISTANCIA_PERTO := 12.0
const DISTANCIA_MEDIO := 32.0

var nivel := 0
var distancia := INF


func atualizar(dist: float) -> void:
	distancia = dist
	if dist < DISTANCIA_PERTO:
		nivel = 0
	elif dist < DISTANCIA_MEDIO:
		nivel = 1
	else:
		nivel = 2


## Frames entre atualizações de IA (1 = todo frame).
func intervalo_ia() -> int:
	return [1, 6, 24][nivel]


func ia_ativa() -> bool:
	return nivel < 2


func fisica_ativa() -> bool:
	return nivel == 0


func animacao_ativa() -> bool:
	return nivel < 2


func nome_nivel() -> String:
	return ["perto", "medio", "longe"][nivel]
