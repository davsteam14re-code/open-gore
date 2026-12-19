extends AnimatableBody3D
class_name Porta
## Porta reutilizável (ETAPA 5): comum (dobradiça), dupla, garagem (sobe) e
## portão (corre para o lado), com limites de abertura, colisão, animação, som,
## estado (aberta/fechada/trancada) e interação universal.
##
## As formas de colisão são filhas DIRETAS do corpo (exigência da engine) e são
## reposicionadas junto com os painéis visuais a cada frame.
##
## Compatível com o uso antigo: `aberta`, `alternar()`, `interagir()` e o rótulo
## 3D "[E] Abrir/Fechar" continuam funcionando.

enum Tipo { COMUM, DUPLA, GARAGEM, PORTAO }

const ALTURA := 3.0
const LARGURA := 2.4
const CURSO := 2.7

@export var tipo: Tipo = Tipo.COMUM
## Ângulo máximo da dobradiça (graus).
@export var angulo_max := 95.0

var aberta := false
var trancada := false

var interacao: InteracaoUniversal

var _pivos: Array[Node3D] = []
var _formas: Array[CollisionShape3D] = []
var _larguras: Array[float] = []
var _abertura := 0.0
var _tween: Tween
var _rotulo: Label3D
var _pos_fechada := Vector3.ZERO
var _pos_aberta := Vector3.ZERO
var _jogador: Node3D


func _ready() -> void:
	add_to_group("portas")
	collision_layer = RoomBuilder.CAMADA_MUNDO
	collision_mask = 0
	_pos_fechada = position
	match tipo:
		Tipo.COMUM:
			_criar_painel(-LARGURA * 0.5, LARGURA, 1.0)
		Tipo.DUPLA:
			_criar_painel(-LARGURA * 0.5, LARGURA * 0.5, 1.0)
			_criar_painel(LARGURA * 0.5, LARGURA * 0.5, -1.0)
		Tipo.PORTAO:
			_criar_painel_fixo()
			_pos_aberta = position + Vector3(CURSO, 0, 0)
		_:
			_criar_painel_fixo()
			_pos_aberta = position + Vector3(0, CURSO, 0)
	_criar_faixa()
	_criar_rotulo()
	_criar_interacao()


## Painel articulado: pivô na dobradiça (visual) e forma de colisão filha direta.
func _criar_painel(x_pivo: float, largura: float, lado: float) -> Node3D:
	var pivo := Node3D.new()
	pivo.name = "Pivo_%d" % _pivos.size()
	pivo.position = Vector3(x_pivo, 0, 0)
	pivo.set_meta("lado", lado)
	add_child(pivo)
	_pivos.append(pivo)
	_larguras.append(largura)
	var malha := MeshInstance3D.new()
	malha.name = "Malha"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(largura, ALTURA, 0.22)
	mesh.material = RoomBuilder.material(Color(0.35, 0.36, 0.4), 0.5, 0.4)
	malha.mesh = mesh
	malha.position = Vector3(largura * 0.5 * lado, 0, 0)
	pivo.add_child(malha)
	# Colisão: filha direta do corpo, reposicionada a cada frame.
	var forma := CollisionShape3D.new()
	forma.name = "Colisao_%d" % _formas.size()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(largura, ALTURA, 0.22)
	forma.shape = caixa
	add_child(forma)
	_formas.append(forma)
	_aplicar_painel()
	return pivo


## Painel preso ao corpo (garagem/portão): animado pela posição da raiz.
func _criar_painel_fixo() -> void:
	var malha := MeshInstance3D.new()
	malha.name = "Malha"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(LARGURA, ALTURA, 0.22)
	mesh.material = RoomBuilder.material(Color(0.35, 0.36, 0.4), 0.5, 0.4)
	malha.mesh = mesh
	add_child(malha)
	var forma := CollisionShape3D.new()
	forma.name = "ColisaoFixa"
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(LARGURA, ALTURA, 0.22)
	forma.shape = caixa
	add_child(forma)


func _criar_faixa() -> void:
	var faixa := MeshInstance3D.new()
	var fmesh := BoxMesh.new()
	fmesh.size = Vector3(LARGURA, 0.18, 0.23)
	fmesh.material = RoomBuilder.material_emissivo(Color(0.9, 0.65, 0.1), 0.6)
	faixa.mesh = fmesh
	faixa.position.y = 0.9
	add_child(faixa)


func _criar_rotulo() -> void:
	_rotulo = Label3D.new()
	_rotulo.text = "[E] Abrir"
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.no_depth_test = true
	_rotulo.font_size = 48
	_rotulo.pixel_size = 0.004
	_rotulo.position = Vector3(0, ALTURA * 0.5 + 0.5, 0.35)
	_rotulo.visible = false
	add_child(_rotulo)


func _criar_interacao() -> void:
	interacao = InteracaoUniversal.new()
	interacao.name = "Interacao"
	add_child(interacao)
	interacao.configurar(self, "porta", "Porta", [
		InteracaoUniversal.Acao.ABRIR, InteracaoUniversal.Acao.FECHAR, InteracaoUniversal.Acao.EXAMINAR], "fechado")
	interacao.sons = {
		InteracaoUniversal.Acao.ABRIR: "porta",
		InteracaoUniversal.Acao.FECHAR: "porta",
	}
	interacao.interagiu.connect(_ao_interagir)


func _ao_interagir(acao: int, _dono: Node, _interator: Node) -> void:
	if acao == InteracaoUniversal.Acao.ABRIR or acao == InteracaoUniversal.Acao.FECHAR:
		alternar()


## Mantém as formas de colisão acompanhando os pivôs visuais.
func _aplicar_painel() -> void:
	for i in _pivos.size():
		var pivo := _pivos[i]
		var forma := _formas[i]
		var lado := float(pivo.get_meta("lado", 1.0))
		forma.rotation.y = pivo.rotation.y
		forma.position = pivo.position + Vector3(_larguras[i] * 0.5 * lado, 0, 0).rotated(Vector3.UP, pivo.rotation.y)


func _process(delta: float) -> void:
	if not _pivos.is_empty():
		var angulo := -deg_to_rad(angulo_max) * _abertura
		for pivo in _pivos:
			pivo.rotation.y = angulo * float(pivo.get_meta("lado", 1.0))
		_aplicar_painel()
	if _jogador == null or not is_instance_valid(_jogador):
		_jogador = get_tree().get_first_node_in_group("player") as Node3D
		return
	_rotulo.visible = global_position.distance_to(_jogador.global_position) < 4.5


## Texto do HUD para a interação disponível.
func descricao_interacao() -> String:
	if trancada:
		return "[E] Trancada · Porta"
	return "[E] %s · Porta" % ("Fechar" if aberta else "Abrir")


## Chamado pelo jogador ao interagir (E) - mantém a assinatura antiga.
func interagir(jogador: Node3D = null) -> bool:
	if jogador == null:
		jogador = get_tree().get_first_node_in_group("player") as Node3D
	if trancada:
		interacao.adicionar_bloqueio("trancada")
	else:
		interacao.remover_bloqueio("trancada")
	return interacao.executar(jogador)


func destrancar() -> void:
	trancada = false
	interacao.remover_bloqueio("trancada")


## Abre/fecha (com animação e som) - API antiga preservada.
func alternar() -> void:
	aberta = not aberta
	if interacao != null:
		interacao.estado = "aberto" if aberta else "fechado"
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	match tipo:
		Tipo.COMUM, Tipo.DUPLA:
			_tween.tween_property(self, "_abertura", 1.0 if aberta else 0.0, 0.8)
		Tipo.PORTAO:
			_tween.tween_property(self, "position", _pos_aberta if aberta else _pos_fechada, 0.8)
		_:
			_tween.tween_property(self, "position", _pos_aberta if aberta else _pos_fechada, 0.8)
	_rotulo.text = "[E] Fechar" if aberta else "[E] Abrir"
	AudioManager.tocar("porta", -10.0)


## Ângulo atual do primeiro painel articulado (graus) - consulta de teste.
func angulo_painel() -> float:
	if _pivos.is_empty():
		return 0.0
	return rad_to_deg((_pivos[0] as Node3D).rotation.y)
