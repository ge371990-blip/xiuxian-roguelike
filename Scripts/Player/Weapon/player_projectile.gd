extends Area2D
class_name PlayerProjectile

var velocity := Vector2.ZERO
var damage := 8.0
var pierce := 0
var max_range := 10.0
var _life := 3.0
var _active := false
var _traveled := 0.0
var _hit := {}
var _pool_parent: Node = null

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	collision_layer = 0; collision_mask = 2
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new(); c.radius = 0.2
	cs.shape = c; add_child(cs)
	var sp := Sprite2D.new()
	var img := Image.create(1, 1, false, Image.FORMAT_RGBA8); img.fill(Color.WHITE)
	sp.texture = ImageTexture.create_from_image(img)
	sp.modulate = Color(0.5, 0.9, 1.0); sp.scale = Vector2(0.5, 0.5)
	add_child(sp)

func launch(pos: Vector2, dir: Vector2, speed: float, dmg: float, p_pierce: int, p_range: float, crit: bool) -> void:
	global_position = pos
	velocity = dir.normalized() * speed
	damage = dmg
	pierce = p_pierce
	max_range = p_range
	_life = 3.0
	_traveled = 0.0
	_hit = {}
	_active = true
	visible = true
	if crit:
		modulate = Color(1.0, 0.8, 0.3)

func _physics_process(delta: float) -> void:
	if not _active: return
	var step := velocity * delta
	global_position += step
	_traveled += step.length()
	_life -= delta
	if _life <= 0 or _traveled >= max_range:
		deactivate()

func _on_body_entered(body: Node) -> void:
	if not _active: return
	if body == null or not body.has_method("take_damage"): return
	if _hit.has(body): return
	_hit[body] = true
	body.take_damage(damage, body.global_position, velocity.normalized(), false)
	if pierce <= 0:
		deactivate()
	else:
		pierce -= 1

func deactivate() -> void:
	_active = false
	visible = false
	if _pool_parent != null and _pool_parent.has_method("release"):
		_pool_parent.release(self)
	else:
		queue_free()
