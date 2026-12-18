class_name UniqueGoldenParachute
extends UpgradeEffectBase
## Golden Parachute (UNIQUE): Bei Tod → Scrap wird 1:1 zu NCPFs (statt der normalen Formel).
## Setzt MetaProgression.golden_parachute_active = true wenn gesammelt.
## Flag-Reset erfolgt in RunManager.start_run() beim naechsten Run.

func _on_effect_applied() -> void:
	if CoopManager and CoopManager.is_coop():
		if is_instance_valid(player_node) and player_node.has_method("_is_my_coop_player"):
			if not bool(player_node.call("_is_my_coop_player")):
				return
		elif PlayerQueryCache:
			var local_p := PlayerQueryCache.get_local_player()
			if is_instance_valid(local_p) and player_node != local_p:
				return
	if MetaProgression:
		MetaProgression.golden_parachute_active = true

func _on_stack_added() -> void:
	pass  # max_stacks=1, wird nie aufgerufen

func cleanup() -> void:
	pass  # Flag bleibt aktiv fuer den laufenden Run (wird in start_run() resettet)
