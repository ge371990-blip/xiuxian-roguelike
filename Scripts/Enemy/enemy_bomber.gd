extends EnemyBase
class_name EnemyBomber

var _fusing := false
var _fuse_timer := 0.0
var _telegraph: TelegraphCircle = null

func setup_from_config(cfg: Dictionary, world_pos: Vector2, room: Node) -> void:
	super.setup_from_config(cfg, world_pos, room)
	if _sprite != null: _sprite.modulate = Color(1.0, 0.8, 0.3)

func _chase(delta: float) -> void:
	super._chase(delta)
	if target != null and not _fusing:
		var dist: float = global_position.distance_to(target.global_position)
		var trigger: float = float(GameConfig.get_meta("enemies", {}).get("bomber", {}).get("trigger_distance", 2.0))
		if dist < trigger:
			_start_fuse()

func _start_fuse() -> void:
	state = State.ATTACK
	_fusing = true
	_fuse_timer = float(GameConfig.get_meta("enemies", {}).get("bomber", {}).get("fuse_duration", 0.8))
	state_timer = _fuse_timer
	velocity = Vector2.ZERO
	_telegraph = TelegraphCircle.new()
	add_child(_telegraph)
	_telegraph.start(global_position, float(GameConfig.get_meta("enemies", {}).get("bomber", {}).get("explosion_radius", 2.5)), _fuse_timer)

func _attack_update(delta: float) -> void:
	velocity = Vector2.ZERO
	if _fusing:
		_fuse_timer -= delta
		if _sprite != null:
			var blink := fmod(_fuse_timer * 10.0, 2.0) < 1.0
			_sprite.modulate = Color(2, 0.5, 0.5) if blink else Color(1, 0.8, 0.3)
		if _fuse_timer <= 0.0:
			_explode()

func _explode() -> void:
	var r: float = float(GameConfig.get_meta("enemies", {}).get("bomber", {}).get("explosion_radius", 2.5))
	if target != null and target.global_position.distance_to(global_position) < r:
		if target.has_method("take_damage"):
			target.take_damage(damage, target.global_position, Vector2.ZERO, false)
	if _telegraph != null:
		_telegraph.queue_free()
	_die()
