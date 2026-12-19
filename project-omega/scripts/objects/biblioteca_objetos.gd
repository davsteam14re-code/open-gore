class_name BibliotecaObjetos
extends RefCounted
## Biblioteca de objetos colocáveis (ETAPA 5): mobiliário, caixas, ferramentas,
## equipamentos, domésticos e estruturas (porta, janela, escada, corrimão).
## Cada item declara categoria, massa, material (com som próprio), forma,
## dimensões, cor e interações disponíveis.

const CATEGORIAS := ["mobiliario", "caixas", "ferramentas", "equipamentos", "domesticos", "estruturas"]

## Sons por material (ids do AudioManager).
const SOM_MATERIAL := {
	"madeira": "madeira",
	"metal": "metal",
	"vidro": "vidro",
	"plastico": "plastico",
	"tecido": "tecido",
	"papelao": "papelao",
}

const ITENS := {
	# --- mobiliário
	"mesa": {"nome": "Mesa", "categoria": "mobiliario", "forma": "caixa", "tamanho": Vector3(1.2, 0.75, 0.7), "massa": 12.0, "material": "madeira", "cor": Color(0.45, 0.3, 0.16)},
	"cadeira": {"nome": "Cadeira", "categoria": "mobiliario", "forma": "caixa", "tamanho": Vector3(0.5, 0.9, 0.5), "massa": 5.0, "material": "madeira", "cor": Color(0.38, 0.26, 0.14)},
	"estante": {"nome": "Estante", "categoria": "mobiliario", "forma": "caixa", "tamanho": Vector3(1.4, 1.8, 0.4), "massa": 25.0, "material": "madeira", "cor": Color(0.3, 0.22, 0.13)},
	"sofa": {"nome": "Sofá", "categoria": "mobiliario", "forma": "caixa", "tamanho": Vector3(1.8, 0.8, 0.8), "massa": 30.0, "material": "tecido", "cor": Color(0.25, 0.3, 0.42)},
	"banquinho": {"nome": "Banquinho", "categoria": "mobiliario", "forma": "cilindro", "tamanho": Vector3(0.36, 0.45, 0.36), "massa": 3.0, "material": "madeira", "cor": Color(0.42, 0.3, 0.18)},

	# --- caixas
	"caixa_papelao": {"nome": "Caixa de Papelão", "categoria": "caixas", "forma": "caixa", "tamanho": Vector3(0.5, 0.5, 0.5), "massa": 2.0, "material": "papelao", "cor": Color(0.62, 0.46, 0.25)},
	"caixa_madeira": {"nome": "Caixa de Madeira", "categoria": "caixas", "forma": "caixa", "tamanho": Vector3(0.6, 0.6, 0.6), "massa": 8.0, "material": "madeira", "cor": Color(0.5, 0.35, 0.2)},
	"caixa_metal": {"nome": "Caixa de Metal", "categoria": "caixas", "forma": "caixa", "tamanho": Vector3(0.55, 0.4, 0.45), "massa": 14.0, "material": "metal", "cor": Color(0.35, 0.37, 0.4)},
	"barril": {"nome": "Barril", "categoria": "caixas", "forma": "cilindro", "tamanho": Vector3(0.6, 0.9, 0.6), "massa": 12.0, "material": "metal", "cor": Color(0.45, 0.25, 0.15)},

	# --- ferramentas
	"martelo": {"nome": "Martelo", "categoria": "ferramentas", "forma": "caixa", "tamanho": Vector3(0.08, 0.32, 0.14), "massa": 1.2, "material": "metal", "cor": Color(0.3, 0.3, 0.33)},
	"chave_inglesa": {"nome": "Chave Inglesa", "categoria": "ferramentas", "forma": "caixa", "tamanho": Vector3(0.06, 0.3, 0.1), "massa": 0.8, "material": "metal", "cor": Color(0.55, 0.56, 0.6)},
	"furadeira": {"nome": "Furadeira", "categoria": "ferramentas", "forma": "caixa", "tamanho": Vector3(0.22, 0.18, 0.3), "massa": 2.2, "material": "plastico", "cor": Color(0.8, 0.55, 0.1)},

	# --- equipamentos
	"lanterna": {"nome": "Lanterna", "categoria": "equipamentos", "forma": "cilindro", "tamanho": Vector3(0.07, 0.24, 0.07), "massa": 0.5, "material": "metal", "cor": Color(0.2, 0.22, 0.25)},
	"radio": {"nome": "Rádio", "categoria": "equipamentos", "forma": "caixa", "tamanho": Vector3(0.3, 0.18, 0.12), "massa": 1.6, "material": "plastico", "cor": Color(0.2, 0.25, 0.2)},
	"monitor": {"nome": "Monitor", "categoria": "equipamentos", "forma": "caixa", "tamanho": Vector3(0.5, 0.35, 0.08), "massa": 4.0, "material": "vidro", "cor": Color(0.1, 0.12, 0.14)},

	# --- domésticos
	"vaso": {"nome": "Vaso", "categoria": "domesticos", "forma": "cilindro", "tamanho": Vector3(0.2, 0.35, 0.2), "massa": 1.5, "material": "vidro", "cor": Color(0.35, 0.5, 0.42)},
	"lampada": {"nome": "Lâmpada", "categoria": "domesticos", "forma": "esfera", "tamanho": Vector3(0.14, 0.14, 0.14), "massa": 0.2, "material": "vidro", "cor": Color(1.0, 0.95, 0.7)},
	"prato": {"nome": "Prato", "categoria": "domesticos", "forma": "cilindro", "tamanho": Vector3(0.24, 0.03, 0.24), "massa": 0.4, "material": "vidro", "cor": Color(0.9, 0.9, 0.92)},
	"almofada": {"nome": "Almofada", "categoria": "domesticos", "forma": "caixa", "tamanho": Vector3(0.4, 0.14, 0.4), "massa": 0.7, "material": "tecido", "cor": Color(0.55, 0.25, 0.25)},

	# --- estruturas (interativas)
	"porta": {"nome": "Porta", "categoria": "estruturas", "tipo": "porta", "material": "madeira"},
	"janela": {"nome": "Janela", "categoria": "estruturas", "tipo": "janela", "material": "vidro"},
	"escada": {"nome": "Escada", "categoria": "estruturas", "tipo": "escada", "material": "metal"},
	"corrimao": {"nome": "Corrimão", "categoria": "estruturas", "tipo": "corrimao", "material": "metal"},
}


static func ids() -> Array:
	return ITENS.keys()


static func ids_da_categoria(categoria: String) -> Array:
	var lista: Array = []
	for id in ITENS:
		if String(ITENS[id].get("categoria", "")) == categoria:
			lista.append(id)
	return lista


static func item(id: String) -> Dictionary:
	return ITENS.get(id, {})


static func som_do_material(material: String) -> String:
	return String(SOM_MATERIAL.get(material, "impacto"))


## Cria o nó do item (ObjetoFisico, Porta, Janela, Escada ou Corrimão).
static func criar(id: String) -> Node3D:
	var def := item(id)
	if def.is_empty():
		return null
	var tipo := String(def.get("tipo", ""))
	match tipo:
		"porta":
			var porta := Porta.new()
			porta.name = "PortaComum"
			return porta
		"janela":
			var janela := Janela.new()
			janela.name = "Janela"
			return janela
		"escada":
			var escada := Escada.new()
			escada.name = "Escada"
			escada.construir()
			return escada
		"corrimao":
			var corrimao := Corrimao.new()
			corrimao.name = "Corrimao"
			corrimao.construir()
			return corrimao
	var objeto := ObjetoFisico.new()
	objeto.name = id.capitalize().replace(" ", "")
	var acoes := [InteracaoUniversal.Acao.EMPURRAR, InteracaoUniversal.Acao.EXAMINAR]
	if float(def.get("massa", 1.0)) <= 3.0:
		acoes = [InteracaoUniversal.Acao.PEGAR, InteracaoUniversal.Acao.SOLTAR, InteracaoUniversal.Acao.EMPURRAR, InteracaoUniversal.Acao.EXAMINAR]
	var completa := def.duplicate()
	completa["id"] = id
	completa["acoes"] = acoes
	objeto.configurar(completa)
	_montar_malha(objeto, def)
	return objeto


static func _montar_malha(objeto: ObjetoFisico, def: Dictionary) -> void:
	var tamanho: Vector3 = def.get("tamanho", Vector3.ONE * 0.5)
	var cor: Color = def.get("cor", Color(0.5, 0.5, 0.5))
	var metalico := 0.6 if String(def.get("material", "")) == "metal" else 0.0
	var material := RoomBuilder.material(cor, metalico, 0.6)
	var malha := MeshInstance3D.new()
	malha.name = "Malha"
	var colisao := CollisionShape3D.new()
	colisao.name = "Colisao"
	match String(def.get("forma", "caixa")):
		"cilindro":
			var mesh := CylinderMesh.new()
			mesh.top_radius = tamanho.x * 0.5
			mesh.bottom_radius = tamanho.x * 0.5
			mesh.height = tamanho.y
			mesh.material = material
			malha.mesh = mesh
			var forma := CylinderShape3D.new()
			forma.radius = tamanho.x * 0.5
			forma.height = tamanho.y
			colisao.shape = forma
		"esfera":
			var mesh := SphereMesh.new()
			mesh.radius = tamanho.x * 0.5
			mesh.height = tamanho.y
			mesh.material = material
			malha.mesh = mesh
			var forma := SphereShape3D.new()
			forma.radius = tamanho.x * 0.5
			colisao.shape = forma
		_:
			var mesh := BoxMesh.new()
			mesh.size = tamanho
			mesh.material = material
			malha.mesh = mesh
			var forma := BoxShape3D.new()
			forma.size = tamanho
			colisao.shape = forma
	objeto.add_child(malha)
	objeto.add_child(colisao)
