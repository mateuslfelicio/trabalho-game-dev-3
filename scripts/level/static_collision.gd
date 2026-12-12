extends Node
## Gera colisão estática para todas as malhas dentro dos nós em `roots`.
## Os modelos importados do cenário (prédios, barreiras, props) não têm colisão própria;
## este nó cria um StaticBody3D com uma forma trimesh por malha, já na posição do mundo.

## Nós cujas malhas (incluindo as de cenas instanciadas) recebem colisão.
@export var roots: Array[Node3D] = []
## Malhas cujo nome contém algum destes textos são ignoradas.
@export var ignored_names: PackedStringArray = []


func _ready() -> void:
	var body := StaticBody3D.new()
	body.name = "ScenarioCollision"
	for root in roots:
		for mesh_instance: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			if mesh_instance.mesh and mesh_instance.is_visible_in_tree() and not _is_ignored(mesh_instance):
				body.add_child(_create_shape(mesh_instance))
	add_child(body)


## Os triângulos já são levados para o espaço do mundo, então escala não uniforme
## (ex.: as árvores) não é problema para a física.
func _create_shape(mesh_instance: MeshInstance3D) -> CollisionShape3D:
	var faces := mesh_instance.mesh.get_faces()
	var to_world := mesh_instance.global_transform
	for i in faces.size():
		faces[i] = to_world * faces[i]
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	# Planos de um lado só (placas, folhas) também bloqueiam por trás.
	shape.backface_collision = true
	var collision := CollisionShape3D.new()
	collision.shape = shape
	return collision


func _is_ignored(mesh_instance: MeshInstance3D) -> bool:
	for pattern in ignored_names:
		if pattern in mesh_instance.name:
			return true
	return false
