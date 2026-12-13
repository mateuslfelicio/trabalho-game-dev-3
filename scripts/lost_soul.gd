class_name LostSoul
extends Node3D

@export var float_dist := 0.2
@export var float_period := 1.0
@export var hp := 100
@export var follow_speed := 2.5
@export var follow_distance := 1.5
@export var dash_trigger_distance := 4.0
@export var dash_retreat_distance := 1.0
@export var dash_retreat_speed := 2.5
@export var dash_speed := 18.0
@export var dash_duration := 0.4
@export var dash_cooldown := 3.5
@export var dash_damage := 20
@export var dash_hit_distance := 1.0
@export var wander_speed := 1.5
@export var wander_radius := 2.5
@export_group("Sounds")
@export var attack_sound: AudioStream
@export var injured_sound: AudioStream
@export var death_sound: AudioStream
@export var injured_sound_cooldown := 0.3

var detect_player := false
var _is_dashing := false
var _is_preparing_dash := false
var _dash_direction := Vector3.ZERO
var _dash_retreat_direction := Vector3.ZERO
var _dash_retreat_distance_left := 0.0
var _dash_time_left := 0.0
var _dash_cooldown_left := 0.0
var _dash_hit_player := false
var _wander_target := Vector3.ZERO
var _wander_time_left := 0.0
var _injured_cooldown_left := 0.0

func _ready() -> void:
	animation()
	$DetectionArea.body_entered.connect(_on_detection_area_body_entered)


func start_hunting() -> void:
	detect_player = true


func _physics_process(delta: float) -> void:
	_injured_cooldown_left = maxf(_injured_cooldown_left - delta, 0.0)
	if not detect_player:
		return

	var player := GameManager.character as Player
	if not is_instance_valid(player):
		return

	look_at_char(delta)
	if _is_preparing_dash:
		_update_dash_preparation(player, delta)
		return
	if _is_dashing:
		_update_dash(player, delta)
		return

	_dash_cooldown_left = maxf(_dash_cooldown_left - delta, 0.0)
	if _dash_cooldown_left == 0.0 and _horizontal_offset_to_player(player).length() <= dash_trigger_distance:
		_start_dash(player)
		if _is_preparing_dash:
			return

	if _dash_cooldown_left > 0.0:
		_wander_near_player(player, delta)
	else:
		_follow_player(player, delta)


func _on_detection_area_body_entered(body: Node3D) -> void:
	if body == GameManager.character:
		detect_player = true
	
func animation() -> void:
	var original_height = position.y
	
	var tween = create_tween()
	tween.set_loops()
	tween.tween_property(self, "position:y", original_height+float_dist,float_period)
	tween.tween_property(self, "position:y", original_height-float_dist,float_period)
	
func take_damage(amount: int) -> void:
	if hp <= 0:
		return
	hp -= amount
	detect_player = true
	print("vai tomando")
	if hp <= 0:
		EnemySound.play_at(self, death_sound)
		queue_free()
	elif _injured_cooldown_left <= 0.0:
		_injured_cooldown_left = injured_sound_cooldown
		EnemySound.play_at(self, injured_sound)


func _follow_player(player: Node3D, delta: float) -> void:
	var offset := _horizontal_offset_to_player(player)
	var distance := offset.length()
	if distance > follow_distance:
		var step := minf(follow_speed * delta, distance - follow_distance)
		global_position += offset.normalized() * step


func _wander_near_player(player: Node3D, delta: float) -> void:
	_wander_time_left -= delta
	var offset := _wander_target - global_position
	offset.y = 0.0
	if _wander_time_left <= 0.0 or offset.length_squared() <= 0.0625:
		var angle := randf_range(0.0, TAU)
		var radius := randf_range(follow_distance, maxf(wander_radius, follow_distance))
		_wander_target = player.global_position + Vector3(cos(angle), 0.0, sin(angle)) * radius
		_wander_target.y = global_position.y
		_wander_time_left = randf_range(0.8, 1.6)
		offset = _wander_target - global_position
		offset.y = 0.0

	if offset.length_squared() > 0.0625:
		var step := minf(wander_speed * delta, offset.length())
		global_position += offset.normalized() * step


func _start_dash(player: Node3D) -> void:
	var direction := _horizontal_offset_to_player(player)
	if direction.length_squared() <= 0.0001:
		return

	_dash_retreat_direction = -direction.normalized()
	_dash_retreat_distance_left = dash_retreat_distance
	_is_preparing_dash = true


func _update_dash_preparation(player: Player, delta: float) -> void:
	var step := minf(dash_retreat_speed * delta, _dash_retreat_distance_left)
	global_position += _dash_retreat_direction * step
	_dash_retreat_distance_left -= step
	if _dash_retreat_distance_left <= 0.0:
		_is_preparing_dash = false
		_launch_dash(player)


func _launch_dash(player: Player) -> void:
	var direction := _horizontal_offset_to_player(player)
	if direction.length_squared() <= 0.0001:
		return

	_dash_direction = direction.normalized()
	_dash_time_left = dash_duration
	_dash_hit_player = false
	_is_dashing = true
	EnemySound.play_at(self, attack_sound)


func _update_dash(player: Player, delta: float) -> void:
	global_position += _dash_direction * dash_speed * delta
	_dash_time_left -= delta

	if not _dash_hit_player and _horizontal_offset_to_player(player).length() <= dash_hit_distance:
		player.take_damage(dash_damage)
		_dash_hit_player = true

	if _dash_time_left <= 0.0:
		_is_dashing = false
		_dash_cooldown_left = dash_cooldown


func _horizontal_offset_to_player(player: Node3D) -> Vector3:
	var offset := player.global_position - global_position
	offset.y = 0.0
	return offset


func look_at_char(delta: float) -> void:
	var character = GameManager.character
	if not is_instance_valid(character):
		return

	var direction: Vector3 = character.global_position - global_position
	direction.y = 0.0
	if direction.length_squared() <= 0.0001:
		return

	var current_transform := global_transform
	var original_scale := current_transform.basis.get_scale()
	var current_basis := current_transform.basis.orthonormalized()
	# O modelo importado tem a frente no eixo +X; looking_at aponta o -Z.
	var target_basis := Basis(Vector3.UP, PI * 0.5) * Basis().looking_at(direction.normalized(), Vector3.UP)
	var weight := clampf(delta * 1, 0.0, 1.0)
	current_transform.basis = current_basis.slerp(target_basis, weight).scaled(original_scale)
	global_transform = current_transform
	
