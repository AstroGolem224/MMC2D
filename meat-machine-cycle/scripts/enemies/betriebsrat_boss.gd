## betriebsrat_boss.gd
## Betriebsrat Boss-Koordinator — verwaltet 5 Mitglieder, Phasen-Uebergaenge.
##
## Phase 1: 5 Mitglieder (je 120 HP). Nach erstem Tod: 15s Kill-Timer.
##          Alle 20s: Tagesordnung — aktiver Sprecher wechselt (schneller, andere kurz still).
## Phase 2: 3 tot, 2 ueberleben → fusionieren zu Grossgegner (500 HP, BetriebsratFusion-Szene).
## Phase 3: Fusion-Einheit auf <20% HP → 5s Invuln + Gewerkschaftsrede + 3 Autonome Arme.
##
## Szene: Die 5 Mitglieder muessen als BetriebsratMember-Nodes direkt als Children vorliegen.
## Namen: Member1 bis Member5.

class_name BetriebsratBoss
extends Node2D

const REVIVE_WINDOW: float = 15.0
const REVIVE_HP_PCT: float = 0.4
const TAGESORDNUNG_INTERVAL: float = 20.0
const PHASE2_TRIGGER_AT_DEAD: int = 3   ## Anzahl dauerhaft Toter bevor Fusion

@export var fusion_scene: PackedScene = null
@export var arm_scene: PackedScene = null

var _members: Array[BetriebsratMember] = []
var _dead_in_state: BetriebsratMember = null
var _revive_timer: float = 0.0
var _tagesordnung_timer: float = 0.0
var _current_speaker_idx: int = 0
var _permanently_dead_count: int = 0
var _phase: int = 1
var _boss_died_emitted: bool = false

var _countdown_label: Label = null


func _emit_boss_died_once() -> void:
	if _boss_died_emitted:
		return
	if EventBus and (not CoopManager or CoopManager.should_simulate()):
		_boss_died_emitted = true
		EventBus.boss_died.emit()


func _ready() -> void:
	for i in range(1, 6):
		var m := get_node_or_null("Member%d" % i) as BetriebsratMember
		if m:
			m.boss_ref = self
			_members.append(m)
	if _members.size() > 0:
		_members[0].is_active_speaker = true


func _process(delta: float) -> void:
	if CoopManager._active and not CoopManager.is_host():
		return
	if _phase != 1:
		return

	## Revive-Timer
	if _revive_timer > 0.0:
		_revive_timer -= delta
		_update_countdown()
		if _revive_timer <= 0.0:
			_do_revive()

	## Tagesordnung: Sprecher-Wechsel alle 20s
	_tagesordnung_timer += delta
	if _tagesordnung_timer >= TAGESORDNUNG_INTERVAL:
		_tagesordnung_timer = 0.0
		_rotate_speaker()


## Wird von BetriebsratMember._on_died() aufgerufen.
## Gibt true zurueck wenn Mitglied in Dead-State eintreten soll (statt normal zu sterben).
func on_member_died(member: BetriebsratMember) -> bool:
	var alive := _get_alive_count_excluding(member)

	if alive == 0:
		## Letzter stirbt — alles beenden
		if is_instance_valid(_dead_in_state) and _dead_in_state != member:
			_dead_in_state.call_deferred("force_die")
		_dead_in_state = null
		_revive_timer = 0.0
		_clear_countdown()
		_permanently_dead_count += 1
		_emit_boss_died_once()
		call_deferred("queue_free")
		return false

	if is_instance_valid(_dead_in_state) and _dead_in_state != member:
		## Zweites stirbt waehrend erstes im Dead-State: erstes wirklich toeten
		_revive_timer = 0.0
		_clear_countdown()
		var was_pending := _dead_in_state
		_dead_in_state = null
		_permanently_dead_count += 1
		was_pending.call_deferred("force_die")
		_check_phase2_trigger(member)
		return false
	if not is_instance_valid(_dead_in_state):
		_dead_in_state = null

	## Erstes stirbt → Dead-State + Timer
	_dead_in_state = member
	_revive_timer = REVIVE_WINDOW
	_spawn_countdown(member)
	if SFX:
		SFX.play("boss_tribunal_down", -1.0)
	return true


func _do_revive() -> void:
	_clear_countdown()
	if _dead_in_state and is_instance_valid(_dead_in_state):
		_dead_in_state.revive(REVIVE_HP_PCT)
	_dead_in_state = null


func _check_phase2_trigger(exclude: BetriebsratMember = null) -> void:
	if _phase != 1 or _permanently_dead_count < PHASE2_TRIGGER_AT_DEAD:
		return
	var alive_members: Array[BetriebsratMember] = []
	for m_raw: Variant in _members:
		if not is_instance_valid(m_raw) or not (m_raw is BetriebsratMember):
			continue
		var m := m_raw as BetriebsratMember
		if m == exclude or m.is_queued_for_deletion():
			continue
		if not m._in_dead_state and not m._permanently_dead:
			alive_members.append(m)
	if alive_members.size() < 2:
		return
	_trigger_phase2(alive_members)


func _trigger_phase2(survivors: Array[BetriebsratMember]) -> void:
	_phase = 2
	_revive_timer = 0.0
	_clear_countdown()

	## Fusion-Position: Mitte zwischen den beiden Ueberlebenden
	var fusion_pos := Vector2.ZERO
	for m in survivors:
		fusion_pos += m.global_position
	fusion_pos /= survivors.size()

	## Ueberlebende entfernen
	for m in survivors:
		m.call_deferred("force_die")

	## Fusion-Einheit spawnen
	if not fusion_scene:
		## Fallback: Boss-Sieg direkt ausloesen wenn keine Fusion-Szene vorhanden
		_emit_boss_died_once()
		call_deferred("queue_free")
		return

	var fusion: Node = fusion_scene.instantiate()
	var parent := get_parent()
	if parent:
		parent.add_child(fusion)
		fusion.global_position = fusion_pos
		## Fusion-Node bekommt Referenz auf Koordinator fuer Phase-3-Signal
		if fusion.has_method("set_boss_ref"):
			fusion.call("set_boss_ref", self)


## Wird von BetriebsratFusion aufgerufen wenn Phase 3 abgeschlossen ist.
func on_phase3_complete() -> void:
	_emit_boss_died_once()
	call_deferred("queue_free")


func _rotate_speaker() -> void:
	var alive_members: Array[BetriebsratMember] = []
	for m_raw: Variant in _members:
		if is_instance_valid(m_raw) and m_raw is BetriebsratMember:
			var m := m_raw as BetriebsratMember
			if not m._in_dead_state and not m._permanently_dead:
				alive_members.append(m)
	if alive_members.size() <= 1:
		return
	alive_members[_current_speaker_idx % alive_members.size()].is_active_speaker = false
	_current_speaker_idx = (_current_speaker_idx + 1) % alive_members.size()
	alive_members[_current_speaker_idx].is_active_speaker = true
	## Andere Mitglieder kurz einfrieren (Abstimmungs-Pause)
	for i in range(alive_members.size()):
		if i == _current_speaker_idx:
			continue
		var m := alive_members[i]
		var sm := m.get_node_or_null("StateMachine")
		if sm:
			sm.set_physics_process(false)
			sm.set_process(false)
	## Nach 1.5s wieder aktivieren
	var tree := get_tree()
	if tree == null:
		return
	tree.create_timer(1.5).timeout.connect(func() -> void:
		for m_raw: Variant in alive_members:
			if not is_instance_valid(m_raw) or not (m_raw is BetriebsratMember):
				continue
			var m := m_raw as BetriebsratMember
			if not m.is_inside_tree() or m._in_dead_state or m._permanently_dead:
				continue
			var sm := m.get_node_or_null("StateMachine")
			if sm:
				sm.set_physics_process(true)
				sm.set_process(true)
	, CONNECT_ONE_SHOT)


func _get_alive_count_excluding(exclude: BetriebsratMember) -> int:
	var count := 0
	for m in _members:
		if m == exclude:
			continue
		if m and is_instance_valid(m) and not m._in_dead_state:
			count += 1
	return count


func _spawn_countdown(_member: BetriebsratMember) -> void:
	_countdown_label = Label.new()
	_countdown_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.5))
	_countdown_label.add_theme_font_size_override("font_size", 14)
	_countdown_label.z_index = 20
	if not EnemyBase.spawn_into_scene(get_tree(), _countdown_label):
		_countdown_label = null
		return
	_update_countdown()


func _update_countdown() -> void:
	if not _countdown_label or not is_instance_valid(_countdown_label):
		return
	_countdown_label.text = str(ceili(_revive_timer)) + "s"
	if _dead_in_state and is_instance_valid(_dead_in_state):
		_countdown_label.global_position = _dead_in_state.global_position + Vector2(-8, -36)


func _clear_countdown() -> void:
	if _countdown_label and is_instance_valid(_countdown_label):
		_countdown_label.queue_free()
	_countdown_label = null
