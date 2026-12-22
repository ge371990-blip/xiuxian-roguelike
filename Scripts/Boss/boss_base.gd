extends CharacterBody2D
class_name BossBase

enum Phase { PHASE1, PHASE2, PHASE3, TRANSITION }

var max_hp := 800.0
var hp := 800.0
var damage := 15.0
var move_speed := 3.0
var radius := 1.5
var bestiary_key := ""
var current_phase: int = Phase.PHASE1
var phase_thresholds: Array = [0.7, 0.3]
var transition_duration := 1.5
var _transition_timer := 0.0
var _invuln := false
var _skill_cd := 0.0
var _sprite: Sprite2D
var _room: Node
var _player: Node
var _dead := false
var _flash_timer := 0.0
var _base_modulate := Color(0.8, 0.2, 0.8)

const DamageNumberScript = preload("res://Scripts/Core/damage_number.gd")

func setup(cfg: Dictionary, world_pos: Vector2, room: Node) -> void:
	max_hp = float(cfg.get("hp", 800))
	hp = max_hp
	damage = float(cfg.get("damage", 15))
	move_speed = float(cfg.get("move_speed", 3.0))
	radius = float(cfg.get("radius", 1.5))
	phase_thresholds = cfg.get("phase_thresholds", [0.7, 0.3])
	transition_duration = float(cfg.get("phase_transition_duration", 1.5))
	global_position = world_pos
	_room = room
	_build_body()

func _build_body() -> void:
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite"
	var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	_sprite.texture = ImageTexture.create_from_image(img)
	_sprite.modulate = _base_modulate
	_sprite.scale = Vector2(radius * 1.5, radius * 1.5)
	add_child(_sprite)
	var cs := CollisionShape2D.new()
	cs.name = "Collision"
	var circle := CircleShape2D.new()
	circle.radius = radius
	cs.shape = circle
	add_child(cs)
	collision_layer = 2
	collision_mask = 1

func _physics_process(delta: float) -> void:
	if _dead: return
	_update_flash(delta)
	_update_phase()
	if current_phase == Phase.TRANSITION:
		_transition_timer -= delta
		velocity = Vector2.ZERO
		if _transition_timer <= 0: _end_transition()
		move_and_slide()
		return
	_player = get_tree().get_first_node_in_group("player")
	if _player == null:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	_skill_cd -= delta
	_update_behavior(delta)
	move_and_slide()

func _update_phase() -> void:
	var ratio := hp / max_hp if max_hp > 0 else 1.0
	if current_phase == Phase.PHASE1 and ratio <= float(phase_thresholds[0]):
		_begin_transition(Phase.PHASE2)
	elif current_phase == Phase.PHASE2 and ratio <= float(phase_thresholds[1]):
		_begin_transition(Phase.PHASE3)

func _begin_transition(new_phase: int) -> void:
	current_phase = Phase.TRANSITION
	_invuln = true
	_transition_timer = transition_duration
	set_meta("next_phase", new_phase)
	var cam := get_viewport().get_camera_2d()
	if cam and cam.has_method("shake"):
		cam.shake(0.5, transition_duration)
	_clear_projectiles()

func _end_transition() -> void:
	current_phase = get_meta("next_phase", Phase.PHASE2)
	_invuln = false
	_apply_phase_buffs()

func _apply_phase_buffs() -> void: pass

func _clear_projectiles() -> void:
	for p in get_tree().get_nodes_in_group("boss_projectile"):
		if is_instance_valid(p) and p.has_method("deactivate"):
			p.deactivate()

func _update_behavior(_delta: float) -> void: pass

func _update_flash(delta: float) -> void:
	if _flash_timer > 0:
		var rd := delta / max(Engine.time_scale, 0.0001)
		_flash_timer -= rd
		if _flash_timer <= 0 and _sprite:
			_sprite.modulate = _base_modulate

func take_damage(amount: float, hit_pos: Vector2, knockback_dir: Vector2, is_crit: bool) -> void:
	if _dead or _invuln: return
	hp -= amount
	HitStop.trigger(float(GameConfig.combat.get("hit_stop_duration", 0.05)), float(GameConfig.combat.get("hit_stop_time_scale", 0.2)))
	_flash_timer = float(GameConfig.combat.get("flash_duration", 0.08))
	if _sprite: _sprite.modulate = Color(2, 2, 2)
	var kb := float(GameConfig.combat.get("knockback_distance", 1.5)) * 0.5
	global_position += knockback_dir.normalized() * kb * 0.5
	var cam := get_viewport().get_camera_2d()
	if cam and cam.has_method("shake"):
		cam.shake(float(GameConfig.combat.get("camera_shake_amplitude", 0.15)), float(GameConfig.combat.get("camera_shake_duration", 0.1)))
	if get_parent():
		DamageNumberScript.spawn(get_parent(), hit_pos, amount, is_crit)
	SfxPlayer.play_at("hit", hit_pos, float(GameConfig.combat.get("sfx_hit_volume", 1.0)))
	if hp <= 0: _die()

func _die() -> void:
	if _dead: return
	_dead = true
	SfxPlayer.play_at("kill", global_position, float(GameConfig.combat.get("sfx_kill_volume", 1.2)))
	if GameManager:
		GameManager.register_boss_kill()
	if bestiary_key != "" and has_node("/root/SaveManager"):
		var sm = get_node("/root/SaveManager")
		if not sm.data.has("bestiary"): sm.data["bestiary"] = []
		if not sm.data["bestiary"].has(bestiary_key):
			sm.data["bestiary"].append(bestiary_key)
			sm.save()
	if _room and _room.has_method("unregister_enemy"):
		_room.unregister_enemy(self)
	queue_free()
