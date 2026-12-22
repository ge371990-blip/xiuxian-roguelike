extends BossBase
class_name BossGeneric

var _cfg := {}
var _attack_speed_mult := 1.0
var _move_speed_mult := 1.0
var _cooldown_mult := 1.0
var _skill_cycle := 0
var _charge_active := false
var _charge_dir := Vector2.ZERO
var _charge_remaining := 0.0
var _charge_speed := 14.0
var _charge_damage := 20.0

func setup(cfg: Dictionary, world_pos: Vector2, room: Node) -> void:
	super.setup(cfg, world_pos, room)
	_cfg = cfg
	var col_arr: Array = cfg.get("color", [0.8, 0.2, 0.8])
	if col_arr.size() >= 3:
		_base_modulate = Color(col_arr[0], col_arr[1], col_arr[2])
		if _sprite: _sprite.modulate = _base_modulate

func _apply_phase_buffs() -> void:
	if current_phase == Phase.PHASE2:
		_attack_speed_mult = float(_cfg.get("phase2_attack_speed_mult", 1.2))
	elif current_phase == Phase.PHASE3:
		_attack_speed_mult = float(_cfg.get("phase2_attack_speed_mult", 1.2))
		_move_speed_mult = float(_cfg.get("phase3_move_speed_mult", 1.3))
		_cooldown_mult = float(_cfg.get("phase3_cooldown_mult", 0.7))

func _update_behavior(delta: float) -> void:
	if _charge_active:
		_do_charge_step(delta)
		return
	if _player == null: return
	var to: Vector2 = _player.global_position - global_position
	var dist := to.length()
	if dist > 6.0:
		velocity = to.normalized() * move_speed * _move_speed_mult
	elif dist < 4.0:
		velocity = -to.normalized() * move_speed * _move_speed_mult * 0.5
	else:
		velocity = Vector2.ZERO
	if _skill_cd <= 0:
		_pick_skill()

func _pick_skill() -> void:
	var skills_cfg: Dictionary = _cfg.get("skills", {})
	var active: Array = _cfg.get("active_skills", ["charge", "spread_shot", "ring_shot"])
	if active.is_empty(): return
	var sname: String = active[_skill_cycle % active.size()]
	_skill_cycle += 1
	_cast_skill(sname, skills_cfg.get(sname, {}))

func _cast_skill(skill_name: String, cfg: Dictionary) -> void:
	var windup := float(cfg.get("windup", 0.8))
	var cd := float(cfg.get("cooldown", 4.0)) * _cooldown_mult / _attack_speed_mult
	var window := float(cfg.get("output_window", 1.5))
	_skill_cd = window + cd
	var tele := BossTelegraph.new()
	get_parent().add_child(tele)
	var tpos := _player.global_position if skill_name in ["charge", "delayed_aoe"] else global_position
	tele.start(tpos, 2.0, windup)
	await get_tree().create_timer(windup).timeout
	if _dead or not is_inside_tree(): return
	_execute_skill(skill_name, cfg)

func _execute_skill(skill_name: String, cfg: Dictionary) -> void:
	match skill_name:
		"charge": _start_charge(cfg)
		"spread_shot": _do_spread_shot(cfg)
		"ring_shot": _do_ring_shot(cfg)
		"delayed_aoe": _do_delayed_aoe(cfg)

func _start_charge(cfg: Dictionary) -> void:
	if _player == null: return
	_charge_active = true
	_charge_dir = (_player.global_position - global_position).normalized()
	_charge_remaining = float(cfg.get("charge_distance", 8.0))
	_charge_speed = float(cfg.get("charge_speed", 14.0))
	_charge_damage = float(cfg.get("damage", 20))

func _do_charge_step(delta: float) -> void:
	if _charge_remaining <= 0:
		_charge_active = false
		return
	var step := _charge_speed * delta
	global_position += _charge_dir * step
	_charge_remaining -= step
	if _player != null and _player.global_position.distance_to(global_position) < radius + 1.0:
		if _player.has_method("take_damage"):
			_player.take_damage(_charge_damage, _player.global_position, _charge_dir, false)
		_charge_active = false
		_charge_remaining = 0

func _do_spread_shot(cfg: Dictionary) -> void:
	if _player == null: return
	var dir: Vector2 = (_player.global_position - global_position).normalized()
	var count: int = int(cfg.get("projectile_count", 5))
	var spread: float = float(cfg.get("spread_deg", 60.0))
	var speed: float = float(cfg.get("projectile_speed", 8.0))
	var dmg: float = float(cfg.get("damage", 12))
	var base_angle := dir.angle()
	var total := deg_to_rad(spread)
	for i in range(count):
		var offset := 0.0 if count == 1 else -total * 0.5 + total * float(i) / float(count - 1)
		var angle := base_angle + offset
		_spawn_bullet(Vector2(cos(angle), sin(angle)) * speed, dmg)

func _do_ring_shot(cfg: Dictionary) -> void:
	var count: int = int(cfg.get("projectile_count", 12))
	var speed: float = float(cfg.get("projectile_speed", 6.0))
	var dmg: float = float(cfg.get("damage", 10))
	for i in range(count):
		var angle := TAU * float(i) / float(count)
		_spawn_bullet(Vector2(cos(angle), sin(angle)) * speed, dmg)

func _do_delayed_aoe(cfg: Dictionary) -> void:
	if _player == null: return
	var count: int = int(cfg.get("aoe_count", 3))
	var delay: float = float(cfg.get("aoe_delay", 1.0))
	var aoe_radius: float = float(cfg.get("aoe_radius", 2.5))
	var dmg: float = float(cfg.get("damage", 15))
	for i in range(count):
		var offset := Vector2(randf_range(-4, 4), randf_range(-4, 4))
		_spawn_delayed_aoe(_player.global_position + offset, aoe_radius, dmg, delay)

func _spawn_delayed_aoe(pos: Vector2, r: float, dmg: float, delay: float) -> void:
	var tele := BossTelegraph.new()
	get_parent().add_child(tele)
	tele.start(pos, r, delay)
	await get_tree().create_timer(delay).timeout
	if not is_inside_tree(): return
	if _player != null and _player.global_position.distance_to(pos) < r:
		if _player.has_method("take_damage"):
			_player.take_damage(dmg, _player.global_position, Vector2.ZERO, false)

func _spawn_bullet(vel: Vector2, dmg: float) -> void:
	var b := BossProjectile.new()
	get_parent().add_child(b)
	b.launch(global_position, vel, dmg)
	b.add_to_group("boss_projectile")
