extends Node2D
signal hit_fx_finished
var anim_finished : bool = false
var part_finished : bool = false

@onready var anim : AnimationPlayer = $AnimationPlayer
@onready var particle : CPUParticles2D = $CPUParticles2D

func play(color=null) -> void:
	anim.play('hit')
	particle.emitting = true
	var adjust_color_code : String
	match color:
		'gold':
			adjust_color_code = '#FFE92C'
		'blue':
			adjust_color_code = '#44CEF6'
		
	if color != null:
		modulate = Color(adjust_color_code,modulate.a)

func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	anim_finished = true
	pass # Replace with function body.


func _on_cpu_particles_2d_finished() -> void:
	part_finished = true
	pass # Replace with function body.

func all_finished():
	if anim_finished and part_finished :
		hit_fx_finished.emit()




















#
