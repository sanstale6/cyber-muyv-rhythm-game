extends CanvasLayer
class_name PausePanel

@onready var anim = $AnimationPlayer
func _ready() -> void:
	visible = false

func _on_exit_pressed() -> void:
	SceneChanger.change_scene('res://scenes/main.tscn')
	
	pass # Replace with function body.


func _on_retry_pressed() -> void:
	var chart = GameManager.current_chart
	var stream = GameManager.music_player.stream
	GameManager.retry(chart,stream)
	pass # Replace with function body.


func _on_resume_pressed() -> void:
	anim.play('turn_down')
	GameManager.resume()
	pass # Replace with function body.

func turn_up() -> void:
	visible = true
	anim.play('turn_up')
