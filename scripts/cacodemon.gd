extends Node3D

@export var hp := 150
@export var walk_speed := 1.5
@export var walk_duration := 3.0
@export var wander_radius := 3.0
@export var aim_duration := 0.6
@export var shots_per_burst := 3
@export var shot_interval := 0.3
@export var projectile_scene: PackedScene
@export var projectile_spawn_height := 0.35
@export var player_target_height := 1.0
@export var turn_speed := 5.0

enum State { WAITING, WALKING, AIMING, FIRING }

var _state := State.WAITING
var _state_time_left := 0.0
var _wander_target := Vector3.ZERO
var _shots_remaining := 0
var _shot_time_left := 0.0


func _ready() -> void:
	assert(projectile_scene != null, "Cacodemon requires a projectile scene")
	$DetectionArea.body_entered.connect(_on_detection_area_body_entered)


func _physics_process(delta: float) -> void:
	if _state == State.WAITING:
		return

	var player := GameManager.character as Player
	if not is_instance_valid(player):
		return

	_face_player(player, delta)
	match _state:
		State.WALKING:
			_update_walking(player, delta)
		State.AIMING:
			_update_aiming(player, delta)
		State.FIRING:
			_update_firing(player, delta)


func _on_detection_area_body_entered(body: Node3D) -> void:
	if body == GameManager.character and _state == State.WAITING:
		_begin_walking(body as Player)


func _begin_walking(player: Player) -> void:
	_state = State.WALKING
	_state_time_left = walk_duration
	_choose_wander_target(player)


func _update_walking(player: Player, delta: float) -> void:
	_state_time_left -= delta
	var offset := _horizontal_offset(_wander_target)
	if offset.length_squared() <= 0.25:
		_choose_wander_target(player)
		offset = _horizontal_offset(_wander_target)

	if offset.length_squared() > 0.25:
		global_position += offset.normalized() * minf(walk_speed * delta, offset.length())

	if _state_time_left <= 0.0:
		_state = State.AIMING
		_state_time_left = aim_duration


func _choose_wander_target(player: Player) -> void:
	var angle := randf_range(0.0, TAU)
	var radius := randf_range(1.0, maxf(wander_radius, 1.0))
	_wander_target = player.global_position + Vector3(cos(angle), 0.0, sin(angle)) * radius
	_wander_target.y = global_position.y


func _update_aiming(player: Player, delta: float) -> void:
	_state_time_left -= delta
	if _state_time_left <= 0.0:
		_begin_burst(player)


func _begin_burst(player: Player) -> void:
	_shots_remaining = maxi(shots_per_burst, 0)
	if _shots_remaining == 0:
		_begin_walking(player)
		return

	_state = State.FIRING
	_shot_time_left = 0.0


func _update_firing(player: Player, delta: float) -> void:
	_shot_time_left -= delta
	if _shot_time_left > 0.0:
		return

	_fire_projectile(player)
	_shots_remaining -= 1
	if _shots_remaining == 0:
		_begin_walking(player)
	else:
		_shot_time_left = shot_interval


func _fire_projectile(player: Player) -> void:
	var projectile := projectile_scene.instantiate() as CacodemonProjectile
	assert(projectile != null, "Cacodemon projectile_scene must use CacodemonProjectile")

	var spawn_position := global_position + Vector3.UP * projectile_spawn_height
	var target_position := player.global_position + Vector3.UP * player_target_height
	var direction := target_position - spawn_position
	if direction.length_squared() <= 0.0001:
		return

	get_tree().current_scene.add_child(projectile)
	projectile.global_position = spawn_position
	projectile.launch(direction.normalized())


func _face_player(player: Player, delta: float) -> void:
	var direction := player.global_position - global_position
	if direction.length_squared() <= 0.0001:
		return

	var current_transform := global_transform
	var original_scale := current_transform.basis.get_scale()
	var current_basis := current_transform.basis.orthonormalized()
	var current_forward := current_basis.x
	var current_yaw := atan2(-current_forward.z, current_forward.x)
	var current_pitch := asin(clampf(current_forward.y, -1.0, 1.0))
	var horizontal_distance := Vector2(direction.x, direction.z).length()
	var target_yaw := current_yaw
	if horizontal_distance > 0.0001:
		target_yaw = atan2(-direction.z, direction.x)
	var target_pitch := atan2(direction.y, horizontal_distance)
	var weight := clampf(delta * turn_speed, 0.0, 1.0)
	var yaw := lerp_angle(current_yaw, target_yaw, weight)
	var pitch := lerpf(current_pitch, target_pitch, weight)
	var yaw_basis := Basis(Vector3.UP, yaw)
	var pitch_basis := Basis(Vector3(0.0, 0.0, 1.0), pitch)
	current_transform.basis = (yaw_basis * pitch_basis).scaled(original_scale)
	global_transform = current_transform


func _horizontal_offset(point: Vector3) -> Vector3:
	var offset := point - global_position
	offset.y = 0.0
	return offset


func take_damage(amount: int) -> void:
	if amount <= 0 or hp <= 0:
		return
	hp -= amount
	if hp <= 0:
		queue_free()
