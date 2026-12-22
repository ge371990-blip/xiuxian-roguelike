extends RefCounted
class_name MapGenerator

static func generate(floor_num: int, templates: Dictionary) -> Dictionary:
	var room_count: int = min(6 + 2 * (floor_num - 1), 14)
	var attempt := 0
	var max_attempts := 50
	while attempt < max_attempts:
		attempt += 1
		var result = _try_generate(room_count, templates)
		if result != null:
			return result
	push_error("[MapGen] 50 次尝试未生成合法地图")
	return _fallback_map(room_count, templates)

static func _try_generate(room_count: int, templates: Dictionary):
	var occupied := {}
	var start := Vector2i(0, 0)
	var start_room := RoomData.new()
	start_room.grid_pos = start
	start_room.is_start = true
	start_room.type = "start"
	occupied[start] = start_room

	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while occupied.size() < room_count:
		var keys := occupied.keys()
		var base: Vector2i = keys[randi() % keys.size()]
		var dir: Vector2i = dirs[randi() % dirs.size()]
		var nxt: Vector2i = base + dir
		if occupied.has(nxt):
			continue
		var nr := RoomData.new()
		nr.grid_pos = nxt
		occupied[nxt] = nr

	for pos in occupied.keys():
		var room: RoomData = occupied[pos]
		for dir in dirs:
			var npos: Vector2i = pos + dir
			if occupied.has(npos):
				if not room.connections.has(npos):
					room.connections.append(npos)

	var start_pos := Vector2i(0, 0)
	var dist := _bfs_distances(start_pos, occupied)
	var farthest_pos: Vector2i = start_pos
	var farthest_dist := -1
	for pos in occupied.keys():
		if dist[pos] > farthest_dist:
			farthest_dist = dist[pos]
			farthest_pos = pos
	if farthest_pos == start_pos:
		return null

	occupied[farthest_pos].is_boss = true
	occupied[farthest_pos].type = "boss"

	var dead_ends := 0
	for pos in occupied.keys():
		var room: RoomData = occupied[pos]
		if room.is_start or room.is_boss:
			continue
		if room.connections.size() == 1:
			dead_ends += 1
	if dead_ends > 2:
		return null

	var candidates := []
	for pos in occupied.keys():
		var r: RoomData = occupied[pos]
		if r.is_start or r.is_boss:
			continue
		candidates.append(pos)
	for i in range(candidates.size() - 1, 0, -1):
		var j := randi() % (i + 1)
		var tmp = candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = tmp
	var idx := 0
	var special_ratios := [["elite", 0.1], ["shop", 0.1], ["event", 0.1], ["treasure", 0.1]]
	for s in special_ratios:
		var count: int = int(floor(candidates.size() * s[1] / 0.4))
		for k in range(count):
			if idx < candidates.size():
				occupied[candidates[idx]].type = s[0]
				idx += 1

	for pos in occupied.keys():
		var room: RoomData = occupied[pos]
		room.template = _pick_template(templates, "combat")

	for pos in occupied.keys():
		occupied[pos].distance_from_start = dist[pos]

	return {"rooms": occupied, "start": start_pos, "boss": farthest_pos}

static func _bfs_distances(start: Vector2i, occupied: Dictionary) -> Dictionary:
	var dist := {start: 0}
	var queue := [start]
	var head := 0
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		var room: RoomData = occupied[cur]
		for nb in room.connections:
			if not dist.has(nb):
				dist[nb] = dist[cur] + 1
				queue.append(nb)
	return dist

static func _pick_template(templates: Dictionary, type: String) -> Dictionary:
	var pool: Array = templates.get(type, [])
	if pool.is_empty():
		return {}
	var total_w := 0
	for t in pool:
		total_w += int(t.get("weight", 1))
	var r := randi() % total_w
	var acc := 0
	for t in pool:
		acc += int(t.get("weight", 1))
		if r < acc:
			return t
	return pool[0]

static func _fallback_map(room_count: int, templates: Dictionary) -> Dictionary:
	var occupied := {}
	for i in range(room_count):
		var r := RoomData.new()
		r.grid_pos = Vector2i(i, 0)
		r.is_start = (i == 0)
		r.type = "start" if i == 0 else ("boss" if i == room_count - 1 else "combat")
		r.is_boss = (i == room_count - 1)
		if i > 0:
			r.connections.append(Vector2i(i - 1, 0))
		if i < room_count - 1:
			r.connections.append(Vector2i(i + 1, 0))
		r.template = _pick_template(templates, "combat")
		r.distance_from_start = i
		occupied[r.grid_pos] = r
	return {"rooms": occupied, "start": Vector2i(0, 0), "boss": Vector2i(room_count - 1, 0)}
