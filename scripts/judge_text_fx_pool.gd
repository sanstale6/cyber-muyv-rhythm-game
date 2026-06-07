# res://fx/judge_text_fx_pool.gd
extends Node2D
class_name JudgeTextFxPool

@export var fx_scene: PackedScene
@export var preload_count := 16
@export var allow_grow := true

# 你可以在 Inspector 把不同评级对应贴图拖进来
@export var tex_perfect: Texture2D
@export var tex_great: Texture2D
@export var tex_good: Texture2D
@export var tex_miss: Texture2D

var _free: Array[JudgeTextFx] = []
var _used: Array[JudgeTextFx] = []

func _ready() -> void:
	assert(fx_scene != null)
	for i in range(preload_count):
		_free.append(_make_one())

func _make_one() -> JudgeTextFx:
	var fx := fx_scene.instantiate() as JudgeTextFx
	fx.visible = false
	add_child(fx)
	fx.finished.connect(_on_fx_finished)
	return fx

func spawn(world_pos: Vector2, judge: StringName) -> void:
	var tex := _get_tex(judge)
	if tex == null:
		return

	var fx: JudgeTextFx
	if _free.is_empty():
		if allow_grow:
			fx = _make_one()
		else:
			if _used.is_empty():
				return
			fx = _used.pop_front()
	else:
		fx = _free.pop_back()

	_used.append(fx)

	fx.play(world_pos, tex)

func _get_tex(judge: StringName) -> Texture2D:
	match judge:
		&"perfect": return tex_perfect
		&"great": return tex_great
		&"good": return tex_good
		&"miss": return tex_miss
		_: return null

func _on_fx_finished(fx: JudgeTextFx) -> void:
	_used.erase(fx)
	_free.append(fx)
