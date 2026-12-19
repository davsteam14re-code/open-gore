class_name Interactable
extends Node3D
## Base para objetos interativos. O Interactor procura um ancestral com estes metodos.

var prompt := "Interagir"
var enabled := true


func get_prompt() -> String:
	return prompt


func can_interact() -> bool:
	return enabled


func interact(_player: Node) -> void:
	pass
