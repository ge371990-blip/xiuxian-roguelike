extends CharacterBody2D
class_name EnemyBase

enum State { PATROL, ALERT, CHASE, ATTACK, STAGGER }
var hp := 30.0
var max_hp := 30.0
var damage := 10.0
var move_speed := 3.0
var patrol_speed := 1.5
var alert_reaction := 0.3
var hard_stagger := 0.3
var radius := 0.5
var bestiary_key := ""
var state: int = State.PATROL
var state_timer := 0.0
var target: Node2D = null
var _sprite: Sprite2D = null
var _flash_timer := 0.0
var _room: Node = null
var _dead := false
var _knockback_dir := Vector2.ZERO
var _knockback_timer := 0.0
var _burn_timer := 0.0
var _burn_dps := 0.0
var _slow_timer := 0.0
var _slow_factor := 1.0

const VISION_RADIUS := 8.0
const VISION_ARC_DEG := 120.0
const DEAGGRO_DIST := 15.0
const DamageNumberScript = preload("res://Scripts/Core/damage_number.gd")

func setup_from_config(cfg: Dictionary, world_pos: Vector2, room: Node) -> void:
	max_hp = float(cfg.get("hp", 30)); hp = max_hp
	damage = float(cfg.get("damage", 10))
	move_speed = float(cfg.get("move_speed", 3.0))
	patrol_speed = float(cfg.get("patrol_speed", 1.5))
	alert_reaction = float(cfg.get("alert_reaction", 0.3))
	hard_stagger = float(cfg.get("hard_stagger", 0.3))
	radius = float(cfg.get("radius", 0.5))
	global_position = world_pos
	_room = room
	_build_body()

func _build_body() -> void:
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.name = "Sprite"
		var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_sprite.texture = ImageTexture.create_from_image(img)
		add_child(_sprite)
	if get_node_or_null("Collision") == null:
		var cs := CollisionShape2D.new()
		cs.name = "Collision"
		var circle := CircleShape2D.new()
		circle.radius = radius
		cs.shape = circle
		add_child(cs)
	collision_layer = 2
	collision_mask = 1

func apply_burn(total_dmg: float, duration: float) -> void:
	_burn_dps = total_dmg / duration
	_burn_timer = duration

func apply_slow(factor: float, duration: float) -> void:
	_slow_factor = 1.0 - factor
	_slow_timer = duration

func _physics_process(delta: float) -> void:
	if _dead: return
	if _burn_timer > 0:
		_burn_timer -= delta
		hp -= _burn_dps * delta
		if hp <= 0:
			_die(); return
	if _slow_timer > 0:
		_slow_timer -= delta
		if _slow_timer <= 0: _slow_factor = 1.0
	_update_flash(delta)
	state_timer -= delta
	if _knockback_timer > 0:
		_knockback_timer -= delta
		velocity += _knockback_dir * 30.0
	match state:
		State.PATROL:
			if _can_see_player():
				state = State.ALERT; state_timer = alert_reaction
		State.ALERT:
			velocity = Vector2.ZERO
			if state_timer <= 0: state = State.CHASE
		State.CHASE:
			_chase(delta)
			if target == null or global_position.distance_to(target.global_position) > DEAGGRO_DIST:
				state = State.PATROL
		State.ATTACK:
			_attack_update(delta)
		State.STAGGER:
			velocity = Vector2.ZERO
			if state_timer <= 0: state = State.CHASE
	move_and_slide()

func _chase(_delta: float) -> void:
	if target == null:
		state = State.PATROL; return
	var to: Vector2 = target.global_position - global_position
	velocity = to.normalized() * move_speed * _slow_factor if to.length() > 0.001 else Vector2.ZERO

func _can_see_player() -> bool:
	target = get_tree().get_first_node_in_group("player")
	if target == null: return false
	var to: Vector2 = target.global_position - global_position
	if to.length() > VISION_RADIUS: return false
	var facing := velocity.normalized() if velocity.length() > 0.01 else Vector2.RIGHT
	var half := deg_to_rad(VISION_ARC_DEG * 0.5)
	if abs(angle_difference(facing.angle(), to.angle())) > half:
		if to.length() > 2.0: return false
	return true

func _attack_update(_delta: float) -> void: pass

func take_damage(amount: float, hit_pos: Vector2, knockback_dir: Vector2, is_crit: bool) -> void:
	if _dead: return
	hp -= amount
	HitStop.trigger(float(GameConfig.combat.get("hit_stop_duration", 0.05)), float(GameConfig.combat.get("hit_stop_time_scale", 0.2)))
	_flash_timer = float(GameConfig.combat.get("flash_duration", 0.08))
	if _sprite != null: _sprite.modulate = Color(2, 2, 2)
	var kb := float(GameConfig.combat.get("knockback_distance", 1.5))
	global_position += knockback_dir.normalized() * kb * 0.5
	_knockback_dir = knockback_dir.normalized()
	_knockback_timer = 0.1
	var cam := get_viewport().get_camera_2d()
	if cam != null and cam.has_method("shake"):
		cam.shake(float(GameConfig.combat.get("camera_shake_amplitude", 0.15)), float(GameConfig.combat.get("camera_shake_duration", 0.1)))
	if get_parent() != null:
		DamageNumberScript.spawn(get_parent(), hit_pos, amount, is_crit)
	SfxPlayer.play_at("hit", hit_pos, float(GameConfig.combat.get("sfx_hit_volume", 1.0)))
	if hp <= 0: _die()

func _die() -> void:
	if _dead: return
	_dead = true
	SfxPlayer.play_at("kill", global_position, float(GameConfig.combat.get("sfx_kill_volume", 1.2)))
	var kill_ling := int(RunState.economy.get("ling_per_kill", 1)) + int(RunState.get_stat("kill_ling_shi", 0))
	RunState.add_ling(kill_ling)
	RunState.add_soul(int(RunState.economy.get("soul_per_kill", 1)))
	RunState.gain_exp(int(RunState.economy.get("exp_per_kill", 15)))
	if GameManager and GameManager.run_stats.has("kills"):
		GameManager.run_stats["kills"] = int(GameManager.run_stats["kills"]) + 1
	var p = get_tree().get_first_node_in_group("player")
	if p != null:
		var kh := int(RunState.get_stat("kill_heal", 0.0))
		if kh > 0 and p.has_method("heal"): p.heal(kh)
	if bestiary_key != "":
		_register_bestiary(bestiary_key)
	if _room != null and _room.has_method("unregister_enemy"):
		_room.unregister_enemy(self)
	queue_free()

func _register_bestiary(key: String) -> void:
	if not has_node("/root/SaveManager"): return
	var sm = get_node("/root/SaveManager")
	if not sm.data.has("bestiary"): sm.data["bestiary"] = []
	if not sm.data["bestiary"].has(key):
		sm.data["bestiary"].append(key)
		sm.save()

func _update_flash(delta: float) -> void:
	if _flash_timer > 0:
		var rd := delta / max(Engine.time_scale, 0.0001)
		_flash_timer -= rd
		if _flash_timer <= 0 and _sprite != null:
			_sprite.modulate = Color.WHITE
