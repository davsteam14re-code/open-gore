class_name Escada
extends Node3D
## Escada de degraus com colisão (cada degrau é uma caixa estática).

var degraus := 0


func construir(quantidade := 10, largura := 1.4, altura_degrau := 0.2, profundidade := 0.28) -> void:
	degraus = quantidade
	for i in quantidade:
		RoomBuilder.caixa_estatica(self, "Degrau%d" % i,
			Vector3(largura, altura_degrau, profundidade),
			Vector3(0, altura_degrau * (i + 0.5), -profundidade * i),
			Color(0.4, 0.4, 0.44))
	# Laterais.
	for lado in [-1.0, 1.0]:
		RoomBuilder.caixa_estatica(self, "Lateral%d" % int(lado),
			Vector3(0.08, 0.12, profundidade * quantidade),
			Vector3(lado * (largura * 0.5 + 0.04), 0.9, -profundidade * (quantidade - 1) * 0.5),
			Color(0.3, 0.3, 0.34))
