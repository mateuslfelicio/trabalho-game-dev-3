extends Node3D

@export var hp := 150
@export var walk_speed := 1.5
@export var attack_range := 20.0
@export var aim_duration := 0.8
@export var shots_per_burst := 2
@export var shot_interval := 0.4
@export var projectile_scene: PackedScene
@export var projectile_spawn_height := 0.35
@export var player_target_height := 1.0
@export var turn_speed := 5.0
@export_group("Sounds")
@export var sight_sound: AudioStream
@export var nearby_sound: AudioStream
@export var attack_sound: AudioStream
@export var injured_sound: AudioStream
@export var death_sound: AudioStream
@export var nearby_interval_min := 4.0
@export var nearby_interval_max := 8.0
@export var injured_sound_cooldown := 0.3

enum State { APPROACHING, AIMING, FIRING }

var _state := State.AIMING
var _state_time_left := 0.0
var _shots_remaining := 0
var _shot_time_left := 0.0
var _has_seen_player := false
var _nearby_time_left := 0.0
var _injured_cooldown_left := 0.0


func _ready() -> void:
	assert(projectile_scene != null, "Cacodemon requires a projectile scene")
	_state_time_left = aim_duration
	_nearby_time_left = randf_range(nearby_interval_min, nearby_interval_max)


func _physics_process(delta: float) -> void:
	var player := GameManager.character as Player
	if not is_instance_valid(player):
		return

	_injured_cooldown_left = maxf(_injured_cooldown_left - delta, 0.0)
	_update_ambient_sounds(player, delta)
	_face_player(player, delta)
	if _state != State.FIRING:
		var offset := _horizontal_offset(player.global_position)
		if offset.length() > attack_range:
			_state = State.APPROACHING
		elif _state == State.APPROACHING:
			_state = State.AIMING
			_state_time_left = aim_duration

	if _state == State.APPROACHING:
		_approach_player(player, delta)
		return

	match _state:
		State.AIMING:
			_update_aiming(delta)
		State.FIRING:
			_update_firing(player, delta)


func _update_ambient_sounds(player: Player, delta: float) -> void:
	if not _has_seen_player:
		if _horizontal_offset(player.global_position).length() <= attack_range:
			_has_seen_player = true
			EnemySound.play_at(self, sight_sound)
		return

	_nearby_time_left -= delta
	if _nearby_time_left <= 0.0:
		_nearby_time_left = randf_range(nearby_interval_min, nearby_interval_max)
		EnemySound.play_at(self, nearby_sound)


func _approach_player(player: Player, delta: float) -> void:
	var offset := _horizontal_offset(player.global_position)
	var distance_to_close := offset.length() - attack_range
	if distance_to_close <= 0.0:
		return

	global_position += offset.normalized() * minf(walk_speed * delta, distance_to_close)


func _update_aiming(delta: float) -> void:
	_state_time_left -= delta
	if _state_time_left <= 0.0:
		_begin_burst()


func _begin_burst() -> void:
	_shots_remaining = maxi(shots_per_burst, 0)
	if _shots_remaining == 0:
		_state = State.AIMING
		_state_time_left = aim_duration
		return

	_state = State.FIRING
	_shot_time_left = 0.0
	EnemySound.play_at(self, attack_sound)


func _update_firing(player: Player, delta: float) -> void:
	_shot_time_left -= delta
	if _shot_time_left > 0.0:
		return

	_fire_projectile(player)
	_shots_remaining -= 1
	if _shots_remaining == 0:
		_state = State.AIMING
		_state_time_left = aim_duration
	else:
		_shot_time_left = maxf(shot_interval, 0.0)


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
	_has_seen_player = true

	if hp <= 0:
		EnemySound.play_at(self, death_sound)
		queue_free()
	elif _injured_cooldown_left <= 0.0:
		_injured_cooldown_left = injured_sound_cooldown
		EnemySound.play_at(self, injured_sound)
