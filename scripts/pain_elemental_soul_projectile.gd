class_name PainElementalSoulProjectile
extends Area3D

@export var speed := 9.0
@export var lifetime := 7.0
@export var lost_soul_scene: PackedScene

var _direction := Vector3.ZERO
var _spent := false


func _ready() -> void:
	assert(lost_soul_scene != null, "Special projectile requires a Lost Soul scene")
	add_to_group("enemy_spawner_projectiles")
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(lifetime).timeout.connect(queue_free)


func launch(direction: Vector3) -> void:
	_direction = direction.normalized()


func _physics_process(delta: float) -> void:
	if _direction.length_squared() > 0.0:
		global_position += _direction * speed * delta


func _on_body_entered(_body: Node3D) -> void:
	if _spent:
		return
	_spent = true

	var lost_soul := lost_soul_scene.instantiate() as LostSoul
	assert(lost_soul != null, "Lost Soul scene root must use LostSoul")
	var current_scene := get_tree().current_scene as Node3D
	assert(current_scene != null, "Lost Soul projectile requires a Node3D current scene")
	lost_soul.position = current_scene.to_local(global_position)
	current_scene.add_child(lost_soul)
	lost_soul.start_hunting()
	queue_free()
