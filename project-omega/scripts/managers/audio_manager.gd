extends Node
## AudioManager (autoload)
## Responsabilidade: gerar SFX proceduralmente (sem assets externos) e
## tocá-los num pool de AudioStreamPlayers, com tolerância a falhas.

const TAXA := 22050
const MAX_JOGADORES := 8
const MAX_ESPACIAIS := 16

var _streams := {}
var _jogadores: Array[AudioStreamPlayer] = []
var _indice := 0
var _espaciais: Array[AudioStreamPlayer3D] = []
var _indice_espacial := 0
## Volumes individuais por categoria (dB).
var volumes := {
	"interface": 0.0, "passos": 0.0, "portas": 0.0, "objetos": 0.0,
	"veiculos": 0.0, "avioes": 0.0, "helicopteros": 0.0, "ambiente": 0.0, "clima": 0.0,
}


func _ready() -> void:
	for i in MAX_JOGADORES:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_jogadores.append(p)
	# Sons sintetizados uma única vez.
	_streams["tiro"] = _gerar_ruido(0.16, 180.0, 0.9)
	_streams["impacto"] = _gerar_ruido(0.10, 90.0, 0.5)
	_streams["recarga"] = _gerar_bip(0.06, 900.0, 0.4)
	_streams["porta"] = _gerar_ruido(0.35, 70.0, 0.35)
	_streams["ragdoll"] = _gerar_ruido(0.12, 120.0, 0.4)
	# Sons por material de objeto (ETAPA 5).
	_streams["madeira"] = _gerar_ruido(0.12, 150.0, 0.45)
	_streams["metal"] = _gerar_bip(0.22, 1150.0, 0.18)
	_streams["vidro"] = _gerar_bip(0.16, 2100.0, 0.16)
	_streams["plastico"] = _gerar_ruido(0.08, 320.0, 0.3)
	_streams["tecido"] = _gerar_ruido(0.12, 55.0, 0.16)
	_streams["papelao"] = _gerar_ruido(0.1, 110.0, 0.25)
	_streams["seta"] = _gerar_bip(0.05, 1400.0, 0.2)
	_streams["buzina"] = _gerar_bip(0.5, 420.0, 0.22)


func tocar(nome: String, volume_db := 0.0, variacao_pitch := 0.06) -> void:
	if not _streams.has(nome):
		push_warning("[AudioManager] SFX desconhecido: " + nome)
		return
	if _jogadores.is_empty():
		return
	var p := _jogadores[_indice]
	_indice = (_indice + 1) % _jogadores.size()
	p.stream = _streams[nome]
	p.volume_db = volume_db + float(volumes.get("interface", 0.0))
	p.pitch_scale = 1.0 + randf_range(-variacao_pitch, variacao_pitch)
	p.play()


# --- Áudio espacial (ETAPA 8) ------------------------------------------------

## Pool fixo de emissores 3D com atenuação por distância.
func tocar_espacial(nome: String, posicao: Vector3, categoria := "objetos", volume_db := 0.0) -> AudioStreamPlayer3D:
	if not _streams.has(nome):
		return null
	var p := _obter_jogador_espacial()
	if p == null:
		return null
	p.stream = _streams[nome]
	p.global_position = posicao
	p.volume_db = volume_db + float(volumes.get(categoria, 0.0))
	p.pitch_scale = 1.0 + randf_range(-0.05, 0.05)
	p.play()
	return p


func _obter_jogador_espacial() -> AudioStreamPlayer3D:
	if _espaciais.size() < MAX_ESPACIAIS:
		var p := AudioStreamPlayer3D.new()
		p.bus = "Master"
		p.unit_size = 8.0
		p.max_distance = 40.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(p)
		_espaciais.append(p)
		return _espaciais[_espaciais.size() - 1]
	# Pool cheio: reusa o mais antigo (round-robin).
	var escolhido := _espaciais[_indice_espacial]
	_indice_espacial = (_indice_espacial + 1) % _espaciais.size()
	return escolhido


## Passos por material, posicionados no espaço.
func passos(material: String, posicao: Vector3) -> void:
	var som := BibliotecaObjetos.som_do_material(material)
	tocar_espacial(som, posicao, "passos", -14.0)


## Volume por categoria em dB (interface, passos, portas, objetos, veiculos,
## avioes, helicopteros, ambiente, clima).
func definir_volume(categoria: String, db: float) -> void:
	volumes[categoria] = db


func volume(categoria: String) -> float:
	return float(volumes.get(categoria, 0.0))


func jogadores_espaciais() -> int:
	return _espaciais.size()


# --- Síntese --------------------------------------------------------------

## Ruído com envelope exponencial + componente tonal: tiro/impacto.
func _gerar_ruido(duracao: float, tom: float, energia: float) -> AudioStreamWAV:
	var n := int(TAXA * duracao)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(tom)
	for i in n:
		var t := float(i) / TAXA
		var env := exp(-t * (duracao * 26.0))
		var amostra := rng.randf_range(-1.0, 1.0) * env * energia * 0.7
		amostra += sin(TAU * tom * t) * env * energia * 0.5
		bytes.encode_s16(i * 2, int(clampf(amostra, -1.0, 1.0) * 32767.0))
	return _empacotar_wav(bytes)


## Bipe curto em senoide: recarga/clique.
func _gerar_bip(duracao: float, frequencia: float, energia: float) -> AudioStreamWAV:
	var n := int(TAXA * duracao)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		var t := float(i) / TAXA
		var env := exp(-t * (duracao * 40.0))
		var amostra := sin(TAU * frequencia * t) * env * energia
		bytes.encode_s16(i * 2, int(clampf(amostra, -1.0, 1.0) * 32767.0))
	return _empacotar_wav(bytes)


func _empacotar_wav(bytes: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = TAXA
	wav.stereo = false
	wav.data = bytes
	return wav
