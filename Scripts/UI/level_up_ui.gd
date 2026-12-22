extends CanvasLayer

signal option_chosen(opt: String)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	hide()

func _build() -> void:
	layer = 55
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-350, -200)
	panel.size = Vector2(700, 400)
	add_child(panel)
	var v := VBoxContainer.new()
	panel.add_child(v)
	var lbl := Label.new()
	lbl.text = "升级！选择一项"
	lbl.add_theme_font_size_override("font_size", 36)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(lbl)
	var hbox := HBoxContainer.new()
	v.add_child(hbox)
	for opt in ["attack", "hp", "cd"]:
		var b := Button.new()
		b.custom_minimum_size = Vector2(200, 200)
		var text := ""
		match opt:
			"attack": text = "攻击\n+5%"
			"hp": text = "生命\n+10"
			"cd": text = "冷却\n-4%"
		b.text = text
		b.pressed.connect(func(): _on_choose(opt))
		hbox.add_child(b)

func show_level_up() -> void:
	get_tree().paused = true
	show()

func _on_choose(opt: String) -> void:
	get_tree().paused = false
	option_chosen.emit(opt)
	hide()
