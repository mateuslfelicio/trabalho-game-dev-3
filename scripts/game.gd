extends Node3D

const LOST_SOUL_SCENE: PackedScene = preload("res://scene/lost_soul.tscn")
const CACODEMON_SCENE: PackedScene = preload("res://scene/cacodemon.tscn")
const PAIN_ELEMENTAL_SCENE: PackedScene = preload("res://scene/pain_elemental.tscn")

@export var restart_delay := 2.0

@onready var player: Player = $Player
@onready var wave_enemies: Node3D = $WaveEnemies
@onready var victory_screen: VictoryScreen = $VictoryScreen

var _wave_index := -1
var _wave_active := false
var _game_finished := false


func _ready() -> void:
	player.died.connect(_on_player_died)
	_start_first_wave()


func _start_first_wave() -> void:
	await get_tree().physics_frame
	_start_next_wave.call_deferred()


func _process(_delta: float) -> void:
	if not _wave_active or _game_finished:
		return
	if not get_tree().get_nodes_in_group("enemy").is_empty():
		return
	if not get_tree().get_nodes_in_group("enemy_spawner_projectiles").is_empty():
		return

	_wave_active = false
	_start_next_wave()


func _start_next_wave() -> void:
	_wave_index += 1
	match _wave_index:
		0:
			_spawn_wave(
				LOST_SOUL_SCENE,
				[
					Vector3(3.532477, 0.925972, -17.503696),
					Vector3(0.0, 1.4386845, 19.909409),
					Vector3(-15.72853, 0.9478574, -2.263198),
					Vector3(-17.29348, 0.79436874, 13.346858),
					Vector3(0.0, 0.0, -12.0)
				],
				Vector3.ONE * 0.2
			)
		1:
			_spawn_wave(
				CACODEMON_SCENE,
				[
					Vector3(12.343603, 3.7652354, 6.394252),
					Vector3(0.0, 4.5197706, -9.145796),
					Vector3(-6.1110716, 3.8430762, 15.264391)
				],
				Vector3.ONE * 0.1
			)
		2:
			_spawn_wave(
				PAIN_ELEMENTAL_SCENE,
				[Vector3(0.0, 7.3678703, 18.875721)],
				Vector3.ONE * 0.2
			)
		_:
			_finish_game()


func _spawn_wave(scene: PackedScene, spawn_points: Array, enemy_scale: Vector3) -> void:
	_wave_active = true
	for index in spawn_points.size():
		var enemy := scene.instantiate() as Node3D
		assert(enemy != null, "Enemy scene root must be Node3D")
		enemy.name = "%s_%d" % [enemy.name, index + 1]
		enemy.add_to_group("enemy")
		enemy.position = spawn_points[index]
		enemy.scale = enemy_scale
		wave_enemies.add_child(enemy)


func _finish_game() -> void:
	_game_finished = true
	_wave_active = false
	victory_screen.show_victory()


func _on_player_died() -> void:
	await get_tree().create_timer(restart_delay).timeout
	if not _game_finished:
		SceneManager.changeSceneTo(load(scene_file_path))
