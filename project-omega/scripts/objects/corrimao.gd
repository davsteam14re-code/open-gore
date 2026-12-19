class_name Corrimao
extends Node3D
## Corrimão: barra horizontal e postes verticais com colisão.

var comprimento := 0.0


func construir(tamanho := 3.0, altura := 1.0, postes := 4, inclinacao := 0.0) -> void:
	comprimento = tamanho
	var cor := Color(0.35, 0.36, 0.4)
	var corpo := StaticBody3D.new()
	corpo.name = "Corpo"
	corpo.collision_layer = RoomBuilder.CAMADA_MUNDO
	corpo.collision_mask = 0
	add_child(corpo)
	# Barra (inclinada opcionalmente).
	var barra := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(tamanho, 0.07, 0.07)
	mesh.material = RoomBuilder.material(cor, 0.6, 0.4)
	barra.mesh = mesh
	barra.position = Vector3(0, altura, 0)
	barra.rotation.z = inclinacao
	corpo.add_child(barra)
	var col := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(tamanho, 0.07, 0.07)
	col.shape = forma
	col.position = barra.position
	col.rotation.z = inclinacao
	corpo.add_child(col)
	# Postes.
	for i in postes:
		var x := -tamanho * 0.5 + tamanho * float(i) / maxf(postes - 1, 1)
		var altura_poste := altura + maxf(0.0, x * sin(inclinacao))
		var poste := MeshInstance3D.new()
		var mesh2 := BoxMesh.new()
		mesh2.size = Vector3(0.06, altura_poste, 0.06)
		mesh2.material = RoomBuilder.material(cor, 0.6, 0.4)
		poste.mesh = mesh2
		poste.position = Vector3(x, altura_poste * 0.5, 0)
		corpo.add_child(poste)
		var col2 := CollisionShape3D.new()
		var forma2 := BoxShape3D.new()
		forma2.size = Vector3(0.06, altura_poste, 0.06)
		col2.shape = forma2
		col2.position = poste.position
		corpo.add_child(col2)
