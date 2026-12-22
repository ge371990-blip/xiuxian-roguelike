extends RefCounted
class_name RoomData

var grid_pos: Vector2i
var distance_from_start: int
var type: String = "combat"
var connections: Array = []
var is_start: bool = false
var is_boss: bool = false
var is_cleared: bool = false
var template: Dictionary = {}
