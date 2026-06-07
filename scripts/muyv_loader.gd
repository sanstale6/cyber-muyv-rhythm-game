extends Node

static func load_chart(f : String) -> MuyvChart:

	var root_v : Variant = JSON.parse_string(f)
	if root_v == null:
		push_error("load_chart: Parse JSON failed")
		return null
	if typeof(root_v) != TYPE_DICTIONARY:
		push_error("load_chart: invalid .mc JSON root")
		return null

	var root := root_v as Dictionary

	var chart := MuyvChart.new()
	chart.name = root["meta"]["song"].get("title", '')
	chart.illustrate = root["meta"].get("background",'')

	# timing
	var timing := {"start_time_ms": root["time"][0].get("delay", '0') as float, "bpms": []}
	
	for bpm_mc in root["time"]:
		timing["bpms"].append({"beat": beat_array_to_float(bpm_mc["beat"]), "bpm": bpm_mc.get("bpm", 120) as float})
	
	var start_time_ms := float(timing.get("start_time_ms", 0.0))
	print(start_time_ms)
	var bpms := timing.get("bpms", []) as Array
	_bpms_sort_and_sanitize(bpms)

	# compile notes => data(time_key)  (time_key 默认用微秒 int，避免 round(ms) 丢精度)
	chart.data = {}

	var notes := root.get("note", {}) as Array
	for n in notes:
		if typeof(n) != TYPE_DICTIONARY or n == notes[-1]:
			continue
		var nd := n as Dictionary

		var beat := beat_array_to_float(nd.get("beat", 0.0)) - 1
		var t_ms := _beat_to_ms(beat, start_time_ms, bpms)

		
		var t_key := int(round(t_ms * 1000.0)) #ms -> us

		# note 记录
		var note := {
			"type": "tap",
			"beat": beat,
			"time_ms": t_ms,
			"time_key": t_key
		}

		if not chart.data.has(t_key):
			chart.data[t_key] = []
		(chart.data[t_key] as Array).append(note)

	return chart


# ---- helpers ----

static func _bpms_sort_and_sanitize(bpms: Array) -> void:
	# sort by beat asc
	bpms.sort_custom(func(a, b):
		return float((a as Dictionary).get("beat", 0.0)) < float((b as Dictionary).get("beat", 0.0))
	)

	# default
	if bpms.is_empty():
		bpms.append({ "beat": 0.0, "bpm": 120.0 })
		return

	# ensure beat 0 exists
	if float((bpms[0] as Dictionary).get("beat", 0.0)) != 0.0:
		var first_bpm := float((bpms[0] as Dictionary).get("bpm", 120.0))
		bpms.insert(0, { "beat": 0.0, "bpm": first_bpm })


static func _beat_to_ms(beat: float, start_time_ms: float, bpms: Array) -> float:
	# piecewise-constant bpm integration; beat=0 => start_time_ms
	var t := start_time_ms
	var target := beat

	for i in range(bpms.size()):
		var seg := bpms[i] as Dictionary
		var seg_beat := float(seg.get("beat", 0.0))
		var seg_bpm := float(seg.get("bpm", 120.0))

		var next_beat := INF
		if i + 1 < bpms.size():
			next_beat = float((bpms[i + 1] as Dictionary).get("beat", INF))

		if target <= seg_beat:
			return t

		var used: float = min(target, next_beat) - seg_beat
		if used > 0.0:
			t += used * 60000.0 / seg_bpm

		if target < next_beat:
			break

	return t

static func beat_array_to_float(beat: Array) -> float:
	return beat[0] + beat[1]/beat[2]




















#
