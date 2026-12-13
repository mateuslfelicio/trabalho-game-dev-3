class_name EnemySound
## Toca um som 3D solto na cena, na posição do inimigo, para que continue tocando mesmo se ele morrer.


static func play_at(source: Node3D, stream: AudioStream) -> void:
	if stream == null or not source.is_inside_tree():
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	source.get_tree().current_scene.add_child(player)
	player.global_position = source.global_position
	player.finished.connect(player.queue_free)
	player.play()
