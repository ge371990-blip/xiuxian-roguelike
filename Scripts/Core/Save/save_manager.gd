extends Node

var bgm_volume: float = 0.7
var sfx_volume: float = 0.8
var _sample_rate: int = 44100
var _sfx_streams: Dictionary = {}
var _bgm_lobby: AudioStreamWAV = null
var _bgm_battle: Array = []
var _bgm_boss: AudioStreamWAV = null
var _bgm_settle: AudioStreamWAV = null
var _bgm_player: AudioStreamPlayer = null
var _sfx_players: Array = []
var _current_bgm: String = ""
var _battle_bgm_index: int = 0
var _config: Dictionary = {}

func _ready() -> void:
	_load_config()
	_setup_buses()
	_generate_all()
	_create_players()
	_load_saved_volumes()
	_apply_volumes()

func _load_config() -> void:
	var f := FileAccess.open("res://Configs/audio_config.json", FileAccess.READ)
	if f == null:
		push_error("[AudioManager] 无法加载 audio_config.json")
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		_config = parsed
		bgm_volume = float(_config.get("default_bgm_volume", 0.7))
		sfx_volume = float(_config.get("default_sfx_volume", 0.8))
		_sample_rate = int(_config.get("sample_rate", 44100))

func _setup_buses() -> void:
	if AudioServer.get_bus_index("BGM") < 0:
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, "BGM")
		AudioServer.set_bus_send(idx, "Master")
	if AudioServer.get_bus_index("SFX") < 0:
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, "SFX")
		AudioServer.set_bus_send(idx, "Master")

func _apply_volumes() -> void:
	var bgm_idx := AudioServer.get_bus_index("BGM")
	var sfx_idx := AudioServer.get_bus_index("SFX")
	if bgm_idx >= 0:
		AudioServer.set_bus_volume_db(bgm_idx, linear_to_db(max(bgm_volume, 0.0001)))
	if sfx_idx >= 0:
		AudioServer.set_bus_volume_db(sfx_idx, linear_to_db(max(sfx_volume, 0.0001)))

func _load_saved_volumes() -> void:
	if has_node("/root/SaveManager"):
		var sm = get_node("/root/SaveManager")
		var st: Dictionary = sm.data.get("settings", {})
		if st.has("bgm_volume"): bgm_volume = float(st["bgm_volume"])
		if st.has("sfx_volume"): sfx_volume = float(st["sfx_volume"])

func _save_volumes() -> void:
	if has_node("/root/SaveManager"):
		var sm = get_node("/root/SaveManager")
		if not sm.data.has("settings"): sm.data["settings"] = {}
		sm.data["settings"]["bgm_volume"] = bgm_volume
		sm.data["settings"]["sfx_volume"] = sfx_volume
		sm.save()

func _generate_all() -> void:
	var sfx_cfg: Dictionary = _config.get("sfx", {})
	for key in sfx_cfg.keys():
		var c: Dictionary = sfx_cfg[key]
		if c.has("chord"):
			_sfx_streams[key] = _make_chord(c.get("chord", []), float(c.get("duration", 0.3)), float(c.get("vol", 0.9)), false)
		else:
			_sfx_streams[key] = _make_tone(float(c.get("freq", 220)), float(c.get("duration", 0.1)), float(c.get("vol", 1.0)), c.get("wave", "sine"))

	var bgm_cfg: Dictionary = _config.get("bgm", {})
	if bgm_cfg.has("lobby"):
		var c: Dictionary = bgm_cfg["lobby"]
		_bgm_lobby = _make_chord(c.get("chord", []), float(c.get("duration", 2.0)), float(c.get("vol", 0.35)), bool(c.get("loop", true)))
	if bgm_cfg.has("battle"):
		var b = bgm_cfg["battle"]
		if typeof(b) == TYPE_ARRAY:
			for one in b:
				_bgm_battle.append(_make_chord(one.get("chord", []), float(one.get("duration", 2.0)), float(one.get("vol", 0.3)), bool(one.get("loop", true))))
		else:
			_bgm_battle.append(_make_chord(b.get("chord", []), float(b.get("duration", 2.0)), float(b.get("vol", 0.3)), bool(b.get("loop", true))))
	if bgm_cfg.has("boss"):
		var c: Dictionary = bgm_cfg["boss"]
		_bgm_boss = _make_chord(c.get("chord", []), float(c.get("duration", 1.5)), float(c.get("vol", 0.35)), bool(c.get("loop", true)))
	if bgm_cfg.has("settle"):
		var c: Dictionary = bgm_cfg["settle"]
		_bgm_settle = _make_chord(c.get("chord", []), float(c.get("duration", 2.5)), float(c.get("vol", 0.3)), bool(c.get("loop", false)))

func _make_tone(freq: float, duration: float, vol: float, wave_type: String) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = _sample_rate
	stream.stereo = false
	var n := int(_sample_rate * duration)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var t := float(i) / float(_sample_rate)
		var phase := t * freq
		var v := 0.0
		match wave_type:
			"sine": v = sin(phase * TAU)
			"square": v = 1.0 if sin(phase * TAU) >= 0.0 else -1.0
			"saw": v = 2.0 * (phase - floor(phase)) - 1.0
			_: v = sin(phase * TAU)
		var env := 1.0 - (float(i) / float(n))
		env = env * env
		v *= vol * env
		var s := int(clamp(v, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, s)
	stream.data = data
	return stream

func _make_chord(freqs: Array, duration: float, vol: float, loop: bool) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = _sample_rate
	stream.stereo = false
	var n := int(_sample_rate * duration)
	var data := PackedByteArray()
	data.resize(n * 2)
	var count := max(1, freqs.size())
	var per := vol / float(count)
	for i in range(n):
		var t := float(i) / float(_sample_rate)
		var v := 0.0
		for f in freqs:
			v += sin(t * float(f) * TAU) * per
		var s := int(clamp(v, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, s)
	stream.data = data
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = n
	return stream

func _create_players() -> void:
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BGMPlayer"
	_bgm_player.bus = "BGM"
	add_child(_bgm_player)
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.name = "SFXPlayer%d" % i
		p.bus = "SFX"
		add_child(p)
		_sfx_players.append(p)

func play_sfx(key: String, volume_scale: float = 1.0) -> void:
	if not _sfx_streams.has(key):
		print("[AudioManager] 未知音效: %s" % key)
		return
	var player: AudioStreamPlayer = null
	for p in _sfx_players:
		if not p.playing:
			player = p
			break
	if player == null:
		player = _sfx_players[0]
	player.stream = _sfx_streams[key]
	player.volume_db = linear_to_db(clamp(volume_scale, 0.0, 2.0))
	player.play()

func play_bgm(key: String) -> void:
	if _current_bgm == key:
		return
	_current_bgm = key
	match key:
		"lobby":
			_bgm_player.stream = _bgm_lobby
		"battle":
			if _bgm_battle.size() > 0:
				_bgm_player.stream = _bgm_battle[_battle_bgm_index % _bgm_battle.size()]
				_battle_bgm_index += 1
			else:
				_bgm_player.stream = null
		"boss":
			_bgm_player.stream = _bgm_boss
		"settle":
			_bgm_player.stream = _bgm_settle
		_:
			_bgm_player.stream = null
	if _bgm_player.stream != null:
		_bgm_player.play()
	else:
		_bgm_player.stop()

func current_bgm() -> String:
	return _current_bgm

func set_bgm_volume(v: float) -> void:
	bgm_volume = clamp(v, 0.0, 1.0)
	_apply_volumes()
	_save_volumes()

func set_sfx_volume(v: float) -> void:
	sfx_volume = clamp(v, 0.0, 1.0)
	_apply_volumes()
	_save_volumes()
