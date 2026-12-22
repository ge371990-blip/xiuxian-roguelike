extends Control

signal pressed
signal released

var _label := ""
var _color := Color(1, 1, 1, 0.25)
var _is_down := false
var _touch_index := -1
var _radius := 60.0
var _center := Vector2.ZERO

func setup(center_in_parent: Vector2, radius: float, label: String, color: Color) -> void:
	_center = center_in_parent
	_radius = radius
	_label = label
	_color = color

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and not _is_down and event.position.distance_to(_center) <= _radius:
			_is_down = true
			_touch_index = event.index
			pressed.emit()
			queue_redraw()
			accept_event()
		elif not event.pressed and event.index == _touch_index:
			_is_down = false
			_touch_index = -1
			released.emit()
			queue_redraw()
			accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and event.position.distance_to(_center) <= _radius:
			_is_down = true
			pressed.emit()
			queue_redraw()
			accept_event()
		elif not event.pressed and _is_down:
			_is_down = false
			released.emit()
			queue_redraw()
			accept_event()

func is_pressed() -> bool:
	return _is_down

func _draw() -> void:
	var c := Color(_color.r, _color.g, _color.b, _color.a + (0.25 if _is_down else 0.0))
	draw_circle(_center, _radius, c)
	draw_arc(_center, _radius, 0.0, TAU, 48, Color(1, 1, 1, 0.6), 2.0)
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(_label, HORIZONTAL_ALIGNMENT_CENTER, -1, 24)
	draw_string(font, _center - text_size * 0.5 + Vector2(0, text_size.y * 0.25),
		_label, HORIZONTAL_ALIGNMENT_CENTER, -1, 24, Color.WHITE)
