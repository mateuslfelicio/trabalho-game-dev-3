class_name ProjectileWeapon
extends Weapon
## Arma que dispara um projétil físico (ex.: lança-foguetes).
## O projétil sai do cano em direção ao ponto que está no centro da mira.

@export_group("Projétil")
## Cena do projétil. Precisa ter um método launch(direction: Vector3, shooter: Node3D).
@export var projectile_scene: PackedScene
@export var aim_range := 200.0
@export_flags_3d_physics var aim_mask := 5


func _fire() -> void:
	var target := _get_aim_point()
	var projectile := projectile_scene.instantiate()
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = muzzle.global_position
	projectile.launch((target - muzzle.global_position).normalized(), shooter)


func _get_aim_point() -> Vector3:
	var origin := camera.global_position
	var end := origin - camera.global_basis.z * aim_range
	var query := PhysicsRayQueryParameters3D.create(origin, end, aim_mask, [shooter.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if not hit.is_empty() else end
