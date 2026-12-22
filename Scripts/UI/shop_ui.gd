extends CanvasLayer

signal closed

var _panel: PanelContainer
var _items_box: VBoxContainer
var _ling_label: Label
var _slots: Array = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	hide()

func _build() -> void:
	layer = 40
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.position = Vector2(-450, -350)
	_panel.size = Vector2(900, 700)
	add_child(_panel)
	var v := VBoxContainer.new()
	_panel.add_child(v)
	var title := Label.new()
	title.text = "商店"
	title.add_theme_font_size_override("font_size", 36)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	_ling_label = Label.new()
	_ling_label.add_theme_font_size_override("font_size", 26)
	v.add_child(_ling_label)
	_items_box = VBoxContainer.new()
	v.add_child(_items_box)
	var close_btn := Button.new()
	close_btn.text = "离开"
	close_btn.custom_minimum_size = Vector2(0, 60)
	close_btn.pressed.connect(func(): get_tree().paused = false; closed.emit(); hide())
	v.add_child(close_btn)

func open_shop() -> void:
	_slots = []
	for i in range(2):
		var three := ItemPicker.pick_three("")
		_slots.append({"type": "item", "id": three[0], "price": int(RunState.economy.get("shop_item_price", 30)), "sold": false})
	_slots.append({"type": "hp", "price": int(RunState.economy.get("shop_hp_potion_price", 20)), "sold": false})
	var three2 := ItemPicker.pick_three("")
	_slots.append({"type": "item", "id": three2[0], "price": int(RunState.economy.get("shop_random_price", 40)), "sold": false})
	_refresh()
	get_tree().paused = true
	show()

func _refresh() -> void:
	_ling_label.text = "灵石: %d" % RunState.ling_shi
	for c in _items_box.get_children(): c.queue_free()
	for i in range(_slots.size()):
		var slot: Dictionary = _slots[i]
		var hbox := HBoxContainer.new()
		var lbl := Label.new()
		if slot["type"] == "item":
			var item: Dictionary = RunState.item_db.get(slot["id"], {})
			lbl.text = "%s (%s) - %d 灵石" % [item.get("name", "?"), item.get("rarity", "?"), slot["price"]]
		else:
			lbl.text = "血瓶 (回复 30 血) - %d 灵石" % slot["price"]
		lbl.add_theme_font_size_override("font_size", 24)
		lbl.custom_minimum_size = Vector2(600, 60)
		hbox.add_child(lbl)
		var btn := Button.new()
		if slot["sold"]:
			btn.text = "已售"
			btn.disabled = true
		else:
			btn.text = "购买"
			btn.pressed.connect(func(): _buy(i))
		btn.custom_minimum_size = Vector2(160, 60)
		hbox.add_child(btn)
		_items_box.add_child(hbox)

func _buy(slot_idx: int) -> void:
	var slot: Dictionary = _slots[slot_idx]
	if slot["sold"]: return
	if RunState.ling_shi < slot["price"]: return
	if slot["type"] == "item" and RunState.items.size() >= RunState.get_item_cap():
		return
	RunState.ling_shi -= slot["price"]
	slot["sold"] = true
	if slot["type"] == "item":
		RunState.add_item(slot["id"])
	elif slot["type"] == "hp":
		var p := get_tree().get_first_node_in_group("player")
		if p != null and p.has_method("heal"):
			p.heal(30)
	SfxPlayer.play_at("purchase", Vector2.ZERO, 1.0)
	_refresh()
