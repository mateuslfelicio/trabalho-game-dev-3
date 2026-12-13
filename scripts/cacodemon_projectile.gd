class_name CacodemonProjectile
extends Area3D

@export var speed := 12.0
@export var damage := 15
@export var lifetime := 5.0

var _direction := Vector3.ZERO
var _spent := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(lifetime).timeout.connect(queue_free)


func launch(direction: Vector3) -> void:
	_direction = direction.normalized()


func _physics_process(delta: float) -> void:
	if _direction.length_squared() > 0.0:
		global_position += _direction * speed * delta


func _on_body_entered(body: Node3D) -> void:
	if _spent:
		return
	_spent = true
	var player := body as Player
	if player != null:
		player.take_damage(damage)
	queue_free()
