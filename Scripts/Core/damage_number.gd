extends Label

var _start_pos := Vector2.ZERO
var _timer := 0.0
var _life := 0.0
var _rise := 0.0

static func spawn(parent: Node, world_pos: Vector2, amount: float, is_crit: bool) -> void:
	var lbl := Label.new()
	lbl.text = str(int(round(amount)))
	lbl.add_theme_font_size_override("font_size", 28)
	lbl.modulate = Color(1.0, 0.84, 0.0) if is_crit else Color.WHITE
	if is_crit:
		lbl.scale = Vector2(1.5, 1.5)
	lbl.z_index = 100
	parent.add_child(lbl)
	lbl.global_position = world_pos + Vector2(0, -0.3)
	lbl._start_pos = lbl.global_position
	lbl._life = float(GameConfig.combat.get("damage_number_life", 0.6))
	lbl._timer = lbl._life
	lbl._rise = float(GameConfig.combat.get("damage_number_rise", 0.8))

func _process(delta: float) -> void:
	var real_delta := delta / max(Engine.time_scale, 0.0001)
	_timer -= real_delta
	var t: float = 1.0 - clamp(_timer / max(_life, 0.0001), 0.0, 1.0)
	global_position = _start_pos + Vector2(0, -_rise * t)
	modulate.a = clamp(_timer / max(_life, 0.0001), 0.0, 1.0)
	if _timer <= 0.0:
		queue_free()
