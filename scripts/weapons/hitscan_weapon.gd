class_name HitscanWeapon
extends Weapon
## Arma de tiro instantâneo: lança raios a partir do centro da câmera.
## Com pellets > 1 vira uma escopeta (vários raios com dispersão).

@export_group("Hitscan")
## Dano de cada projétil (pellet).
@export var damage := 10
@export var pellets := 1
## Abertura máxima do cone de dispersão (graus).
@export var spread_degrees := 0.0
@export var max_range := 100.0
## Impulso aplicado em objetos físicos atingidos.
@export var impact_force := 2.0
@export_flags_3d_physics var hit_mask := 5

var _impact_mesh: SphereMesh


func _ready() -> void:
	super()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.85, 0.4)
	_impact_mesh = SphereMesh.new()
	_impact_mesh.radius = 0.04
	_impact_mesh.height = 0.08
	_impact_mesh.material = material


func _fire() -> void:
	var space := get_world_3d().direct_space_state
	var origin := camera.global_position
	for i in pellets:
		var direction := _spread_direction()
		var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * max_range, hit_mask, [shooter.get_rid()])
		query.collide_with_areas = true
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			_apply_hit(hit, direction)


## Direção aleatória dentro de um cone em volta da mira.
func _spread_direction() -> Vector3:
	var aim_basis := camera.global_basis
	var forward := -aim_basis.z
	if spread_degrees <= 0.0:
		return forward
	var angle := randf() * TAU
	var radius := tan(deg_to_rad(spread_degrees)) * sqrt(randf())
	return (forward + aim_basis.x * cos(angle) * radius + aim_basis.y * sin(angle) * radius).normalized()


func _apply_hit(hit: Dictionary, direction: Vector3) -> void:
	var collider: Object = hit.collider
	var damage_target := collider as Node
	while damage_target != null:
		if damage_target.has_method("take_damage"):
			damage_target.call("take_damage", damage)
			break
		damage_target = damage_target.get_parent()
	if collider is RigidBody3D:
		collider.apply_impulse(direction * impact_force, hit.position - collider.global_position)
	_spawn_impact(hit.position, hit.normal)


func _spawn_impact(at: Vector3, normal: Vector3) -> void:
	var impact := MeshInstance3D.new()
	impact.mesh = _impact_mesh
	get_tree().current_scene.add_child(impact)
	impact.global_position = at + normal * 0.02
	var tween := impact.create_tween()
	tween.tween_property(impact, "scale", Vector3.ZERO, 0.25)
	tween.tween_callback(impact.queue_free)
