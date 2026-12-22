extends StaticBody2D
class_name Door

var is_open := false
var _sprite: ColorRect = null
var _collision: CollisionShape2D = null

func setup(world_pos: Vector2, horizontal: bool) -> void:
	position = world_pos
	_sprite = ColorRect.new()
	_sprite.color = Color(0.6, 0.3, 0.1)
	_sprite.size = Vector2(2.0, 0.5) if horizontal else Vector2(0.5, 2.0)
	_sprite.position = -_sprite.size * 0.5
	add_child(_sprite)
	_collision = CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(2.0, 0.5) if horizontal else Vector2(0.5, 2.0)
	_collision.shape = shape
	add_child(_collision)
	collision_layer = 4
	collision_mask = 0
	var area := Area2D.new()
	area.name = "DoorTrigger"
	area.collision_layer = 0
	area.collision_mask = 1
	var acs := CollisionShape2D.new()
	var arect := RectangleShape2D.new()
	arect.size = Vector2(2.5, 1.5) if horizontal else Vector2(1.5, 2.5)
	acs.shape = arect
	area.add_child(acs)
	add_child(area)
	area.set_meta("dir", Vector2i.ZERO)

func open() -> void:
	if is_open: return
	is_open = true
	_sprite.color = Color(0.3, 0.6, 0.3, 0.3)
	_collision.set_deferred("disabled", true)

func close() -> void:
	if not is_open: return
	is_open = false
	_sprite.color = Color(0.6, 0.3, 0.1)
	_collision.set_deferred("disabled", false)
