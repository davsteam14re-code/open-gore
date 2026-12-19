class_name SurfaceDetection
extends RefCounted
## Detecção de superfície para o ULTRA GORE SYSTEM: classifica o que foi
## atingido (asfalto, metal, madeira, concreto, vidro, terra ou carne) e fornece
## cor, som e estilo de detritos por material.

enum Superficie { ASFALTO, METAL, MADEIRA, CONCRETO, VIDRO, TERRA, CARNE, DESCONHECIDA }

const DADOS := {
	Superficie.ASFALTO: {"nome": "asfalto", "cor": Color(0.2, 0.2, 0.22), "som": "impacto", "faisca": false},
	Superficie.METAL: {"nome": "metal", "cor": Color(0.62, 0.63, 0.66), "som": "metal", "faisca": true},
	Superficie.MADEIRA: {"nome": "madeira", "cor": Color(0.5, 0.34, 0.18), "som": "madeira", "faisca": false},
	Superficie.CONCRETO: {"nome": "concreto", "cor": Color(0.62, 0.62, 0.6), "som": "impacto", "faisca": false},
	Superficie.VIDRO: {"nome": "vidro", "cor": Color(0.7, 0.85, 0.9), "som": "vidro", "faisca": true},
	Superficie.TERRA: {"nome": "terra", "cor": Color(0.32, 0.24, 0.15), "som": "tecido", "faisca": false},
	Superficie.CARNE: {"nome": "carne", "cor": Color(0.5, 0.02, 0.02), "som": "ragdoll", "faisca": false},
	Superficie.DESCONHECIDA: {"nome": "desconhecida", "cor": Color(0.5, 0.5, 0.5), "som": "impacto", "faisca": false},
}


## Classifica um corpo/objeto atingido. Prioriza metadados declarados
## ("superficie"), depois grupos, tipo do nó e nome.
static func classificar(corpo: Object) -> int:
	if corpo == null:
		return Superficie.DESCONHECIDA
	if corpo is Node:
		var no := corpo as Node
		if no.has_meta("superficie"):
			return por_nome(String(no.get_meta("superficie")))
		if no.has_meta("npc"):
			return Superficie.CARNE
		if no is PhysicalBone3D:
			return Superficie.CARNE
		var pai := no.get_parent()
		while pai != null:
			if pai.has_meta("superficie"):
				return por_nome(String(pai.get_meta("superficie")))
			pai = pai.get_parent()
		var nome := String(no.name).to_lower()
		for chave in ["vidro", "janela"]:
			if chave in nome:
				return Superficie.VIDRO
		for chave in ["metal", "barra", "porta"]:
			if chave in nome:
				return Superficie.METAL
		for chave in ["madeira", "mesa", "cadeira", "caixa"]:
			if chave in nome:
				return Superficie.MADEIRA
		for chave in ["terra", "grama", "chao"]:
			if chave in nome:
				return Superficie.TERRA
		for chave in ["parede", "piso", "concreto", "plataforma"]:
			if chave in nome:
				return Superficie.CONCRETO
	return Superficie.DESCONHECIDA


## Converte um nome de superfície em enum (usado por metadados/grupos).
static func por_nome(nome: String) -> int:
	match nome.to_lower():
		"asfalto", "asphalt":
			return Superficie.ASFALTO
		"metal":
			return Superficie.METAL
		"madeira", "wood":
			return Superficie.MADEIRA
		"concreto", "concrete":
			return Superficie.CONCRETO
		"vidro", "glass":
			return Superficie.VIDRO
		"terra", "dirt":
			return Superficie.TERRA
		"carne", "flesh":
			return Superficie.CARNE
	return Superficie.DESCONHECIDA


static func nome(superficie: int) -> String:
	return String((DADOS[superficie] as Dictionary)["nome"])


static func cor(superficie: int) -> Color:
	var dados: Dictionary = DADOS[superficie]
	var valor: Color = dados["cor"]
	return valor


static func som(superficie: int) -> String:
	return String((DADOS[superficie] as Dictionary)["som"])


static func tem_faisca(superficie: int) -> bool:
	return bool((DADOS[superficie] as Dictionary)["faisca"])

