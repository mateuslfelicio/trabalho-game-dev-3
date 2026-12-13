class_name Explosion
extends Node3D
## Explosão: causa dano e empurra tudo dentro do raio, diminuindo com a distância.

@export var radius := 4.0
@export var damage := 100
@export var force := 12.0
## Fração do dano que quem disparou recebe da própria explosão.
@export_range(0.0, 1.0) var self_damage_scale := 0.3
@export_flags_3d_physics var affect_mask := 7

## Quem causou a explosão (pode ser null).
var source: Node3D
var _applied := false

@onready var flash: MeshInstance3D = $Flash
@onready var light: OmniLight3D = $Light
@onready var audio: AudioStreamPlayer3D = $Audio


func _ready() -> void:
	audio.play()
	_animate()


func _physics_process(_delta: float) -> void:
	# Consultas ao espaço físico são feitas dentro do passo de física.
	if not _applied:
		_applied = true
		_apply_blast()


func _apply_blast() -> void:
	var shape := SphereShape3D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = global_transform
	query.collision_mask = affect_mask
	query.collide_with_areas = true

	var damaged_targets: Dictionary = {}
	for result in get_world_3d().direct_space_state.intersect_shape(query, 32):
		var body := result.collider as Node3D
		if body == null:
			continue
		var offset := body.global_position - global_position
		var falloff := clampf(1.0 - offset.length() / radius, 0.0, 1.0)
		var direction := (offset + Vector3.UP * 0.5).normalized()

		var damage_target: Node = body
		while damage_target != null and not damage_target.has_method("take_damage"):
			damage_target = damage_target.get_parent()
		if damage_target != null and not damaged_targets.has(damage_target):
			damaged_targets[damage_target] = true
			var multiplier := self_damage_scale if damage_target == source else 1.0
			damage_target.call("take_damage", roundi(damage * falloff * multiplier))
		if body is RigidBody3D:
			body.apply_central_impulse(direction * force * falloff)
		elif body.has_method("apply_knockback"):
			body.apply_knockback(direction * force * falloff)


func _animate() -> void:
	var material := flash.material_override.duplicate() as StandardMaterial3D
	flash.material_override = material
	flash.scale = Vector3.ONE * 0.2

	var tween := create_tween().set_parallel()
	tween.tween_property(flash, "scale", Vector3.ONE * radius * 0.5, 0.15).set_ease(Tween.EASE_OUT)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.4).set_delay(0.1)
	tween.tween_property(light, "light_energy", 0.0, 0.5)
	tween.chain().tween_interval(1.2)
	tween.chain().tween_callback(queue_free)
