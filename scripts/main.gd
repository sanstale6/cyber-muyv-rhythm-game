extends Node2D
@onready var file_dialog = $FileDialog

func _ready() -> void:
	GameManager.reset()

func _on_chart_load_button_pressed() -> void:
	file_dialog.popup()
	pass # Replace with function body.

func byte_to_ogg(packed_bytes: PackedByteArray) -> AudioStreamOggVorbis:
	var stream := AudioStreamOggVorbis.load_from_buffer(packed_bytes)
	return stream

func _on_file_dialog_file_selected(path: String) -> void:
	var selected_file = FileAccess.open(path,FileAccess.READ)
	
	var hex_magic = selected_file.get_buffer(4).hex_encode()
	print(hex_magic)
	if hex_magic != '504b0304':
		print('请选择正确的malody谱面格式(mcz)')
		return
	selected_file.close()
	
	var chart_file : String
	var music_file : AudioStream
	var zip = ZIPReader.new()
	var err = zip.open(path)
	if err != OK:
		push_error('main:Failed to open .mcz file')
	var file_names = zip.get_files()
	
	for name in file_names:
		if name.ends_with('.mc'):
			chart_file = zip.read_file(name).get_string_from_utf8()
		elif name.ends_with('.ogg'):
			music_file = byte_to_ogg(zip.read_file(name))
	GameManager.autoplay = $setting/VBoxContainer/CheckButton.button_pressed
	GameManager.auto_option = GameManager.autoplay
	GameManager.start(chart_file,music_file)
	pass # Replace with function body.











#
