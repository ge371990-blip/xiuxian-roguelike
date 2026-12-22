extends Node

var items: Array = []
var level: int = 1
var exp: int = 0
var exp_to_next: int = 30
var ling_shi: int = 0
var soul_shards: int = 0
var reroll_count: int = 0
var triggered_synergies: Array = []
var run_level_gained: int = 0
var pending_level_ups: int = 0
var level_choices: Array = []
var run_stats: Dictionary = {}
var item_db: Dictionary = {}
var synergy_db: Array = []
var economy: Dictionary = {}

signal items_changed
signal level_changed

func _ready() -> void:
	_load_db()
	_recalc()

func _load_db() -> void:
	var f := FileAccess.open("res://Configs/item_config.json", FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		f.close()
		if typeof(d) == TYPE_DICTIONARY and d.has("items"):
			for it in d["items"]:
				item_db[it["id"]] = it
	var f2 := FileAccess.open("res://Configs/synergy_config.json", FileAccess.READ)
	if f2:
		var d2 = JSON.parse_string(f2.get_as_text())
		f2.close()
		if typeof(d2) == TYPE_DICTIONARY and d2.has("synergies"):
			synergy_db = d2["synergies"]
	var f3 := FileAccess.open("res://Configs/economy_config.json", FileAccess.READ)
	if f3:
		var d3 = JSON.parse_string(f3.get_as_text())
		f3.close()
		if typeof(d3) == TYPE_DICTIONARY:
			economy = d3

func get_level_cap() -> int:
	return int(economy.get("level_cap_per_run", 15))

func get_item_cap() -> int:
	return int(economy.get("item_cap", 12))

func add_item(item_id: String) -> bool:
	if items.size() >= get_item_cap(): return false
	if not item_db.has(item_id): return false
	items.append(item_id)
	_recalc()
	_check_synergies()
	items_changed.emit()
	return true

func replace_item(index: int, item_id: String) -> bool:
	if index < 0 or index >= items.size(): return false
	if not item_db.has(item_id): return false
	items[index] = item_id
	_recalc()
	_check_synergies()
	items_changed.emit()
	return true

func _check_synergies() -> void:
	for syn in synergy_db:
		if triggered_synergies.has(syn["id"]): continue
		var ok := true
		for req in syn["requires"]:
			if not items.has(req): ok = false; break
		if ok:
			triggered_synergies.append(syn["id"])
			_register_synergy_bestiary(syn["id"])

func _register_synergy_bestiary(sid: String) -> void:
	if not has_node("/root/SaveManager"): return
	var sm = get_node("/root/SaveManager")
	if not sm.data.has("triggered_synergies"): sm.data["triggered_synergies"] = []
	if not sm.data["triggered_synergies"].has(sid):
		sm.data["triggered_synergies"].append(sid)
		sm.save()

func _recalc() -> void:
	run_stats = {
		"damage_mult": 1.0, "move_speed_mult": 1.0, "max_hp_bonus": 0,
		"pickup_range_mult": 1.0, "attack_speed_mult": 1.0,
		"crit_chance_bonus": 0.0, "crit_mult_bonus": 0.0,
		"dash_cd_reduction": 0.0, "fire_chance": 0.0, "kill_heal": 0.0,
		"skill_heal": 0.0, "skill_cd_reduction": 0.0, "dash_iframe_bonus": 0.0,
		"kill_ling_shi": 0, "slow_chance": 0.0, "double_strike": false,
		"hit_reduction": 0.0, "block_interval": 0.0, "chain_chance": 0.0,
		"chain_bounce": 0, "dash_as_buff": 0.0, "low_hp_boost": 0.0,
		"low_hp_threshold_bonus": 0.0, "triple_chance": 0.0,
		"triple_chance_bonus": 0.0, "ling_mult": 1.0, "exp_mult": 1.0,
		"heal_bonus": 0.0, "dash_immune_duration": 0.0,
		"ling_auto_pickup": false, "fire_damage_mult": 1.0,
		"block_immune_duration": 0.0
	}
	for iid in items:
		if not item_db.has(iid): continue
		_apply_effect(item_db[iid].get("effect", {}))
	for sid in triggered_synergies:
		for syn in synergy_db:
			if syn["id"] != sid: continue
			_apply_effect(syn.get("effect", {}))
	var atk_n := 0; var hp_n := 0; var cd_n := 0
	for c in level_choices:
		match c:
			"attack": atk_n += 1
			"hp": hp_n += 1
			"cd": cd_n += 1
	run_stats["damage_mult"] += atk_n * float(economy.get("level_up_attack_bonus", 0.05))
	run_stats["max_hp_bonus"] += hp_n * int(economy.get("level_up_hp_bonus", 10))
	run_stats["skill_cd_reduction"] += cd_n * float(economy.get("level_up_cd_bonus", 0.04))
	if has_node("/root/GameManager"):
		var gm = get_node("/root/GameManager")
		var ch_id: String = gm.save_data.get("selected_character", "balanced")
		var ch: Dictionary = GameConfig.characters.get(ch_id, {})
		run_stats["damage_mult"] *= float(ch.get("atk_mult", 1.0))
		run_stats["move_speed_mult"] *= float(ch.get("move_speed_mult", 1.0))
		run_stats["dash_cd_reduction"] += -float(ch.get("dash_cd_mod", 0.0))
	if has_node("/root/SaveManager"):
		var sm = get_node("/root/SaveManager")
		var perm: Dictionary = sm.data.get("permanent_stats", {})
		run_stats["damage_mult"] *= (1.0 + int(perm.get("atk", 0)) * 0.03)
		run_stats["ling_mult"] *= (1.0 + int(perm.get("currency", 0)) * 0.05)

func _apply_effect(eff: Dictionary) -> void:
	for k in eff.keys():
		var v = eff[k]
		if typeof(v) == TYPE_BOOL:
			run_stats[k] = v
		elif k in ["max_hp_bonus", "kill_ling_shi", "chain_bounce"]:
			run_stats[k] = int(run_stats.get(k, 0)) + int(v)
		elif k.ends_with("_mult"):
			run_stats[k] = float(run_stats.get(k, 1.0)) + float(v)
		else:
			run_stats[k] = float(run_stats.get(k, 0.0)) + float(v)

func get_stat(key: String, default = 0.0):
	return run_stats.get(key, default)

func add_ling(amount: int) -> void:
	var mult: float = float(run_stats.get("ling_mult", 1.0))
	ling_shi += int(round(amount * mult))

func add_soul(amount: int) -> void:
	soul_shards += amount

func gain_exp(amount: int) -> void:
	var mult: float = float(run_stats.get("exp_mult", 1.0))
	exp += int(round(amount * mult))
	while exp >= exp_to_next:
		if run_level_gained >= get_level_cap():
			exp = exp_to_next - 1
			break
		exp -= exp_to_next
		level += 1
		run_level_gained += 1
		pending_level_ups += 1
		exp_to_next = int(round(float(economy.get("exp_base", 30)) * pow(float(economy.get("exp_growth", 1.5)), level - 1)))
		level_changed.emit()

func next_reroll_cost() -> int:
	return int(round(float(economy.get("reroll_base_cost", 25)) * pow(float(economy.get("reroll_mult", 2.0)), reroll_count)))

func choose_level_option(opt: String) -> void:
	level_choices.append(opt)
	pending_level_ups = max(0, pending_level_ups - 1)
	_recalc()
