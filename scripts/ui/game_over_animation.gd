extends Node

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var loss_image: TextureRect = $LossGame/Image
@onready var loss_emotion: TextureRect = $LossGame/Emotion
@onready var win_image: TextureRect = $WinGame/Image
@onready var win_emotion: TextureRect = $WinGame/Emotion
	
func play_game_over(is_win: bool) -> void:
	var up := "up_win" if is_win else "up_loss"
	var loop := "win" if is_win else "loss"

	animation_player.play(up)
	await animation_player.animation_finished
	animation_player.play(loop)
	
func hide_all():
	loss_image.visible = false
	loss_emotion.visible = false
	win_image.visible = false
	win_emotion.visible = false	
