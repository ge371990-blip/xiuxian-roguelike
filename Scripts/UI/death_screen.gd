extends CanvasLayer

var _panel: PanelContainer
var _stats_label: Label
var _soul_label: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	hide()

func _build() -> void:
	layer = 100
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.position = Vector2(-400, -250)
	_panel.size = Vector2(800, 500)
	add_child(_panel)
	var v := VBoxContainer.new()
	_panel.add_child(v)
	var title := Label.new()
	title.text = "本局结算"
	title.add_theme_font_size_override("font_size", 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	_stats_label = Label.new()
	_stats_label.add_theme_font_size_override("font_size", 24)
	v.add_child(_stats_label)
	_soul_label = Label.new()
	_soul_label.add_theme_font_size_override("font_size", 30)
	_soul_label.modulate = Color(1, 0.85, 0.3)
	v.add_child(_soul_label)
	var btn := Button.new()
	btn.text = "返回大厅"
	btn.custom_minimum_size = Vector2(0, 60)
	btn.pressed.connect(_on_return)
	v.add_child(btn)

func show_result(stats: Dictionary) -> void:
	var elapsed := float(stats.get("elapsed", 0.0))
	var minutes := int(elapsed) / 60
	var seconds := int(elapsed) % 60
	_stats_label.text = "本局击杀: %d\n到达层数: %d\n用时: %02d:%02d\n击败Boss: %d\n%s" % [
		int(stats.get("kills", 0)),
		int(stats.get("floor", 1)),
		minutes, seconds,
		int(stats.get("boss_kills", 0)),
		"通关成功！" if stats.get("won", false) else "旅程终结"
	]
	_soul_label.text = "获得灵魂碎片: +%d" % int(stats.get("soul_total", 0))
	get_tree().paused = true
	show()
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_bgm("settle")

func _on_return() -> void:
	get_tree().paused = false
	hide()
	GameManager.transition_to_lobby()
