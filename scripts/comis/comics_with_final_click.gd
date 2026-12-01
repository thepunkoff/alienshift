extends Control

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var easy: Control = $FinalText

const GAME_SCENE = "res://scenes/game.tscn"

var _animations_end := false

var _animations := [
	"frame1_show",
	"frame2_show",
	"frame3_show",
	"frame4_show",
	"final_text_show",
]


func _ready() -> void:
	easy.pivot_offset = easy.size / 2.0
	easy.mouse_entered.connect(_on_final_text_mouse_entered)
	easy.mouse_exited.connect(_on_final_text_mouse_exited)

	for animation in _animations:
		animation_player.play(animation)
		animation_player.seek(0, true)
	animation_player.stop(true) # keep_state: don't rewind

	for animation in _animations:
		animation_player.play(animation)
		await animation_player.animation_finished

	easy.mouse_filter = Control.MOUSE_FILTER_STOP
	easy.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_animations_end = true

func _on_final_text_mouse_entered() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(easy, "scale", easy.scale * 1.1, 0.1)
	tween.tween_property(easy, "scale", easy.scale * 1.1, 0.1)
	await tween.finished

func _on_final_text_mouse_exited() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(easy, "scale", easy.scale / 1.1, 0.1)
	tween.tween_property(easy, "scale", easy.scale / 1.1, 0.1)
	await tween.finished

func _input(event: InputEvent) -> void:
	if not _animations_end:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			get_tree().change_scene_to_file(GAME_SCENE)
