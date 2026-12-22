extends Node

const SAVE_PATH := "user://save.json"
var data: Dictionary = {}

func load_or_create() -> Dictionary:
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f:
			var parsed = JSON.parse_string(f.get_as_text())
			f.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				data = parsed
				_ensure_defaults()
				return data
	data = _fresh_data()
	save()
	return data

func _fresh_data() -> Dictionary:
	return {
		"soul_shards": 0,
		"level": 1,
		"level_choices": [],
		"unlocked_characters": ["balanced"],
		"unlocked_weapons": ["sword"],
		"permanent_stats": {"hp": 0, "atk": 0, "currency": 0},
		"bestiary": [],
		"triggered_synergies": [],
		"tutorial_done": false,
		"settings": {"bgm_volume": 0.7, "sfx_volume": 0.8, "screen_shake_enabled": true},
		"stats": {"total_runs": 0, "total_wins": 0, "highest_floor": 0},
		"selected_character": "balanced",
		"selected_weapon": "sword"
	}

func _ensure_defaults() -> void:
	if not data.has("bestiary"): data["bestiary"] = []
	if not data.has("triggered_synergies"): data["triggered_synergies"] = []
	if not data.has("tutorial_done"): data["tutorial_done"] = false
	if not data.has("settings"):
		data["settings"] = {"bgm_volume": 0.7, "sfx_volume": 0.8, "screen_shake_enabled": true}
	if not data.has("stats"):
		data["stats"] = {"total_runs": 0, "total_wins": 0, "highest_floor": 0}

func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()

func get_soul() -> int:
	return int(data.get("soul_shards", 0))
