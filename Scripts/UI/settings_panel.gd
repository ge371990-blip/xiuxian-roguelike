extends PanelContainer

signal closed

var _bgm_slider: HSlider
var _sfx_slider: HSlider
var _shake_check: CheckBox
var _built := false

func _ready() -> void:
	if not _built:
		_build()
		_load_values()

func _build() -> void:
	_built = true
	custom_minimum_size = Vector2(500, 400)
	var v := VBoxContainer.new()
	add_child(v)
	var title := Label.new()
	title.text = "设置"
	title.add_theme_font_size_override("font_size", 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	v.add_child(_label("BGM 音量"))
	_bgm_slider = HSlider.new()
	_bgm_slider.min_value = 0.0; _bgm_slider.max_value = 1.0; _bgm_slider.step = 0.05
	_bgm_slider.value_changed.connect(_on_bgm_changed)
	v.add_child(_bgm_slider)
	v.add_child(_label("音效音量"))
	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0.0; _sfx_slider.max_value = 1.0; _sfx_slider.step = 0.05
	_sfx_slider.value_changed.connect(_on_sfx_changed)
	v.add_child(_sfx_slider)
	_shake_check = CheckBox.new()
	_shake_check.text = "震屏效果"
	_shake_check.toggled.connect(_on_shake_toggled)
	v.add_child(_shake_check)
	var close_btn := Button.new()
	close_btn.text = "关闭"
	close_btn.custom_minimum_size = Vector2(0, 60)
	close_btn.pressed.connect(func(): closed.emit(); hide())
	v.add_child(close_btn)

func _label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 20)
	return l

func _load_values() -> void:
	if has_node("/root/AudioManager"):
		var am = get_node("/root/AudioManager")
		if _bgm_slider: _bgm_slider.value = am.bgm_volume
		if _sfx_slider: _sfx_slider.value = am.sfx_volume
	if has_node("/root/SaveManager"):
		var sm = get_node("/root/SaveManager")
		if _shake_check:
			_shake_check.button_pressed = bool(sm.data.get("settings", {}).get("screen_shake_enabled", true))

func _on_bgm_changed(v: float) -> void:
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").set_bgm_volume(v)

func _on_sfx_changed(v: float) -> void:
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").set_sfx_volume(v)

func _on_shake_toggled(v: bool) -> void:
	if has_node("/root/SaveManager"):
		var sm = get_node("/root/SaveManager")
		if not sm.data.has("settings"): sm.data["settings"] = {}
		sm.data["settings"]["screen_shake_enabled"] = v
		sm.save()
