extends Control

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var final_text: Control = $FinalText
@onready var easy_label: Label = $FinalText/Label
@onready var play_icon: Control = $FinalText/Label/Play

const GAME_SCENE = "res://scenes/game.tscn"

var _animations_end := false
var _hover_tween: Tween

var _animations := [
	"frame1_show",
	"frame2_show",
	"frame3_show",
	"frame4_show",
	"final_text_show",
]


func _ready() -> void:
	final_text.pivot_offset = final_text.size / 2.0
	easy_label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	easy_label.mouse_entered.connect(_on_easy_mouse_entered)
	easy_label.mouse_exited.connect(_on_easy_mouse_exited)

	for animation in _animations:
		animation_player.play(animation)
		await animation_player.animation_finished

	_animations_end = true


func _on_easy_mouse_entered() -> void:
	_animate_final_text(Vector2(1.05, 1.05))


func _on_easy_mouse_exited() -> void:
	_animate_final_text(Vector2.ONE)


func _animate_final_text(target_scale: Vector2) -> void:
	if _hover_tween and _hover_tween.is_running():
		_hover_tween.kill()

	_hover_tween = create_tween()
	_hover_tween.tween_property(final_text, "scale", target_scale, 0.15)


func _input(event: InputEvent) -> void:
	if not _animations_end:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			get_tree().change_scene_to_file(GAME_SCENE)
