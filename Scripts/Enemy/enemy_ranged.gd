extends EnemyBase
class_name EnemyRanged

var _attack_cd := 0.0
var _windup_timer := 0.0
var _is_winding := false
var _bullet_pool: ObjectPool = null

func setup_from_config(cfg: Dictionary, world_pos: Vector2, room: Node) -> void:
	super.setup_from_config(cfg, world_pos, room)
	if _sprite != null: _sprite.modulate = Color(0.4, 0.6, 0.9)

func set_bullet_pool(pool: ObjectPool) -> void:
	_bullet_pool = pool

func _chase(delta: float) -> void:
	if _attack_cd > 0.0: _attack_cd -= delta
	super._chase(delta)
	if target != null and _attack_cd <= 0.0:
		var dist: float = global_position.distance_to(target.global_position)
		var rng: float = float(GameConfig.get_meta("enemies", {}).get("ranged", {}).get("attack_range", 7.0))
		if dist < rng:
			_start_attack()

func _start_attack() -> void:
	state = State.ATTACK
	_is_winding = true
	_windup_timer = float(GameConfig.get_meta("enemies", {}).get("ranged", {}).get("attack_windup", 0.5))
	state_timer = _windup_timer
	var t := TelegraphCircle.new()
	add_child(t)
	t.start(global_position, 1.0, _windup_timer)

func _attack_update(delta: float) -> void:
	velocity = Vector2.ZERO
	if _is_winding:
		_windup_timer -= delta
		if _windup_timer <= 0.0:
			_fire()
			_is_winding = false
			state = State.STAGGER
			state_timer = hard_stagger
			_attack_cd = float(GameConfig.get_meta("enemies", {}).get("ranged", {}).get("attack_interval", 2.0))

func _fire() -> void:
	if target == null or _bullet_pool == null: return
	var dir: Vector2 = (target.global_position - global_position).normalized()
	var speed: float = float(GameConfig.get_meta("enemies", {}).get("ranged", {}).get("bullet_speed", 6.0))
	var b: Node = _bullet_pool.acquire()
	if b != null and b.has_method("launch"):
		b.launch(global_position + dir * 0.6, dir, speed, damage)
