extends Node

var player: Dictionary = {}
var combat: Dictionary = {}
var characters: Dictionary = {}
var weapons: Dictionary = {}
var unlocks: Dictionary = {}
var bosses: Dictionary = {}
var floors: Array = []

func _ready() -> void:
	player = _load_json("res://Configs/player_config.json")
	combat = _load_json("res://Configs/combat_config.json")
	characters = _load_json("res://Configs/character_config.json")
	weapons = _load_json("res://Configs/weapon_config.json")
	unlocks = _load_json("res://Configs/unlock_config.json")
	bosses = _load_json("res://Configs/boss_config.json")
	var fl := _load_json("res://Configs/floor_config.json")
	floors = fl.get("floors", [])

func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("[GameConfig] 无法打开配置: %s" % path)
		return {}
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("[GameConfig] JSON 解析失败: %s" % path)
		return {}
	return parsed
