extends Node
## Autoload: música de fundo em loop e sons de hover/clique para todos os botões do jogo.

const MUSIC := preload("res://assets/music/rock_loop.wav")
const HOVER_SOUND := preload("res://assets/sounds/ui/hover.wav")
const CLICK_SOUND := preload("res://assets/sounds/ui/click.wav")
const BACK_SOUND := preload("res://assets/sounds/ui/back.wav")
## Botões que voltam/fecham um menu tocam o som de "voltar" em vez do clique.
const BACK_BUTTONS := ["Return", "Resume"]

@export var music_volume_db := -18.0
@export var ui_volume_db := -6.0

var _music_player: AudioStreamPlayer
var _ui_player: AudioStreamPlayer


func _ready() -> void:
	# Continua tocando com o jogo pausado (menu de pausa)
	process_mode = Node.PROCESS_MODE_ALWAYS

	_music_player = AudioStreamPlayer.new()
	_music_player.stream = MUSIC
	_music_player.volume_db = music_volume_db
	_music_player.finished.connect(_music_player.play)
	add_child(_music_player)
	_music_player.play()

	_ui_player = AudioStreamPlayer.new()
	_ui_player.volume_db = ui_volume_db
	_ui_player.max_polyphony = 4
	add_child(_ui_player)

	get_tree().node_added.connect(_on_node_added)


func _on_node_added(node: Node) -> void:
	var button := node as BaseButton
	if button == null:
		return
	button.mouse_entered.connect(_play_ui.bind(HOVER_SOUND))
	var press_sound := BACK_SOUND if String(button.name) in BACK_BUTTONS else CLICK_SOUND
	button.pressed.connect(_play_ui.bind(press_sound))


func _play_ui(stream: AudioStream) -> void:
	_ui_player.stream = stream
	_ui_player.play()
