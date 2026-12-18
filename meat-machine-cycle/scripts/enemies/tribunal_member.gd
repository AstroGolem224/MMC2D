class_name TribunalMember
extends EnemyBase
## HR-Tribunal Mitglied — Down-State + per-Member Revive-Mechanik (woertlich zur GDD-Spec).
##
## Revive-Protokoll (pro Mitglied unabhaengig):
##   1. Erster Todesstoss → Mitglied bricht im Down-State zusammen (Hurtbox BLEIBT an,
##      kleiner Rest-HP-Pool als Exekutions-Fenster), eigener 10s-Timer laeuft.
##   2. Zweiter Todesstoss waehrend des Down-States → permanenter Ausschluss (kein Revive mehr).
##   3. Laeuft der 10s-Timer ab, ohne dass ein zweiter Todesstoss landet → Revive mit 30% HP.
## Der Boss (hr_tribunal_boss.gd) stirbt erst, wenn ALLE drei Mitglieder permanent tot sind —
## ihr muesst also alle drei innerhalb der knappen Revive-Fenster final eliminieren.

const REVIVE_WINDOW: float = 10.0
const REVIVE_HP_PCT: float = 0.30
## Kleiner Rest-HP-Pool im Down-State, den der zweite Todesstoss leeren muss.
const DOWN_STATE_HP_PCT: float = 0.12

var boss_ref: Node = null
var _in_dead_state: bool = false
var _permanently_dead: bool = false
var _revive_timer: float = 0.0
var _countdown_label: Label = null


## Tribunal-Mitglieder sind Boss-Teile → laufen durch Decorations (sind aber nicht in
## Gruppe "boss", um Boss-Loot-Inflation zu vermeiden).
func _wants_decoration_passthrough() -> bool:
	return true


func _on_died() -> void:
	if _permanently_dead:
		_normal_death()
		return
	if _in_dead_state:
		## Zweiter Todesstoss im Down-State → permanenter Ausschluss von der Wiederbelebung.
		_finalize_death()
		return
	## Erster Tod → Down-State.
	if boss_ref and is_instance_valid(boss_ref) and boss_ref.has_method("on_member_downed"):
		boss_ref.on_member_downed(self)
	_enter_dead_state()


func _enter_dead_state() -> void:
	_in_dead_state = true
	_revive_timer = REVIVE_WINDOW
	_set_state_machine_active(false)
	## Hurtbox BLEIBT an — sonst koennte der Spieler keinen zweiten Todesstoss landen.
	if hurtbox:
		hurtbox.monitoring = true
		hurtbox.set_deferred("monitorable", true)
	## Kontakt-Hitbox aus: ein gefallenes Mitglied verletzt den Spieler nicht.
	var hb := get_node_or_null("Hitbox")
	if hb:
		hb.set_deferred("monitoring", false)
		hb.set_deferred("monitorable", false)
	## is_dead zuruecksetzen + kleinen Rest-Pool geben → ein weiterer toedlicher Treffer
	## feuert died erneut und finalisiert (siehe _on_died).
	if health_component:
		health_component.is_dead = false
		health_component.set_hp_from_fraction(DOWN_STATE_HP_PCT)
	if sprite and "modulate" in sprite:
		sprite.modulate = Color(0.45, 0.25, 0.25, 0.7)
	velocity = Vector2.ZERO
	_spawn_countdown()
	SFX.play("boss_tribunal_down", -1.0)


func _exit_tree() -> void:
	_clear_countdown()
	super._exit_tree()


func _physics_process(delta: float) -> void:
	if _permanently_dead:
		velocity = Vector2.ZERO
		if not CoopManager._active or is_multiplayer_authority():
			move_and_slide()
		return
	if _in_dead_state:
		if CoopManager._active and not is_multiplayer_authority():
			_update_countdown()
			return
		velocity = Vector2.ZERO
		move_and_slide()
		_revive_timer -= delta
		_update_countdown()
		if _revive_timer <= 0.0:
			revive(REVIVE_HP_PCT)
		return
	super._physics_process(delta)


func revive(hp_pct: float) -> void:
	_in_dead_state = false
	_clear_countdown()
	_set_state_machine_active(true)
	if health_component:
		health_component.is_dead = false
		health_component.set_hp_from_fraction(hp_pct)
	if hurtbox:
		hurtbox.monitoring = true
		hurtbox.monitorable = true
	var hb := get_node_or_null("Hitbox")
	if hb:
		hb.set_deferred("monitoring", true)
		hb.set_deferred("monitorable", true)
	if sprite and "modulate" in sprite:
		if SettingsManager and SettingsManager.get_reduced_motion():
			sprite.modulate = Color.WHITE
		else:
			sprite.modulate = Color(1.5, 0.3, 0.3, 1.0)
			var tw := create_tween()
			tw.tween_property(sprite, "modulate", Color.WHITE, 0.5)
	SFX.play("boss_tribunal_revive", -1.0)
	if boss_ref and is_instance_valid(boss_ref) and boss_ref.has_method("on_member_revived"):
		boss_ref.on_member_revived(self)


## Permanenter Tod nach dem zweiten Todesstoss im Down-State.
func _finalize_death() -> void:
	_permanently_dead = true
	_in_dead_state = false
	_clear_countdown()
	if boss_ref and is_instance_valid(boss_ref) and boss_ref.has_method("on_member_permanently_died"):
		boss_ref.on_member_permanently_died(self)
	_normal_death()


## Externer Abbruch (z.B. Boss raeumt auf) — sofort permanent toeten.
func force_die() -> void:
	if _permanently_dead:
		return
	_permanently_dead = true
	_in_dead_state = false
	_clear_countdown()
	_set_state_machine_active(true)
	if boss_ref and is_instance_valid(boss_ref) and boss_ref.has_method("on_member_permanently_died"):
		boss_ref.on_member_permanently_died(self)
	_normal_death()


func _normal_death() -> void:
	super._on_died()


## Pausiert/reaktiviert die StateMachine (Chase/Attack laufen sonst im Dead-State weiter).
func _set_state_machine_active(active: bool) -> void:
	var sm := get_node_or_null("StateMachine")
	if not sm:
		return
	if sm is StateMachine:
		var sm_typed := sm as StateMachine
		sm_typed.physics_paused = not active
		if not sm_typed.external_physics_driver:
			sm_typed.set_physics_process(active)
	else:
		sm.set_physics_process(active)
	sm.set_process(active)


# ── Per-Member Countdown-Label ─────────────────────────────────────────────────

func _spawn_countdown() -> void:
	var tree := get_tree()
	if tree == null:
		return
	_countdown_label = Label.new()
	_countdown_label.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2))
	_countdown_label.add_theme_font_size_override("font_size", 14)
	_countdown_label.z_index = 20
	if not EnemyBase.spawn_into_scene(tree, _countdown_label):
		_countdown_label = null
		return
	_update_countdown()


func _update_countdown() -> void:
	if not is_instance_valid(_countdown_label):
		return
	_countdown_label.text = str(ceili(_revive_timer)) + "s"
	_countdown_label.global_position = global_position + Vector2(-8, -32)


func _clear_countdown() -> void:
	if is_instance_valid(_countdown_label):
		_countdown_label.queue_free()
	_countdown_label = null
