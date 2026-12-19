extends Node
## SettingsManager (autoload)
## Responsabilidade: carregar, validar, aplicar e persistir as configurações
## do usuário em user://settings.cfg. Não conhece UI nem gameplay.

signal configuracoes_mudaram

const CAMINHO_ARQUIVO := "user://settings.cfg"
const PRESETS_GRAFICOS := ["baixo", "medio", "alto", "ultra"]
const RESOLUCOES := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]

## Perfis gráficos (hardware de referência: i3-1215U / UHD / 8 GB / 1366x768).
const PERFIS := {
	"baixo": {"msaa": 0, "escala": 0.7, "sombra_atlas": 1024, "sombras": false, "distancia_visao": 60.0, "efeitos": 0, "reflexos": false, "particulas": 0.5},
	"medio": {"msaa": 1, "escala": 1.0, "sombra_atlas": 2048, "sombras": true, "distancia_visao": 100.0, "efeitos": 1, "reflexos": false, "particulas": 1.0},
	"alto": {"msaa": 2, "escala": 1.0, "sombra_atlas": 4096, "sombras": true, "distancia_visao": 160.0, "efeitos": 1, "reflexos": true, "particulas": 1.0},
	"ultra": {"msaa": 3, "escala": 1.0, "sombra_atlas": 8192, "sombras": true, "distancia_visao": 250.0, "efeitos": 2, "reflexos": true, "particulas": 1.0},
}

# Áudio (0..1)
var volume_master := 0.8
var volume_musica := 0.7
var volume_sfx := 0.9
# Controle
var sensibilidade := 0.3
var inverter_y := false
# Vídeo
var fov := 78.0
var graficos := "medio"  # "baixo" | "medio" | "alto" | "ultra"
var resolucao := Vector2i(1280, 720)
var tela_cheia := false


func _ready() -> void:
	carregar()
	aplicar()


# --- Persistência ---------------------------------------------------------

func carregar() -> void:
	var cfg := ConfigFile.new()
	var erro := cfg.load(CAMINHO_ARQUIVO)
	if erro != OK:
		# Primeira execução: sem arquivo ainda é normal.
		if erro != ERR_FILE_NOT_FOUND:
			push_warning("[SettingsManager] Não foi possível ler %s (erro %d). Usando padrões." % [CAMINHO_ARQUIVO, erro])
		return
	volume_master = clampf(cfg.get_value("audio", "volume_master", volume_master), 0.0, 1.0)
	volume_musica = clampf(cfg.get_value("audio", "volume_musica", volume_musica), 0.0, 1.0)
	volume_sfx = clampf(cfg.get_value("audio", "volume_sfx", volume_sfx), 0.0, 1.0)
	sensibilidade = clampf(cfg.get_value("controle", "sensibilidade", sensibilidade), 0.01, 2.0)
	inverter_y = bool(cfg.get_value("controle", "inverter_y", inverter_y))
	fov = clampf(cfg.get_value("video", "fov", fov), 50.0, 110.0)
	graficos = String(cfg.get_value("video", "graficos", graficos))
	if graficos not in PRESETS_GRAFICOS:
		graficos = "medio"
	var res: Variant = cfg.get_value("video", "resolucao", [resolucao.x, resolucao.y])
	if res is Array and (res as Array).size() == 2:
		resolucao = Vector2i(int(res[0]), int(res[1]))
	tela_cheia = bool(cfg.get_value("video", "tela_cheia", tela_cheia))


func salvar() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "volume_master", volume_master)
	cfg.set_value("audio", "volume_musica", volume_musica)
	cfg.set_value("audio", "volume_sfx", volume_sfx)
	cfg.set_value("controle", "sensibilidade", sensibilidade)
	cfg.set_value("controle", "inverter_y", inverter_y)
	cfg.set_value("video", "fov", fov)
	cfg.set_value("video", "graficos", graficos)
	cfg.set_value("video", "resolucao", [resolucao.x, resolucao.y])
	cfg.set_value("video", "tela_cheia", tela_cheia)
	var erro := cfg.save(CAMINHO_ARQUIVO)
	if erro != OK:
		push_warning("[SettingsManager] Falha ao salvar configurações (erro %d)." % erro)


# --- Aplicação ------------------------------------------------------------

func aplicar() -> void:
	_aplicar_audio()
	_aplicar_graficos()
	configuracoes_mudaram.emit()


func _aplicar_audio() -> void:
	var buses := {"Master": volume_master, "Music": volume_musica, "SFX": volume_sfx}
	for nome in buses:
		var idx := AudioServer.get_bus_index(nome)
		if idx < 0:
			continue  # bus opcional pode não existir
		var valor: float = buses[nome]
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(valor, 0.001)))
		AudioServer.set_bus_mute(idx, valor <= 0.001)


## Perfil gráfico atual (dicionário com sombras, distância, efeitos...).
func obter_perfil() -> Dictionary:
	return PERFIS.get(graficos, PERFIS["medio"])


func _aplicar_graficos() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var perfil: Dictionary = obter_perfil()
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X][int(perfil["msaa"])]
	vp.scaling_3d_scale = float(perfil["escala"])
	vp.positional_shadow_atlas_size = int(perfil["sombra_atlas"])
	# Resolução / tela cheia (ignorados no headless, onde não há janela).
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_size(resolucao)
		if tela_cheia:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


# --- Setters (sempre persistem) ------------------------------------------

func definir_volume_master(v: float) -> void:
	volume_master = clampf(v, 0.0, 1.0)
	aplicar()
	salvar()


func definir_volume_musica(v: float) -> void:
	volume_musica = clampf(v, 0.0, 1.0)
	aplicar()
	salvar()


func definir_volume_sfx(v: float) -> void:
	volume_sfx = clampf(v, 0.0, 1.0)
	aplicar()
	salvar()


func definir_sensibilidade(v: float) -> void:
	sensibilidade = clampf(v, 0.01, 2.0)
	salvar()
	configuracoes_mudaram.emit()


func definir_inverter_y(ativo: bool) -> void:
	inverter_y = ativo
	salvar()
	configuracoes_mudaram.emit()


func definir_fov(v: float) -> void:
	fov = clampf(v, 50.0, 110.0)
	salvar()
	configuracoes_mudaram.emit()


func definir_graficos(novo: String) -> void:
	if novo not in PRESETS_GRAFICOS:
		push_warning("[SettingsManager] Nível gráfico inválido: " + novo)
		return
	graficos = novo
	aplicar()
	salvar()


func definir_resolucao(largura: int, altura: int) -> void:
	resolucao = Vector2i(maxi(largura, 640), maxi(altura, 360))
	aplicar()
	salvar()


func definir_tela_cheia(ativo: bool) -> void:
	tela_cheia = ativo
	aplicar()
	salvar()
