class_name Weapon
extends Node3D
## Classe base das armas: munição, cadência, recarga, sons e animações (recuo, troca, recarga).
## As subclasses implementam _fire() (HitscanWeapon e ProjectileWeapon).

signal ammo_changed(in_magazine: int, reserve: int)

const WEAPON_SET := preload("res://assets/classic_weapon_set__doom/scene.gltf")
## Os modelos do pacote apontam o cano para (-X, +Z). Girando -135° em Y o cano fica em -Z (frente da câmera).
const MODEL_YAW_FIX := -135.0
const SWITCH_TIME := 0.15
const HOLSTER_OFFSET := Vector3(0.0, -0.35, 0.0)

@export var weapon_name := "Arma"
## Nome do nó da arma dentro do scene.gltf (ex.: "shotgun_1").
@export var model_node_name := ""
## Descarta os triângulos com x maior que model_crop_max_x (no espaço do modelo já girado).
## Usado na pistola: o pacote traz um soco-inglês na mesma malha, do lado direito.
@export var crop_model := false
@export var model_crop_max_x := 0.0

@export_group("Disparo")
## Tiros por segundo.
@export var fire_rate := 2.0
## Segurar o botão continua atirando.
@export var automatic := false

@export_group("Munição")
## Tipo de munição que os pickups entregam para esta arma (ex.: "shells"). Vazio = não recebe pickup.
@export var ammo_type: StringName
@export var magazine_size := 12
@export var max_reserve := 48
@export var infinite_reserve := false
@export var reload_time := 1.2

@export_group("Recuo")
## Quanto o modelo vai para trás a cada tiro (metros).
@export var recoil_kick := 0.08
## Quanto o cano sobe a cada tiro (graus).
@export var recoil_angle := 8.0

@export_group("Áudio")
@export var fire_sound: AudioStream
@export var reload_sound: AudioStream
@export var empty_sound: AudioStream

var ammo_in_magazine: int
var reserve_ammo: int
var is_reloading := false

## Quem atira (o jogador): usado para não acertar a si mesmo.
var shooter: CollisionObject3D
## Câmera do jogador: os tiros saem do centro da tela.
var camera: Camera3D

var _cooldown := 0.0
var _reload_left := 0.0
var _rest_position: Vector3
var _rest_rotation: Vector3
var _anim_tween: Tween
var _fire_player: AudioStreamPlayer
var _reload_player: AudioStreamPlayer
var _empty_player: AudioStreamPlayer

@onready var model: Node3D = $Model
@onready var muzzle: Marker3D = $Muzzle
@onready var muzzle_flash: OmniLight3D = $Muzzle/MuzzleFlash


func _ready() -> void:
	ammo_in_magazine = magazine_size
	reserve_ammo = max_reserve
	_rest_position = model.position
	_rest_rotation = model.rotation
	muzzle_flash.visible = false
	_fire_player = _create_audio_player(fire_sound)
	_reload_player = _create_audio_player(reload_sound)
	_empty_player = _create_audio_player(empty_sound)
	_build_model()


func setup(weapon_shooter: CollisionObject3D, weapon_camera: Camera3D) -> void:
	shooter = weapon_shooter
	camera = weapon_camera


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if is_reloading:
		_reload_left -= delta
		if _reload_left <= 0.0:
			_finish_reload()


func try_fire() -> void:
	if _cooldown > 0.0 or is_reloading:
		return
	if ammo_in_magazine <= 0:
		if not start_reload():
			_empty_player.play()
			_cooldown = 0.3
		return

	ammo_in_magazine -= 1
	_cooldown = 1.0 / fire_rate
	_fire()
	_fire_player.play()
	_flash_muzzle()
	_play_recoil()
	_emit_ammo()

	if ammo_in_magazine == 0:
		start_reload()


## Implementado pelas subclasses.
func _fire() -> void:
	pass


func start_reload() -> bool:
	if is_reloading or ammo_in_magazine >= magazine_size or not _has_reserve():
		return false
	is_reloading = true
	_reload_left = reload_time
	_reload_player.play()
	_play_reload_animation()
	return true


func cancel_reload() -> void:
	is_reloading = false
	_kill_anim()
	model.position = _rest_position
	model.rotation = _rest_rotation


## Soma munição na reserva até o máximo e devolve quanto realmente entrou.
func add_ammo(amount: int) -> int:
	var added := clampi(amount, 0, max_reserve - reserve_ammo)
	if added > 0:
		reserve_ammo += added
		_emit_ammo()
	return added


func holster() -> void:
	_kill_anim()
	muzzle_flash.visible = false
	_anim_tween = create_tween()
	_anim_tween.tween_property(model, "position", _rest_position + HOLSTER_OFFSET, SWITCH_TIME)
	await _anim_tween.finished
	hide()


func draw() -> void:
	_kill_anim()
	model.position = _rest_position + HOLSTER_OFFSET
	model.rotation = _rest_rotation
	show()
	_emit_ammo()
	_anim_tween = create_tween()
	_anim_tween.tween_property(model, "position", _rest_position, SWITCH_TIME)
	await _anim_tween.finished


func _finish_reload() -> void:
	var needed := magazine_size - ammo_in_magazine
	var taken := needed if infinite_reserve else mini(needed, reserve_ammo)
	ammo_in_magazine += taken
	if not infinite_reserve:
		reserve_ammo -= taken
	is_reloading = false
	_emit_ammo()


func _has_reserve() -> bool:
	return infinite_reserve or reserve_ammo > 0


func _emit_ammo() -> void:
	ammo_changed.emit(ammo_in_magazine, reserve_ammo)


## Copia só a malha desta arma do pacote (o scene.gltf tem todas as armas juntas).
func _build_model() -> void:
	var weapon_set := WEAPON_SET.instantiate()
	var source := weapon_set.find_child(model_node_name, true, false)
	assert(source != null, "Arma '%s' não encontrada no scene.gltf" % model_node_name)
	for mesh_source: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
		var mesh := MeshInstance3D.new()
		mesh.mesh = _crop_mesh(mesh_source.mesh) if crop_model else mesh_source.mesh
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.rotation_degrees.y = MODEL_YAW_FIX
		model.add_child(mesh)
	weapon_set.free()


func _crop_mesh(source: Mesh) -> ArrayMesh:
	var yaw := Basis(Vector3.UP, deg_to_rad(MODEL_YAW_FIX))
	var cropped := ArrayMesh.new()
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for i in range(0, indices.size(), 3):
			var inside := true
			for j in 3:
				if (yaw * vertices[indices[i + j]]).x > model_crop_max_x:
					inside = false
			if inside:
				kept.append_array([indices[i], indices[i + 1], indices[i + 2]])
		arrays[Mesh.ARRAY_INDEX] = kept
		# Canais extras do import (custom) exigiriam flags de formato e não são usados no material.
		for custom in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
			arrays[custom] = null
		cropped.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		cropped.surface_set_material(surface, source.surface_get_material(surface))
	return cropped


func _create_audio_player(stream: AudioStream) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.max_polyphony = 4
	add_child(player)
	return player


func _flash_muzzle() -> void:
	muzzle_flash.visible = true
	await get_tree().create_timer(0.05).timeout
	muzzle_flash.visible = false


func _kill_anim() -> void:
	if _anim_tween:
		_anim_tween.kill()


func _play_recoil() -> void:
	_kill_anim()
	model.position = _rest_position + Vector3(0.0, 0.0, recoil_kick)
	model.rotation = _rest_rotation + Vector3(deg_to_rad(recoil_angle), 0.0, 0.0)
	var duration := minf(0.6 / fire_rate, 0.3)
	_anim_tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_anim_tween.tween_property(model, "position", _rest_position, duration)
	_anim_tween.tween_property(model, "rotation", _rest_rotation, duration)


## Abaixa e inclina a arma durante a recarga e volta no final.
func _play_reload_animation() -> void:
	_kill_anim()
	var lowered_position := _rest_position + Vector3(0.0, -0.12, 0.0)
	var lowered_rotation := _rest_rotation + Vector3(deg_to_rad(-25), 0.0, deg_to_rad(20))
	_anim_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_anim_tween.tween_property(model, "position", lowered_position, reload_time * 0.3)
	_anim_tween.parallel().tween_property(model, "rotation", lowered_rotation, reload_time * 0.3)
	_anim_tween.tween_interval(reload_time * 0.4)
	_anim_tween.tween_property(model, "position", _rest_position, reload_time * 0.3)
	_anim_tween.parallel().tween_property(model, "rotation", _rest_rotation, reload_time * 0.3)
