extends Control
## Tela de personalização 3D do personagem: prévia com rotação/zoom, escolha de
## roupas por categoria, cores por grupo e salvamento no SaveManager.
## As mudanças aparecem na hora na prévia; "Salvar" persiste e atualiza o jogador.

const ROTULOS_COR := {
	"pele": "Pele",
	"cabelo": "Cabelo",
	"superior": "Parte superior",
	"inferior": "Parte inferior",
	"calcado": "Calçados",
	"extra": "Acessórios",
}

@onready var _preview: PreviaPersonagem = $Centro/Painel/Margem/Box/Conteudo/Preview
@onready var _categoria: OptionButton = $Centro/Painel/Margem/Box/Conteudo/Lado/Categoria
@onready var _itens: ItemList = $Centro/Painel/Margem/Box/Conteudo/Lado/Itens
@onready var _cores: GridContainer = $Centro/Painel/Margem/Box/Conteudo/Lado/Cores
@onready var _status: Label = $Centro/Painel/Margem/Box/Status

var _traje: GerenciadorTraje
var _seletores := {}
var _categoria_atual := "camiseta"


func _ready() -> void:
	_traje = GerenciadorTraje.new()
	_traje.name = "Traje"
	add_child(_traje)
	_traje.setup(_preview.humanoide)
	_traje.carregar_do_save()

	_preencher_categorias()
	_criar_seletores_cor()

	_itens.item_selected.connect(_ao_escolher_item)
	$Centro/Painel/Margem/Box/Botoes/Salvar.pressed.connect(salvar)
	$Centro/Painel/Margem/Box/Botoes/Voltar.pressed.connect(voltar)


func obter_traje() -> GerenciadorTraje:
	return _traje


# --- Categorias e itens -----------------------------------------------------

func _preencher_categorias() -> void:
	for c in CatalogoRoupas.CATEGORIAS:
		_categoria.add_item(String(c["rotulo"]))
		_categoria.set_item_metadata(_categoria.item_count - 1, String(c["id"]))
	_categoria.item_selected.connect(_ao_escolher_categoria)
	_categoria.select(0)
	_ao_escolher_categoria(0)


func selecionar_categoria(id: String) -> void:
	for i in _categoria.item_count:
		if String(_categoria.get_item_metadata(i)) == id:
			_categoria.select(i)
			_ao_escolher_categoria(i)
			return


func _ao_escolher_categoria(indice: int) -> void:
	_categoria_atual = String(_categoria.get_item_metadata(indice))
	_atualizar_lista()


func _atualizar_lista() -> void:
	_itens.clear()
	_itens.add_item("Nenhum")
	_itens.set_item_metadata(0, "")
	for id in CatalogoRoupas.ids_da_categoria(_categoria_atual):
		_itens.add_item(String(CatalogoRoupas.peca(id).get("nome", id)))
		_itens.set_item_metadata(_itens.item_count - 1, id)
	var atual := _traje.item_equipado(_categoria_atual)
	if atual != "":
		for i in _itens.item_count:
			if String(_itens.get_item_metadata(i)) == atual:
				_itens.select(i)
				_itens.ensure_current_is_visible()
				break


func _ao_escolher_item(indice: int) -> void:
	equipar_item(String(_itens.get_item_metadata(indice)))


## Equipa uma peça pelo id (vazio = nenhum). Muda para a categoria da peça.
func equipar_item(id: String) -> void:
	var cat := _categoria_atual
	if id != "":
		cat = String(CatalogoRoupas.peca(id).get("categoria", _categoria_atual))
	_traje.equipar(cat, id)
	if cat != _categoria_atual:
		selecionar_categoria(cat)
	else:
		_atualizar_lista()
	var nome := "Nenhum"
	if id != "":
		nome = String(CatalogoRoupas.peca(id).get("nome", id))
	_status.text = "Prévia: %s" % nome


# --- Cores -------------------------------------------------------------------

func _criar_seletores_cor() -> void:
	for grupo in ROTULOS_COR:
		var rotulo := Label.new()
		rotulo.text = String(ROTULOS_COR[grupo])
		_cores.add_child(rotulo)
		var seletor := ColorPickerButton.new()
		seletor.custom_minimum_size = Vector2(170, 30)
		seletor.color = _traje.cor(grupo)
		seletor.color_changed.connect(_ao_mudar_cor.bind(grupo))
		_cores.add_child(seletor)
		_seletores[grupo] = seletor


func _ao_mudar_cor(cor: Color, grupo: String) -> void:
	definir_cor(grupo, cor)


func definir_cor(grupo: String, cor: Color) -> void:
	if _seletores.has(grupo):
		(_seletores[grupo] as ColorPickerButton).color = cor
	_traje.definir_cor(grupo, cor)


# --- Ações -------------------------------------------------------------------

func salvar() -> void:
	_traje.salvar()
	var jogador := get_tree().get_first_node_in_group("player")
	if jogador != null and jogador.has_method("aplicar_cores"):
		jogador.aplicar_cores()
	_status.text = "Traje salvo!"
	var tw := create_tween()
	tw.tween_property(_status, "modulate:a", 0.35, 0.15)
	tw.tween_property(_status, "modulate:a", 1.0, 0.35)


func voltar() -> void:
	UIManager.fechar()
