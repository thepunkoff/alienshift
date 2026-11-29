extends Entity
class_name Enrichment

@export var crystal: Crystal
@export var construction: Construction
@export var planet: Planet

const STATE_SLIME_ABSORBED := "slime_absorbed"
const STATE_VEGETATION_GROWN := "vegetation_grown"

@onready var _ship: ShipEnrichment = $Path3D/PathFollow3D/ShipEnrichment
@onready var _ship_path_follow: PathFollow3D = $Path3D/PathFollow3D
@onready var _bubbles: GPUParticles3D = $GPUParticles3D

var _vegetation_died: bool

func _ready() -> void:
	register_states({
		1: State.create(STATE_SLIME_ABSORBED),
		3: State.create(STATE_VEGETATION_GROWN),
	})

	_ship_path_follow.progress_ratio = 0


var _died_vegetation: bool = false
var _sunk_houses: bool = false

func run_level_up(new_lvl: int, new_state: State):
	if new_state == null:
		return

	match new_state.name:
		STATE_SLIME_ABSORBED:
			var need_sink_houses = construction.level >= construction.get_level_by_name(Construction.STATE_HOUSES_LOWERED)
			await enrich_soil(need_sink_houses)
			if need_sink_houses:
				_sunk_houses = true
		STATE_VEGETATION_GROWN:
			good_checked = true
			await grow_vegetation()
			if crystal.state.name != Crystal.STATE_MINERALIZATION_OCCURRED:
				await died_vegetation()
				_vegetation_died = true


func run_after_evolve() -> void:
	pass


func enrich_soil(need_sink_houses: bool) -> void:
	print("Прилетают машины со шлангами, льют розовую густую капающую жижу на планету, и она впитывается")
	var tween: Tween = create_tween()
	tween.tween_property(_ship_path_follow, "progress_ratio", 1, Helpers.duration(2))
	tween.tween_interval(Helpers.duration(.7))
	await tween.finished

	await _ship.prepare_hose()
	await get_tree().create_timer(Helpers.duration(.5)).timeout

	planet.add_sludge(need_sink_houses)
	SFX.play("slime_deploy")
	await _ship.drain_liquid()
	SFX.play("slime_absorb")
	_bubbles.emitting = true

	tween = create_tween()
	tween.tween_property(_ship_path_follow, "progress_ratio", 0, Helpers.duration(2))

	await get_tree().create_timer(2).timeout
	_bubbles.emitting = false
	planet.grow_grass_small()


func grow_vegetation() -> void:
	print("Почва зеленеет, травка, цветочки")
	await planet.grow_grass_full()


func died_vegetation() -> void:
	print("Почва становится осенней, гнилой")
	await planet.die_grass()


func escape_monster() -> void:
	pass


func is_good():
	return not _vegetation_died and not _sunk_houses
