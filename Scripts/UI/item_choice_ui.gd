extends CanvasLayer

signal choice_made(item_id: String)

var _panel: PanelContainer
var _cards_hbox: HBoxContainer
var _reroll_btn: Button
var _current_items: Array = []
var _forced_min_rarity := ""
var _can_reroll := true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	hide()

func _build_ui() -> void:
	layer = 50
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.position = Vector2(-550, -300)
	_panel.size = Vector2(1100, 600)
	add_child(_panel)
	var vbox := VBoxContainer.new()
	_panel.add_child(vbox)
	var title := Label.new()
	title.text = "选择一项"
	title.add_theme_font_size_override("font_size", 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	_cards_hbox = HBoxContainer.new()
	vbox.add_child(_cards_hbox)
	_reroll_btn = Button.new()
	_reroll_btn.text = "重roll"
	_reroll_btn.pressed.connect(_on_reroll)
	vbox.add_child(_reroll_btn)

func show_choices(min_rarity: String = "", allow_reroll: bool = true) -> void:
	_forced_min_rarity = min_rarity
	_can_reroll = allow_reroll
	_current_items = ItemPicker.pick_three(min_rarity)
	_refresh_cards()
	get_tree().paused = true
	show()

func _refresh_cards() -> void:
	for c in _cards_hbox.get_children(): c.queue_free()
	for id in _current_items:
		_cards_hbox.add_child(_make_card(id))
	if _can_reroll:
		_reroll_btn.text = "重roll (%d 灵石)" % RunState.next_reroll_cost()
		_reroll_btn.visible = true
	else:
		_reroll_btn.visible = false

func _make_card(item_id: String) -> Control:
	var item: Dictionary = RunState.item_db.get(item_id, {})
	var card := Button.new()
	card.custom_minimum_size = Vector2(320, 480)
	card.pressed.connect(func(): _on_card_pressed(item_id))
	card.modulate = _rarity_color(item.get("rarity", "white"))
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.add_child(v)
	var name_lbl := Label.new()
	name_lbl.text = item.get("name", item_id)
	name_lbl.add_theme_font_size_override("font_size", 28)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(name_lbl)
	var rarity_lbl := Label.new()
	rarity_lbl.text = item.get("rarity", "white")
	rarity_lbl.add_theme_font_size_override("font_size", 20)
	rarity_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(rarity_lbl)
	var desc := Label.new()
	desc.text = item.get("desc", "")
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 20)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(desc)
	return card

func _rarity_color(r: String) -> Color:
	match r:
		"white": return Color(1, 1, 1)
		"blue": return Color(0.5, 0.7, 1.0)
		"purple": return Color(0.8, 0.5, 1.0)
		"gold": return Color(1.0, 0.85, 0.2)
	return Color.WHITE

func _on_card_pressed(item_id: String) -> void:
	get_tree().paused = false
	choice_made.emit(item_id)
	hide()

func _on_reroll() -> void:
	var cost := RunState.next_reroll_cost()
	if RunState.ling_shi < cost: return
	RunState.ling_shi -= cost
	RunState.reroll_count += 1
	_current_items = ItemPicker.pick_three(_forced_min_rarity)
	_refresh_cards()
