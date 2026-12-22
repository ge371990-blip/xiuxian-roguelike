extends RefCounted
class_name ItemPicker

static func pick_three(min_rarity: String = "") -> Array:
	var all_ids: Array = RunState.item_db.keys()
	var result: Array = []
	var attempts := 0
	while result.size() < 3 and attempts < 100:
		attempts += 1
		var rarity := _roll_rarity(min_rarity)
		var pool := []
		for id in all_ids:
			if RunState.item_db[id].get("rarity", "white") == rarity:
				pool.append(id)
		if pool.is_empty(): continue
		var pick = pool[randi() % pool.size()]
		if not result.has(pick):
			result.append(pick)
	if result.size() < 3:
		for id in all_ids:
			if not result.has(id):
				result.append(id)
				if result.size() >= 3: break
	return result

static func _roll_rarity(min_rarity: String) -> String:
	var weights := {"white": 50, "blue": 30, "purple": 15, "gold": 5}
	var order := ["white", "blue", "purple", "gold"]
	var min_idx := order.find(min_rarity) if min_rarity != "" else 0
	if min_idx < 0: min_idx = 0
	var total := 0
	for i in range(min_idx, order.size()):
		total += weights[order[i]]
	var r := randi() % total
	var acc := 0
	for i in range(min_idx, order.size()):
		acc += weights[order[i]]
		if r < acc: return order[i]
	return "white"
