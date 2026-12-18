class_name HrTribunalBoss
extends Node2D
## HR-Tribunal Boss — koordiniert 3 Mitglieder: Compliance-DR-Shield + Boss-Tod.
##
## Die Revive-Mechanik liegt PER MEMBER in tribunal_member.gd (Down-State, eigener
## 10s-Timer, zweiter Todesstoss = permanent). Der Boss verwaltet nur noch:
##   - die Compliance-Schutzaura (50% DR auf die anderen, solange Compliance aktiv kaempft)
##   - seinen eigenen Tod: erst wenn ALLE drei Mitglieder PERMANENT tot sind.

var _hr_manager: TribunalMember
var _compliance_officer: TribunalMember
var _performance_reviewer: TribunalMember
var _members: Array = []

var _shield_was_active: bool = false
var _boss_dead: bool = false


func _ready() -> void:
	add_to_group("boss")
	_hr_manager           = get_node_or_null("HRManager") as TribunalMember
	_compliance_officer   = get_node_or_null("ComplianceOfficer") as TribunalMember
	_performance_reviewer = get_node_or_null("PerformanceReviewer") as TribunalMember
	_members = [_hr_manager, _compliance_officer, _performance_reviewer]
	for m in _members:
		if m and m is TribunalMember:
			(m as TribunalMember).boss_ref = self
	_update_compliance_shield()


func _process(_delta: float) -> void:
	if CoopManager._active and not CoopManager.is_host():
		return
	_update_compliance_shield()


## Member meldet: erstmals im Down-State zusammengebrochen (informativ — State/SFX/Timer
## liegen im Member). Hook fuer kuenftige Boss-weite Reaktionen.
func on_member_downed(_member: TribunalMember) -> void:
	pass


## Member meldet: nach Ablauf des Revive-Fensters wiederbelebt.
func on_member_revived(_member: TribunalMember) -> void:
	pass


## Member meldet permanenten Tod (zweiter Todesstoss im Down-State, oder force_die).
## Boss stirbt erst, wenn alle drei Mitglieder permanent tot sind.
func on_member_permanently_died(_member: TribunalMember) -> void:
	if _boss_dead:
		return
	for m in _members:
		if not m or not is_instance_valid(m):
			continue
		if not m is TribunalMember:
			continue
		if not (m as TribunalMember)._permanently_dead:
			return  ## mindestens ein Mitglied lebt noch oder ist revivebar
	_boss_dead = true
	if is_in_group("boss"):
		remove_from_group("boss")
	if EventBus:
		EventBus.boss_died.emit()
	call_deferred("queue_free")


## Schild aktiv solange Compliance aktiv kaempft — im Down-State ODER permanent tot faellt die DR
## (genau das Fenster, in dem man die anderen voll treffen kann; Compliance "zuerst killen").
func is_compliance_alive() -> bool:
	if not _compliance_officer or not is_instance_valid(_compliance_officer):
		return false
	if not _compliance_officer is TribunalMember:
		return false
	return not _compliance_officer._in_dead_state and not _compliance_officer._permanently_dead


func _update_compliance_shield() -> void:
	var shielded := is_compliance_alive()
	## SWARM-BUG-05: nur bei Zustandswechsel schreiben — der Per-Frame-Overwrite haette
	## sonst jeden Status-Effekt (WEAKENED & Co.) sofort wieder plattgemacht.
	if shielded == _shield_was_active:
		return
	_shield_was_active = shielded
	SFX.play_varied("boss_tribunal_shield", -3.0, 0.06)
	for m in _members:
		if not m or not is_instance_valid(m):
			continue
		if m == _compliance_officer:
			continue
		if not m is EnemyBase:
			continue
		## Schild-DR auf dem Special-Slot, Status-System behaelt incoming_* exklusiv.
		(m as EnemyBase).special_damage_multiplier = 0.5 if shielded else 1.0
