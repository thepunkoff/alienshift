extends Node
class_name Game

@export var enable_debug_actions: bool = false
@export var skip_animations: bool = false
@export var animation_speed: float = 1
@export var autoplay: bool = false
@export var show_progress_bars: bool = true

@onready var _buttons_parent: Node = $CanvasLayer/HBoxContainer
@onready var _game_over_label: Label = $CanvasLayer/GameOverLabel
@onready var _try_again_button: Button = $CanvasLayer/TryAgainButton
@onready var _restart_button: Button = $CanvasLayer/RestartButton
@onready var _dark: ColorRect = $CanvasLayer/ColorRect
@onready var game_over_pictures: Control = $CanvasLayer/GameOverPictures
@onready var _env: WorldEnvironment = $WorldEnvironment
@onready var _planet: Planet = $Planet

@onready var _entities: Array[Node] = get_tree().get_nodes_in_group("entity")
@onready var _entities_sorted_by_synergy_priority: Array[Node] = get_tree().get_nodes_in_group("entity")

@onready var _planet_core_button: EntityButton = $CanvasLayer/HBoxContainer/Core
@onready var _planet_core: Core = $Core

@onready var _crystal_button: EntityButton = $CanvasLayer/HBoxContainer/Crystal
@onready var _crystal: Crystal = $Crystal

@onready var _relief_button: EntityButton = $CanvasLayer/HBoxContainer/Relief
@onready var _relief: Relief = $Relief

@onready var _climate_button: EntityButton = $CanvasLayer/HBoxContainer/Climate
@onready var _climate: Climate = $Climate

@onready var _construction_button: EntityButton = $CanvasLayer/HBoxContainer/Construction
@onready var _construction: Construction = $Construction

@onready var _enrichment_button: EntityButton = $CanvasLayer/HBoxContainer/Enrichment
@onready var _enrichment: Enrichment = $Enrichment

@onready var _purifying_button: EntityButton = $CanvasLayer/HBoxContainer/Purifying
@onready var _purifying: Purifying = $Purifying

@onready var _pvo_button: EntityButton = $CanvasLayer/HBoxContainer/Pvo
@onready var _pvo: Pvo = $Pvo

@onready var _life_button: EntityButton = $CanvasLayer/HBoxContainer/Life
@onready var _life: Life = $Life

@onready var _summon_button: EntityButton = $CanvasLayer/HBoxContainer/Summon
@onready var _summon: Summon = $Summon

@onready var _button_entities: Dictionary[EntityButton, Entity] = {
	_planet_core_button: _planet_core,
	_crystal_button: _crystal,
	_relief_button: _relief,
	_climate_button: _climate,
	_construction_button: _construction,
	_enrichment_button: _enrichment,
	_purifying_button: _purifying,
	_pvo_button: _pvo,
	_life_button: _life,
	_summon_button: _summon,
}

@export var correct_order: Array[EntityButton] = []

var _end_game_started := false
var _current_button_order: int = 1

var _meteorites_shot := false

func _ready() -> void:
	game_over_pictures.hide_all()
	_restart_button.show()
	_entities_sorted_by_synergy_priority = _entities.duplicate()
	_entities_sorted_by_synergy_priority.sort_custom(func(a: Entity, b: Entity): return a.synergy_priority > b.synergy_priority)

	var i: int = 1
	for button in correct_order:
		button.set_meta("correct_order", i)
		i += 1

	for button in _button_entities:
		button.pressed.connect(_activate.bind(button))

	_summon.planet_eaten.connect(_end_game)
	_game_over_label.visible_ratio = 0
	_try_again_button.self_modulate.a = 0
	_try_again_button.pressed.connect(get_tree().reload_current_scene)
	_restart_button.pressed.connect(get_tree().reload_current_scene)

	var warmup := ShaderWarmup.new()
	warmup.scene_root = self
	add_child(warmup)

	BackgroundMusic.play()


func _input(event: InputEvent) -> void:
	if enable_debug_actions:
		if event is InputEventKey and event.keycode == KEY_SPACE and event.pressed == true:
			_end_game()
		if event is InputEventKey and event.keycode == KEY_0 and event.pressed == true:
			_end_game_test(true)
		if event is InputEventKey and event.keycode == KEY_1 and event.pressed == true:
			_end_game_test(false)
		if event is InputEventKey and event.keycode == KEY_A and event.pressed == true:
			await _autoplay()
		if event is InputEventKey and event.keycode == KEY_S and event.pressed == true:
			animation_speed = 1. if animation_speed == 3. else 3.


func _autoplay():
	var order = _button_entities.keys().duplicate()
	order.shuffle()
	for b: EntityButton in order:
		if not b.get_meta("used", false):
			await _activate(b)


func _activate(button: EntityButton) -> void:
	if _end_game_started:
		return

	button.set_pressed_order(_current_button_order)
	_current_button_order += 1

	button.set_meta("used", true)
	for b in _button_entities:
		b.disabled = true
	var entity: Entity = _button_entities[button]
	await entity.level_up()
	if _end_game_started:
		return
	await _evolve(entity)
	if _end_game_started:
		return
	if not await _try_end_game():
		for b in _button_entities:
			b.disabled = b.get_meta("used", false)

	var presses: int = _current_button_order - 1
	if presses == correct_order.size() - 1 and _is_order_correct_so_far():
		print("Планета становится пригодной к жизни.")
		await _make_sky_blue()

		# var light: Color = sky_mat.get_shader_parameter("nebula_light")
		# var mid: Color = sky_mat.get_shader_parameter("nebula_mid")
		# var dark: Color = sky_mat.get_shader_parameter("nebula_dark")
		# var star_ting_a: Color = sky_mat.get_shader_parameter("star_tint_a")
		#
		# var set_hue := func(h: float) -> void:
		# 	var l: Color = light
		# 	var m: Color = mid
		# 	var d: Color = dark
		# 	var t: Color = star_ting_a
		# 	l.h = fposmod(h, 1.0)
		# 	m.h = fposmod(h, 1.0)
		# 	d.h = fposmod(h, 1.0)
		# 	t.h = fposmod(h, 1.0)
		# 	sky_mat.set_shader_parameter("nebula_light", l)
		# 	sky_mat.set_shader_parameter("nebula_mid", m)
		# 	sky_mat.set_shader_parameter("nebula_dark", d)
		# 	sky_mat.set_shader_parameter("star_tint_a", t)
		#
		# t = create_tween()
		# t.tween_method(set_hue, light.h, 220 / 360., 2)
		# await t.finished


func _evolve(except: Entity) -> void:
	await run_synergies()

	for entity: Entity in _entities:
		if entity != except and entity.level > 0:
			await entity.level_up()
			if _end_game_started:
				return

	await run_synergies()

	for entity: Entity in _entities:
		if entity.level > 0:
			await entity.run_after_evolve()
			if _end_game_started:
				return


func run_synergies():
	if _pvo.pvo_installed and _life.level >= 1 and not _meteorites_shot:
		await _pvo.throw_meteor()
		_meteorites_shot = true

	if _climate.is_raining and _planet.has_dirt:
		_climate.make_rain_acid()


func _try_end_game():
	for b: EntityButton in _buttons_parent.get_children():
		if not b.get_meta("used", false):
			return false

	await _end_game()
	return true


func _end_game():
	if _end_game_started:
		return
	_end_game_started = true

	var is_win: bool = _is_order_correct()

	if is_win:
		print("win")
		_game_over_label.text = "You Win!"

	game_over_pictures.play_game_over(is_win)

	var i: int = 0
	for b: EntityButton in _buttons_parent.get_children():
		b.disabled = false
		b.button.disabled = true
		b.enable_score(i * 0.1, show_progress_bars)
		i += 1

	_restart_button.hide()
	var tween: Tween = create_tween()
	tween.tween_property(_game_over_label, "visible_ratio", 1, 2)
	tween.parallel()
	tween.tween_property(_dark, "color", Color.html("#00000040"), 0.7)
	tween.tween_property(_try_again_button, "self_modulate:a", 1, 0.7)
	await tween.finished

	_end_game_started = false

func _end_game_test(is_win: bool):
	if _end_game_started:
		return
	_end_game_started = true

	if is_win:
		print("win")
		_game_over_label.text = "You Win!"

	game_over_pictures.play_game_over(is_win)

	var i: int = 0
	for b: EntityButton in _buttons_parent.get_children():
		b.disabled = false
		b.button.disabled = true
		b.enable_score(i * 0.1, show_progress_bars)
		i += 1
	
	_restart_button.hide()
	
	var tween: Tween = create_tween()
	tween.tween_property(_game_over_label, "visible_ratio", 1, 2)
	tween.parallel()
	tween.tween_property(_dark, "color", Color.html("#00000040"), 0.7)
	tween.tween_property(_try_again_button, "self_modulate:a", 1, 0.7)
	await tween.finished

	_end_game_started = false


func _is_order_correct_so_far() -> bool:
	var presses_made: int = _current_button_order - 1
	for press in mini(presses_made, correct_order.size()):
		if correct_order[press].get_meta("order", -1) != press + 1:
			return false
	return true


func _is_order_correct() -> bool:
	for press in correct_order.size():
		if correct_order[press].get_meta("order", -1) != press + 1:
			return false
	return true


func _make_sky_blue():
	var env := _env.environment.duplicate() as Environment
	env.sky = env.sky.duplicate() as Sky
	var sky_mat := env.sky.sky_material.duplicate() as ShaderMaterial
	env.sky.sky_material = sky_mat
	_env.environment = env

	var t: Tween = create_tween().set_parallel()
	t.tween_property(sky_mat, "shader_parameter/nebula_light", Color.html("#1b395b"), 2)
	t.tween_property(sky_mat, "shader_parameter/nebula_mid", Color.html("#39706f"), 2)
	t.tween_property(sky_mat, "shader_parameter/nebula_dark", Color.html("#70afa1"), 2)
	t.tween_property(sky_mat, "shader_parameter/space_top", Color.html("#2e566f"), 2)
	t.tween_property(sky_mat, "shader_parameter/space_bottom", Color.html("#4892a9"), 2)
	await t.finished
