class_name ConstrutorCidade
extends RefCounted
## Constrói a MEDIUM CITY completa (ETAPA 7): centro, residencial, comercial,
## industrial, praça, parque, estacionamentos, ruas/avenidas, becos, ponte,
## calçadas, casas, apartamentos, lojas, escritórios, galpões, semáforos,
## iluminação pública, veículos estacionados e interiores acessíveis.

const ASFALTO := Color(0.16, 0.16, 0.18)
const CALCADA := Color(0.52, 0.52, 0.55)
const CONCRETO := Color(0.42, 0.42, 0.45)
const METAL := Color(0.3, 0.32, 0.35)

var rua_extensao := 60.0
var semaforos: Array[Semaforo] = []
var luzes: Array[OmniLight3D] = []
var interiores: Array[Node3D] = []
var carros_estacionados: Array[Carro] = []
var carro_transito: Carro = null

var _rng := RandomNumberGenerator.new()
var _c: Node3D


func construir(cenario: Node3D) -> void:
	_rng.seed = 1234
	_c = cenario
	_chao()
	_ruas()
	_distritos()
	_praca(Vector3(20, 0, 22))
	_parque(Vector3(-36, 0, 30))
	_estacionamento(Vector3(-24, 0, -32))
	_ponte()
	_criar_semaforos()
	_interiores_acessiveis()
	_poste_rua(Vector3(9, 0.15, 9))
	_poste_rua(Vector3(-9, 0.15, 9))
	_poste_rua(Vector3(9, 0.15, -9))
	_poste_rua(Vector3(-9, 0.15, -9))
	_poste_rua(Vector3(9, 0.15, 34))
	_poste_rua(Vector3(-9, 0.15, 34))


# ============================================================== CHÃO E RUAS

func _chao() -> void:
	# Terreno dividido pelo canal (z=-18, largura 10).
	RoomBuilder.caixa_estatica(_c, "TerrenoNorte", Vector3(130, 0.5, 72), Vector3(0, -0.25, 26), Color(0.2, 0.2, 0.22))
	RoomBuilder.caixa_estatica(_c, "TerrenoSul", Vector3(130, 0.5, 42), Vector3(0, -0.25, -40), Color(0.2, 0.2, 0.22))


func _ruas() -> void:
	# Avenidas centrais (E-O e N-S) e ruas secundárias.
	_asfalto("AvenidaEW", Vector3(0, 0.02, 0), Vector3(120, 0.04, 12))
	_asfalto("AvenidaNS", Vector3(0, 0.02, 0), Vector3(12, 0.04, 120))
	for z in [-32.0, 32.0]:
		_asfalto("RuaEW%d" % int(z), Vector3(0, 0.02, z), Vector3(120, 0.04, 8))
	for x in [-32.0, 32.0]:
		_asfalto("RuaNS%d" % int(x), Vector3(x, 0.02, 0), Vector3(8, 0.04, 120))
	# Calçadas ao longo das avenidas.
	for lado in [-1.0, 1.0]:
		_calcada("CalcadaEW%d" % int(lado), Vector3(0, 0.075, lado * 7.5), Vector3(120, 0.15, 3))
		_calcada("CalcadaNS%d" % int(lado), Vector3(lado * 7.5, 0.075, 0), Vector3(3, 0.15, 120))
	# Faixas centrais.
	for i in range(-11, 12):
		RoomBuilder.malha_caixa(_c, "FaixaEW%d" % i, Vector3(2.4, 0.02, 0.2), Vector3(i * 5.0, 0.05, 0), Color(0.85, 0.8, 0.5))
		RoomBuilder.malha_caixa(_c, "FaixaNS%d" % i, Vector3(0.2, 0.02, 2.4), Vector3(0, 0.05, i * 5.0), Color(0.85, 0.8, 0.5))
	# Faixas de pedestres nos cruzamentos principais.
	for z in [-9.0, 9.0]:
		for i in 6:
			RoomBuilder.malha_caixa(_c, "ZebraEW%d_%d" % [int(z), i], Vector3(0.7, 0.02, 3.4), Vector3(-4.5 + i * 1.8, 0.05, z), Color(0.85, 0.85, 0.85))
	for x in [-9.0, 9.0]:
		for i in 6:
			RoomBuilder.malha_caixa(_c, "ZebraNS%d_%d" % [int(x), i], Vector3(3.4, 0.02, 0.7), Vector3(x, 0.05, -4.5 + i * 1.8), Color(0.85, 0.85, 0.85))


func _asfalto(nome: String, pos: Vector3, tamanho: Vector3) -> void:
	RoomBuilder.malha_caixa(_c, nome, tamanho, pos, ASFALTO)


func _calcada(nome: String, pos: Vector3, tamanho: Vector3) -> void:
	RoomBuilder.caixa_estatica(_c, nome, tamanho, pos, CALCADA)


# ============================================================== DISTRITOS

func _distritos() -> void:
	# Centro (SW): escritórios altos e apartamentos.
	for i in 3:
		for j in 2:
			var pos := Vector3(-44 + i * 13, 0, -8 - j * 14)
			_escritorio(pos, Vector3(9, _rng.randf_range(14, 22), 9))
	# Residencial (NE): casas com telhado.
	for i in 3:
		for j in 2:
			_casa(Vector3(16 + i * 13, 0, 14 + j * 14))
	# Comercial (NW): lojas.
	for i in 3:
		_loja(Vector3(-46 + i * 13, 0, 12))
	# Industrial (SE): galpões e silos.
	for i in 2:
		_galpao(Vector3(18 + i * 22, 0, -34))
	for i in 2:
		_silo(Vector3(52, 0, -46 + i * 12))
	# Apartamentos no centro-leste.
	for i in 2:
		_apartamento(Vector3(44 + i * 0, 0, 34 - i * 14))


func _predio(nome: String, pos: Vector3, tamanho: Vector3, cor: Color, com_janelas := true) -> StaticBody3D:
	var corpo := RoomBuilder.caixa_estatica(_c, nome, tamanho, pos + Vector3(0, tamanho.y * 0.5, 0), cor)
	RoomBuilder.malha_caixa(_c, nome + "Telhado", Vector3(tamanho.x + 0.4, 0.3, tamanho.z + 0.4), pos + Vector3(0, tamanho.y + 0.15, 0), Color(0.18, 0.18, 0.2))
	# Occluder: os prédios escondem o que está atrás deles (occlusion culling).
	var oclusor := OccluderInstance3D.new()
	oclusor.name = nome + "Oclusor"
	var caixa_oclusora := BoxOccluder3D.new()
	caixa_oclusora.size = tamanho
	oclusor.occluder = caixa_oclusora
	oclusor.position = pos + Vector3(0, tamanho.y * 0.5, 0)
	_c.add_child(oclusor)
	if com_janelas:
		var linhas := int(tamanho.y / 3.0)
		var colunas := int(tamanho.x / 2.5)
		for l in linhas:
			for col in colunas:
				var x := pos.x - tamanho.x * 0.5 + 1.4 + col * 2.5
				var y := pos.y + 2.2 + l * 3.0
				if y > pos.y + tamanho.y - 1.0:
					continue
				for z_lado in [-1.0, 1.0]:
					RoomBuilder.malha_caixa(_c, nome + "Janela", Vector3(1.1, 1.2, 0.05),
						Vector3(x, y, pos.z + z_lado * (tamanho.z * 0.5 + 0.03)), Color(0.35, 0.5, 0.6), Vector3.ZERO, true)
	# Porta de entrada.
	RoomBuilder.malha_caixa(_c, nome + "Porta", Vector3(1.2, 2.2, 0.08), pos + Vector3(0, 1.1, -tamanho.z * 0.5 - 0.04), Color(0.2, 0.16, 0.12))
	return corpo


func _escritorio(pos: Vector3, tamanho: Vector3) -> void:
	_predio("Escritorio", pos, tamanho, Color.from_hsv(_rng.randf_range(0.5, 0.62), 0.12, _rng.randf_range(0.3, 0.45)))
	RoomBuilder.malha_caixa(_c, "EscritorioEntrada", Vector3(3.0, 0.06, 1.5), pos + Vector3(0, 0.03, -tamanho.z * 0.5 - 0.8), Color(0.6, 0.6, 0.62))


func _casa(pos: Vector3) -> void:
	var tamanho := Vector3(8, 3.6, 7)
	RoomBuilder.caixa_estatica(_c, "Casa", tamanho, pos + Vector3(0, tamanho.y * 0.5, 0), Color(0.75, 0.68, 0.58))
	# Telhado em duas águas.
	for lado in [-1.0, 1.0]:
		RoomBuilder.malha_caixa(_c, "TelhadoCasa", Vector3(tamanho.x + 0.8, 0.25, 4.2), pos + Vector3(0, tamanho.y + 0.8, lado * 1.8), Color(0.45, 0.2, 0.15), Vector3(lado * deg_to_rad(28), 0, 0))
	RoomBuilder.malha_caixa(_c, "CasaPorta", Vector3(1.1, 2.1, 0.08), pos + Vector3(0, 1.05, -tamanho.z * 0.5 - 0.04), Color(0.25, 0.18, 0.12))
	for lado_x in [-1.0, 1.0]:
		RoomBuilder.malha_caixa(_c, "CasaJanela", Vector3(1.3, 1.1, 0.05), pos + Vector3(lado_x * 2.4, 2.0, -tamanho.z * 0.5 - 0.03), Color(0.4, 0.55, 0.65), Vector3.ZERO, true)
	# Jardim e cerca.
	RoomBuilder.malha_caixa(_c, "Jardim", Vector3(7.0, 0.04, 2.5), pos + Vector3(0, 0.02, -5.0), Color(0.25, 0.45, 0.2))
	for lado in [-1.0, 1.0]:
		RoomBuilder.malha_caixa(_c, "Cerca", Vector3(0.08, 1.0, 2.8), pos + Vector3(lado * 3.7, 0.5, -5.0), Color(0.55, 0.45, 0.3))


func _loja(pos: Vector3) -> void:
	var tamanho := Vector3(9, 4.5, 8)
	RoomBuilder.caixa_estatica(_c, "Loja", tamanho, pos + Vector3(0, tamanho.y * 0.5, 0), Color(0.55, 0.42, 0.35))
	RoomBuilder.malha_caixa(_c, "LojaVitrine", Vector3(6.0, 2.0, 0.08), pos + Vector3(0, 1.4, -tamanho.z * 0.5 - 0.04), Color(0.45, 0.65, 0.75), Vector3.ZERO, true)
	RoomBuilder.malha_caixa(_c, "LoToldo", Vector3(9.4, 0.12, 2.0), pos + Vector3(0, 3.1, -tamanho.z * 0.5 - 1.0), Color(0.7, 0.2, 0.18), Vector3(deg_to_rad(-12), 0, 0))
	RoomBuilder.malha_caixa(_c, "LojaLetreiro", Vector3(4.5, 0.7, 0.1), pos + Vector3(0, 4.0, -tamanho.z * 0.5 - 0.06), Color(0.95, 0.85, 0.3), Vector3.ZERO, true)


func _galpao(pos: Vector3) -> void:
	var tamanho := Vector3(20, 7.5, 16)
	RoomBuilder.caixa_estatica(_c, "Galpao", tamanho, pos + Vector3(0, tamanho.y * 0.5, 0), Color(0.5, 0.52, 0.55))
	RoomBuilder.malha_caixa(_c, "GalpaoTelhado", Vector3(20.5, 0.3, 16.5), pos + Vector3(0, tamanho.y + 0.15, 0), Color(0.35, 0.35, 0.38))
	RoomBuilder.malha_caixa(_c, "GalpaoPortao", Vector3(5.0, 5.0, 0.1), pos + Vector3(0, 2.5, -tamanho.z * 0.5 - 0.06), Color(0.35, 0.38, 0.42))
	RoomBuilder.malha_caixa(_c, "GalpaoJanela", Vector3(8.0, 1.0, 0.05), pos + Vector3(0, 6.0, -tamanho.z * 0.5 - 0.06), Color(0.6, 0.7, 0.75), Vector3.ZERO, true)


func _silo(pos: Vector3) -> void:
	var corpo := StaticBody3D.new()
	corpo.name = "Silo"
	corpo.position = pos
	_c.add_child(corpo)
	var malha := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 2.2
	mesh.bottom_radius = 2.2
	mesh.height = 12.0
	mesh.material = RoomBuilder.material(Color(0.62, 0.6, 0.55), 0.3, 0.7)
	malha.mesh = mesh
	malha.position.y = 6.0
	corpo.add_child(malha)
	var col := CollisionShape3D.new()
	var forma := CylinderShape3D.new()
	forma.radius = 2.2
	forma.height = 12.0
	col.shape = forma
	col.position.y = 6.0
	corpo.add_child(col)


func _apartamento(pos: Vector3) -> void:
	var tamanho := Vector3(12, _rng.randf_range(16, 24), 10)
	_predio("Apartamento", pos, tamanho, Color(0.62, 0.55, 0.45))


func _predio_unico(nome: String, pos: Vector3, tamanho: Vector3, cor: Color) -> StaticBody3D:
	return _predio(nome, pos, tamanho, cor)


# ============================================================== PRAÇA / PARQUE

func _praca(centro: Vector3) -> void:
	RoomBuilder.caixa_estatica(_c, "PracaPiso", Vector3(24, 0.2, 20), centro + Vector3(0, 0.05, 0), Color(0.55, 0.52, 0.48))
	var fonte := StaticBody3D.new()
	fonte.name = "Fonte"
	fonte.position = centro
	_c.add_child(fonte)
	var base := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 2.4
	mesh.bottom_radius = 2.6
	mesh.height = 0.5
	mesh.material = RoomBuilder.material(Color(0.6, 0.62, 0.65), 0.2, 0.6)
	base.mesh = mesh
	base.position.y = 0.3
	fonte.add_child(base)
	var agua := MeshInstance3D.new()
	var agua_mesh := CylinderMesh.new()
	agua_mesh.top_radius = 2.1
	agua_mesh.bottom_radius = 2.1
	agua_mesh.height = 0.1
	var agua_mat := StandardMaterial3D.new()
	agua_mat.albedo_color = Color(0.3, 0.6, 0.8, 0.7)
	agua_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	agua_mesh.material = agua_mat
	agua.mesh = agua_mesh
	agua.position.y = 0.5
	fonte.add_child(agua)
	var col := CollisionShape3D.new()
	var forma := CylinderShape3D.new()
	forma.radius = 2.6
	forma.height = 0.6
	col.shape = forma
	col.position.y = 0.3
	fonte.add_child(col)
	# Bancos em volta.
	for i in 6:
		var ang := TAU * i / 6.0
		var p := centro + Vector3(cos(ang) * 5.5, 0, sin(ang) * 5.5)
		RoomBuilder.caixa_estatica(_c, "BancoPraca%d" % i, Vector3(1.6, 0.1, 0.5), p + Vector3(0, 0.55, 0), Color(0.4, 0.3, 0.2), Vector3(0, -ang, 0))
		RoomBuilder.caixa_estatica(_c, "BancoPe%d" % i, Vector3(1.5, 0.5, 0.4), p + Vector3(0, 0.25, 0), Color(0.3, 0.3, 0.32), Vector3(0, -ang, 0))
	# Árvores da praça.
	for i in 4:
		var ang2 := TAU * (i + 0.5) / 4.0
		_arvore(centro + Vector3(cos(ang2) * 8.0, 0, sin(ang2) * 7.0))


func _parque(centro: Vector3) -> void:
	RoomBuilder.caixa_estatica(_c, "ParqueGrama", Vector3(28, 0.12, 24), centro + Vector3(0, 0.06, 0), Color(0.22, 0.4, 0.2))
	# Lago do parque.
	var lago := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 4.5
	mesh.bottom_radius = 5.0
	mesh.height = 0.1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.5, 0.7, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = mat
	lago.mesh = mesh
	lago.position = centro + Vector3(6, 0.1, 0)
	_c.add_child(lago)
	# Árvores variadas.
	for i in 10:
		var p := centro + Vector3(_rng.randf_range(-12, 12), 0, _rng.randf_range(-10, 10))
		if p.distance_to(centro + Vector3(6, 0, 0)) > 6.0:
			_arvore(p)
	# Trilha.
	RoomBuilder.malha_caixa(_c, "ParqueTrilha", Vector3(24, 0.02, 1.6), centro + Vector3(0, 0.13, 4), Color(0.55, 0.48, 0.35))


func _arvore(pos: Vector3) -> void:
	var escala := _rng.randf_range(0.8, 1.4)
	var tronco := StaticBody3D.new()
	tronco.name = "Arvore"
	tronco.position = pos
	_c.add_child(tronco)
	var malha := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.14 * escala
	mesh.bottom_radius = 0.22 * escala
	mesh.height = 2.6 * escala
	mesh.material = RoomBuilder.material(Color(0.32, 0.22, 0.12))
	malha.mesh = mesh
	malha.position.y = 1.3 * escala
	tronco.add_child(malha)
	var copa := MeshInstance3D.new()
	var copa_mesh := SphereMesh.new()
	copa_mesh.radius = 1.6 * escala
	copa_mesh.height = 3.0 * escala
	copa_mesh.material = RoomBuilder.material(Color(0.18, 0.38, 0.16))
	copa.mesh = copa_mesh
	copa.position.y = 3.4 * escala
	tronco.add_child(copa)
	var col := CollisionShape3D.new()
	var forma := CylinderShape3D.new()
	forma.radius = 0.2 * escala
	forma.height = 2.6 * escala
	col.shape = forma
	col.position.y = 1.3 * escala
	tronco.add_child(col)


# ============================================================== ESTACIONAMENTO

func _estacionamento(centro: Vector3) -> void:
	RoomBuilder.caixa_estatica(_c, "Estacionamento", Vector3(26, 0.1, 18), centro + Vector3(0, 0.05, 0), Color(0.22, 0.22, 0.24))
	for i in 5:
		for lado in [-1.0, 1.0]:
			RoomBuilder.malha_caixa(_c, "Vaga", Vector3(0.12, 0.02, 4.5), centro + Vector3(-10 + i * 5.0, 0.11, lado * 3.0), Color(0.85, 0.85, 0.8))
	# Carros estacionados.
	for i in 3:
		var carro := Carro.new()
		carro.name = "CarroEstacionado%d" % i
		carro.position = centro + Vector3(-8 + i * 6.0, 0.8, 3.0)
		carro.rotation.y = PI * 0.5
		_c.add_child(carro)
		carros_estacionados.append(carro)
	# Um carro "de trânsito" andando em círculo pela avenida.
	carro_transito = Carro.new()
	carro_transito.name = "CarroTransito"
	carro_transito.position = Vector3(-20, 0.8, 3.0)
	_c.add_child(carro_transito)
	carro_transito.definir_controle_teste(0.35, 0.0, 0.12)


# ============================================================== PONTE

func _ponte() -> void:
	# Canal z=-18 (10 de largura): água no fundo, paredes e ponte na avenida N-S.
	RoomBuilder.caixa_estatica(_c, "CanalFundo", Vector3(130, 0.5, 12), Vector3(0, -2.25, -18), Color(0.2, 0.18, 0.16))
	RoomBuilder.caixa_estatica(_c, "CanalParedeN", Vector3(130, 2, 0.5), Vector3(0, -1, -13.25), CONCRETO)
	RoomBuilder.caixa_estatica(_c, "CanalParedeS", Vector3(130, 2, 0.5), Vector3(0, -1, -22.75), CONCRETO)
	var agua := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(130, 0.06, 10)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.4, 0.55, 0.75)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.05
	mesh.material = mat
	agua.mesh = mesh
	agua.position = Vector3(0, -1.5, -18)
	_c.add_child(agua)
	# Tabuleiro e guarda-corpo da ponte.
	RoomBuilder.caixa_estatica(_c, "PonteTabuleiro", Vector3(14, 0.4, 14), Vector3(0, -0.2, -18), Color(0.4, 0.4, 0.42))
	for lado in [-1.0, 1.0]:
		RoomBuilder.caixa_estatica(_c, "PonteGuardaCorpo", Vector3(0.3, 1.0, 14), Vector3(lado * 6.8, 0.5, -18), METAL)


# ============================================================== SEMÁFOROS

func _criar_semaforos() -> void:
	var posicoes := [Vector3(-8.5, 0, -8.5), Vector3(8.5, 0, -8.5), Vector3(-8.5, 0, 8.5), Vector3(8.5, 0, 8.5)]
	for i in posicoes.size():
		var s := Semaforo.new()
		s.name = "Semaforo%d" % i
		s.position = posicoes[i]
		s.fase = i % 2
		_c.add_child(s)
		semaforos.append(s)


# ============================================================== ILUMINAÇÃO

func _poste_rua(pos: Vector3) -> void:
	RoomBuilder.caixa_estatica(_c, "PosteBase", Vector3(0.5, 0.3, 0.5), pos + Vector3(0, 0.15, 0), Color(0.2, 0.2, 0.22))
	RoomBuilder.caixa_estatica(_c, "Poste", Vector3(0.12, 4.2, 0.12), pos + Vector3(0, 2.1, 0), Color(0.2, 0.2, 0.22))
	RoomBuilder.malha_caixa(_c, "Lampada", Vector3(0.5, 0.12, 0.5), pos + Vector3(0, 4.2, 0), Color(1, 0.9, 0.6), Vector3.ZERO, true)
	var luz := OmniLight3D.new()
	luz.position = pos + Vector3(0, 4.0, 0)
	luz.light_color = Color(1, 0.85, 0.6)
	luz.light_energy = 1.2
	luz.omni_range = 10.0
	luz.shadow_enabled = false
	_c.add_child(luz)
	luzes.append(luz)


# ============================================================== INTERIORES

## Três prédios com interior acessível (loja, saguão de apartamento, galpão).
func _interiores_acessiveis() -> void:
	_interior("Loja", Vector3(-40, 0, 26), Vector3(8, 3.2, 7), Color(0.35, 0.3, 0.25), "loja")
	_interior("Saguao", Vector3(30, 0, 46), Vector3(7, 3.2, 6), Color(0.4, 0.36, 0.3), "saguao")
	_interior("EscritorioGalpao", Vector3(12, 0, -46), Vector3(9, 3.2, 7), Color(0.3, 0.32, 0.34), "escritorio")


## Prédio oco com porta aberta e mobília dentro (acessível a pé).
func _interior(nome: String, pos: Vector3, tamanho: Vector3, cor: Color, estilo: String) -> void:
	var sala := Node3D.new()
	sala.name = "Interior" + nome
	sala.position = pos
	_c.add_child(sala)
	interiores.append(sala)
	var meia := tamanho * 0.5
	# Paredes (frente com vão para a porta).
	RoomBuilder.caixa_estatica(sala, "Piso", Vector3(tamanho.x, 0.2, tamanho.z), Vector3(0, 0.1, 0), Color(0.3, 0.28, 0.26))
	RoomBuilder.caixa_estatica(sala, "Teto", Vector3(tamanho.x, 0.2, tamanho.z), Vector3(0, tamanho.y + 0.1, 0), cor)
	RoomBuilder.caixa_estatica(sala, "ParedeFundo", Vector3(tamanho.x, tamanho.y, 0.3), Vector3(0, tamanho.y * 0.5, meia.z), cor)
	RoomBuilder.caixa_estatica(sala, "ParedeEsq", Vector3(0.3, tamanho.y, tamanho.z), Vector3(-meia.x, tamanho.y * 0.5, 0), cor)
	RoomBuilder.caixa_estatica(sala, "ParedeDir", Vector3(0.3, tamanho.y, tamanho.z), Vector3(meia.x, tamanho.y * 0.5, 0), cor)
	RoomBuilder.caixa_estatica(sala, "FrenteEsq", Vector3(meia.x - 0.8, tamanho.y, 0.3), Vector3(-meia.x * 0.5 - 0.4, tamanho.y * 0.5, -meia.z), cor)
	RoomBuilder.caixa_estatica(sala, "FrenteDir", Vector3(meia.x - 0.8, tamanho.y, 0.3), Vector3(meia.x * 0.5 + 0.4, tamanho.y * 0.5, -meia.z), cor)
	# Luz e móveis por estilo.
	RoomBuilder.luminaria(sala, Vector3(0, tamanho.y - 0.4, 0), true, 0.7)
	match estilo:
		"loja":
			RoomBuilder.caixa_estatica(sala, "Balcao", Vector3(3.0, 1.0, 0.8), Vector3(0, 0.7, 2.0), Color(0.4, 0.3, 0.2))
			for i in 3:
				RoomBuilder.caixa_estatica(sala, "Prateleira", Vector3(0.4, 2.0, 2.2), Vector3(-meia.x + 0.6, 1.2, -1.8 + i * 2.2), Color(0.35, 0.3, 0.25))
		"saguao":
			RoomBuilder.caixa_estatica(sala, "Balcao", Vector3(2.4, 1.0, 0.8), Vector3(1.6, 0.7, 1.8), Color(0.3, 0.32, 0.35))
			RoomBuilder.caixa_estatica(sala, "Sofa", Vector3(2.0, 0.7, 0.8), Vector3(-1.8, 0.55, 1.4), Color(0.3, 0.35, 0.45))
			RoomBuilder.caixa_estatica(sala, "Planta", Vector3(0.5, 1.2, 0.5), Vector3(-2.2, 0.7, -1.6), Color(0.2, 0.4, 0.2))
		_:
			for i in 2:
				RoomBuilder.caixa_estatica(sala, "Mesa", Vector3(2.2, 0.8, 1.0), Vector3(-1.6 + i * 3.2, 0.5, -0.8), Color(0.35, 0.3, 0.25))
			RoomBuilder.caixa_estatica(sala, "Armario", Vector3(1.6, 2.2, 0.5), Vector3(2.8, 1.2, 2.2), Color(0.3, 0.32, 0.3))
	# Letreiro.
	RoomBuilder.malha_caixa(sala, "Letreiro", Vector3(2.4, 0.5, 0.1), Vector3(0, tamanho.y + 0.5, -meia.z - 0.1), Color(0.95, 0.8, 0.3), Vector3.ZERO, true)
