extends Node2D

var arrive_time: int
var parent_lane: Node2D
var has_pressed: bool = false
var miss_triggered: bool = false

func pressed(judgement = null) -> void:
	$Sprite2D.visible = false
	has_pressed = true
	match judgement:
		null:
			$hit_fx.play()
		"perfect":
			$hit_fx.play("gold")
			GameManager.current_score += GameManager.score_per_note
		"good":
			GameManager.current_score += GameManager.score_per_note * 0.5
			$hit_fx.play("blue")
	
	GameManager.update_current_score()

func miss_pressed() -> void:
	GameManager.text_fx_pool.spawn(GameManager.text_fx_pool.global_position, "miss")
	queue_free()

func _on_hit_fx_hit_fx_finished() -> void:
	queue_free()
