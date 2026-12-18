extends Node
## Verbindet EventBus-Signale mit SFX Manager.
## Autoload: SfxConnector (nach EventBus und SFX)

const _COOP_REMOTE_DB_OFFSET: float = -7.0


func play(sound_name: String, volume_db: float = -6.0, pitch_scale: float = 1.0) -> void:
	if SFX:
		SFX.play(sound_name, volume_db, pitch_scale)


func _ready() -> void:
	# Weapons
	EventBus.weapon_fired.connect(_on_weapon_fired)
	
	# Combat
	EventBus.damage_dealt.connect(_on_damage_dealt)
	# enemy_killed sound is handled by EnemyBase._play_death_sound() with category awareness
	EventBus.player_damaged.connect(_on_player_damaged)
	EventBus.player_died.connect(_on_player_died)
	EventBus.player_dashed.connect(_on_player_dashed)
	
	# Pickups & Progression
	EventBus.xp_gem_collected.connect(_on_xp_collected)
	EventBus.player_healed.connect(_on_healed)
	EventBus.player_leveled_up.connect(_on_level_up)
	EventBus.upgrade_collected.connect(_on_upgrade_collected)
	EventBus.weapon_chosen.connect(_on_weapon_chosen)
	
	# Room
	EventBus.room_cleared.connect(_on_room_cleared)


func _exit_tree() -> void:
	if not EventBus:
		return
	if EventBus.weapon_fired.is_connected(_on_weapon_fired):
		EventBus.weapon_fired.disconnect(_on_weapon_fired)
	if EventBus.damage_dealt.is_connected(_on_damage_dealt):
		EventBus.damage_dealt.disconnect(_on_damage_dealt)
	if EventBus.player_damaged.is_connected(_on_player_damaged):
		EventBus.player_damaged.disconnect(_on_player_damaged)
	if EventBus.player_died.is_connected(_on_player_died):
		EventBus.player_died.disconnect(_on_player_died)
	if EventBus.player_dashed.is_connected(_on_player_dashed):
		EventBus.player_dashed.disconnect(_on_player_dashed)
	if EventBus.xp_gem_collected.is_connected(_on_xp_collected):
		EventBus.xp_gem_collected.disconnect(_on_xp_collected)
	if EventBus.player_healed.is_connected(_on_healed):
		EventBus.player_healed.disconnect(_on_healed)
	if EventBus.player_leveled_up.is_connected(_on_level_up):
		EventBus.player_leveled_up.disconnect(_on_level_up)
	if EventBus.upgrade_collected.is_connected(_on_upgrade_collected):
		EventBus.upgrade_collected.disconnect(_on_upgrade_collected)
	if EventBus.weapon_chosen.is_connected(_on_weapon_chosen):
		EventBus.weapon_chosen.disconnect(_on_weapon_chosen)
	if EventBus.room_cleared.is_connected(_on_room_cleared):
		EventBus.room_cleared.disconnect(_on_room_cleared)


func _resolve_event_player(fallback_source = null) -> Node:
	if EventBus:
		var ep = EventBus.active_event_player
		if is_instance_valid(ep) and ep is Node:
			return ep as Node
	if is_instance_valid(fallback_source) and fallback_source is Node:
		return EventBus.resolve_player_from_source(fallback_source as Node)
	return null


func _is_remote_coop_player(player) -> bool:
	if not (CoopManager and CoopManager.is_coop()):
		return false
	if not is_instance_valid(player) or not (player is Node):
		return false
	var pnode := player as Node
	if pnode.has_method("_is_my_coop_player"):
		return not bool(pnode._is_my_coop_player())
	return false


func _coop_db_offset(fallback_source = null) -> float:
	return _COOP_REMOTE_DB_OFFSET if _is_remote_coop_player(_resolve_event_player(fallback_source)) else 0.0


func _on_weapon_fired(weapon, _direction: Vector2) -> void:
	if not is_instance_valid(weapon) or not (weapon is Node):
		return
	var wnode := weapon as Node
	var wdata = wnode.get("weapon_data")
	var wid: StringName = wdata.weapon_id if wdata else &""
	var db_off: float = _coop_db_offset(wnode)
	match wid:
		&"staubsauger":
			SFX.play_varied("shoot_staubsauger", -8.0 + db_off, 0.06)
		&"biohazard_spitter":
			SFX.play_varied("shoot_biohazard", -3.0 + db_off, 0.1)
		&"mikrowelle":
			SFX.play_varied("shoot_mikrowelle", -5.0 + db_off, 0.05)
		&"buro_tacker", &"staplerpistole":
			SFX.play_varied("shoot_heftklammer", -3.0 + db_off, 0.12)
		&"kabel_peitsche":
			SFX.play_varied("shoot_kabelpeitsche", -2.0 + db_off, 0.1)
		&"papier_shuriken":
			SFX.play_varied("shoot_papier_shuriken", -3.0 + db_off, 0.12)
		&"kettensaegen_regenschirm":
			SFX.play_varied("shoot_kettensaege", -3.0 + db_off, 0.05)
		&"co2_feuerloescher":
			SFX.play_varied("shoot_co2_feuerloescher", -11.0 + db_off, 0.08)
		&"compliance_megaphon":
			SFX.play_varied("shoot_megaphon", -18.0 + db_off, 0.12)
		&"der_locher", &"locher_shotgun":
			SFX.play_varied("shoot_locher", -2.0 + db_off, 0.08)
		&"powerpoint":
			pass  # Per-Slide-SFX wird direkt im Weapon gespielt
		&"dauer_praesentation":
			SFX.play_varied("shoot_powerpoint", -3.0 + db_off, 0.12)
		&"ping":
			SFX.play_varied("shoot_ping", -4.0 + db_off, 0.1)
		&"spreadsheet":
			SFX.play_varied("shoot_tabelle", -3.0 + db_off, 0.1)
		&"redacted_file":
			SFX.play_varied("shoot_redacted", -15.0 + db_off, 0.08)
		&"aktenkoffer":
			SFX.play_varied("shoot_aktenkoffer", -2.0 + db_off, 0.08)
		&"toaster_arm":
			SFX.play_varied("shoot_toaster_arm", -3.0 + db_off, 0.1)
		&"improvisiertes_taschenmesser":
			SFX.play_varied("shoot_taschenmesser", -2.0 + db_off, 0.1)
		&"kaffeekanne_flammenwerfer":
			SFX.play_varied("shoot_flammenwerfer", -3.0 + db_off, 0.06)
		&"schluesselband_des_ruins":
			SFX.play_varied("shoot_schluessel", -3.0 + db_off, 0.12)
		&"gas9":
			SFX.play_varied("shoot_gas9", -3.0 + db_off, 0.06)
		&"pager_bombe":
			SFX.play_varied("shoot_pager_bombe", -20.0 + db_off, 0.08)
		&"usb_granate":
			SFX.play_varied("shoot_usb_granate", -2.0 + db_off, 0.08)
		&"meeting_protokoll", &"ausbildungsleiter":
			SFX.play_varied("shoot_meeting_protokoll", -3.0 + db_off, 0.1)
		&"automatische_heftmaschine":
			SFX.play_varied("shoot_heftklammer", -3.0 + db_off, 0.12)
		&"fallakte":
			SFX.play_varied("shoot_aktenkoffer", -4.0 + db_off, 0.12)
		&"grease_gun":
			SFX.play_varied("shoot_biohazard", -4.0 + db_off, 0.1)
		&"mainframe_stab":
			SFX.play_varied("shoot_ping", -4.0 + db_off, 0.1)
		&"der_wischmopp":
			SFX.play_varied("shoot_wischmopp", -2.0 + db_off, 0.12)
		_:
			SFX.play_varied("toast", -3.0 + db_off, 0.15)


func _on_damage_dealt(_amount: float, _position: Vector2, is_crit: bool) -> void:
	## SWARM-UX-01: Crits klingen lauter und höher als normale Treffer.
	var db_off := _coop_db_offset()
	if is_crit:
		SFX.play_varied("hit_enemy", -2.0 + db_off, 0.1, 1.25)
	else:
		SFX.play_varied("hit_enemy", -6.0 + db_off, 0.2)


func _on_player_damaged(_amount: float, _source: Node) -> void:
	var ep := _resolve_event_player(null)
	var is_remote := _is_remote_coop_player(ep)
	var char_id: String = ""
	if ep != null:
		var ep_stats = ep.get("stats")
		if ep_stats:
			var cdata = ep_stats.get("source_character_data")
			if cdata == null:
				cdata = ep_stats.get("character_data")
			if cdata and cdata.get("character_id") != null and cdata.character_id != &"":
				char_id = str(cdata.character_id)
	if char_id == "" and not is_remote and RunManager and RunManager.selected_character_id != &"":
		char_id = str(RunManager.selected_character_id)
	var snd := "hit_player_" + char_id if char_id != "" else "hit_player"
	if not SFX.has_sound(snd):
		snd = "hit_player"
	SFX.play_varied(snd, _COOP_REMOTE_DB_OFFSET if is_remote else 0.0, 0.1)


func _on_player_died() -> void:
	SFX.play("player_death", 0.0)


func _on_player_dashed() -> void:
	SFX.play_varied("dash", -3.0 + _coop_db_offset(), 0.15)


func _on_xp_collected(_value: int) -> void:
	SFX.play_varied("crystal_subtle", -8.0, 0.3)


func _on_healed(_amount: float) -> void:
	var db_off: float = _coop_db_offset()
	if db_off == 0.0:
		SFX.play("pickup_health", -27.0)
	else:
		SFX.play("pickup_health", -27.0 + db_off)


func _on_level_up(_new_level: int) -> void:
	SFX.play("levelup", 0.0)


func _on_upgrade_collected(_upgrade_data: Resource) -> void:
	SFX.play("menu_confirm", -3.0)


func _on_weapon_chosen(_weapon_data: Resource) -> void:
	SFX.play("menu_confirm", -3.0)


func _on_room_cleared() -> void:
	SFX.play("explosion", -6.0)
