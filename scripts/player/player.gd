class_name Player
extends CharacterBody3D
## Jogador em primeira pessoa: movimentação, pulo, agachar, corrida, câmera e vida.

signal health_changed(current: int, maximum: int)
signal died

@export_group("Movimento")
@export var walk_speed := 6.0
@export var sprint_speed := 10.0
@export var crouch_speed := 3.0
## Quão rápido a velocidade chega no alvo no chão (maior = mais "seco").
@export var ground_acceleration := 12.0
## Controle no ar (menor = mais inércia, permite rocket jump).
@export var air_acceleration := 3.0
@export var jump_velocity := 5.0
## Força com que o jogador empurra objetos físicos (caixas).
@export var push_force := 1.5

@export_group("Agachar")
@export var stand_height := 1.8
@export var crouch_height := 1.0
## Distância dos olhos até o topo da cápsula.
@export var eye_offset := 0.2
@export var crouch_transition_speed := 6.0

@export_group("Câmera")
@export var mouse_sensitivity := 0.0025
@export var bob_frequency := 2.2
@export var bob_amplitude := 0.05

@export_group("Vida")
@export var max_health := 100
## Abaixo dessa altura o jogador morre (caiu do mapa).
@export var kill_height := -20.0

var health: int
var is_crouching := false
var is_dead := false

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _bob_time := 0.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var weapon_manager: WeaponManager = $Head/Camera3D/WeaponManager
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var ceiling_check: RayCast3D = $CeilingCheck
@onready var hurt_sound: AudioStreamPlayer = $HurtSound


func _ready() -> void:
	GameManager.character = self
	health = max_health
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if is_dead:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-89), deg_to_rad(89))
	elif event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		# Clicar na janela recaptura o mouse (ex.: depois de trocar de janela).
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta

	if is_dead:
		velocity.x = move_toward(velocity.x, 0.0, ground_acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, ground_acceleration * delta)
		move_and_slide()
		return

	_update_crouch(delta)

	if Input.is_action_just_pressed("jump") and is_on_floor() and not is_crouching:
		velocity.y = jump_velocity

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var target := direction * _current_speed()
	var acceleration := ground_acceleration if is_on_floor() else air_acceleration
	var weight := clampf(acceleration * delta, 0.0, 1.0)
	velocity.x = lerpf(velocity.x, target.x, weight)
	velocity.z = lerpf(velocity.z, target.z, weight)

	move_and_slide()
	_push_rigid_bodies()
	_update_head_bob(delta)

	if global_position.y < kill_height:
		take_damage(health)


func _current_speed() -> float:
	if is_crouching:
		return crouch_speed
	if Input.is_action_pressed("sprint"):
		return sprint_speed
	return walk_speed


## Diminui a cápsula ao agachar. Não deixa levantar se houver teto em cima.
func _update_crouch(delta: float) -> void:
	is_crouching = Input.is_action_pressed("crouch") or (is_crouching and ceiling_check.is_colliding())

	var capsule := collision_shape.shape as CapsuleShape3D
	var target_height := crouch_height if is_crouching else stand_height
	capsule.height = move_toward(capsule.height, target_height, crouch_transition_speed * delta)
	collision_shape.position.y = capsule.height / 2.0
	head.position.y = capsule.height - eye_offset


## CharacterBody3D não empurra RigidBody3D sozinho, então aplicamos um impulso no que encostamos.
func _push_rigid_bodies() -> void:
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var body := collision.get_collider() as RigidBody3D
		if body:
			var push_direction := -collision.get_normal()
			push_direction.y = 0.0
			body.apply_central_impulse(push_direction * push_force)


func _update_head_bob(delta: float) -> void:
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and horizontal_speed > 0.5:
		_bob_time += delta * horizontal_speed
	camera.position = Vector3(
		cos(_bob_time * bob_frequency / 2.0) * bob_amplitude,
		sin(_bob_time * bob_frequency) * bob_amplitude,
		0.0
	)


func take_damage(amount: int) -> void:
	if is_dead or amount <= 0:
		return
	health = maxi(health - amount, 0)
	hurt_sound.play()
	health_changed.emit(health, max_health)
	if health == 0:
		_die()


func heal(amount: int) -> void:
	if is_dead:
		return
	health = mini(health + amount, max_health)
	health_changed.emit(health, max_health)


## Usado pelas explosões: empurra o jogador (rocket jump).
func apply_knockback(impulse: Vector3) -> void:
	velocity += impulse


func _die() -> void:
	is_dead = true
	weapon_manager.process_mode = Node.PROCESS_MODE_DISABLED
	weapon_manager.hide()
	var tween := create_tween()
	tween.tween_property(head, "position:y", 0.3, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	died.emit()
