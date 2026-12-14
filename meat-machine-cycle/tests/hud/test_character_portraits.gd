extends SceneTree

const HUD_SCENE_PATH := "res://hud/MMCHud.tscn"
const KLAUS_RESOURCE_PATH := "res://resources/characters/klaus_data.tres"
const CHARACTER_RESOURCE_PATHS: Array[String] = [
	"res://resources/characters/carmen_data.tres",
	"res://resources/characters/dr_fleisch_data.tres",
	"res://resources/characters/ingrid_data.tres",
	"res://resources/characters/jurgen_data.tres",
	"res://resources/characters/klaus_data.tres",
	"res://resources/characters/kosta_data.tres",
	"res://resources/characters/null_data.tres",
	"res://resources/characters/roxy_data.tres",
	"res://resources/characters/sabine_data.tres",
	"res://resources/characters/unit_404_data.tres",
]


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var resolver_script := load("res://scripts/ui/character_portrait_resolver.gd")
	var loc_node := root.get_node_or_null("Loc")
	var game_manager := root.get_node_or_null("GameManager")

	if resolver_script == null:
		failures.append("missing scripts/ui/character_portrait_resolver.gd")
	if loc_node == null:
		failures.append("missing Loc autoload")
	if game_manager == null:
		failures.append("missing GameManager autoload")

	for resource_path in CHARACTER_RESOURCE_PATHS:
		var data := load(resource_path) as CharacterData
		if data == null:
			failures.append("failed to load %s" % resource_path)
			continue
		if data.portrait_texture == null:
			failures.append("missing portrait_texture for %s" % data.character_id)
		elif resolver_script and resolver_script.get_portrait_texture(data) != data.portrait_texture:
			failures.append("resolver did not return portrait_texture for %s" % data.character_id)
		elif resolver_script and resolver_script.get_display_name(data, loc_node).is_empty():
			failures.append("resolver returned empty display name for %s" % data.character_id)

	if resolver_script and loc_node and game_manager:
		var klaus := load(KLAUS_RESOURCE_PATH) as CharacterData
		game_manager.selected_character = klaus
		var hud_scene := load(HUD_SCENE_PATH) as PackedScene
		if hud_scene == null:
			failures.append("failed to load HUD scene")
		else:
			var hud := hud_scene.instantiate()
			root.add_child(hud)
			await process_frame
			var name_label := hud.get_node_or_null("Root/LeftCluster/PortraitWrap/VB/Name") as Label
			if name_label == null:
				failures.append("HUD portrait name label missing")
			elif name_label.text != resolver_script.get_display_name(klaus, loc_node):
				failures.append("HUD portrait name does not use localized display name")
			hud.queue_free()
			await process_frame

	print("---")
	if failures.is_empty():
		print("PASS %d / FAIL 0" % CHARACTER_RESOURCE_PATHS.size())
		quit(0)
		return

	print("PASS 0 / FAIL %d" % failures.size())
	for failure in failures:
		print("  FAIL: %s" % failure)
	quit(1)
