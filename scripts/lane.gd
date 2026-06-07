# lane.gd (modified)
extends Node2D

@onready var spawn_point = $spawn_point
@onready var judge_point = $judge_circle
@onready var miss_point = $miss_point
@export var note_scene : PackedScene

var base_speed := GameManager.base_speed_px
var last_position : Vector2

func _ready() -> void:
	miss_point.position = Vector2(
		GameManager.GOOD_JUDGE * GameManager.base_speed_px * GameManager.global_speed * -1,
		miss_point.position.y
	)
	GameManager._on_chart_load.connect(_on_chart_load)
	GameManager.miss_point = miss_point
	GameManager.judge_point = judge_point
	if GameManager.show_judge_line: show_judge_line()


func spawn_note(note_data: Dictionary, speed: float) -> void:
	var spawn_distance : float = abs(spawn_point.position.x - judge_point.position.x)

	var keys := note_data.keys()
	keys.sort() # key 必须是时间(us)的 int

	# 重要：不要在 lane 里清空 GameManager.note_list / notes_by_time
	# 多 lane 的话会互相覆盖，导致“随机”问题/丢 note。
	# GameManager.note_list = []

	for key in keys:
		var key_us := int(key)

		for value in (note_data[key] as Array):
			var note: Node2D = note_scene.instantiate()

			var actual_speed: float = base_speed * speed # px/us
			var position_offset: float = actual_speed * float(key_us) - spawn_distance
			note.position = Vector2(note.position.x + position_offset, note.position.y)

			if note.position == last_position:
				note.scale = Vector2(1.5, 1.5)

			note.arrive_time = key_us
			note.parent_lane = self
			$spawn_point/notes.add_child(note)

			last_position = note.position

			# 用 O(1) 索引注册 note（替代 GameManager.note_list.append）
			GameManager.register_note(note)


func _on_chart_load() -> void:
	# 注意：如果你有多个 lane 节点都会收到这个信号，
	# reset 必须只做一次，否则后生成的 lane 会清掉前面 lane 的 note。
	# 这里用 “只在第一次(字典为空) reset” 的方式防重复清空。
	if GameManager.notes_by_time.is_empty():
		GameManager.reset_notes_index()

	spawn_note(GameManager.current_chart.data, GameManager.global_speed)


func show_judge_line() -> void:
	var good_line := $good_line
	var perfect_line := $perfect_line

	good_line.visible = true
	good_line.position.x += GameManager.GOOD_JUDGE * GameManager.base_speed_px * GameManager.global_speed

	perfect_line.visible = true
	perfect_line.position.x += GameManager.PERFECT_JUDGE * GameManager.base_speed_px * GameManager.global_speed























#
