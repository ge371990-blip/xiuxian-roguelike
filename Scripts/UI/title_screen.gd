extends Control

var _settings_panel: Control
var _bestiary_panel: Control

func _ready() -> void:
	_build()

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.08, 0.12)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.position = Vector2(-250, -360)
	v.size = Vector2(500, 720)
	add_child(v)
	var title := Label.new()
	title.text = "修仙 Roguelike"
	title.add_theme_font_size_override("font_size", 48)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 40)
	v.add_child(spacer)
	for pair in [["开始", _on_start], ["图鉴", _on_bestiary], ["设置", _on_settings], ["退出", _on_quit]]:
		var b := Button.new()
		b.text = pair[0]
		b.custom_minimum_size = Vector2(0, 70)
		b.add_theme_font_size_override("font_size", 28)
		b.pressed.connect(pair[1])
		v.add_child(b)
	_settings_panel = PanelContainer.new()
	_settings_panel.set_script(load("res://Scripts/UI/settings_panel.gd"))
	_settings_panel.set_anchors_preset(Control.PRESET_CENTER)
	_settings_panel.position = Vector2(-250, -200)
	_settings_panel.size = Vector2(500, 400)
	add_child(_settings_panel)
	_settings_panel.visible = false
	_bestiary_panel = Control.new()
	_bestiary_panel.set_script(load("res://Scripts/UI/bestiary_ui.gd"))
	_bestiary_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_bestiary_panel)
	_bestiary_panel.visible = false

func _on_start() -> void:
	get_tree().change_scene_to_file("res://Scenes/Lobby.tscn")

func _on_bestiary() -> void:
	_bestiary_panel.visible = true

func _on_settings() -> void:
	_settings_panel.visible = true

func _on_quit() -> void:
	get_tree().quit()
