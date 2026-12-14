extends Node
## TDD-Test für "killed by"-Attribution bei REINEN DoT-Kills.
## Szenario: Gegner wird NIE direkt getroffen — stirbt allein am DoT-Tick eines
## Status-Effekts. Damit get_killer() den Verursacher liefert, muss der apply_status-
## Caller seine Quelle durchreichen (HealthComponent.last_damage_source wird nur über
## take_damage(dmg, source) im DoT-Tick gesetzt).
##
## ACHTUNG: Als SZENE laufen lassen, NICHT via --script. Die echte DoT-Kette
## (EnemyBase / Projectile / StatusEffectComponent) referenziert Autoloads
## (EventBus, SettingsManager, EnemyQueryCache), die im --script-Modus nicht geladen
## werden. Lauf:
##   godot --headless --import --path .            # einmalig Cache aufbauen
##   godot --headless --path . res://tests/test_killed_by_dot.tscn
## Exit-Code = Anzahl Failures (0 = grün).

const _BURNING := preload("res://resources/status_effects/burning_data.tres")


## Minimaler EnemyBase mit HealthComponent. Death-Handler werden abgeklemmt —
## wir prüfen nur die Attribution (vor 'died' gesetzt), nicht die Todes-Sequenz.
func _make_enemy(hp: float) -> EnemyBase:
	var e := EnemyBase.new()
	var hc := HealthComponent.new()
	hc.name = "HealthComponent"
	hc.max_hp = hp
	e.add_child(hc)
	add_child(e)  # _ready() -> health_component aufgelöst
	hc.set_max_hp(hp, true)  # current_hp = hp (überschreibt evtl. enemy_data-HP)
	if hc.died.is_connected(e._on_died):
		hc.died.disconnect(e._on_died)
	if hc.health_changed.is_connected(e._on_health_changed):
		hc.health_changed.disconnect(e._on_health_changed)
	return e


## Treibt den DoT-Tick manuell, bis der Gegner tot ist (oder max_ticks erreicht).
func _tick_until_dead(e: EnemyBase, max_ticks: int) -> void:
	var sec: Node = e._status_component
	var n := 0
	while is_instance_valid(sec) and not e.health_component.is_dead and n < max_ticks:
		sec._process(_BURNING.tick_rate)
		n += 1


func _ready() -> void:
	var failures := 0

	# --- Verhalten 1: reiner DoT-Kill über den ECHTEN Projectile-Caller ---
	# Projectile._try_apply_status() ist der wichtigste DoT-Pfad (die meisten DoT-
	# Waffen feuern Projektile). Es muss seine eigene Identität als Quelle durchreichen.
	var enemy := _make_enemy(5.0)
	var projectile := Projectile.new()
	projectile._status_effect = _BURNING
	projectile._status_chance = 1.0
	var hurtbox := Hurtbox.new()
	enemy.add_child(hurtbox)  # _try_apply_status liest hurtbox.get_parent() == enemy
	projectile._try_apply_status(hurtbox)
	_tick_until_dead(enemy, 20)
	if not enemy.health_component.is_dead:
		push_error("FAIL: Gegner ist nicht am DoT gestorben (Setup-Fehler)")
		failures += 1
	elif enemy.health_component.get_killer() != projectile:
		push_error("FAIL: reiner DoT-Kill attribuiert nicht das Projectile (got %s)"
			% str(enemy.health_component.get_killer()))
		failures += 1
	projectile.free()

	# --- Verhalten 2 (Chain-Kontrakt): apply_status(data, applier) -> get_killer()==applier ---
	var enemy2 := _make_enemy(5.0)
	var applier := Node.new()
	applier.name = "Applier"
	add_child(applier)
	enemy2.apply_status(_BURNING, applier)
	_tick_until_dead(enemy2, 20)
	if enemy2.health_component.get_killer() != applier:
		push_error("FAIL: apply_status(data, applier) attribuiert nicht den applier (got %s)"
			% str(enemy2.health_component.get_killer()))
		failures += 1

	# --- Verhalten 3 (Chain-Kontrakt): sourceloser DoT -> get_killer()==null ---
	var enemy3 := _make_enemy(5.0)
	enemy3.apply_status(_BURNING)  # keine Quelle
	_tick_until_dead(enemy3, 20)
	if enemy3.health_component.get_killer() != null:
		push_error("FAIL: sourceloser DoT sollte null attribuieren (got %s)"
			% str(enemy3.health_component.get_killer()))
		failures += 1

	print("RESULT: %d failures" % failures)
	get_tree().quit(failures)
