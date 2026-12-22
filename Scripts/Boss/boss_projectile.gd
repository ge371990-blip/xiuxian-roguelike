extends Area2D
class_name BossProjectile

var velocity := Vector2.ZERO
var damage := 12.0
var _life := 5.0
var _active := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 0.3
	cs.shape = c
	add_child(cs)
	var sp := Sprite2D.new()
	var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	sp.texture = ImageTexture.create_from_image(img)
	sp.modulate = Color(1.0, 0.5, 0.8)
	sp.scale = Vector2(0.6, 0.6)
	add_child(sp)

func launch(pos: Vector2, vel: Vector2, dmg: float) -> void:
	global_position = pos
	velocity = vel
	damage = dmg
	_life = 5.0
	_active = true

func _physics_process(delta: float) -> void:
	if not _active: return
	global_position += velocity * delta
	_life -= delta
	if _life <= 0: deactivate()

func _on_body_entered(body: Node) -> void:
	if not _active: return
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(damage, body.global_position, velocity.normalized(), false)
		deactivate()

func deactivate() -> void:
	_active = false
	visible = false
	queue_free()
