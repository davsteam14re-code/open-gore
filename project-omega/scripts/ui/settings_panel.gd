extends Control
## Painel de configurações, reutilizado no menu principal e na pausa.
## Aplica e persiste: áudio (geral/música/efeitos), controles (sensibilidade,
## inverter Y), câmera (FOV), gráficos (presets) e vídeo (resolução, tela cheia).

@onready var _volume: HSlider = $Centro/Painel/Margem/Box/Grade/Volume
@onready var _musica: HSlider = $Centro/Painel/Margem/Box/Grade/Musica
@onready var _sfx: HSlider = $Centro/Painel/Margem/Box/Grade/Sfx
@onready var _sens: HSlider = $Centro/Painel/Margem/Box/Grade/Sensibilidade
@onready var _fov: HSlider = $Centro/Painel/Margem/Box/Grade/Fov
@onready var _graficos: OptionButton = $Centro/Painel/Margem/Box/Grade/Graficos
@onready var _resolucao: OptionButton = $Centro/Painel/Margem/Box/Grade/Resolucao
@onready var _tela_cheia: CheckButton = $Centro/Painel/Margem/Box/Grade/TelaCheia
@onready var _inverter: CheckButton = $Centro/Painel/Margem/Box/Grade/InverterY


func _ready() -> void:
	_graficos.clear()
	for preset in SettingsManager.PRESETS_GRAFICOS:
		_graficos.add_item(String(preset).capitalize())
	_resolucao.clear()
	for res in SettingsManager.RESOLUCOES:
		_resolucao.add_item("%d x %d" % [(res as Vector2i).x, (res as Vector2i).y])
	_sincronizar()

	_volume.value_changed.connect(func(v: float) -> void: SettingsManager.definir_volume_master(v / 100.0))
	_musica.value_changed.connect(func(v: float) -> void: SettingsManager.definir_volume_musica(v / 100.0))
	_sfx.value_changed.connect(func(v: float) -> void: SettingsManager.definir_volume_sfx(v / 100.0))
	_sens.value_changed.connect(func(v: float) -> void: SettingsManager.definir_sensibilidade(v / 100.0))
	_fov.value_changed.connect(func(v: float) -> void: SettingsManager.definir_fov(v))
	_graficos.item_selected.connect(func(i: int) -> void: SettingsManager.definir_graficos(SettingsManager.PRESETS_GRAFICOS[i]))
	_resolucao.item_selected.connect(func(i: int) -> void:
		var res: Vector2i = SettingsManager.RESOLUCOES[i]
		SettingsManager.definir_resolucao(res.x, res.y))
	_tela_cheia.toggled.connect(func(ativo: bool) -> void: SettingsManager.definir_tela_cheia(ativo))
	_inverter.toggled.connect(func(ativo: bool) -> void: SettingsManager.definir_inverter_y(ativo))
	$Centro/Painel/Margem/Box/Voltar.pressed.connect(func() -> void: UIManager.fechar())


## Copia os valores atuais do SettingsManager para os controles (sem emitir sinais).
func _sincronizar() -> void:
	_volume.set_value_no_signal(SettingsManager.volume_master * 100.0)
	_musica.set_value_no_signal(SettingsManager.volume_musica * 100.0)
	_sfx.set_value_no_signal(SettingsManager.volume_sfx * 100.0)
	_sens.set_value_no_signal(SettingsManager.sensibilidade * 100.0)
	_fov.set_value_no_signal(SettingsManager.fov)
	_inverter.set_pressed_no_signal(SettingsManager.inverter_y)
	_tela_cheia.set_pressed_no_signal(SettingsManager.tela_cheia)
	var indice_g := SettingsManager.PRESETS_GRAFICOS.find(SettingsManager.graficos)
	_graficos.select(maxi(indice_g, 0))
	var indice_r := SettingsManager.RESOLUCOES.find(SettingsManager.resolucao)
	_resolucao.select(maxi(indice_r, 0))
