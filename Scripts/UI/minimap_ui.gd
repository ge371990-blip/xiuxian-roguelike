extends Control

var map_rooms: Dictionary = {}
var current_pos: Vector2i = Vector2i.ZERO
var explored: Dictionary = {}
var _cell := 24.0
var _gap := 1.2

func setup(rooms: Dictionary) -> void:
	map_rooms = rooms
	explored = {}
	queue_redraw()

func set_current(pos: Vector2i) -> void:
	current_pos = pos
	explored[pos] = true
	if map_rooms.has(pos):
		for nb in map_rooms[pos].connections:
			explored[nb] = true
	queue_redraw()

func _draw() -> void:
	if map_rooms.is_empty(): return
	var min_x := 999; var min_y := 999
	for pos in map_rooms.keys():
		if pos.x < min_x: min_x = pos.x
		if pos.y < min_y: min_y = pos.y
	var off := Vector2(-min_x * _cell * _gap + 20, -min_y * _cell * _gap + 20)
	for pos in map_rooms.keys():
		var rd: RoomData = map_rooms[pos]
		var rect := Rect2(off.x + pos.x * _cell * _gap, off.y + pos.y * _cell * _gap, _cell, _cell)
		var col := Color(0.3, 0.3, 0.35)
		if explored.get(pos, false): col = Color(0.5, 0.7, 0.5)
		if rd.type == "boss": col = Color(1, 0.3, 0.3)
		elif rd.type == "elite": col = Color(0.8, 0.4, 0.9)
		elif rd.type == "shop": col = Color(0.9, 0.8, 0.3)
		elif rd.type == "treasure": col = Color(1.0, 0.9, 0.2)
		if pos == current_pos: col = Color(1.0, 1.0, 1.0)
		draw_rect(rect, col)
		for nb in rd.connections:
			var from_c := rect.position + rect.size * 0.5
			var to_c := Vector2(off.x + nb.x * _cell * _gap + _cell * 0.5, off.y + nb.y * _cell * _gap + _cell * 0.5)
			draw_line(from_c, to_c, Color(0.4, 0.4, 0.4), 2.0)
