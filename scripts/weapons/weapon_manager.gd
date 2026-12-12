class_name WeaponManager
extends Node3D
## Guarda as armas do jogador (filhas deste nó) e troca entre elas.
## Ordem dos filhos = slots: 1 primária, 2 secundária, 3 especial.

signal weapon_changed(weapon: Weapon)
signal ammo_changed(in_magazine: int, reserve: int)
signal ammo_picked(weapon: Weapon, amount: int)

@export var shooter: CollisionObject3D

var weapons: Array[Weapon] = []
var current: Weapon
var _switching := false

@onready var camera: Camera3D = get_parent()


func _ready() -> void:
	for child in get_children():
		if child is Weapon:
			weapons.append(child)
			child.setup(shooter, camera)
			child.hide()
			child.ammo_changed.connect(_on_weapon_ammo_changed.bind(child))
	if not weapons.is_empty():
		current = weapons[0]
		current.show()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("weapon_primary"):
		equip(0)
	elif event.is_action_pressed("weapon_secondary"):
		equip(1)
	elif event.is_action_pressed("weapon_special"):
		equip(2)
	elif event.is_action_pressed("weapon_next"):
		equip(wrapi(weapons.find(current) + 1, 0, weapons.size()))
	elif event.is_action_pressed("weapon_prev"):
		equip(wrapi(weapons.find(current) - 1, 0, weapons.size()))
	elif event.is_action_pressed("reload") and current and not _switching:
		current.start_reload()


func _physics_process(_delta: float) -> void:
	if current == null or _switching:
		return
	var wants_to_fire := Input.is_action_pressed("shoot") if current.automatic else Input.is_action_just_pressed("shoot")
	if wants_to_fire:
		current.try_fire()


func equip(index: int) -> void:
	if _switching or index < 0 or index >= weapons.size() or weapons[index] == current:
		return
	_switching = true
	if current:
		current.cancel_reload()
		await current.holster()
	current = weapons[index]
	weapon_changed.emit(current)
	await current.draw()
	_switching = false


## Entrega munição de um pickup para a arma desse tipo. Retorna false se não coube nada.
func add_ammo(ammo_type: StringName, amount: int) -> bool:
	for weapon in weapons:
		if weapon.ammo_type == ammo_type:
			var added := weapon.add_ammo(amount)
			if added > 0:
				ammo_picked.emit(weapon, added)
				return true
	return false


func _on_weapon_ammo_changed(in_magazine: int, reserve: int, weapon: Weapon) -> void:
	if weapon == current:
		ammo_changed.emit(in_magazine, reserve)
