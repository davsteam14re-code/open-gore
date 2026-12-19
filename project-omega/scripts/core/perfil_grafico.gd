class_name PerfilGrafico
extends RefCounted
## Aplica um perfil gráfico (Baixo/Médio/Alto/Ultra) à cena em runtime:
## distância de visão das câmeras, sombras das luzes, reflexos do ambiente,
## qualidade dos efeitos visuais e das partículas. Idempotente (pode ser
## reaplicado ao mudar a configuração).


static func aplicar(raiz: Node, perfil: Dictionary) -> Dictionary:
	var stats := {"cameras": 0, "sombras": 0, "efeitos": 0, "particulas": 0}
	if raiz != null:
		_aplicar_em(raiz, perfil, stats)
	return stats


static func _aplicar_em(no: Node, perfil: Dictionary, stats: Dictionary) -> void:
	if no is Camera3D:
		(no as Camera3D).far = float(perfil.get("distancia_visao", 100.0))
		stats["cameras"] += 1
	elif no is DirectionalLight3D:
		(no as DirectionalLight3D).shadow_enabled = bool(perfil.get("sombras", true))
		stats["sombras"] += 1
	elif no is SistemaAmbiente:
		var sistema := no as SistemaAmbiente
		sistema.definir_qualidade(int(perfil.get("efeitos", 1)))
		var env: Environment = sistema.ambiente
		if env != null:
			# SSR só existe no Forward+ (gl_compatibility não suporta).
			if "ssr_enabled" in env and String(ProjectSettings.get_setting("rendering/renderer/rendering_method", "")) == "forward_plus":
				env.ssr_enabled = bool(perfil.get("reflexos", false))
			if "glow_enabled" in env:
				env.glow_enabled = int(perfil.get("efeitos", 1)) > 0
		stats["efeitos"] += 1
	elif no is EfeitosVisuais:
		(no as EfeitosVisuais).qualidade = int(perfil.get("efeitos", 1))
		stats["efeitos"] += 1
	elif no is CPUParticles3D:
		var particulas := no as CPUParticles3D
		if not particulas.has_meta("amount_base"):
			particulas.set_meta("amount_base", particulas.amount)
		particulas.amount = maxi(int(int(particulas.get_meta("amount_base")) * float(perfil.get("particulas", 1.0))), 1)
		stats["particulas"] += 1
	for filho in no.get_children():
		_aplicar_em(filho, perfil, stats)
