extends Node

var _timer := 0.0

func trigger(duration: float, time_scale: float) -> void:
	_timer = duration
	Engine.time_scale = time_scale

func _process(delta: float) -> void:
	if _timer > 0.0:
		var real_delta := delta / max(Engine.time_scale, 0.0001)
		_timer -= real_delta
		if _timer <= 0.0:
			Engine.time_scale = 1.0

func _exit_tree() -> void:
	Engine.time_scale = 1.0
