extends EnemyBase
class_name EnemySummoner

var _summon_cd := 0.0
var _winding := false
var _windup_timer := 0.0
var _slime_pool: ObjectPool = null
var _room_ref: Node = null

func setup_from_config(cfg: Dictionary, world_pos: Vector2, room: Node) -> void:
	super.setup_from_config(cfg, world_pos, room)
	_room_ref = room
	if _sprite != null: _sprite.modulate = Color(0.6, 0.3, 0.8)

func set_slime_pool(pool: ObjectPool) -> void:
	_slime_pool = pool

func _chase(delta: float) -> void:
	if _summon_cd > 0.0: _summon_cd -= delta
	if target != null:
		var to: Vector2 = target.global_position - global_position
		if to.length() < 5.0:
			velocity = -to.normalized() * move_speed
		elif to.length() > 7.0:
			velocity = to.normalized() * move_speed
		else:
			velocity = Vector2.ZERO
	if _summon_cd <= 0.0:
		_start_summon()

func _start_summon() -> void:
	state = State.ATTACK
	_winding = true
	_windup_timer = float(GameConfig.get_meta("enemies", {}).get("summoner", {}).get("summon_windup", 0.6))
	state_timer = _windup_timer
	var t := TelegraphCircle.new()
	add_child(t)
	t.start(global_position, 2.0, _windup_timer)

func _attack_update(delta: float) -> void:
	velocity = Vector2.ZERO
	if _winding:
		_windup_timer -= delta
		if _windup_timer <= 0.0:
			_do_summon()
			_winding = false
			state = State.STAGGER
			state_timer = hard_stagger
			_summon_cd = float(GameConfig.get_meta("enemies", {}).get("summoner", {}).get("summon_interval", 5.0))

func _do_summon() -> void:
	var cfg: Dictionary = GameConfig.get_meta("enemies", {}).get("summoner", {})
	var count: int = int(cfg.get("summon_count", 2))
	for i in range(count):
		var s: Node = _slime_pool.acquire() if _slime_pool != null else null
		if s != null:
			var angle := randf() * TAU
			var off := Vector2(cos(angle), sin(angle)) * 1.5
			if s.has_method("setup_from_config"):
				s.setup_from_config({
					"hp": cfg.get("slime_hp", 10),
					"damage": cfg.get("slime_damage", 5),
					"move_speed": cfg.get("slime_move_speed", 3.5),
					"patrol_speed": 1.5, "alert_reaction": 0.3, "hard_stagger": 0.3, "radius": 0.3
				}, global_position + off, _room_ref)
