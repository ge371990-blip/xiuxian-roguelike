extends Node2D
class_name BossTelegraph

var radius := 2.0
var duration := 0.8
var _timer := 0.0
var _active := false

func start(world_pos: Vector2, r: float, dur: float) -> void:
	global_position = world_pos
	radius = r
	duration = dur
	_timer = dur
	_active = true
	visible = true

func _process(delta: float) -> void:
	if not _active: return
	_timer -= delta
	if _timer <= 0:
		_active = false
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	if not _active: return
	var progress := 1.0 - (_timer / duration)
	draw_circle(Vector2.ZERO, radius, Color(1, 0, 0.5, 0.1 + 0.2 * progress))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(1, 0.3, 0.6, 0.8), 3.0)
