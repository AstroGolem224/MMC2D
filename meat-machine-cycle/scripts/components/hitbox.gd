class_name Hitbox
extends Area2D
## Hitbox: Verursacht Schaden an Hurtboxes beim Kollisions-Eintritt.
##
## Abhängigkeiten: Hurtbox-Klasse.
## Verwendung: Als Child von Waffe/Charakter; source_is_player trennt Spieler/Gegner-Layer.

@export var damage: float = 10.0
@export var knockback_force: float = 100.0
@export var source_is_player: bool = true

## Playtest 20.07.26: `area_entered` feuert bei DAUERHAFTER Überlappung nur EIN Mal.
## Ein Gegner, der den Spieler vor sich herschiebt statt ihn zu verlassen, macht dadurch
## genau einen Treffer im ganzen Kampf (Report: Abteilungsleiter-Boss, Phase 3).
## Gegner-Hitboxen prüfen deshalb periodisch die aktiven Überlappungen nach.
## Spieler-Hitboxen (Projektile, Waffen-Sweeps) behalten die reine Enter-Semantik —
## dort ist Einmal-Treffer-pro-Eintritt gewollt.
## 0.5s entspricht den I-Frames des Spielers (character_controller.start_invincibility),
## ein kürzeres Intervall würde nur ins Leere laufen.
@export var contact_tick_interval: float = 0.5

var _active: bool = true
var _tick_accum: float = 0.0
var _hurtbox_overlaps: int = 0


func _ready() -> void:
	# Layer-Trennung verhindert Friendly Fire; Player trifft nur Enemy, Enemy nur Player
	if source_is_player:
		collision_layer = 1 << 5  # Layer 6: Player Hitbox
		collision_mask = 1 << 4   # Layer 5: Enemy Hurtbox
	else:
		collision_layer = 1 << 6  # Layer 7: Enemy Hitbox
		collision_mask = 1 << 3   # Layer 4: Player Hurtbox
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)
	set_physics_process(false)


func set_active(active: bool) -> void:
	_active = active
	monitoring = active
	monitorable = active
	# Frisch aktivierte Hitbox soll nicht sofort mit vollem Akku ticken (sonst
	# Treffer im selben Frame wie area_entered → Doppelschaden auf einen Eintritt).
	_tick_accum = 0.0
	if not active:
		_hurtbox_overlaps = 0
		set_physics_process(false)


func _physics_process(delta: float) -> void:
	if not _active or not monitoring or _hurtbox_overlaps <= 0 or not CoopManager.should_simulate():
		set_physics_process(false)
		return
	_tick_accum += delta
	if _tick_accum < contact_tick_interval:
		return
	_tick_accum = 0.0
	var found_hurtbox := false
	for area_raw: Variant in get_overlapping_areas().duplicate():
		if is_instance_valid(area_raw) and (area_raw is Hurtbox):
			found_hurtbox = true
			_deal_hit(area_raw as Hurtbox)
	if not found_hurtbox:
		_hurtbox_overlaps = 0
		set_physics_process(false)


func _on_area_entered(area: Area2D) -> void:
	if not _active or not CoopManager.should_simulate():
		return
	if is_instance_valid(area) and (area is Hurtbox):
		if source_is_player == (area as Hurtbox).is_player:
			return
		# Tick-Akku zurücksetzen, damit der Nachprüf-Tick nicht direkt nach dem
		# Eintritts-Treffer nochmal feuert.
		_tick_accum = 0.0
		if not source_is_player and contact_tick_interval > 0.0:
			_hurtbox_overlaps += 1
			set_physics_process(true)
		_deal_hit(area as Hurtbox)


func _on_area_exited(area: Area2D) -> void:
	if is_instance_valid(area) and (area is Hurtbox):
		_hurtbox_overlaps = maxi(0, _hurtbox_overlaps - 1)
		if _hurtbox_overlaps == 0:
			set_physics_process(false)


func _deal_hit(hurtbox: Hurtbox) -> void:
	if not is_instance_valid(hurtbox) or source_is_player == hurtbox.is_player:
		return
	# Richtung: von Hitbox zu Hurtbox für konsistenten Knockback
	var direction := (hurtbox.global_position - global_position).normalized()
	# Zur Laufzeit erzeugte Hitboxen (Boss-Kontaktboxen) haben keinen `owner` —
	# dann ist der Parent die korrekte Schadensquelle.
	var source: Node = owner if owner else get_parent()
	hurtbox.receive_hit(damage, knockback_force, direction, source)
