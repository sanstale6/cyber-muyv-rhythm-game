extends Node

var global_speed : float = 1.75 #流速
var is_playing : bool = false #是否正在播放谱面
var current_chart : MuyvChart #当前谱面
var start_time : int #开始谱面的时间
var current_time : int = 0 #当前时间

#记分相关
var score_per_note : float
const MAX_SCORE : float = 1000000
var current_score : float = 0


var note_list : Array[Node2D] = []
var notes_by_time: Dictionary = {} # time_us(int) -> Array[Node2D]

const base_speed_px : float = 0.005 #速度基数，px/us

# 判定相关
const PERFECT_JUDGE : int = 75 * 1000
const GOOD_JUDGE : int = 200 * 1000
var miss_point : Node2D
var judge_point : Node2D
var show_judge_line : bool = false

var text_fx_pool : JudgeTextFxPool #文字特效池

# Autoplay相关
var autoplay : bool = false
var click_sound_pool : ClickSoundPool = null
var click_sound : AudioStream = load('res://audios/muyu.wav')
const AUTO_US : float = 1000
var muyv_click_anim : AnimationPlayer

# 音频时钟
var music_player : AudioStreamPlayer = null

#暂停
var paused : bool = false

#分数label
var score : Label
#曲名label
var song_name : Label
#进度条
var progress : ProgressBar

# active 窗口控制
@export var MAX_SCAN_NOTES : int = 32
@export var PRE_SPAWN_US : int = 1_500_000  # 提前进入 active（us）
@export var POST_KEEP_US : int = 1_000_000  # 超过到达时间后继续保留（us）

var sorted_note_times: Array[int] = []       # notes_by_time 的有序时间键
var spawn_index: int = 0                     # 下一个将进入 active 的谱面时间索引
var active_notes: Array[Node2D] = []         # 当前 active 区间内的所有音符

var auto_option : bool

signal _on_chart_load

# ----------------------------------------------
# 基础方法
# ----------------------------------------------
func reset() -> void:
	# 基础状态
	is_playing = false
	current_chart = null
	start_time = 0
	current_time = 0

	# 记分
	score_per_note = 0
	current_score = 0

	# 音符索引和活跃音符
	reset_notes_index()

	# 判定状态
	miss_point = null
	judge_point = null
	show_judge_line = false

	# 自动播放相关
	autoplay = false
	click_sound_pool = null
	muyv_click_anim = null

	# 音频时钟和界面
	music_player = null
	# 分数和曲名label
	score = null
	song_name = null
	progress = null

	# active窗口控制
	spawn_index = 0
	active_notes.clear()

	# 文字特效池
	text_fx_pool = null

	# 重置 notes_by_time 排序
	sorted_note_times.clear()
	
	#暂停
	paused = false
	
	note_list = []
	notes_by_time = {}


func reset_notes_index() -> void:
	note_list.clear()
	notes_by_time.clear()

	sorted_note_times.clear()
	active_notes.clear()
	spawn_index = 0


func register_note(note: Node2D) -> void:
	note_list.append(note)
	var t: int = int(note.arrive_time)
	if not notes_by_time.has(t):
		notes_by_time[t] = []
	(notes_by_time[t] as Array).append(note)
	
	# 若 notes_by_time 排序表已存在则动态插入
	if not sorted_note_times.is_empty():
		var lo: int = 0
		var hi: int = sorted_note_times.size()
		while lo < hi:
			var mid: int = (lo + hi) >> 1
			if sorted_note_times[mid] < t:
				lo = mid + 1
			else:
				hi = mid
		if lo >= sorted_note_times.size() or sorted_note_times[lo] != t:
			sorted_note_times.insert(lo, t)
			if lo <= spawn_index:
				spawn_index += 1


func get_note_by_arrive_time(time_us: int) -> Node2D:
	if not is_playing:
		return null
	var arr: Array = notes_by_time.get(time_us, null)
	if arr == null:
		return null
	for n in arr:
		if n != null and not n.has_pressed:
			return n
	return null


# ----------------------------------------------
# 主更新逻辑
# ----------------------------------------------
func _process(delta: float) -> void:
	if is_playing and !paused:
		# current_time：优先音频时钟 + 输出延迟
		if music_player != null:
			current_time = int((music_player.get_playback_position() + AudioServer.get_output_latency()) * 1_000_000.0)
		else:
			current_time = Time.get_ticks_usec() - start_time

		_update_notes(delta)
		
		#更新progress
		update_progress()
		
		if click_sound_pool == null:
			click_sound_pool = get_tree().current_scene.get_node('muyv/ClickSoundPool')


func _update_notes(delta: float) -> void:
	_refresh_active_notes()

	# 挑离当前时间最近的前 MAX_SCAN_NOTES 个进行 Miss 判定与 Autoplay 逻辑
	var selected: Array[Node2D] = _select_closest_active(MAX_SCAN_NOTES)

	# 全量更新 active_notes 的位置与 visible，维持流畅视觉效果
	for note in active_notes:
		if note == null:
			continue

		var lane: Node2D = note.parent_lane
		if lane == null:
			continue

		var sprite: Node = note.get_node_or_null("Sprite2D")
		var judged_already: bool = (sprite != null and (sprite as CanvasItem).visible == false)

		# 1) 更新位置（仅对未判定的 note）
		if not judged_already:
			if judge_point != null:
				var lane_x: float = lane.position.x
				var speed_px_per_us: float = base_speed_px * global_speed
				var dt_to_arrive_us: float = float(note.arrive_time - current_time)
				note.position.x = lane_x + dt_to_arrive_us * speed_px_per_us

		# 2) 更新 visible 状态（保持你原来的算法）
		var d2: float = (lane.global_position - note.global_position).length_squared()
		note.visible = d2 <= 1740.0 * 1740.0

	# 只对最近的 MAX_SCAN_NOTES 做 Miss 判定和 Autoplay
	for note in selected:
		if note == null:
			continue

		var lane: Node2D = note.parent_lane
		if lane != null and miss_point != null:
			var x_in_lane: float = lane.to_local(note.global_position).x
			if not note.miss_triggered and x_in_lane < miss_point.position.x:
				note.miss_triggered = true
				note.get_node("miss").play("miss")

		# autoplay 判定
		if autoplay:
			var auto_window_us: int = int(AUTO_US * delta * 1000.0)
			if abs(current_time - note.arrive_time) <= auto_window_us or current_time > note.arrive_time:
				note.pressed('perfect')
				click_sound_pool.play_stream(click_sound)
				text_fx_pool.spawn(text_fx_pool.global_position, "perfect")
				muyv_click_anim.play('click')

	_cleanup_active_notes()


func _refresh_active_notes() -> void:
	# 若 notes_by_time 为空则初始化 sorted_note_times
	if sorted_note_times.is_empty() and notes_by_time.size() > 0:
		sorted_note_times = []
		for t in notes_by_time.keys():
			sorted_note_times.append(t)
		sorted_note_times.sort()
		spawn_index = 0

	# 加入进入窗口内的音符
	var enter_limit: int = current_time + PRE_SPAWN_US
	while spawn_index < sorted_note_times.size() and sorted_note_times[spawn_index] <= enter_limit:
		var t: int = sorted_note_times[spawn_index]
		for n in (notes_by_time[t] as Array):
			if n != null:
				active_notes.append(n)
		spawn_index += 1


func _select_closest_active(max_count: int) -> Array[Node2D]:
	# 从 active_notes 中选出离 current_time 最近的 max_count 个音符
	var best: Array[Node2D] = []
	var best_dist: Array[int] = []

	for note in active_notes:
		if note == null:
			continue

		var sprite: Node = note.get_node_or_null("Sprite2D")
		var judged_already: bool = (sprite != null and (sprite as CanvasItem).visible == false)
		if judged_already:
			continue

		var d: int = abs(note.arrive_time - current_time)

		var pos: int = 0
		while pos < best_dist.size() and d >= best_dist[pos]:
			pos += 1

		if pos < max_count:
			best.insert(pos, note)
			best_dist.insert(pos, d)
			if best.size() > max_count:
				best.pop_back()
				best_dist.pop_back()

	return best


func _cleanup_active_notes() -> void:
	# 清理失效的 active_notes
	var expire_limit: int = current_time - POST_KEEP_US
	for i in range(active_notes.size() - 1, -1, -1):
		var note: Node2D = active_notes[i]
		if note == null or note.arrive_time < expire_limit:
			active_notes.remove_at(i)

func get_note_total() -> int:
	var result = 0
	for value in current_chart.data.values():
		if value is Array:
			for value_array in value:
				result += 1
		else:
			result += 1
	return result

func update_current_score():
	score.text = '功德: ' + str(int(round(current_score))).pad_zeros(str(int(MAX_SCORE)).length())

func update_progress() -> void:
	var progress_value = current_time * 100 / (music_player.stream.get_length()*1000000)
	if progress_value >= 100:
		progress.value = 100
		game_end()
	else:
		progress.value = progress_value

func game_end() -> void:
	SceneChanger.change_scene('res://scenes/main.tscn')
	await get_tree().scene_changed
	reset()

func pause() -> void:
	music_player.stream_paused = true
	paused = true
func resume() -> void:
	music_player.stream_paused = false
	paused = false

##开始游戏
func start(chart : String,music_file : AudioStream) -> void:
	current_chart = MuyvLoader.load_chart(chart)
	SceneChanger.change_scene('res://scenes/muyv_play.tscn')
	await SceneChanger.scene_changed
	score_per_note = MAX_SCORE / get_note_total()
	start_time = Time.get_ticks_usec()
	#获取引用
	var tree = get_tree()
	music_player = tree.current_scene.get_node('music')
	score = tree.current_scene.get_node('score')
	song_name = tree.current_scene.get_node('song_name')
	progress = tree.current_scene.get_node('progress')
	
	song_name.text = current_chart.name
	
	music_player.stream = music_file
	
	await get_tree().current_scene.get_node('wait_time').timeout
	
	music_player.play()
	_on_chart_load.emit()
	is_playing = true
	
func retry(chart: MuyvChart,stream: AudioStream) -> void:
	reset()
	autoplay = auto_option
	SceneChanger.change_scene('res://scenes/muyv_play.tscn')
	await SceneChanger.scene_changed
	current_chart = chart
	score_per_note = MAX_SCORE / get_note_total()
	start_time = Time.get_ticks_usec()
	#获取引用
	var tree = get_tree()
	music_player = tree.current_scene.get_node('music')
	score = tree.current_scene.get_node('score')
	song_name = tree.current_scene.get_node('song_name')
	progress = tree.current_scene.get_node('progress')
	
	song_name.text = current_chart.name
	
	music_player.stream = stream
	
	await get_tree().current_scene.get_node('wait_time').timeout
	
	music_player.play()
	_on_chart_load.emit()
	is_playing = true













#
