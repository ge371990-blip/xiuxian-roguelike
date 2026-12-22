extends Node

enum State { IDLE, WINDUP, RECOVERY }
var _state := State.IDLE
var _timer := 0.0
var _owner: CharacterBody2D
var _stats: Node
var attack_button: Control = null
var _attack_was_down := false
var _weapon: Dictionary = {}
var _combo_index := 0
var _combo_timer := 0.0
var _projectile_pool: ObjectPool = null

func _ready() -> void:
	_owner = get_parent()
	_stats = _owner.get_node("Stats")
	_load_weapon()

func _load_weapon() -> void:
	var wid := "sword"
	if has_node("/root/GameManager"):
		wid = get_node("/root/GameManager").save_data.get("selected_weapon", "sword")
	_weapon = GameConfig.weapons.get(wid, {})

func _physics_process(delta: float) -> void:
	if _combo_timer > 0:
		_combo_timer -= delta
		if _combo_timer <= 0: _combo_index = 0
	if _state == State.IDLE:
		var d: bool = attack_button != null and attack_button.is_pressed()
		var c: bool = d and not _attack_was_down
		_attack_was_down = d
		if c:
			_state = State.WINDUP
			_timer = _stats.attack_windup * float(_weapon.get("windup_mult", 1.0))
			SfxPlayer.play_at("swing", _owner.global_position, float(GameConfig.combat.get("sfx_swing_volume", 0.6)))
	elif _state == State.WINDUP:
		_timer -= delta
		if _timer <= 0:
			_do_hit()
			_state = State.RECOVERY
			_timer = _stats.attack_recovery * float(_weapon.get("recovery_mult", 1.0))
	elif _state == State.RECOVERY:
		_timer -= delta
		if _timer <= 0: _state = State.IDLE

func _do_hit() -> void:
	var dir: Vector2 = _owner.get_attack_facing_8()
	var wtype: String = _weapon.get("type", "melee_arc")
	var combo_i := _combo_index
	if wtype == "combo":
		_combo_index += 1
		var count := int(_weapon.get("combo_count", 3))
		if _combo_index >= count: _combo_index = 0
		_combo_timer = 0.6
	if wtype == "projectile":
		_do_projectile_hit(dir)
	else:
		_do_melee_hit(dir, combo_i)

func _do_melee_hit(dir: Vector2, combo_i: int) -> void:
	var w_range := float(_weapon.get("range", 2.5))
	var w_arc := deg_to_rad(float(_weapon.get("arc_deg", 120.0)) * 0.5)
	var w_dmg := float(_weapon.get("damage", 10.0))
	var kb_mult := float(_weapon.get("knockback_mult", 1.0))
	var combo_crit_i := int(_weapon.get("combo_crit_index", -1))
	var force_crit := (combo_crit_i == combo_i and combo_i >= 0)
	var times := 2 if RunState.get_stat("double_strike", false) else 1
	var dmg_scale := 0.8 if times == 2 else 1.0
	for t in range(times):
		_melee_single_hit(dir, w_range, w_arc, w_dmg * dmg_scale, kb_mult, force_crit)

func _melee_single_hit(dir: Vector2, w_range: float, half_arc: float, base_dmg: float, kb_mult: float, force_crit: bool) -> void:
	var origin: Vector2 = _owner.global_position
	var space := _owner.get_world_2d().direct_space_state
	var shape := CircleShape2D.new(); shape.radius = w_range
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape; query.transform = Transform2D(0.0, origin)
	query.collision_mask = 0xFFFFFFFF; query.collide_with_areas = false; query.collide_with_bodies = true
	var results: Array = space.intersect_shape(query, 32)
	var damaged := {}
	for r in results:
		var col: Object = r.get("collider")
		if col == null or col == _owner: continue
		if not col.has_method("take_damage"): continue
		if damaged.has(col): continue
		var to: Vector2 = col.global_position - origin
		if to.length() < 0.0001: continue
		if abs(angle_difference(dir.angle(), to.angle())) > half_arc: continue
		damaged[col] = true
		var is_crit: bool = force_crit or randf() < _stats.crit_chance
		var dmg := base_dmg * float(RunState.get_stat("damage_mult", 1.0))
		if is_crit: dmg *= _stats.crit_mult
		var triple_p := float(RunState.get_stat("triple_chance", 0.0)) + float(RunState.get_stat("triple_chance_bonus", 0.0))
		if randf() < triple_p: dmg *= 3.0
		var kb := dir.normalized() * kb_mult
		col.take_damage(dmg, col.global_position, kb, is_crit)
		if randf() < float(RunState.get_stat("fire_chance", 0.0)):
			if col.has_method("apply_burn"):
				var fire_dmg := 12.0 * float(RunState.get_stat("fire_damage_mult", 1.0))
				col.apply_burn(fire_dmg, 3.0)
		if randf() < float(RunState.get_stat("chain_chance", 0.0)):
			_trigger_chain(col, dmg * 0.5)
		if randf() < float(RunState.get_stat("slow_chance", 0.0)):
			if col.has_method("apply_slow"): col.apply_slow(0.5, 2.0)

func _trigger_chain(primary: Object, dmg: float) -> void:
	if primary == null: return
	var bounce := int(RunState.get_stat("chain_bounce", 0))
	var targets: Array = []
	var space := _owner.get_world_2d().direct_space_state
	var shape := CircleShape2D.new(); shape.radius = 6.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape; query.transform = Transform2D(0.0, primary.global_position)
	query.collision_mask = 0xFFFFFFFF; query.collide_with_areas = false; query.collide_with_bodies = true
	for r in space.intersect_shape(query, 16):
		var c = r.get("collider")
		if c != null and c != primary and c != _owner and c.has_method("take_damage"):
			targets.append(c)
		if targets.size() >= 1 + bounce: break
	for t in targets:
		t.take_damage(dmg, t.global_position, Vector2.ZERO, false)

func _do_projectile_hit(dir: Vector2) -> void:
	if _projectile_pool == null: return
	var b: Node = _projectile_pool.acquire()
	if b == null: return
	var dmg := float(_weapon.get("damage", 8.0)) * float(RunState.get_stat("damage_mult", 1.0))
	var pierce := int(_weapon.get("pierce", 0))
	var speed := float(_weapon.get("projectile_speed", 15.0))
	var w_range := float(_weapon.get("range", 10.0))
	var is_crit := randf() < _stats.crit_chance
	if is_crit: dmg *= _stats.crit_mult
	if b.has_method("launch"):
		b.launch(_owner.global_position + dir * 0.6, dir, speed, dmg, pierce, w_range, is_crit)
