extends Control

var _content: VBoxContainer
var _title: Label

func _ready() -> void:
	_build()
	_show_main()
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_bgm("lobby")

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.1, 0.15)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.position = Vector2(-400, -300)
	vbox.size = Vector2(800, 600)
	add_child(vbox)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 36)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_title)
	_content = VBoxContainer.new()
	_content.custom_minimum_size = Vector2(0, 400)
	vbox.add_child(_content)

func _show_main() -> void:
	_title.text = "主菜单"
	_clear_content()
	var soul_lbl := Label.new()
	soul_lbl.text = "灵魂碎片: %d" % int(GameManager.save_data.get("soul_shards", 0))
	soul_lbl.add_theme_font_size_override("font_size", 24)
	_content.add_child(soul_lbl)
	_add_button("开始游戏", func(): GameManager.start_run())
	_add_button("角色选择", func(): _show_panel("character"))
	_add_button("武器选择", func(): _show_panel("weapon"))
	_add_button("解锁树", func(): _show_panel("unlock"))
	_add_button("统计", func(): _show_panel("stats"))
	_add_button("返回标题", func(): get_tree().change_scene_to_file("res://Scenes/Title.tscn"))
	_add_button("退出", func(): get_tree().quit())

func _show_panel(name: String) -> void:
	_title.text = name
	_clear_content()
	match name:
		"character": _build_character_panel()
		"weapon": _build_weapon_panel()
		"unlock": _build_unlock_panel()
		"stats": _build_stats_panel()
	_add_button("返回", func(): _show_main())

func _build_character_panel() -> void:
	var unlocked: Array = GameManager.save_data.get("unlocked_characters", ["balanced"])
	var selected: String = GameManager.save_data.get("selected_character", "balanced")
	for ch_id in GameConfig.characters.keys():
		var cfg: Dictionary = GameConfig.characters[ch_id]
		var is_unlocked: bool = unlocked.has(ch_id)
		var hbox := HBoxContainer.new()
		var lbl := Label.new()
		lbl.text = "%s - %s" % [cfg.get("name", ch_id), cfg.get("desc", "")]
		lbl.custom_minimum_size = Vector2(500, 50)
		hbox.add_child(lbl)
		var btn := Button.new()
		if ch_id == selected:
			btn.text = "已选择"; btn.disabled = true
		elif is_unlocked:
			btn.text = "选择"
			btn.pressed.connect(func(): _select("selected_character", ch_id, "character"))
		else:
			btn.text = "未解锁"; btn.disabled = true
		hbox.add_child(btn)
		_content.add_child(hbox)

func _build_weapon_panel() -> void:
	var unlocked: Array = GameManager.save_data.get("unlocked_weapons", ["sword"])
	var selected: String = GameManager.save_data.get("selected_weapon", "sword")
	for wp_id in GameConfig.weapons.keys():
		var cfg: Dictionary = GameConfig.weapons[wp_id]
		var is_unlocked: bool = unlocked.has(wp_id)
		var hbox := HBoxContainer.new()
		var lbl := Label.new()
		lbl.text = "%s (类型: %s)" % [cfg.get("name", wp_id), cfg.get("type", "?")]
		lbl.custom_minimum_size = Vector2(500, 50)
		hbox.add_child(lbl)
		var btn := Button.new()
		if wp_id == selected:
			btn.text = "已选择"; btn.disabled = true
		elif is_unlocked:
			btn.text = "选择"
			btn.pressed.connect(func(): _select("selected_weapon", wp_id, "weapon"))
		else:
			btn.text = "未解锁"; btn.disabled = true
		hbox.add_child(btn)
		_content.add_child(hbox)

func _build_unlock_panel() -> void:
	var soul: int = int(GameManager.save_data.get("soul_shards", 0))
	var soul_lbl := Label.new()
	soul_lbl.text = "灵魂碎片: %d" % soul
	_content.add_child(soul_lbl)
	var unlocked_ch: Array = GameManager.save_data.get("unlocked_characters", ["balanced"])
	for ch_id in GameConfig.unlocks.get("characters", {}).keys():
		var price: int = int(GameConfig.unlocks["characters"][ch_id])
		if price <= 0 or unlocked_ch.has(ch_id): continue
		_add_unlock_row("解锁角色: %s" % GameConfig.characters.get(ch_id, {}).get("name", ch_id), price, soul, func(): _buy_unlock("characters", ch_id, price))
	var unlocked_wp: Array = GameManager.save_data.get("unlocked_weapons", ["sword"])
	for wp_id in GameConfig.unlocks.get("weapons", {}).keys():
		var price: int = int(GameConfig.unlocks["weapons"][wp_id])
		if price <= 0 or unlocked_wp.has(wp_id): continue
		_add_unlock_row("解锁武器: %s" % GameConfig.weapons.get(wp_id, {}).get("name", wp_id), price, soul, func(): _buy_unlock("weapons", wp_id, price))
	var perm: Dictionary = GameManager.save_data.get("permanent_stats", {"hp": 0, "atk": 0, "currency": 0})
	for stat_key in ["hp", "atk", "currency"]:
		var cfg: Dictionary = GameConfig.unlocks.get("permanent_stats", {}).get(stat_key, {})
		var cur_level: int = int(perm.get(stat_key, 0))
		var max_level: int = int(cfg.get("max_level", 10))
		if cur_level >= max_level: continue
		var price: int = int(round(float(cfg.get("base", 50)) * pow(float(cfg.get("growth", 1.5)), cur_level)))
		var stat_name := {"hp": "生命", "atk": "攻击", "currency": "货币"}[stat_key]
		_add_unlock_row("%s 永久 (Lv%d/%d)" % [stat_name, cur_level, max_level], price, soul, func(): _buy_perm(stat_key, price))

func _add_unlock_row(label: String, price: int, soul: int, cb: Callable) -> void:
	var hbox := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label
	lbl.custom_minimum_size = Vector2(400, 40)
	hbox.add_child(lbl)
	var btn := Button.new()
	btn.text = "%d 碎片" % price
	btn.disabled = soul < price
	btn.pressed.connect(cb)
	hbox.add_child(btn)
	_content.add_child(hbox)

func _build_stats_panel() -> void:
	var st: Dictionary = GameManager.save_data.get("stats", {})
	var lbl := Label.new()
	lbl.text = "总场次: %d\n通关数: %d\n最高层: %d\n永久等级: %d" % [
		int(st.get("total_runs", 0)),
		int(st.get("total_wins", 0)),
		int(st.get("highest_floor", 0)),
		int(GameManager.save_data.get("level", 1))
	]
	lbl.add_theme_font_size_override("font_size", 24)
	_content.add_child(lbl)

func _select(key: String, value: String, panel: String) -> void:
	GameManager.save_data[key] = value
	SaveManager.data = GameManager.save_data
	SaveManager.save()
	_show_panel(panel)

func _buy_unlock(kind: String, id: String, price: int) -> void:
	var soul: int = int(GameManager.save_data.get("soul_shards", 0))
	if soul < price: return
	GameManager.save_data["soul_shards"] = soul - price
	var key := "unlocked_" + kind
	var arr: Array = GameManager.save_data.get(key, [])
	if not arr.has(id): arr.append(id)
	GameManager.save_data[key] = arr
	SaveManager.data = GameManager.save_data
	SaveManager.save()
	_show_panel("unlock")

func _buy_perm(key: String, price: int) -> void:
	var soul: int = int(GameManager.save_data.get("soul_shards", 0))
	if soul < price: return
	var perm: Dictionary = GameManager.save_data.get("permanent_stats", {"hp": 0, "atk": 0, "currency": 0})
	var cfg: Dictionary = GameConfig.unlocks.get("permanent_stats", {}).get(key, {})
	var cur: int = int(perm.get(key, 0))
	var max_l: int = int(cfg.get("max_level", 10))
	if cur >= max_l: return
	GameManager.save_data["soul_shards"] = soul - price
	perm[key] = cur + 1
	GameManager.save_data["permanent_stats"] = perm
	SaveManager.data = GameManager.save_data
	SaveManager.save()
	_show_panel("unlock")

func _add_button(text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 60)
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(cb)
	_content.add_child(b)

func _clear_content() -> void:
	for c in _content.get_children(): c.queue_free()
