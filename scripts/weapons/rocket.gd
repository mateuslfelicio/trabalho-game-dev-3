class_name Rocket
extends RigidBody3D
## Foguete: corpo físico sem gravidade que explode ao tocar em algo (ou ao fim do tempo de vida).

@export var speed := 28.0
@export var lifetime := 5.0
@export var explosion_scene: PackedScene

var shooter: Node3D
var _exploded := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	$ImpactArea.area_entered.connect(_on_area_entered)
	get_tree().create_timer(lifetime).timeout.connect(explode)


func launch(direction: Vector3, from: Node3D) -> void:
	shooter = from
	linear_velocity = direction * speed
	if absf(direction.dot(Vector3.UP)) < 0.99:
		look_at(global_position + direction)


func _on_body_entered(_body: Node) -> void:
	# A colisão chega no meio do passo de física; a explosão é criada depois dele.
	explode.call_deferred()


func _on_area_entered(area: Area3D) -> void:
	if area.name == "DetectionArea":
		return
	explode.call_deferred()


func explode() -> void:
	if _exploded:
		return
	_exploded = true
	var explosion: Explosion = explosion_scene.instantiate()
	explosion.source = shooter
	get_parent().add_child(explosion)
	explosion.global_position = global_position
	queue_free()
