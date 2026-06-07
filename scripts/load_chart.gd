extends Node2D
signal on_chart_load

@onready var music: AudioStreamPlayer = %music


func _ready() -> void:
	# 把音频播放器引用交给 GameManager，让它用音频时钟更新 current_time
	GameManager.music_player = music


func get_song_ms() -> float:
	var t: float = music.get_playback_position()  # seconds
	var latency: float = 0.0 # AudioServer.get_output_latency()
	return (t + latency) * 1000.0


func _on_button_2_pressed() -> void:
	# start_time 可以保留（你可能其他地方用），但 current_time 不再依赖它
	GameManager.music_player = music
	GameManager.start_time = Time.get_ticks_usec()
	music.play()
	GameManager.is_playing = true

func chart_load_func(chart : FileAccess) -> void:
	return
	#GameManager.current_chart = MuyvLoader.load_chart(chart)
	on_chart_load.emit()

func _on_check_button_toggled(toggled_on: bool) -> void:
	GameManager.autoplay = toggled_on




















#
