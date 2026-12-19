class_name AudioImpactManager
extends Node
## Áudio espacial dos impactos: som por material, variação de tom, atenuação por
## distância (AudioStreamPlayer3D) e limitação de repetição numa janela de tempo.

var max_por_segundo := 6
var tocados := 0
var ignorados := 0
var ultimo_som := ""

var _tempos: Array = []


func tocar(superficie: int, posicao: Vector3, intensidade := 1.0) -> void:
	var agora := Engine.get_physics_frames() / 60.0
	_tempos = _tempos.filter(func(t: float) -> bool: return agora - t < 1.0)
	if _tempos.size() >= max_por_segundo:
		ignorados += 1
		return
	_tempos.append(agora)
	tocados += 1
	ultimo_som = SurfaceDetection.som(superficie)
	var volume := lerpf(-22.0, -4.0, clampf(intensidade, 0.0, 1.0))
	AudioManager.tocar_espacial(ultimo_som, posicao, "objetos", volume)


func tocar_categoria(nome_som: String, posicao: Vector3, categoria: String, volume_db := -8.0) -> void:
	var agora := Engine.get_physics_frames() / 60.0
	_tempos = _tempos.filter(func(t: float) -> bool: return agora - t < 1.0)
	if _tempos.size() >= max_por_segundo:
		ignorados += 1
		return
	_tempos.append(agora)
	tocados += 1
	ultimo_som = nome_som
	AudioManager.tocar_espacial(nome_som, posicao, categoria, volume_db)
