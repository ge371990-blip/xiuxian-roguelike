extends CanvasLayer

signal tutorial_finished

var _step := 0
var _panel: PanelContainer
var _label: Label
var _skip_btn: Button
var _player: Node = null
var _attack_was_down := false
var _dash_was_down := false
var _done := false

const STEPS := ["移动（拖左下摇杆）", "攻击（点右下攻击按钮）", "冲刺（点冲刺按钮）"]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 45
	_build()
	_refresh_step()

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.25)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_panel.position = Vector2(-300, 90)
	_panel.size = Vector2(600, 160)
	add_child(_panel)
	var v := VBoxContainer.new()
	_panel.add_child(v)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 24)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_label)
	_skip_btn = Button.new()
	_skip_btn.text = "跳过教学"
	_skip_btn.custom_minimum_size = Vector2(0, 50)
	_skip_btn.pressed.connect(_on_skip)
	v.add_child(_skip_btn)

func bind_player(p: Node) -> void:
	_player = p

func _refresh_step() -> void:
	if _step >= STEPS.size():
		_finish()
		return
	_label.text = "教学 %d/%d：%s" % [_step + 1, STEPS.size(), STEPS[_step]]

func _process(_delta: float) -> void:
	if _done or _player == null: return
	match _step:
		0:
			if _player.joystick != null:
				var dir: Vector2 = _player.joystick.current_direction
				if dir.length() > 0.2:
					_next_step()
		1:
			var atk = _player.get_node_or_null("Attack")
			if atk != null and atk.attack_button != null:
				var down: bool = atk.attack_button.is_pressed()
				if down and not _attack_was_down:
					_next_step()
				_attack_was_down = down
		2:
			if _player.dash_button != null:
				var down: bool = _player.dash_button.is_pressed()
				if down and not _dash_was_down:
					_next_step()
				_dash_was_down = down

func _next_step() -> void:
	_step += 1
	_attack_was_down = false
	_dash_was_down = false
	if _step >= STEPS.size():
		_finish()
	else:
		_refresh_step()

func _finish() -> void:
	if _done: return
	_done = true
	if has_node("/root/SaveManager"):
		var sm = get_node("/root/SaveManager")
		sm.data["tutorial_done"] = true
		sm.save()
	hide()
	tutorial_finished.emit()

func _on_skip() -> void:
	_finish()
