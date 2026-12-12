extends RigidBody3D
## Caixa física: pode ser empurrada, levar tiro e ser quebrada.
## Ao quebrar, cria o efeito de quebra e, se configurado, solta um item (ex.: munição).

@export var max_health := 40
## Item que aparece no lugar da caixa quando ela quebra. Vazio = não solta nada.
@export var drop_scene: PackedScene
@export var break_effect_scene: PackedScene

@onready var health := max_health


func take_damage(amount: int) -> void:
	if health <= 0:
		return
	health -= amount
	if health <= 0:
		_break()


func _break() -> void:
	for scene in [break_effect_scene, drop_scene]:
		if scene:
			var spawned: Node3D = scene.instantiate()
			get_parent().add_child(spawned)
			spawned.global_position = global_position
	queue_free()
