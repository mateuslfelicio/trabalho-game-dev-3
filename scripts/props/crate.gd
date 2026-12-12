extends RigidBody3D
## Caixa física: pode ser empurrada, levar tiro e ser destruída.

@export var max_health := 40

@onready var health := max_health


func take_damage(amount: int) -> void:
	health -= amount
	if health <= 0:
		queue_free()
