## Resolves the portrait image that should represent a playable character in HUD/UI contexts.
extends RefCounted
class_name CharacterPortraitResolver


static func get_portrait_texture(character_data: CharacterData) -> Texture2D:
	if character_data == null:
		return null
	if character_data.portrait_texture:
		return character_data.portrait_texture
	if character_data.card_sprite_path.is_empty():
		return null
	return load(character_data.card_sprite_path) as Texture2D


static func get_display_name(character_data: CharacterData, loc_provider: Node = null) -> String:
	if character_data == null:
		return ""
	if loc_provider and loc_provider.has_method("t"):
		var key := "CHAR_NAME_%s" % character_data.character_id.to_upper()
		var translated := str(loc_provider.call("t", key))
		if translated != key:
			return translated
	return character_data.character_name.to_upper()
