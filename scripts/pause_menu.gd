extends Control

const main_menu = "res://scenes/main_menu.tscn"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()

func _on_panel_visibility_changed() -> void:
	# O Panel avisa ao entrar na árvore, antes do menu estar pronto
	if not is_node_ready():
		return
	get_tree().paused = visible
	# Mouse livre no menu, preso na câmera durante o jogo
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible else Input.MOUSE_MODE_CAPTURED
	if visible:
		$VBoxContainer/Resume.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		visible = !visible
		get_viewport().set_input_as_handled()

func _on_resume_pressed() -> void:
	visible = false

func _on_quit_pressed() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var scene = load(main_menu)
	SceneManager.changeSceneTo(scene)
