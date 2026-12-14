class_name UniqueGoldenParachute
extends UpgradeEffectBase
## Golden Parachute (UNIQUE): Bei Tod → Scrap wird 1:1 zu NCPFs (statt der normalen Formel).
## Setzt MetaProgression.golden_parachute_active = true wenn gesammelt.
## Flag-Reset erfolgt in RunManager.start_run() beim naechsten Run.

func _on_effect_applied() -> void:
	if MetaProgression:
		MetaProgression.golden_parachute_active = true

func _on_stack_added() -> void:
	pass  # max_stacks=1, wird nie aufgerufen

func cleanup() -> void:
	pass  # Flag bleibt aktiv fuer den laufenden Run (wird in start_run() resettet)
