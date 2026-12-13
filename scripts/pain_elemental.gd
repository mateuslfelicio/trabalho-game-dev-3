extends Node3D

@export var hp := 200
@export var walk_speed := 1.5
@export var attack_range := 20.0
@export var aim_duration := 0.8
@export var normal_shots_per_burst := 2
@export var normal_shot_interval := 0.4
@export var special_projectile_count := 3
@export var normal_projectile_scene: PackedScene
@export var special_projectile_scene: PackedScene
@export var projectile_spawn_height := 0.4
@export var player_target_height := 1.0
@export var turn_speed := 5.0
@export_group("Sounds")
@export var sight_sound: AudioStream
@export var attack_sound: AudioStream
@export var injured_sound: AudioStream
@export var death_sound: AudioStream
@export var injured_sound_cooldown := 0.3

enum State { APPROACHING, AIMING, NORMAL_BURST }

var _state := State.AIMING
var _state_time_left := 0.0
var _shots_remaining := 0
var _shot_time_left := 0.0
var _special_projectiles_remaining := 0
var _next_attack_is_special := false
var _has_seen_player := false
var _injured_cooldown_left := 0.0


func _ready() -> void:
	assert(normal_projectile_scene != null, "Pain Elemental requires a normal projectile scene")
	assert(special_projectile_scene != null, "Pain Elemental requires a special projectile scene")
	_special_projectiles_remaining = maxi(special_projectile_count, 0)
	_state_time_left = aim_duration


func _physics_process(delta: float) -> void:
	var player := GameManager.character as Player
	if not is_instance_valid(player):
		return

	_injured_cooldown_left = maxf(_injured_cooldown_left - delta, 0.0)
	if not _has_seen_player and _horizontal_offset(player.global_position).length() <= attack_range:
		_has_seen_player = true
		EnemySound.play_at(self, sight_sound)
	_face_player(player, delta)
	if _state != State.NORMAL_BURST:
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
			_update_aiming(player, delta)
		State.NORMAL_BURST:
			_update_normal_burst(player, delta)


func _approach_player(player: Player, delta: float) -> void:
	var offset := _horizontal_offset(player.global_position)
	var distance_to_close := offset.length() - attack_range
	if distance_to_close <= 0.0:
		return

	global_position += offset.normalized() * minf(walk_speed * delta, distance_to_close)


func _update_aiming(player: Player, delta: float) -> void:
	_state_time_left -= delta
	if _state_time_left <= 0.0:
		_start_next_attack(player)


func _start_next_attack(player: Player) -> void:
	EnemySound.play_at(self, attack_sound)
	if _next_attack_is_special and _special_projectiles_remaining > 0:
		_fire_special_projectile(player)
		_special_projectiles_remaining -= 1
		_next_attack_is_special = false
		_state = State.AIMING
		_state_time_left = aim_duration
		return

	_shots_remaining = maxi(normal_shots_per_burst, 0)
	_next_attack_is_special = _special_projectiles_remaining > 0
	if _shots_remaining == 0:
		_state = State.AIMING
		_state_time_left = aim_duration
		return

	_state = State.NORMAL_BURST
	_shot_time_left = 0.0


func _update_normal_burst(player: Player, delta: float) -> void:
	_shot_time_left -= delta
	if _shot_time_left > 0.0:
		return

	_fire_normal_projectile(player)
	_shots_remaining -= 1
	if _shots_remaining == 0:
		_state = State.AIMING
		_state_time_left = aim_duration
	else:
		_shot_time_left = maxf(normal_shot_interval, 0.0)


func _fire_normal_projectile(player: Player) -> void:
	var projectile := normal_projectile_scene.instantiate() as CacodemonProjectile
	assert(projectile != null, "Normal projectile scene must use CacodemonProjectile")
	var spawn_position := global_position + Vector3.UP * projectile_spawn_height
	var target_position := player.global_position + Vector3.UP * player_target_height
	var direction := target_position - spawn_position
	if direction.length_squared() <= 0.0001:
		return

	get_tree().current_scene.add_child(projectile)
	projectile.global_position = spawn_position
	projectile.launch(direction.normalized())


func _fire_special_projectile(player: Player) -> void:
	var projectile := special_projectile_scene.instantiate() as PainElementalSoulProjectile
	assert(projectile != null, "Special projectile scene must use PainElementalSoulProjectile")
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
