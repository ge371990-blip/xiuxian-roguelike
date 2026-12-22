extends EnemyBase
class_name EnemyMelee

var _attack_cd := 0.0
var _telegraph: TelegraphCircle = null
var _charge_dir := Vector2.ZERO
var _charging := false
var _charge_timer := 0.0

func setup_from_config(cfg: Dictionary, world_pos: Vector2, room: Node) -> void:
	super.setup_from_config(cfg, world_pos, room)
	if _sprite != null: _sprite.modulate = Color(0.9, 0.4, 0.4)

func _chase(delta: float) -> void:
	if _attack_cd > 0.0: _attack_cd -= delta
	super._chase(delta)
	if target != null and _attack_cd <= 0.0:
		var dist: float = global_position.distance_to(target.global_position)
		if dist < 5.0:
			_start_attack()

func _start_attack() -> void:
	state = State.ATTACK
	state_timer = float(GameConfig.get_meta("enemies", {}).get("melee", {}).get("attack_windup", 0.5))
	_charge_dir = (target.global_position - global_position).normalized() if target != null else Vector2.RIGHT
	_charging = false
	_telegraph = TelegraphCircle.new()
	add_child(_telegraph)
	_telegraph.start(global_position, 4.0, state_timer)

func _attack_update(delta: float) -> void:
	velocity = Vector2.ZERO
	if state_timer <= 0.0 and not _charging:
		_charging = true
		_charge_timer = 0.5
		if _telegraph != null:
			_telegraph.queue_free()
			_telegraph = null
	if _charging:
		velocity = _charge_dir * float(GameConfig.get_meta("enemies", {}).get("melee", {}).get("charge_speed", 8.0))
		_charge_timer -= delta
		if target != null and global_position.distance_to(target.global_position) < 1.0:
			_hit_player()
			_charging = false
			state = State.STAGGER
			state_timer = hard_stagger
		elif _charge_timer <= 0.0:
			_charging = false
			state = State.STAGGER
			state_timer = hard_stagger
			_attack_cd = float(GameConfig.get_meta("enemies", {}).get("melee", {}).get("attack_cooldown", 2.0))

func _hit_player() -> void:
	if target != null and target.has_method("take_damage"):
		target.take_damage(damage, target.global_position, Vector2.ZERO, false)
