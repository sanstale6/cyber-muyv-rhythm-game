# muyv.gd (modified, autoplay code removed)
extends Sprite2D

@onready var click_sound_pool = $ClickSoundPool
@onready var text_fx_pool = $judge_text_fx_pool
@onready var click_anim = $click_anim
@onready var player = %music
@export var click_sound : AudioStream
@onready var pause_panel : PausePanel = %pause

# 注意：这里存的是 time_us(int) 的 key（不是 ms）
var sorted_note_times: Array = []
var current_chart


func _build_sorted_note_times() -> void:
	sorted_note_times = current_chart.data.keys()
	sorted_note_times.sort() # 数字排序


func _ready() -> void:
	GameManager.text_fx_pool = text_fx_pool
	GameManager.click_sound_pool = click_sound_pool
	GameManager._on_chart_load.connect(_on_chart_load)
	GameManager.muyv_click_anim = click_anim


func _input(event: InputEvent) -> void:
	if !GameManager.paused and event is InputEventScreenTouch and event.pressed and !GameManager.autoplay:
		click_sound_pool.play_stream(click_sound)
		click_anim.play("click")
		note_judge()
func note_judge() -> void:
	if not GameManager.is_playing:
		return

	# 统一判定时钟：只用 GameManager.current_time（us）
	# 不要在这里用 get_song_ms() 改写 current_time，否则会出现“判定点漂移/后移”
	var press_time: int = GameManager.current_time

	var note_time: int = get_closest_note_time(press_time)
	if note_time < 0:
		return

	var time_dist: int = abs(note_time - press_time)
	if time_dist > GameManager.GOOD_JUDGE:
		return

	var judged_note = GameManager.get_note_by_arrive_time(note_time)
	if judged_note == null:
		return

	if time_dist > GameManager.PERFECT_JUDGE:
		judged_note.pressed("good")
		text_fx_pool.spawn(text_fx_pool.global_position, "good")
	else:
		judged_note.pressed("perfect")
		text_fx_pool.spawn(text_fx_pool.global_position, "perfect")


func _on_chart_load() -> void:
	current_chart = GameManager.current_chart
	_build_sorted_note_times()


# 返回窗口内“最早的、未按下的”note_time(us)，没有则 -1
func get_closest_note_time(time_us: int) -> int:
	if sorted_note_times.is_empty():
		return -1

	var window: int = int(GameManager.GOOD_JUDGE)
	var left_bound: int = time_us - window
	var right_bound: int = time_us + window

	var n: int = sorted_note_times.size()

	# 快速排除
	var first_time: int = int(sorted_note_times[0])
	if first_time > right_bound:
		return -1
	var last_time: int = int(sorted_note_times[n - 1])
	if last_time < left_bound:
		return -1

	# lower_bound：找第一个 >= left_bound 的下标
	var lo: int = 0
	var hi: int = n
	while lo < hi:
		var mid: int = (lo + hi) >> 1
		var mid_time: int = int(sorted_note_times[mid])
		if mid_time < left_bound:
			lo = mid + 1
		else:
			hi = mid

	# 从窗口内最早的开始往后找，跳过已按下的
	while lo < n:
		var chosen_time: int = int(sorted_note_times[lo])
		if chosen_time > right_bound:
			return -1

		var note = GameManager.get_note_by_arrive_time(chosen_time)
		if note != null and not note.has_pressed:
			return chosen_time

		lo += 1

	return -1


# 仍保留：如果你未来要用音频时钟做显示/偏移校准可以用
func get_song_ms() -> float:
	var t: float = player.get_playback_position()  # seconds
	var latency: float = AudioServer.get_output_latency()  # seconds
	return (t + latency) * 1000.0

func _on_pause_2_pressed() -> void:
	pause_panel.turn_up()
	GameManager.pause()
