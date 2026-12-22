extends Control

signal moved(direction: Vector2)

var _radius := 100.0
var _knob_radius := 40.0
var _center := Vector2.ZERO
var _knob_offset := Vector2.ZERO
var _touching := false
var _touch_index := -1
var _mouse_fallback := false

var current_direction: Vector2:
	get:
		return _knob_offset / _radius if _radius > 0.0 else Vector2.ZERO

func _ready() -> void:
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	custom_minimum_size = Vector2(300, 300)
	size = Vector2(300, 300)
	position = Vector2(40, 0)

func setup(center_in_parent: Vector2, radius: float, knob_radius: float) -> void:
	_center = center_in_parent
	_radius = radius
	_knob_radius = knob_radius

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and not _touching:
			if event.position.distance_to(_center) <= _radius * 1.5:
				_touching = true
				_touch_index = event.index
				_update_knob(event.position)
				accept_event()
		elif not event.pressed and event.index == _touch_index:
			_release()
			accept_event()
	elif event is InputEventScreenDrag:
		if event.index == _touch_index:
			_update_knob(event.position)
			accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_touching = true
			_mouse_fallback = true
			_touch_index = -1
			_update_knob(event.position)
			accept_event()
		elif _mouse_fallback:
			_release()
			accept_event()
	elif event is InputEventMouseMotion and _mouse_fallback and _touching:
		_update_knob(event.position)
		accept_event()

func _update_knob(local_pos: Vector2) -> void:
	var offset := local_pos - _center
	if offset.length() > _radius:
		offset = offset.normalized() * _radius
	_knob_offset = offset
	moved.emit(offset / _radius)
	queue_redraw()

func _release() -> void:
	_touching = false
	_touch_index = -1
	_mouse_fallback = false
	_knob_offset = Vector2.ZERO
	moved.emit(Vector2.ZERO)
	queue_redraw()

func _draw() -> void:
	draw_circle(_center, _radius, Color(1, 1, 1, 0.15))
	draw_arc(_center, _radius, 0.0, TAU, 64, Color(1, 1, 1, 0.4), 2.0)
	draw_circle(_center + _knob_offset, _knob_radius, Color(1, 1, 1, 0.5))
