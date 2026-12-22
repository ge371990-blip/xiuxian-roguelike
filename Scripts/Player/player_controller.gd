extends CharacterBody2D

signal died

var stats: Node
var move_input := Vector2.ZERO
var last_facing := Vector2.DOWN
var facing_8dir := Vector2.DOWN
var is_dashing := false
var dash_timer := 0.0
var dash_cooldown_timer := 0.0
var iframe_timer := 0.0
var dash_dir := Vector2.ZERO
var joystick: Control = null
var dash_button: Control = null
var _dash_was_down := false
var _dash_attack_buff_timer := 0.0
var _dash_immune_timer := 0.0

func _ready() -> void:
	stats = $Stats

func _physics_process(delta: float) -> void:
	_read_input()
	if dash_cooldown_timer > 0: dash_cooldown_timer -= delta
	if iframe_timer > 0: iframe_timer -= delta
	if _dash_attack_buff_timer > 0: _dash_attack_buff_timer -= delta
	if _dash_immune_timer > 0:
		_dash_immune_timer -= delta
		iframe_timer = max(iframe_timer, 0.01)
	if is_dashing:
		dash_timer -= delta
		if dash_timer <= 0: is_dashing = false
	if not is_dashing and dash_cooldown_timer <= 0:
		var dd: bool = dash_button != null and dash_button.is_pressed()
		if dd and not _dash_was_down: _try_start_dash()
		_dash_was_down = dd
	if is_dashing:
		velocity = dash_dir * stats.dash_speed
	else:
		velocity = move_input * stats.move_speed
	move_and_slide()

func _read_input() -> void:
	if joystick != null:
		move_input = joystick.current_direction
	else:
		move_input = Vector2.ZERO
	if move_input.length() > 0.001:
		var n := move_input.normalized()
		last_facing = n
		facing_8dir = _snap_to_8(n)

static func _snap_to_8(v: Vector2) -> Vector2:
	if v.length() < 0.001: return Vector2.DOWN
	var a := atan2(v.y, v.x)
	var s := round(a / (PI / 4.0)) * (PI / 4.0)
	return Vector2(cos(s), sin(s))

func _try_start_dash() -> void:
	dash_dir = move_input if move_input.length() > 0.001 else last_facing
	dash_dir = dash_dir.normalized()
	is_dashing = true
	dash_timer = stats.dash_duration
	iframe_timer = stats.dash_iframe
	dash_cooldown_timer = stats.dash_cooldown
	var buff := float(RunState.get_stat("dash_as_buff", 0.0))
	if buff > 0: _dash_attack_buff_timer = 2.0
	var imm := float(RunState.get_stat("dash_immune_duration", 0.0))
	if imm > 0: _dash_immune_timer = imm

func is_invulnerable() -> bool:
	return iframe_timer > 0

func get_attack_facing_8() -> Vector2:
	return facing_8dir

func take_damage(amount: float, hit_pos: Vector2, kb_dir: Vector2, is_crit: bool) -> void:
	if is_invulnerable(): return
	stats.take_damage(amount, hit_pos, kb_dir, is_crit)
	if stats.current_hp <= 0:
		died.emit()

func heal(amount: int) -> void:
	stats.heal(amount)

func grant_iframe(duration: float) -> void:
	iframe_timer = max(iframe_timer, duration)
