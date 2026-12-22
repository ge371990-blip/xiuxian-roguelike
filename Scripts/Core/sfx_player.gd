extends RefCounted
class_name SfxPlayer

static func play_at(key: String, _world_pos: Vector2, volume: float) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var am = tree.root.get_node_or_null("AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.play_sfx(key, volume)
	else:
		print("[Sfx] %s vol=%.2f" % [key, volume])
