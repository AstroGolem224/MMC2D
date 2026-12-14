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


func _ready() -> void:
	# Layer-Trennung verhindert Friendly Fire; Player trifft nur Enemy, Enemy nur Player
	if source_is_player:
		collision_layer = 1 << 5  # Layer 6: Player Hitbox
		collision_mask = 1 << 4   # Layer 5: Enemy Hurtbox
	else:
		collision_layer = 1 << 6  # Layer 7: Enemy Hitbox
		collision_mask = 1 << 3   # Layer 4: Player Hurtbox
	area_entered.connect(_on_area_entered)
	set_physics_process(not source_is_player and contact_tick_interval > 0.0)


func set_active(active: bool) -> void:
	_active = active
	monitoring = active
	monitorable = active
	# Frisch aktivierte Hitbox soll nicht sofort mit vollem Akku ticken (sonst
	# Treffer im selben Frame wie area_entered → Doppelschaden auf einen Eintritt).
	_tick_accum = 0.0


func _physics_process(delta: float) -> void:
	if not _active or not monitoring:
		return
	_tick_accum += delta
	if _tick_accum < contact_tick_interval:
		return
	_tick_accum = 0.0
	for area in get_overlapping_areas():
		if area is Hurtbox:
			_deal_hit(area as Hurtbox)


func _on_area_entered(area: Area2D) -> void:
	if not _active:
		return
	if area is Hurtbox:
		# Tick-Akku zurücksetzen, damit der Nachprüf-Tick nicht direkt nach dem
		# Eintritts-Treffer nochmal feuert.
		_tick_accum = 0.0
		_deal_hit(area as Hurtbox)


func _deal_hit(hurtbox: Hurtbox) -> void:
	# Richtung: von Hitbox zu Hurtbox für konsistenten Knockback
	var direction := (hurtbox.global_position - global_position).normalized()
	# Zur Laufzeit erzeugte Hitboxen (Boss-Kontaktboxen) haben keinen `owner` —
	# dann ist der Parent die korrekte Schadensquelle.
	var source: Node = owner if owner else get_parent()
	hurtbox.receive_hit(damage, knockback_force, direction, source)
