extends Node2D

@onready var anim = $AnimationPlayer
@onready var canvas = $CanvasLayer

signal scene_changed

func _ready() -> void:
	visible = false
	canvas.visible = false
	
func change_scene(path : String) -> void:
	visible = true
	canvas.visible = true
	anim.play('scene_change')
	await anim.animation_finished
	var tree = get_tree()
	tree.change_scene_to_file(path)
	await tree.scene_changed
	scene_changed.emit()
	anim.play('scene_change_out')
	await anim.animation_finished
	visible = false
	canvas.visible = false
