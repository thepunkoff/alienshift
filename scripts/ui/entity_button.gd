@tool
extends Control
class_name EntityButton

signal pressed

@export var tip_text: String = ""
@export var entity: Entity
@export var good_progress_bar_color: Color
@export var bad_progress_bar_color: Color

@onready var texture_rect: TextureRect = $Panel/Panel/MarginContainer/Button/TextureRect
@onready var button: Button = $Panel/Panel/MarginContainer/Button
@onready var score_label: Label = $Panel/Score
@onready var panel_outer: Panel = $Panel
@onready var panel: Panel = $Panel/Panel
@onready var order_label: Label = $Panel/Panel/MarginContainer/Button/Order
@onready var tip_label: Label = $Tip
@onready var initial_button_pos_y: float = position.y
@onready var progress_bar: ProgressBar = $Panel/Score/MarginContainer/ProgressBar
@onready var progress_bar_label: Label = $Panel/Score/MarginContainer/ProgressBar/Label


var hover_tween: Tween


@export var texture: Texture2D:
	set(value):
		texture = value
		if texture_rect:
			texture_rect.texture = value


var disabled: bool = false:
	get: return disabled
	set(value):
		disabled = value
		if button and panel and texture_rect:
			button.disabled = value
			panel_outer.modulate = Color.html("#838383") if value else Color.WHITE


func enable_score(delay: float, show_progress_bars: bool):

	var tween: Tween = create_tween()

	var order = get_meta("order", 0)
	if show_progress_bars:
		# score_label.text = "LVL %d" % [entity.level]
		var dup: StyleBoxFlat = progress_bar.get_theme_stylebox("fill").duplicate() as StyleBoxFlat
		# dup.bg_color = bad_progress_bar_color if not entity.is_good() else good_progress_bar_color
		dup.border_color = Color.from_hsv(dup.bg_color.h, dup.bg_color.s, dup.bg_color.v + 0.2, dup.bg_color.a)
		progress_bar.add_theme_stylebox_override("fill", dup)
		var correct_order = get_meta("correct_order", 0)
		var has_good_point: bool = not "always_good" in entity
		var earned_good_point: bool = has_good_point and entity.good_checked and entity.is_good()
		var cur_states = entity._states.values().find(entity.state) + (1 if order == correct_order else 0) + (1 if earned_good_point else 0)
		var max_states = entity._states.size() - 1 + 1 + (1 if has_good_point else 0)
		progress_bar.value = 100. * cur_states / max_states
		progress_bar_label.text = "%d/%d" % [cur_states, max_states]
		print("[%s] o: %s, co: %s, %d/%d" % [entity.name, order, correct_order, cur_states, max_states])
		tween.tween_property(panel_outer, "size:y", 115, 0.2)
		tween.parallel()
		tween.tween_property(panel_outer, "position:y", -35, 0.2)
		tween.parallel()
		tween.tween_property(tip_label, "offset_top", tip_label.offset_top - 35, 0.2)
		tween.parallel()
		tween.tween_property(tip_label, "offset_bottom", tip_label.offset_bottom - 35, 0.2)
		tween.parallel()
		tween.tween_property(progress_bar, "modulate:a", 1, 0.2)

	order_label.text = "" if order == 0 else str(order)
	tween.parallel()
	tween.tween_property(order_label, "self_modulate:a", 1, 0.2)

	tween.tween_interval(delay)
	tween.tween_property(score_label, "self_modulate:a", 1, 0.2)
	tween.parallel()
	tween.tween_property(texture_rect, "self_modulate:a", 0.5, 0.2)
	await tween.finished


func set_pressed_order(order: int):
	set_meta("order", order)


func _ready() -> void:
	score_label.self_modulate.a = 0;
	order_label.self_modulate.a = 0;
	texture_rect.texture = texture
	button.pressed.connect(pressed.emit)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	tip_label.hide()
	tip_label.text = tip_text
	progress_bar.modulate.a = 0;


func _on_mouse_entered():
	if hover_tween:
		hover_tween.kill()
	hover_tween = create_tween()
	var pos_y: float = position.y
	hover_tween.tween_property(self, "position:y", pos_y - 5, 0.1)
	tip_label.show()


func _on_mouse_exited():
	if hover_tween:
		hover_tween.kill()
	hover_tween = create_tween()
	hover_tween.tween_property(self, "position:y", initial_button_pos_y, 0.1)
	tip_label.hide()
