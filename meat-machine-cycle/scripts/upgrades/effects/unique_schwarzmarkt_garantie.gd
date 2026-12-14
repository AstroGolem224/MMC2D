class_name UniqueSchwarzmarktGarantie
extends UpgradeEffectBase
## Schwarzmarkt-Garantie (UNIQUE, Roxy-exklusiv): DIY-Implantate verlieren ihren Malus.
## Setzt stats.no_implant_malus = true, was PassiveDIYImplantate auswertet.
##
## Implementierung: setzt Flag in CharacterStats. PassiveDIYImplantate prueft dieses Flag
## bevor es den Speed-/Crit-Malus bei > 40% HP anwendet.


func _on_effect_applied() -> void:
	if owner_stats:
		owner_stats.no_implant_malus = true


func _on_stack_added() -> void:
	pass  # max_stacks=1


func cleanup() -> void:
	if owner_stats:
		owner_stats.no_implant_malus = false
