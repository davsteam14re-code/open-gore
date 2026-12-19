class_name GerenciadorTraje
extends Node
## Equipa as roupas modulares no Humanoide, aplica as cores e persiste tudo no
## SaveManager. Também esconde as regiões de pele cobertas por cada peça, para
## as roupas nunca intersectarem o corpo.
##
## Funciona sem autoload: se o SaveManager não existir na árvore, usa os
## valores padrão (útil em testes isolados).

signal traje_mudou

const CORES_PADRAO := {
	"pele": Color("c98e6b"),
	"cabelo": Color("3a2a1d"),
	"superior": Color("2f7d4f"),
	"inferior": Color("2b3d5c"),
	"calcado": Color("23242a"),
	"extra": Color("202024"),
}

const TRAJE_PADRAO := {
	"camiseta": "camiseta_basica",
	"calca": "calca_jeans",
	"calcado": "tenis",
	"cabelo": "cabelo_curto",
}

var humanoide: Humanoide
var equipado: Dictionary = {}
var cores: Dictionary = {}

var _suportes: Dictionary = {}
var _grupos_fixados: Dictionary = {}


func setup(h: Humanoide) -> void:
	humanoide = h
	_grupos_fixados.clear()
	cores = CORES_PADRAO.duplicate()
	equipado = TRAJE_PADRAO.duplicate()
	aplicar_tudo()


# --- Persistência ---------------------------------------------------------

func _save_manager() -> Node:
	return get_node_or_null("/root/SaveManager")


func carregar_do_save() -> void:
	var sm := _save_manager()
	if sm != null:
		carregar_dados(sm.dados)
	aplicar_tudo()


func carregar_dados(dados: Dictionary) -> void:
	var salvas: Dictionary = dados.get("cores", {})
	for grupo in CORES_PADRAO:
		cores[grupo] = CORES_PADRAO[grupo]
		var txt := String(salvas.get(grupo, ""))
		# Compatibilidade com as chaves antigas (camisa/calca).
		if txt.is_empty() and grupo == "superior":
			txt = String(salvas.get("camisa", ""))
		if txt.is_empty() and grupo == "inferior":
			txt = String(salvas.get("calca", ""))
		if not txt.is_empty():
			cores[grupo] = Color.from_string(txt, CORES_PADRAO[grupo])
			_grupos_fixados[grupo] = true
	equipado = TRAJE_PADRAO.duplicate()
	var roupas: Dictionary = dados.get("roupas", {})
	for cat in roupas:
		var id := String(roupas[cat])
		if id == "" or CatalogoRoupas.peca(id).get("categoria", "") == cat:
			equipado[String(cat)] = id


func salvar() -> void:
	var sm := _save_manager()
	if sm == null:
		return
	var cores_txt := {}
	for grupo in cores:
		cores_txt[grupo] = (cores[grupo] as Color).to_html(false)
	# Mantém as chaves antigas atualizadas.
	cores_txt["camisa"] = (cores["superior"] as Color).to_html(false)
	cores_txt["calca"] = (cores["inferior"] as Color).to_html(false)
	sm.dados["cores"] = cores_txt
	sm.dados["roupas"] = equipado.duplicate()
	sm.salvar()


# --- Equipar --------------------------------------------------------------

func item_equipado(categoria: String) -> String:
	return String(equipado.get(categoria, ""))


## Quantidade de nós de malha presos ao corpo para a categoria (0 = nada equipado).
func pecas_em(categoria: String) -> int:
	var lista: Array = _suportes.get(categoria, [])
	var n := 0
	for no in lista:
		if is_instance_valid(no):
			n += 1
	return n


func cor(grupo: String) -> Color:
	return cores.get(grupo, Color.WHITE)


## Equipa (ou remove, com id vazio) uma peça. Categorias do mesmo grupo de
## conflito (ex.: camiseta/moletom/jaqueta) são desequipadas automaticamente.
func equipar(categoria: String, id: String) -> void:
	var grupo := CatalogoRoupas.grupo_conflito(categoria)
	var afetadas := [categoria]
	for cat in equipado.keys():
		if cat != categoria and CatalogoRoupas.grupo_conflito(cat) == grupo and String(equipado[cat]) != "":
			equipado[cat] = ""
			afetadas.append(cat)
	equipado[categoria] = id
	# Enquanto o usuário não escolheu a cor do grupo, usa a cor natural da peça.
	if id != "":
		var p := CatalogoRoupas.peca(id)
		var grupo_cor := String(p.get("grupo_cor", ""))
		if grupo_cor != "" and not _grupos_fixados.has(grupo_cor):
			var cor_item := Color.from_string(String(p.get("cor", "")), cores.get(grupo_cor, Color.GRAY))
			cores[grupo_cor] = cor_item
			if grupo_cor == "pele":
				humanoide.definir_cor_pele(cor_item)
			elif grupo_cor == "cabelo":
				humanoide.definir_cor_cabelo(cor_item)
			for cat in equipado:
				var outro := String(equipado[cat])
				if outro != "" and String(CatalogoRoupas.peca(outro).get("grupo_cor", "")) == grupo_cor and not afetadas.has(cat):
					afetadas.append(cat)
	for cat in afetadas:
		_reconstruir(cat)
	_atualizar_cobertura()
	traje_mudou.emit()


func definir_cor(grupo: String, nova: Color) -> void:
	cores[grupo] = nova
	_grupos_fixados[grupo] = true
	if grupo == "pele":
		humanoide.definir_cor_pele(nova)
	elif grupo == "cabelo":
		humanoide.definir_cor_cabelo(nova)
	for cat in equipado:
		var id := String(equipado[cat])
		if id != "" and String(CatalogoRoupas.peca(id).get("grupo_cor", "")) == grupo:
			_reconstruir(cat)
	traje_mudou.emit()


## Reaplica cores + todas as peças do zero (após carregar dados).
func aplicar_tudo() -> void:
	if humanoide == null:
		return
	humanoide.definir_cor_pele(cores["pele"])
	humanoide.definir_cor_cabelo(cores["cabelo"])
	for c in CatalogoRoupas.CATEGORIAS:
		_reconstruir(c["id"])
	_atualizar_cobertura()
	traje_mudou.emit()


# --- Interno ---------------------------------------------------------------

func _cor_da_peca(id: String) -> Color:
	var p := CatalogoRoupas.peca(id)
	if p.is_empty():
		return Color.WHITE
	var grupo := String(p.get("grupo_cor", "extra"))
	if cores.has(grupo):
		return cores[grupo]
	return Color.from_string(String(p.get("cor", "#8a8a90")), Color.GRAY)


func _reconstruir(categoria: String) -> void:
	for no in _suportes.get(categoria, []):
		if is_instance_valid(no):
			if no.get_parent() != null:
				no.get_parent().remove_child(no)
			no.queue_free()
	_suportes[categoria] = []
	var id := item_equipado(categoria)
	if id == "" or humanoide == null:
		return
	_suportes[categoria] = CatalogoRoupas.construir(humanoide, id, _cor_da_peca(id))


func _atualizar_cobertura() -> void:
	if humanoide == null:
		return
	var cobertas := {}
	for cat in equipado:
		var id := String(equipado[cat])
		if id == "":
			continue
		for regiao in CatalogoRoupas.peca(id).get("cobre", []):
			cobertas[String(regiao)] = true
	for regiao in Humanoide.REGIOES:
		humanoide.definir_regiao_visivel(regiao, not cobertas.has(regiao))
