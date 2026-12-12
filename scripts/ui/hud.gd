extends Control
## HUD: vida, arma atual, munição e aviso de morte.

@export var player: Player

@onready var health_label: Label = $HealthPanel/HealthLabel
@onready var health_bar: ProgressBar = $HealthPanel/HealthBar
@onready var weapon_label: Label = $WeaponPanel/WeaponLabel
@onready var ammo_label: Label = $WeaponPanel/AmmoLabel
@onready var damage_flash: ColorRect = $DamageFlash
@onready var death_label: Label = $DeathLabel

var _last_health := 0


func _ready() -> void:
	death_label.hide()
	damage_flash.color.a = 0.0
	player.health_changed.connect(_on_health_changed)
	player.died.connect(_on_player_died)
	player.weapon_manager.weapon_changed.connect(_on_weapon_changed)
	player.weapon_manager.ammo_changed.connect(_on_ammo_changed)

	_last_health = player.health
	_on_health_changed(player.health, player.max_health)
	if player.weapon_manager.current:
		_on_weapon_changed(player.weapon_manager.current)


func _on_health_changed(current: int, maximum: int) -> void:
	health_label.text = "VIDA %d" % current
	health_bar.max_value = maximum
	health_bar.value = current
	if current < _last_health:
		damage_flash.color.a = 0.35
		create_tween().tween_property(damage_flash, "color:a", 0.0, 0.4)
	_last_health = current


func _on_weapon_changed(weapon: Weapon) -> void:
	weapon_label.text = weapon.weapon_name
	_on_ammo_changed(weapon.ammo_in_magazine, weapon.reserve_ammo)


func _on_ammo_changed(in_magazine: int, reserve: int) -> void:
	var weapon := player.weapon_manager.current
	var reserve_text := "∞" if weapon.infinite_reserve else str(reserve)
	ammo_label.text = "%d / %s" % [in_magazine, reserve_text]


func _on_player_died() -> void:
	death_label.show()
