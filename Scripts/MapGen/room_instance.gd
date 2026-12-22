extends Node2D
class_name RoomInstance

var data: RoomData = null
var room_origin: Vector2 = Vector2.ZERO
var size_m: Vector2 = Vector2(16, 12)
var doors: Array = []
var enemy_spawn_points: Array = []
var _enemies_alive: Array = []
var _wall_thickness := 0.5
var _floor_color := Color(0.2, 0.2, 0.25)

func build(room_data: RoomData, world_origin: Vector2, _grid_center: Vector2i) -> void:
	data = room_data
	room_origin = world_origin
	position = world_origin
	var sz: Array = room_data.template.get("size", [16, 12])
	size_m = Vector2(float(sz[0]), float(sz[1]))
	var floor_rect := ColorRect.new()
	floor_rect.color = _floor_color
	floor_rect.size = size_m
	floor_rect.position = Vector2.ZERO
	floor_rect.z_index = -10
	add_child(floor_rect)
	_build_walls()
	_build_doors()
	var eps: Array = room_data.template.get("enemy_points", [])
	for ep in eps:
		enemy_spawn_points.append(Vector2(float(ep[0]), float(ep[1])))

func _build_walls() -> void:
	var walls := StaticBody2D.new()
	walls.name = "Walls"
	walls.collision_layer = 8
	walls.collision_mask = 0
	add_child(walls)
	var t := _wall_thickness
	_add_wall(walls, Vector2(size_m.x * 0.5, -t * 0.5), Vector2(size_m.x, t))
	_add_wall(walls, Vector2(size_m.x * 0.5, size_m.y + t * 0.5), Vector2(size_m.x, t))
	_add_wall(walls, Vector2(-t * 0.5, size_m.y * 0.5), Vector2(t, size_m.y))
	_add_wall(walls, Vector2(size_m.x + t * 0.5, size_m.y * 0.5), Vector2(t, size_m.y))

func _add_wall(parent: Node, center: Vector2, shape_size: Vector2) -> void:
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = shape_size
	cs.shape = rect
	cs.position = center
	parent.add_child(cs)

func _build_doors() -> void:
	for nb in data.connections:
		var dir: Vector2i = nb - data.grid_pos
		var door_pos := Vector2.ZERO
		var horizontal := false
		if dir == Vector2i(1, 0):
			door_pos = Vector2(size_m.x, size_m.y * 0.5); horizontal = false
		elif dir == Vector2i(-1, 0):
			door_pos = Vector2(0, size_m.y * 0.5); horizontal = false
		elif dir == Vector2i(0, 1):
			door_pos = Vector2(size_m.x * 0.5, size_m.y); horizontal = true
		elif dir == Vector2i(0, -1):
			door_pos = Vector2(size_m.x * 0.5, 0); horizontal = true
		var door := Door.new()
		door.name = "Door_%s" % str(dir)
		add_child(door)
		door.setup(door_pos, horizontal)
		doors.append({"door": door, "dir": dir})
		var trig = door.get_node_or_null("DoorTrigger")
		if trig != null:
			trig.set_meta("dir", dir)
			trig.body_entered.connect(func(body):
				if body.is_in_group("player") and door.is_open:
					if has_meta("on_player_enter_door"):
						var cb = get_meta("on_player_enter_door")
						if cb is Callable: cb.call(data.grid_pos, dir)
			)

func close_all_doors() -> void:
	for d in doors:
		d["door"].close()

func open_all_doors() -> void:
	for d in doors:
		d["door"].open()

func get_door_by_dir(dir: Vector2i) -> Door:
	for d in doors:
		if d["dir"] == dir:
			return d["door"]
	return null

func register_enemy(e: Node) -> void:
	_enemies_alive.append(e)

func unregister_enemy(e: Node) -> void:
	_enemies_alive.erase(e)

func enemies_alive_count() -> int:
	return _enemies_alive.size()
