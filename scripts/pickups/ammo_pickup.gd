extends Area3D
## Munição no chão: gira, flutua e é coletada quando o jogador encosta.
## Só é consumida se a arma do tipo `ammo_type` tiver espaço na reserva.

@export var ammo_type: StringName
@export var amount := 8
@export var spin_speed := 2.0
@export var bob_height := 0.1

var _time := 0.0
var _collected := false

@onready var model: Node3D = $Model
@onready var pickup_sound: AudioStreamPlayer = $PickupSound
@onready var _base_height := model.position.y


func _process(delta: float) -> void:
	_time += delta
	model.rotate_y(spin_speed * delta)
	model.position.y = _base_height + sin(_time * 3.0) * bob_height


## Checa a cada frame (e não só ao entrar) para coletar quando a reserva
## deixar de estar cheia com o jogador ainda em cima do item.
func _physics_process(_delta: float) -> void:
	if _collected:
		return
	for body in get_overlapping_bodies():
		if body is Player and not body.is_dead and body.weapon_manager.add_ammo(ammo_type, amount):
			_collect()
			return


func _collect() -> void:
	_collected = true
	model.hide()
	pickup_sound.play()
	await pickup_sound.finished
	queue_free()
