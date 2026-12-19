extends Node3D
## Teste automatizado (headless) da ETAPA 2 - PERSONAGENS.
## Verifica esqueleto, rosto, dedos, roupas modulares (todas as peças de todas
## as categorias), cobertura do corpo, conflitos de categoria, animações com
## AnimationTree e a tela de personalização 3D.
##
## Rode com:
##   godot --headless --path . res://scenes/tests/test_personagens.tscn

const CENA_PAINEL := "res://scenes/ui/customization_panel.tscn"

var _falhas := 0
var _save_antes: Dictionary = {}


func _ready() -> void:
	print("[TESTE] início da ETAPA 2")
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null:
		_save_antes = (sm.dados as Dictionary).duplicate(true)
	await get_tree().process_frame
	await _testar_humanoide()
	await _testar_roupas()
	await _testar_animacoes()
	await _testar_painel()
	if sm != null:
		sm.dados = _save_antes
		sm.salvar()
	print("[TESTE] FIM - falhas: %d" % _falhas)
	get_tree().quit(1 if _falhas > 0 else 0)


func _verificar(condicao: bool, descricao: String) -> void:
	if condicao:
		print("[TESTE] OK    - " + descricao)
	else:
		_falhas += 1
		printerr("[TESTE] FALHOU - " + descricao)


# --- 1/2: esqueleto, rosto, dedos ------------------------------------------

func _testar_humanoide() -> void:
	var h := Humanoide.new()
	add_child(h)
	await get_tree().process_frame
	_verificar(h.esqueleto != null, "Skeleton3D criado")
	if h.esqueleto == null:
		h.queue_free()
		return
	var qtd := h.esqueleto.get_bone_count()
	_verificar(qtd >= 60, "esqueleto com %d ossos (esperado >= 60)" % qtd)
	for osso in ["root", "hips", "spine", "chest", "neck", "head", "jaw", "eye_l", "eye_r",
			"brow_l", "lip_upper", "shoulder_l", "upper_arm_l", "forearm_l", "hand_l",
			"index_01_l", "middle_03_l", "thumb_02_r", "thigh_l", "shin_l", "foot_l", "toe_l"]:
		_verificar(h.esqueleto.find_bone(osso) >= 0, "osso presente: " + osso)
	_verificar(h.obter_anexo("head") != null, "anexo da cabeça")
	_verificar(h.obter_anexo("hand_l") != null, "anexo da mão esquerda")
	var rosto := h.obter_anexo("head")
	if rosto != null:
		_verificar(rosto.get_child_count() >= 8, "rosto com %d partes (olhos, nariz, boca, orelhas...)" % rosto.get_child_count())
	# Regiões do corpo registradas.
	var regioes_ok := true
	for r in ["torso", "hips", "thigh_l", "shin_r", "hands", "dedos", "feet"]:
		if not h._regioes.has(r):
			regioes_ok = false
	_verificar(regioes_ok, "regiões do corpo registradas")
	_verificar(h.posicao_mundo_osso("head").y > 1.5, "cabeça na altura humana (y=%.2f)" % h.posicao_mundo_osso("head").y)
	h.queue_free()
	await get_tree().process_frame


# --- 3: roupas modulares -----------------------------------------------------

func _testar_roupas() -> void:
	var h := Humanoide.new()
	add_child(h)
	await get_tree().process_frame
	var g := GerenciadorTraje.new()
	add_child(g)
	g.setup(h)
	await get_tree().process_frame
	_verificar(CatalogoRoupas.CATEGORIAS.size() == 10, "10 categorias de roupas")

	var total_pecas := 0
	for c in CatalogoRoupas.CATEGORIAS:
		var cat := String(c["id"])
		var ids := CatalogoRoupas.ids_da_categoria(cat)
		_verificar(ids.size() >= 2, "categoria %s tem %d peças (>= 2)" % [cat, ids.size()])
		for id in ids:
			total_pecas += 1
			g.equipar(cat, id)
			await get_tree().process_frame
			_verificar(g.pecas_em(cat) > 0, "equipou %s" % id)
		g.equipar(cat, "")
		await get_tree().process_frame
		_verificar(g.pecas_em(cat) == 0, "removeu tudo de %s" % cat)
	_verificar(total_pecas >= 20, "catálogo com %d peças" % total_pecas)

	# Conflito: camiseta, moletom e jaqueta disputam o mesmo espaço.
	g.equipar("camiseta", "camiseta_basica")
	g.equipar("moletom", "moletom_capuz")
	_verificar(g.item_equipado("camiseta") == "", "conflito desequipa a camiseta")
	_verificar(g.item_equipado("moletom") == "moletom_capuz", "moletom fica equipado")
	g.equipar("jaqueta", "jaqueta_couro")
	_verificar(g.item_equipado("moletom") == "", "jaqueta desequipa o moletom")

	# Cobertura do corpo (sem interseção de pele com roupa).
	g.equipar("jaqueta", "")
	g.equipar("calca", "calca_jeans")
	_verificar(not h.regiao_visivel("thigh_l"), "coxa escondida pela calça")
	_verificar(h.regiao_visivel("hands"), "mãos visíveis sem luva")
	g.equipar("luvas", "luvas_taticas")
	_verificar(not h.regiao_visivel("hands"), "mão escondida pela luva")
	_verificar(not h.regiao_visivel("dedos"), "dedos escondidos pela luva tática")
	g.equipar("luvas", "")
	_verificar(h.regiao_visivel("dedos"), "dedos voltam ao remover a luva")
	g.equipar("calca", "")
	_verificar(h.regiao_visivel("thigh_l"), "coxa volta ao remover a calça")

	# Cores: trocar a cor do grupo reconstrói a peça sem erro.
	g.equipar("cabelo", "cabelo_curto")
	g.definir_cor("cabelo", Color(0.9, 0.2, 0.1))
	_verificar(g.cor("cabelo").is_equal_approx(Color(0.9, 0.2, 0.1)), "cor do cabelo aplicada")
	g.definir_cor("pele", Color(0.5, 0.35, 0.25))
	_verificar(h._material("pele").albedo_color.is_equal_approx(Color(0.5, 0.35, 0.25)), "cor da pele aplicada")

	h.queue_free()
	g.queue_free()
	await get_tree().process_frame


# --- 4/5: animações ----------------------------------------------------------

func _testar_animacoes() -> void:
	var h := Humanoide.new()
	add_child(h)
	await get_tree().process_frame
	for nome in ["idle", "andar", "correr", "pular", "cair", "levantar", "agachar"]:
		_verificar(h.animador.has_animation(nome), "clipe de animação: " + nome)
	_verificar(h.obter_playback() != null, "playback da máquina de estados")
	for estado in ["andar", "correr", "pular", "cair", "levantar", "agachar", "idle"]:
		h.definir_estado(estado)
		await get_tree().create_timer(0.4).timeout
		var atual := h.estado_atual()
		_verificar(atual == estado, "estado %s (atual: %s)" % [estado, atual])

	var idx := h.esqueleto.find_bone("thigh_l")
	h.definir_estado("idle")
	await get_tree().create_timer(0.35).timeout
	var q_idle := h.esqueleto.get_bone_pose_rotation(idx)
	h.definir_estado("andar")
	await get_tree().create_timer(0.5).timeout
	var q_andar := h.esqueleto.get_bone_pose_rotation(idx)
	_verificar(not q_idle.is_equal_approx(q_andar), "a pose da coxa muda de idle para andar")

	# Locomoção automática.
	h.definir_locomocao(0.0, true, 0.0, false)
	await get_tree().create_timer(0.4).timeout
	_verificar(h.estado_atual() == "idle", "locomoção parada = idle")
	h.definir_locomocao(7.0, true, 0.0, false)
	await get_tree().create_timer(0.4).timeout
	_verificar(h.estado_atual() == "correr", "locomoção rápida = correr")
	h.definir_locomocao(2.0, true, 0.0, false)
	await get_tree().create_timer(0.4).timeout
	_verificar(h.estado_atual() == "andar", "locomoção média = andar")
	h.queue_free()
	await get_tree().process_frame


# --- 6: tela de personalização 3D -------------------------------------------

func _testar_painel() -> void:
	var cena := load(CENA_PAINEL) as PackedScene
	_verificar(cena != null, "cena de personalização carrega")
	if cena == null:
		return
	var painel := cena.instantiate()
	add_child(painel)
	await get_tree().process_frame
	await get_tree().process_frame
	_verificar(painel._preview != null, "prévia 3D presente")
	_verificar(painel._preview.humanoide != null, "prévia 3D com humanoide")
	if painel._preview.humanoide == null:
		painel.queue_free()
		return
	var traje: GerenciadorTraje = painel.obter_traje()
	_verificar(traje != null, "gerenciador de traje do painel")
	painel.selecionar_categoria("moletom")
	painel.equipar_item("moletom_capuz")
	await get_tree().process_frame
	_verificar(traje.item_equipado("moletom") == "moletom_capuz", "painel equipa moletom")
	painel.definir_cor("superior", Color(0.9, 0.1, 0.1))
	_verificar(traje.cor("superior").is_equal_approx(Color(0.9, 0.1, 0.1)), "painel muda a cor superior")
	painel.salvar()
	await get_tree().process_frame
	var sm := get_node_or_null("/root/SaveManager")
	_verificar(sm != null, "SaveManager disponível")
	if sm != null:
		var cores: Dictionary = sm.dados.get("cores", {})
		_verificar(String(cores.get("superior", "")) == Color(0.9, 0.1, 0.1).to_html(false), "cor salva no SaveManager")
		var roupas: Dictionary = sm.dados.get("roupas", {})
		_verificar(String(roupas.get("moletom", "")) == "moletom_capuz", "roupa salva no SaveManager")
	painel.queue_free()
	await get_tree().process_frame

	# Integração real: abrir pelo UIManager (como no menu principal).
	UIManager.abrir("personalizacao")
	await get_tree().process_frame
	await get_tree().process_frame
	_verificar(UIManager.tem_overlay(), "UIManager abre a personalização")
	var camada := UIManager.get_node_or_null("CamadaUI")
	_verificar(camada != null and camada.get_child_count() > 0, "overlay presente na camada de UI")
	UIManager.fechar()
	await get_tree().process_frame
	_verificar(not UIManager.tem_overlay(), "UIManager fecha a personalização")
