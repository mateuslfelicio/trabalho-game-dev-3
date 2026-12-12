extends Node3D
## Efeito descartável: dispara as partículas e o som filhos e se remove depois de `lifetime`.

@export var lifetime := 2.0


func _ready() -> void:
	for child in get_children():
		if child is CPUParticles3D:
			child.emitting = true
		elif child is AudioStreamPlayer3D:
			child.play()
	get_tree().create_timer(lifetime).timeout.connect(queue_free)
