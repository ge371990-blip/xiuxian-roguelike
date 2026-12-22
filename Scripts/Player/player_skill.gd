extends Node

var _cooldown := 0.0
var _owner: CharacterBody2D
var _stats: Node
var skill_button: Control = null
var _was_down := false
const SKILL_COOLDOWN := 8.0
const SKILL_RADIUS := 3.0
const SKILL_DAMAGE := 15.0

func _ready() -> void:
	_owner = get_parent()
	_stats = _owner.get_node("Stats")

func _physics_process(delta: float) -> void:
	var real_delta := delta / max(Engine.time_scale, 0.0001)
	if _cooldown > 0: _cooldown -= real_delta
	if skill_button == null: return
	var d: bool = skill_button.is_pressed()
	var c: bool = d and not _was_down
	_was_down = d
	if c and _cooldown <= 0:
		_activate()

func _activate() -> void:
	_cooldown = SKILL_COOLDOWN * (1.0 - float(RunState.get_stat("skill_cd_reduction", 0.0)))
	var space := _owner.get_world_2d().direct_space_state
	var shape := CircleShape2D.new()
	shape.radius = SKILL_RADIUS
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, _owner.global_position)
	query.collision_mask = 0xFFFFFFFF
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hits := 0
	for r in space.intersect_shape(query, 32):
		var c = r.get("collider")
		if c == null or c == _owner: continue
		if not c.has_method("take_damage"): continue
		c.take_damage(SKILL_DAMAGE, c.global_position, Vector2.ZERO, false)
		hits += 1
	if hits > 0:
		var heal_amt := int(RunState.get_stat("skill_heal", 0.0))
		if heal_amt > 0 and _owner.has_method("heal"):
			_owner.heal(heal_amt)
	SfxPlayer.play_at("skill", _owner.global_position, 1.0)

func get_cooldown_remaining() -> float:
	return max(0.0, _cooldown)
