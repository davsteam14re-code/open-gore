extends Node
## SaveManager (autoload)
## Responsabilidade: persistir progresso e personalização do jogador em
## user://save_data.json, com versão de dados, validação e recuperação de
## arquivo inválido (o arquivo corrompido é preservado como .corrompido).
## Também oferece novo jogo / continuar / reiniciar.

signal dados_mudaram

const CAMINHO := "user://save_data.json"
const VERSAO := 2
const MAPA_PADRAO := "res://scenes/maps/test_room.tscn"

## Dados da sessão (sempre completos, mesmo sem arquivo salvo).
var dados := {}


func _ready() -> void:
	dados = _padrao()
	carregar()


## Estrutura padrão de um save novo.
func _padrao() -> Dictionary:
	return {
		"versao": VERSAO,
		"ultimo_mapa": MAPA_PADRAO,
		"tiros": 0,
		"acertos": 0,
		"ragdolls": 0,
		"partidas": 0,
		"cores": {
			"pele": "#c98e6b",
			"cabelo": "#3a2a1d",
			"superior": "#2f7d4f",
			"inferior": "#2b3d5c",
			"calcado": "#23242a",
			"extra": "#202024",
		},
		"roupas": {},
	}


func tem_save() -> bool:
	return FileAccess.file_exists(CAMINHO)


## Começa um jogo novo: progresso zerado (mantém o arquivo válido).
func novo_jogo() -> void:
	dados = _padrao()
	dados["partidas"] = 1
	salvar()
	dados_mudaram.emit()


## Reinicia o progresso (equivalente a novo jogo).
func reiniciar() -> void:
	novo_jogo()


## Mapa para continuar (último jogado, se o arquivo existir).
func mapa_para_continuar() -> String:
	var caminho := String(dados.get("ultimo_mapa", MAPA_PADRAO))
	if not ResourceLoader.exists(caminho):
		return MAPA_PADRAO
	return caminho


# --- Persistência ---------------------------------------------------------

func carregar() -> void:
	if not FileAccess.file_exists(CAMINHO):
		return
	var arquivo := FileAccess.open(CAMINHO, FileAccess.READ)
	if arquivo == null:
		push_warning("[SaveManager] Não foi possível abrir %s (erro %d)." % [CAMINHO, FileAccess.get_open_error()])
		return
	var texto := arquivo.get_as_text()
	arquivo.close()
	var json := JSON.new()
	if json.parse(texto) != OK or typeof(json.data) != TYPE_DICTIONARY:
		var linha := json.get_error_line()
		var motivo := json.get_error_message() if json.get_error_message() != "" else "formato inesperado"
		_recuperar_arquivo_invalido(texto, "linha %d: %s" % [linha, motivo])
		return
	dados = _validar(json.data)


## Arquivo inválido: guarda uma cópia e reescreve um save padrão válido.
func _recuperar_arquivo_invalido(texto: String, motivo: String) -> void:
	push_warning("[SaveManager] Save inválido (%s); recuperando com um novo." % motivo)
	var backup := FileAccess.open(CAMINHO + ".corrompido", FileAccess.WRITE)
	if backup != null:
		backup.store_string(texto)
		backup.close()
	dados = _padrao()
	salvar()


## Valida e mescla os dados lidos com os padrões (nunca perde chaves).
func _validar(lido: Dictionary) -> Dictionary:
	var resultado := _padrao()
	var versao := int(lido.get("versao", 0))
	if versao > VERSAO:
		push_warning("[SaveManager] Save de versão mais nova (%d > %d); mantendo padrões." % [versao, VERSAO])
		return resultado
	# Versões antigas são migradas chave a chave sobre os padrões.
	for chave in lido:
		if not resultado.has(chave):
			continue
		var valor: Variant = lido[chave]
		match chave:
			"versao", "tiros", "acertos", "ragdolls", "partidas":
				resultado[chave] = maxi(int(valor), 0)
			"ultimo_mapa":
				var caminho := str(valor)
				resultado[chave] = caminho if not caminho.is_empty() else MAPA_PADRAO
			"cores":
				if valor is Dictionary:
					var cores: Dictionary = resultado["cores"]
					for grupo in (valor as Dictionary):
						var cor_txt := String((valor as Dictionary)[grupo])
						if Color.from_string(cor_txt, Color.TRANSPARENT).a > 0.0:
							cores[String(grupo)] = cor_txt
					resultado["cores"] = cores
			"roupas":
				if valor is Dictionary:
					resultado[chave] = (valor as Dictionary).duplicate()
			_:
				resultado[chave] = valor
	resultado["versao"] = VERSAO
	return resultado


func salvar() -> void:
	var arquivo := FileAccess.open(CAMINHO, FileAccess.WRITE)
	if arquivo == null:
		push_warning("[SaveManager] Não foi possível gravar %s (erro %d)." % [CAMINHO, FileAccess.get_open_error()])
		return
	dados["versao"] = VERSAO
	arquivo.store_string(JSON.stringify(dados, "\t"))
	arquivo.close()
	dados_mudaram.emit()


func registrar_mapa(caminho: String) -> void:
	dados["ultimo_mapa"] = caminho
	salvar()


func registrar_estatistica(chave: String, incremento := 1) -> void:
	dados[chave] = int(dados.get(chave, 0)) + incremento
	salvar()


# --- Personalização -------------------------------------------------------

func get_cor(nome: String, padrao: Color) -> Color:
	var cores: Dictionary = dados.get("cores", {})
	var txt := String(cores.get(nome, ""))
	if txt.is_empty():
		return padrao
	return Color.from_string(txt, padrao)


func definir_cor(nome: String, cor: Color) -> void:
	if typeof(dados.get("cores")) != TYPE_DICTIONARY:
		dados["cores"] = {}
	dados["cores"][nome] = cor.to_html(false)
	salvar()


func apagar() -> void:
	var dir := DirAccess.open("user://")
	if dir == null:
		push_warning("[SaveManager] Diretório user:// indisponível.")
		return
	var erro := dir.remove("save_data.json")
	if erro != OK and erro != ERR_FILE_NOT_FOUND:
		push_warning("[SaveManager] Falha ao apagar o save (erro %d)." % erro)
	dados = _padrao()
	dados["cores"] = {}
	salvar()
