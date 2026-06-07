extends Node
class_name ClickSoundPool

@export var pool_size: int = 16
@export var bus: StringName = &"SFX"

# 可选：找不到空闲时的策略
enum StealMode { STEAL_OLDEST, STEAL_QUIETEST }
@export var steal_mode: StealMode = StealMode.STEAL_OLDEST

var _players: Array[AudioStreamPlayer] = []
var _started_ms: Array[float] = []  # 记录每个 player 最近一次开始播放的时间（用于抢占）

func _ready() -> void:
	_players.clear()
	_started_ms.resize(pool_size)
	for i in range(pool_size):
		_started_ms[i] = -INF

		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer_%02d" % i
		p.bus = bus
		# 对于短音效一般不需要 loop
		p.stream = null
		add_child(p)
		_players.append(p)

func play_stream(stream: AudioStream, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	if stream == null:
		return

	var idx := _find_free_player()
	if idx == -1:
		idx = _steal_player()

	var p := _players[idx]
	# 重要：先 stop 再改 stream，避免某些情况下重叠状态不一致
	p.stop()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch_scale
	p.play()

	_started_ms[idx] = Time.get_ticks_msec()

func play_stream_random_pitch(stream: AudioStream, volume_db: float = 0.0, pitch_min: float = 0.98, pitch_max: float = 1.02) -> void:
	var pitch := randf_range(pitch_min, pitch_max)
	play_stream(stream, volume_db, pitch)

func stop_all() -> void:
	for p in _players:
		p.stop()

func _find_free_player() -> int:
	for i in range(_players.size()):
		if not _players[i].playing:
			return i
	return -1

func _steal_player() -> int:
	match steal_mode:
		StealMode.STEAL_OLDEST:
			return _index_of_oldest()
		StealMode.STEAL_QUIETEST:
			# Godot 不直接给“当前响度”，这里用一个退化策略：
			# 仍然抢占最早开始的（实际项目可扩展：自己维护音量权重）
			return _index_of_oldest()
		_:
			return 0

func _index_of_oldest() -> int:
	var best_i := 0
	var best_t := INF
	for i in range(_started_ms.size()):
		var t := _started_ms[i]
		if t < best_t:
			best_t = t
			best_i = i
	return best_i
