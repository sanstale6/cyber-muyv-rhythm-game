extends Sprite2D
class_name JudgeTextFx

signal finished(fx: JudgeTextFx)

@export var duration := 0.35
@export var start_scale := 0.6
@export var peak_scale := 1.15
@export var rise_px := 28.0

var _tw: Tween

func _ready() -> void:
	play(position,texture)

func play(world_pos: Vector2, tex: Texture2D, tint: Color = Color.WHITE) -> void:
	global_position = world_pos
	texture = tex
	visible = true

	# reset
	scale = Vector2.ONE * start_scale
	self_modulate = tint
	self_modulate.a = 1.0

	if _tw and _tw.is_running():
		_tw.kill()

	var start_pos := global_position
	var end_pos := start_pos + Vector2(0, -rise_px)

	_tw = create_tween()

	# 并行：上飘 + 淡出
	_tw.parallel().tween_property(self, "global_position", end_pos, duration)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tw.parallel().tween_property(self, "self_modulate:a", 0.0, duration)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# 串行：缩放弹一下
	_tw.tween_property(self, "scale", Vector2.ONE * peak_scale, duration * 0.35)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_property(self, "scale", Vector2.ONE, duration * 0.65)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_tw.finished.connect(func():
		visible = false
		emit_signal("finished", self)
	, CONNECT_ONE_SHOT)
