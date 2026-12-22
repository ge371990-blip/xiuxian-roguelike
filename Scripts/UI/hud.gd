extends CanvasLayer

var _hp_bar: ProgressBar
var _hp_label: Label
var _shield_bar: ProgressBar
var _ling_label: Label
var _floor_label: Label
var _skill_cd_label: Label
var _player: Node = null

func _ready() -> void:
	layer = 5
	_build()

func _build() -> void:
	var hp_box := HBoxContainer.new()
	hp_box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hp_box.position = Vector2(20, 20)
	add_child(hp_box)
	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(200, 24)
	_hp_bar.max_value = 100
	_hp_bar.value = 100
	_hp_bar.show_percentage = false
	hp_box.add_child(_hp_bar)
	_hp_label = Label.new()
	_hp_label.text = "100/100"
	_hp_label.add_theme_font_size_override("font_size", 16)
	hp_box.add_child(_hp_label)

	_shield_bar = ProgressBar.new()
	_shield_bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_shield_bar.position = Vector2(20, 52)
	_shield_bar.custom_minimum_size = Vector2(200, 10)
	_shield_bar.max_value = 100
	_shield_bar.value = 0
	_shield_bar.visible = false
	add_child(_shield_bar)

	var right_box := VBoxContainer.new()
	right_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right_box.position = Vector2(-250, 20)
	add_child(right_box)
	_ling_label = Label.new()
	_ling_label.text = "灵石: 0"
	_ling_label.add_theme_font_size_override("font_size", 20)
	_ling_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right_box.add_child(_ling_label)
	_floor_label = Label.new()
	_floor_label.text = "第 1 层"
	_floor_label.add_theme_font_size_override("font_size", 20)
	_floor_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right_box.add_child(_floor_label)

	_skill_cd_label = Label.new()
	_skill_cd_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_skill_cd_label.position = Vector2(20, -80)
	_skill_cd_label.add_theme_font_size_override("font_size", 20)
	_skill_cd_label.text = "技能就绪"
	add_child(_skill_cd_label)

func bind_player(p: Node) -> void:
	_player = p

func _process(_delta: float) -> void:
	if _player == null: return
	var stats = _player.get_node_or_null("Stats")
	if stats != null:
		_hp_bar.max_value = float(stats.max_hp)
		_hp_bar.value = float(stats.current_hp)
		_hp_label.text = "%d/%d" % [stats.current_hp, stats.max_hp]
	_ling_label.text = "灵石: %d" % RunState.ling_shi
	_floor_label.text = "第 %d 层" % GameManager.current_floor
	var skill = _player.get_node_or_null("Skill")
	if skill != null and skill.has_method("get_cooldown_remaining"):
		var cd: float = skill.get_cooldown_remaining()
		if cd > 0.0:
			_skill_cd_label.text = "技能 %.1fs" % cd
		else:
			_skill_cd_label.text = "技能就绪"
