extends CanvasLayer

signal resumed
signal abandoned

var _settings_panel: Control

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 60
	_build()
	hide()

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.6)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.position = Vector2(-200, -220)
	v.size = Vector2(400, 440)
	add_child(v)
	var title := Label.new()
	title.text = "暂停"
	title.add_theme_font_size_override("font_size", 36)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	for pair in [["继续", _on_resume], ["设置", _on_settings], ["放弃本局", _on_abandon]]:
		var b := Button.new()
		b.text = pair[0]
		b.custom_minimum_size = Vector2(0, 70)
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(pair[1])
		v.add_child(b)
	_settings_panel = PanelContainer.new()
	_settings_panel.set_script(load("res://Scripts/UI/settings_panel.gd"))
	_settings_panel.set_anchors_preset(Control.PRESET_CENTER)
	_settings_panel.position = Vector2(-250, -200)
	_settings_panel.size = Vector2(500, 400)
	add_child(_settings_panel)
	_settings_panel.visible = false

func open() -> void:
	get_tree().paused = true
	show()

func _on_resume() -> void:
	get_tree().paused = false
	hide()
	resumed.emit()

func _on_settings() -> void:
	_settings_panel.visible = true

func _on_abandon() -> void:
	get_tree().paused = false
	hide()
	abandoned.emit()
