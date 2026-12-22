extends Area2D
class_name EnemyBullet

var velocity := Vector2.ZERO
var damage := 8.0
var _life := 3.0
var _active := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func launch(pos: Vector2, dir: Vector2, speed: float, dmg: float) -> void:
	global_position = pos
	velocity = dir.normalized() * speed
	damage = dmg
	_life = 3.0
	_active = true
	visible = true

func _physics_process(delta: float) -> void:
	if not _active: return
	global_position += velocity * delta
	_life -= delta
	if _life <= 0.0:
		deactivate()

func _on_body_entered(body: Node) -> void:
	if not _active: return
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(damage, body.global_position, velocity.normalized(), false)
		deactivate()

func deactivate() -> void:
	_active = false
	visible = false
	if get_parent() != null and get_parent().has_method("release"):
		get_parent().release(self)
