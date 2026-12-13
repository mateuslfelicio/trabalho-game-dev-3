class_name VictoryScreen
extends CanvasLayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()


func show_victory() -> void:
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	$Center/Panel/Margin/VBox/Replay.grab_focus()


func _on_replay_pressed() -> void:
	_change_scene("res://scene/main_game.tscn")


func _on_main_menu_pressed() -> void:
	_change_scene("res://scenes/main_menu.tscn")


func _change_scene(scene_path: String) -> void:
	var scene := load(scene_path) as PackedScene
	if scene == null:
		push_error("Could not load scene: %s" % scene_path)
		return

	get_tree().paused = false
	SceneManager.changeSceneTo(scene)
