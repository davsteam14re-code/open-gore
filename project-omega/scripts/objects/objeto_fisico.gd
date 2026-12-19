class_name ObjetoFisico
extends RigidBody3D
## Objeto físico interativo da ETAPA 5: identificador, nome, categoria, massa,
## material, colisão, estado e interações disponíveis (via InteracaoUniversal).
## Pode ser pego/carregado por um portador (jogador/NPC) e solto/arremessado.

var identificador := ""
var nome_objeto := ""
var categoria := ""
var material := "madeira"
var estado := "solto"
var interacao: InteracaoUniversal

var _portador: Node3D = null
var _deslocamento_mao := Vector3(0.3, 1.25, -0.55)


## Configura a partir da definição da biblioteca.
func configurar(def: Dictionary) -> void:
	identificador = String(def.get("id", ""))
	nome_objeto = String(def.get("nome", "Objeto"))
	categoria = String(def.get("categoria", ""))
	material = String(def.get("material", "madeira"))
	mass = float(def.get("massa", 5.0))
	collision_layer = RoomBuilder.CAMADA_OBJETOS
	collision_mask = RoomBuilder.CAMADA_MUNDO | RoomBuilder.CAMADA_JOGADOR | RoomBuilder.CAMADA_NPC | RoomBuilder.CAMADA_OBJETOS
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	add_to_group("objetos")
	interacao = InteracaoUniversal.new()
	interacao.name = "Interacao"
	add_child(interacao)
	interacao.configurar(self, identificador, nome_objeto, def.get("acoes", [InteracaoUniversal.Acao.USAR, InteracaoUniversal.Acao.EXAMINAR]))
	interacao.som_padrao = BibliotecaObjetos.som_do_material(material)
	interacao.interagiu.connect(_ao_interagir)
	body_entered.connect(_ao_colidir)


## Ponto de entrada da interação (chamado pelo jogador/NPC).
func interagir(interator: Node3D = null) -> bool:
	if interator == null:
		interator = get_tree().get_first_node_in_group("player") as Node3D
	return interacao.executar(interator)


## Texto do HUD para a interação disponível.
func descricao_interacao() -> String:
	if interacao == null:
		return "[E] Interagir · " + nome_objeto
	var acao := interacao.proxima_acao()
	var nome_acao := String(InteracaoUniversal.NOMES_ACAO.get(acao, "usar"))
	return "[E] %s · %s" % [nome_acao.capitalize(), nome_objeto]


func interagir_como(interator: Node3D, acao: int) -> bool:
	return interacao.executar(interator, acao)


func _ao_interagir(acao: int, _dono: Node, interator: Node) -> void:
	match acao:
		InteracaoUniversal.Acao.PEGAR:
			pegar(interator as Node3D)
		InteracaoUniversal.Acao.SOLTAR:
			soltar()
		InteracaoUniversal.Acao.EMPURRAR:
			if interator is Node3D:
				var dir := (global_position - (interator as Node3D).global_position)
				dir.y = 0.4
				apply_central_impulse(dir.normalized() * 6.0)
		InteracaoUniversal.Acao.ATIVAR:
			pass
		InteracaoUniversal.Acao.DESATIVAR:
			pass


## Prende o objeto na frente do portador (sem física até soltar).
func pegar(portador: Node3D) -> bool:
	if portador == null or _portador != null:
		return false
	_portador = portador
	freeze = true
	freeze_mode = FREEZE_MODE_KINEMATIC
	collision_layer = 0
	collision_mask = 0
	estado = "carregado"
	interacao.estado = "carregado"
	return true


## Solta/arremessa o objeto de volta ao mundo físico.
func soltar(impulso := Vector3.ZERO) -> void:
	if _portador == null:
		return
	if impulso == Vector3.ZERO:
		impulso = -_portador.global_transform.basis.z * 3.0 + Vector3.UP * 1.0
	_portador = null
	freeze = false
	collision_layer = RoomBuilder.CAMADA_OBJETOS
	collision_mask = RoomBuilder.CAMADA_MUNDO | RoomBuilder.CAMADA_JOGADOR | RoomBuilder.CAMADA_NPC | RoomBuilder.CAMADA_OBJETOS
	linear_velocity = impulso
	estado = "solto"
	interacao.estado = "solto"


func carregado() -> bool:
	return _portador != null


func portador() -> Node3D:
	return _portador


func _process(_delta: float) -> void:
	if _portador == null or not is_instance_valid(_portador):
		return
	var alvo := _portador.global_transform * _deslocamento_mao
	global_position = global_position.lerp(alvo, 0.5)
	global_basis = _portador.global_basis


func _ao_colidir(corpo: Node) -> void:
	if corpo == null or not (corpo is Node3D) or carregado():
		return
	var velocidade := linear_velocity.length()
	if velocidade < 1.5:
		return
	var outro := corpo as Node3D
	var gore := SistemaGore.da_arvore(self)
	if gore != null:
		gore.impacto(global_position, (outro.global_position - global_position).normalized(), corpo,
			clampf(velocidade / 8.0, 0.3, 2.0))
	else:
		if outro.is_in_group("player") or outro.is_in_group("npcs"):
			BloodSystem.impacto(get_tree().current_scene, global_position, (outro.global_position - global_position).normalized())
		AudioManager.tocar(BibliotecaObjetos.som_do_material(material), -12.0)
