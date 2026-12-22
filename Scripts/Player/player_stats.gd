extends Node

var move_speed: float
var dash_speed: float
var dash_duration: float
var dash_iframe: float
var dash_cooldown: float
var attack_windup: float
var attack_recovery: float
var attack_range: float
var attack_arc_deg: float
var crit_chance: float
var crit_mult: float
var max_hp: int
var current_hp: int
var _hit_reduction_timer := 0.0
var _has_block := false
var _block_timer := 0.0

func _ready() -> void:
	refresh()

func refresh() -> void:
	var c: Dictionary = GameConfig.player
	var rs: Dictionary = RunState.run_stats
	var hp_mult := 1.0
	var perm_hp := 0
	if has_node("/root/GameManager"):
		var gm = get_node("/root/GameManager")
		var ch_id: String = gm.save_data.get("selected_character", "balanced")
		hp_mult = float(GameConfig.characters.get(ch_id, {}).get("hp_mult", 1.0))
	if has_node("/root/SaveManager"):
		var sm = get_node("/root/SaveManager")
		perm_hp = int(sm.data.get("permanent_stats", {}).get("hp", 0)) * 5
	var base_max: int = int(round(float(c.get("max_hp", 100)) * hp_mult)) + int(rs.get("max_hp_bonus", 0)) + perm_hp
	if max_hp <= 0:
		max_hp = base_max
		current_hp = max_hp
	else:
		max_hp = base_max
		if current_hp > max_hp: current_hp = max_hp
	var low_boost := 0.0
	if current_hp > 0 and max_hp > 0:
		var ratio := float(current_hp) / float(max_hp)
		var thresh := 0.3 + float(rs.get("low_hp_threshold_bonus", 0.0))
		if ratio < thresh: low_boost = float(rs.get("low_hp_boost", 0.0))
	var as_mult := float(rs.get("attack_speed_mult", 1.0))
	move_speed = float(c.get("move_speed", 5.0)) * (float(rs.get("move_speed_mult", 1.0)) + low_boost)
	dash_speed = float(c.get("dash_speed", 12.0)) * (1.0 + low_boost)
	dash_duration = float(c.get("dash_duration", 0.25))
	dash_iframe = float(c.get("dash_iframe", 0.2)) + float(rs.get("dash_iframe_bonus", 0.0))
	dash_cooldown = max(0.1, float(c.get("dash_cooldown", 1.5)) - float(rs.get("dash_cd_reduction", 0.0)))
	attack_windup = float(c.get("attack_windup", 0.15)) / as_mult
	attack_recovery = float(c.get("attack_recovery", 0.2)) / as_mult
	attack_range = float(c.get("attack_range", 2.5))
	attack_arc_deg = float(c.get("attack_arc_deg", 120.0))
	crit_chance = float(c.get("base_crit_chance", 0.05)) + float(rs.get("crit_chance_bonus", 0.0))
	crit_mult = float(c.get("base_crit_mult", 1.5)) + float(rs.get("crit_mult_bonus", 0.0))
	var block_int := float(rs.get("block_interval", 0.0))
	if block_int > 0 and not _has_block:
		_has_block = true; _block_timer = 0.0
	elif block_int <= 0:
		_has_block = false; _block_timer = 0.0

func _process(delta: float) -> void:
	if _hit_reduction_timer > 0: _hit_reduction_timer -= delta
	if _has_block and _block_timer > 0: _block_timer -= delta

func take_damage(amount: float, _hit_pos: Vector2, _kb_dir: Vector2, _is_crit: bool) -> void:
	if _has_block and _block_timer <= 0:
		_block_timer = float(RunState.get_stat("block_interval", 10.0))
		var imm := float(RunState.get_stat("block_immune_duration", 0.0))
		if imm > 0:
			var ctrl = get_parent()
			if ctrl != null and ctrl.has_method("grant_iframe"):
				ctrl.grant_iframe(imm)
		return
	var dmg := amount
	if _hit_reduction_timer > 0:
		dmg *= (1.0 - float(RunState.get_stat("hit_reduction", 0.0)))
	current_hp -= int(round(dmg))
	if current_hp < 0: current_hp = 0
	if float(RunState.get_stat("hit_reduction", 0.0)) > 0:
		_hit_reduction_timer = 3.0
	refresh()

func heal(amount: int) -> void:
	var bonus := int(RunState.get_stat("heal_bonus", 0.0))
	current_hp = min(max_hp, current_hp + amount + bonus)
