class_name Janela
extends AnimatableBody3D
## Janela reutilizável: moldura com colisão e vidro deslizante com interação
## (abrir/fechar), animação, som e estado.

const LARGURA := 1.6
const ALTURA := 1.2
const PROFUNDIDADE := 0.12

var aberta := false
var interacao: InteracaoUniversal

var _vidro: Node3D
var _forma_vidro: CollisionShape3D
var _tween: Tween
var _pos_fechada := Vector3.ZERO


func _ready() -> void:
	add_to_group("janelas")
	collision_layer = RoomBuilder.CAMADA_MUNDO
	collision_mask = 0
	_construir_moldura()
	_construir_vidro()
	_criar_interacao()


func _construir_moldura() -> void:
	var cor := Color(0.3, 0.32, 0.36)
	_barra(Vector3(0, -ALTURA * 0.5, 0), Vector3(LARGURA + 0.16, 0.1, PROFUNDIDADE))
	_barra(Vector3(0, ALTURA * 0.5, 0), Vector3(LARGURA + 0.16, 0.1, PROFUNDIDADE))
	_barra(Vector3(-LARGURA * 0.5, 0, 0), Vector3(0.1, ALTURA, PROFUNDIDADE))
	_barra(Vector3(LARGURA * 0.5, 0, 0), Vector3(0.1, ALTURA, PROFUNDIDADE))
	_barra(Vector3(0, 0, 0), Vector3(LARGURA, 0.06, PROFUNDIDADE * 0.8))
	# Peitoril.
	_barra(Vector3(0, -ALTURA * 0.5 - 0.05, 0.06), Vector3(LARGURA + 0.3, 0.06, PROFUNDIDADE + 0.16))


func _barra(pos: Vector3, tamanho: Vector3) -> void:
	var malha := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = tamanho
	mesh.material = RoomBuilder.material(Color(0.3, 0.32, 0.36), 0.5, 0.5)
	malha.mesh = mesh
	malha.position = pos
	add_child(malha)
	var col := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tamanho
	col.shape = forma
	col.position = pos
	add_child(col)


func _construir_vidro() -> void:
	_vidro = Node3D.new()
	_vidro.name = "Vidro"
	add_child(_vidro)
	_pos_fechada = _vidro.position
	var malha := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(LARGURA - 0.12, ALTURA - 0.12, 0.03)
	var material := RoomBuilder.material(Color(0.7, 0.85, 0.95, 0.35), 0.0, 0.05)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = material
	malha.mesh = mesh
	_vidro.add_child(malha)
	var col := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(LARGURA - 0.12, ALTURA - 0.12, 0.03)
	col.shape = forma
	# Colisão como filha DIRETA do corpo; acompanha o vidro no _process.
	add_child(col)
	_forma_vidro = col


func _process(_delta: float) -> void:
	if _vidro != null and _forma_vidro != null:
		_forma_vidro.position = _vidro.position


func _criar_interacao() -> void:
	interacao = InteracaoUniversal.new()
	interacao.name = "Interacao"
	add_child(interacao)
	interacao.configurar(self, "janela", "Janela", [
		InteracaoUniversal.Acao.ABRIR, InteracaoUniversal.Acao.FECHAR, InteracaoUniversal.Acao.EXAMINAR], "fechado")
	interacao.som_padrao = "vidro"
	interacao.interagiu.connect(_ao_interagir)


func _ao_interagir(acao: int, _dono: Node, _interator: Node) -> void:
	if acao == InteracaoUniversal.Acao.ABRIR or acao == InteracaoUniversal.Acao.FECHAR:
		alternar()


func interagir(jogador: Node3D = null) -> bool:
	return interacao.executar(jogador)


func alternar() -> void:
	aberta = not aberta
	interacao.estado = "aberto" if aberta else "fechado"
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(_vidro, "position", _pos_fechada + Vector3(LARGURA * 0.4, 0, 0) if aberta else _pos_fechada, 0.5)
	AudioManager.tocar("vidro", -10.0)
