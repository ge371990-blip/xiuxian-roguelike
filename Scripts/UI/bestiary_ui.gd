extends Control

var _tab := "items"
var _content_vbox: VBoxContainer
var _enemy_cache: Dictionary = {}
var _enemy_loaded := false

func _ready() -> void:
	_build()
	_refresh()

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.88)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.position = Vector2(-450, -360)
	v.size = Vector2(900, 720)
	add_child(v)
	var title := Label.new()
	title.text = "图鉴"
	title.add_theme_font_size_override("font_size", 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var tab_hbox := HBoxContainer.new()
	tab_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(tab_hbox)
	for tab in [["items", "道具"], ["enemies", "敌人"], ["synergies", "协同"]]:
		var b := Button.new()
		b.text = tab[1]
		b.custom_minimum_size = Vector2(200, 56)
		b.add_theme_font_size_override("font_size", 22)
		b.pressed.connect(func(): _tab = tab[0]; _refresh())
		tab_hbox.add_child(b)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(860, 500)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	_content_vbox = VBoxContainer.new()
	_content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_content_vbox)
	var close := Button.new()
	close.text = "关闭"
	close.custom_minimum_size = Vector2(0, 60)
	close.add_theme_font_size_override("font_size", 22)
	close.pressed.connect(func(): hide())
	v.add_child(close)

func _load_enemies() -> Dictionary:
	if _enemy_loaded:
		return _enemy_cache
	_enemy_loaded = true
	var f := FileAccess.open("res://Configs/enemy_config.json", FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text()); f.close()
		if typeof(d) == TYPE_DICTIONARY:
			_enemy_cache = d
	return _enemy_cache

func _refresh() -> void:
	for c in _content_vbox.get_children(): c.queue_free()
	match _tab:
		"items": _build_items()
		"enemies": _build_enemies()
		"synergies": _build_synergies()

func _build_items() -> void:
	for id in RunState.item_db.keys():
		var it: Dictionary = RunState.item_db[id]
		var lbl := Label.new()
		lbl.text = "[%s] %s - %s" % [it.get("rarity", "?"), it.get("name", id), it.get("desc", "")]
		lbl.add_theme_font_size_override("font_size", 20)
		lbl.modulate = _rarity_color(it.get("rarity", "white"))
		_content_vbox.add_child(lbl)

func _rarity_color(r: String) -> Color:
	match r:
		"white": return Color(1, 1, 1)
		"blue": return Color(0.5, 0.7, 1.0)
		"purple": return Color(0.8, 0.5, 1.0)
		"gold": return Color(1.0, 0.85, 0.2)
	return Color.WHITE

func _build_enemies() -> void:
	var killed: Array = []
	if has_node("/root/SaveManager"):
		killed = get_node("/root/SaveManager").data.get("bestiary", [])
	var enemy_cfg := _load_enemies()
	for key in enemy_cfg.keys():
		if key == "elite_multipliers": continue
		var c: Dictionary = enemy_cfg[key]
		var lbl := Label.new()
		if killed.has(key):
			lbl.text = "%s - HP:%d 伤害:%d - %s" % [
				c.get("name", key), int(c.get("hp", 0)), int(c.get("damage", 0)), c.get("desc", "")
			]
			lbl.modulate = Color(1, 1, 1)
		else:
			lbl.text = "??? - 未击杀"
			lbl.modulate = Color(0.5, 0.5, 0.5)
		lbl.add_theme_font_size_override("font_size", 20)
		_content_vbox.add_child(lbl)
	var lbl_e := Label.new()
	if killed.has("elite"):
		lbl_e.text = "精英 - 小怪强化版 (HP×4, 伤害×1.5, 体型×1.3)"
		lbl_e.modulate = Color(1, 1, 1)
	else:
		lbl_e.text = "??? - 未击杀精英"
		lbl_e.modulate = Color(0.5, 0.5, 0.5)
	lbl_e.add_theme_font_size_override("font_size", 20)
	_content_vbox.add_child(lbl_e)
	for i in range(1, 6):
		var bkey := "boss_floor%d" % i
		var bc: Dictionary = GameConfig.bosses.get("floor%d" % i, {})
		var lbl := Label.new()
		if killed.has(bkey):
			lbl.text = "第 %d 层 Boss: %s - HP:%d" % [i, bc.get("name", "???"), int(bc.get("hp", 0))]
			lbl.modulate = Color(1, 0.85, 0.3)
		else:
			lbl.text = "第 %d 层 Boss: ??? - 未击败" % i
			lbl.modulate = Color(0.5, 0.5, 0.5)
		lbl.add_theme_font_size_override("font_size", 20)
		_content_vbox.add_child(lbl)

func _build_synergies() -> void:
	var triggered: Array = []
	if has_node("/root/SaveManager"):
		triggered = get_node("/root/SaveManager").data.get("triggered_synergies", [])
	for syn in RunState.synergy_db:
		var lbl := Label.new()
		if triggered.has(syn["id"]):
			lbl.text = "%s - %s" % [syn["name"], syn["desc"]]
			lbl.modulate = Color(1, 0.85, 0.3)
		else:
			lbl.text = "??? - 未触发"
			lbl.modulate = Color(0.5, 0.5, 0.5)
		lbl.add_theme_font_size_override("font_size", 20)
		_content_vbox.add_child(lbl)
