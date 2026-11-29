extends Entity
class_name Pvo

@export var relief: Relief
@export var life: Life
@export var planet: Planet

const STATE_SHIPS_APPROACHING := "ships_approaching"

@onready var _ship: ShipPvo = $Path3D/PathFollow3D/ShipPvo
@onready var _ship_path_follow: PathFollow3D = $Path3D/PathFollow3D
@onready var _meteor_path_follow: PathFollow3D = $Path3D2/PathFollow3D
@onready var _pvo: Node3D = $Pvo
@onready var _pvo_drop_target: Marker3D = $Marker3D
@onready var _meteor: Node3D = $Path3D2/PathFollow3D/Meteor
@onready var _bullet1_path_follow: PathFollow3D = $Path3D3/PathFollow3D
@onready var _bullet2_path_follow: PathFollow3D = $Path3D4/PathFollow3D
@onready var _bullet3_path_follow: PathFollow3D = $Path3D5/PathFollow3D
@onready var _explosion: Node3D = $Path3D2/PathFollow3D/Meteor/Explosion
@onready var _explosion_base: GPUParticles3D = $Path3D2/PathFollow3D/Meteor/Explosion/Base
@onready var _explosion_white: GPUParticles3D = $Path3D2/PathFollow3D/Meteor/Explosion/White
@onready var _meteor_warning: Label = $MeteorWarning
@onready var _meteor_ok: Label = $MeteorOk
@onready var _camera: Camera3D = get_viewport().get_camera_3d()
@onready var _camera_initial_position: Vector3 = _camera.position

var pvo_installed := false
var _exploded := false

func _ready() -> void:
	register_states({
		1: State.create(STATE_SHIPS_APPROACHING),
	})

	_ship_path_follow.progress_ratio = 0
	_meteor_path_follow.progress_ratio = 0
	_bullet1_path_follow.progress_ratio = 0
	_bullet2_path_follow.progress_ratio = 0
	_bullet3_path_follow.progress_ratio = 0

	_pvo.hide()

	_meteor_warning.hide()
	_meteor_ok.hide()


func run_level_up(new_lvl: int, new_state: State):
	if new_state == null:
		return

	match new_state.name:
		STATE_SHIPS_APPROACHING:
			good_checked = true
			await ship_appear()
			if relief.state.name == Relief.STATE_BOMBS_CREATED_RELIEF:
				await install_pvo()
				pvo_installed = true
			else:
				await pvo_flew_away()


func run_after_evolve() -> void:
	pass


func ship_appear() -> void:
	print("Корабли c ПВО системами подлетают к планете")
	var tween: Tween = create_tween()
	tween.tween_property(_camera, "position", _camera_initial_position + Vector3(0, 1, 0), 2)
	tween.tween_property(_ship_path_follow, "progress_ratio", 1, Helpers.duration(2))
	await tween.finished


func install_pvo() -> void:
	print("ПВО приземляются на горы, горы открываются как крышки, и ПВО устанавливаются в них")
	await planet.open_mountain()
	await _drop_pvo()
	_pvo.show()
	await planet.close_mountain()

	var tween: Tween = create_tween()
	tween.tween_property(_ship_path_follow, "progress_ratio", 0, Helpers.duration(2))
	tween.parallel()
	tween.tween_property(_camera, "position", _camera_initial_position, Helpers.duration(2))
	await tween.finished


func _drop_pvo():
	_pvo.show()
	var tween: Tween = create_tween()
	tween.tween_property(_pvo, "position", _pvo_drop_target.position, Helpers.duration(1))
	tween.set_trans(Tween.TRANS_BOUNCE)
	await tween.finished


func pvo_flew_away() -> void:
	print("ПВО улетают, т.к. не находят гор, на которые можно приземлиться")
	var tween: Tween = create_tween()
	tween.tween_property(_ship, "rotation:y", deg_to_rad(40), Helpers.duration(.5))
	tween.tween_interval(Helpers.duration(.5))
	tween.tween_property(_ship, "rotation:y", deg_to_rad(-40), Helpers.duration(.5))
	tween.tween_interval(Helpers.duration(.5))
	tween.tween_property(_ship, "rotation:y", 0, Helpers.duration(.5))
	tween.tween_property(_ship_path_follow, "progress_ratio", 0, Helpers.duration(2))
	tween.parallel()
	tween.tween_property(_camera, "position", _camera_initial_position, Helpers.duration(2))
	await tween.finished


func throw_meteor() -> void:
	print("Пролетает метеорит, ПВО его сбивает")

	var tween: Tween = create_tween()
	tween.tween_callback(_meteor_warning.show)
	tween.tween_interval(0.5)
	tween.tween_callback(_meteor_warning.hide)
	tween.tween_interval(0.5)
	tween.tween_callback(_meteor_warning.show)
	tween.tween_interval(0.5)
	tween.tween_callback(_meteor_warning.hide)
	tween.tween_interval(0.5)
	tween.tween_callback(_meteor_warning.show)
	tween.tween_interval(0.5)
	tween.tween_callback(_meteor_warning.hide)

	const meteor_time: int = 4
	const bullet_time_base: int = 1
	var i: int = 0
	for pf: PathFollow3D in [_bullet1_path_follow, _bullet2_path_follow, _bullet3_path_follow]:
		var bullet: Node3D = pf.get_node("Bullet")
		var bullet_time: float = bullet_time_base + (2 - i) * 0.2
		var tween_bullet: Tween = create_tween()
		var delay: float = meteor_time - bullet_time
		tween_bullet.tween_interval(Helpers.duration(delay))
		tween_bullet.tween_callback(bullet.show)
		tween_bullet.tween_property(pf, "progress_ratio", 1, Helpers.duration(bullet_time))
		tween_bullet.tween_callback(bullet.hide)
		i += 1

	tween = create_tween()
	tween.tween_property(_meteor_path_follow, "progress_ratio", 1, Helpers.duration(meteor_time))
	await get_tree().create_timer(1).timeout
	planet.open_mountain()

	await tween.finished
	_explode()

	await get_tree().create_timer(1).timeout

	tween = create_tween()
	tween.tween_callback(_meteor_ok.show)
	tween.tween_interval(2)
	tween.tween_callback(_meteor_ok.hide)

	await planet.close_mountain()


func _look_at(a: Node3D, b: Node3D):
	var dst: Vector3 = a.global_position - b.global_position
	var rot: Quaternion = Quaternion(a.global_basis.y, dst)
	a.global_basis = a.global_basis * Basis(rot)


func _explode():
	var gpos: Vector3 = _explosion.global_position
	_meteor.remove_child(_explosion)
	add_child(_explosion)
	_explosion.global_position = gpos
	_meteor.hide()
	for bullet: Node3D in get_tree().get_nodes_in_group("bullet"):
		bullet.hide()

	_explosion_base.emitting = true
	_explosion_white.emitting = true
	set_process(false)
	_exploded = true


func escape_monster() -> void:
	pass


func is_good():
	return pvo_installed
