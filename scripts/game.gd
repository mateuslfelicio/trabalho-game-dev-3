extends Node3D
## Cena principal da fase. Por enquanto só reinicia a fase quando o jogador morre.

@export var restart_delay := 2.0

@onready var player: Player = $Player


func _ready() -> void:
	player.died.connect(_on_player_died)


func _on_player_died() -> void:
	await get_tree().create_timer(restart_delay).timeout
	SceneManager.changeSceneTo(load(scene_file_path))
