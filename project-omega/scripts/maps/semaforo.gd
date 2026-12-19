class_name Semaforo
extends Node3D
## Semáforo de rua: poste com três luzes emissivas que ciclam
## verde -> amarelo -> vermelho (com duração por fase). Estado consultável.

const DURACAO := {"verde": 4.0, "amarelo": 1.2, "vermelho": 4.0}

var fase := 0
var tempo := 0.0
var estado_luz := "verde"

var _luzes := {}


func _ready() -> void:
	_construir()


func _construir() -> void:
	RoomBuilder.caixa_estatica(self, "Poste", Vector3(0.14, 4.2, 0.14), Vector3(0, 2.1, 0), Color(0.18, 0.18, 0.2))
	RoomBuilder.caixa_estatica(self, "Caixa", Vector3(0.4, 1.1, 0.3), Vector3(0, 4.0, 0), Color(0.1, 0.1, 0.12))
	for i in 3:
		var nome: String = ["vermelho", "amarelo", "verde"][i]
		var cor: Color = {"vermelho": Color(1, 0.1, 0.08), "amarelo": Color(1, 0.75, 0.1), "verde": Color(0.15, 1, 0.3)}[nome]
		var esfera := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.12
		mesh.height = 0.24
		var mat := StandardMaterial3D.new()
		mat.albedo_color = cor
		mat.emission_enabled = true
		mat.emission = cor
		mesh.material = mat
		esfera.mesh = mesh
		esfera.position = Vector3(0, 4.4 - i * 0.34, -0.17)
		add_child(esfera)
		_luzes[nome] = mat
	_aplicar()


func _process(delta: float) -> void:
	tempo += delta
	if tempo >= float(DURACAO[estado_luz]):
		tempo = 0.0
		match estado_luz:
			"verde":
				estado_luz = "amarelo"
			"amarelo":
				estado_luz = "vermelho"
			_:
				estado_luz = "verde"
		_aplicar()


func _aplicar() -> void:
	for nome in _luzes:
		(_luzes[nome] as StandardMaterial3D).emission_energy_multiplier = 1.2 if nome == estado_luz else 0.03
