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
var _shapes: Array[CollisionShape2D] = []
var _polys: Array[CollisionPolygon2D] = []


func _ready() -> void:
	# Layer-Trennung verhindert Friendly Fire; Player trifft nur Enemy, Enemy nur Player
	if source_is_player:
		collision_layer = 1 << 5  # Layer 6: Player Hitbox
		collision_mask = 1 << 4   # Layer 5: Enemy Hurtbox
	else:
		collision_layer = 0       # Nothing scans Layer 7; enemy hitboxes detect player Hurtbox via monitoring
		collision_mask = 1 << 3   # Layer 4: Player Hurtbox
		monitorable = false
	_cache_shapes()
	if not monitoring:
		_active = false
		_set_shapes_disabled(true)
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)
	set_physics_process(false)


func _cache_shapes() -> void:
	_shapes.clear()
	_polys.clear()
	for ch in get_children():
		if ch is CollisionShape2D:
			_shapes.append(ch as CollisionShape2D)
		elif ch is CollisionPolygon2D:
			_polys.append(ch as CollisionPolygon2D)


func _set_shapes_disabled(dis: bool) -> void:
	if _shapes.is_empty() and _polys.is_empty() and get_child_count() > 0:
		_cache_shapes()
	if Engine.is_in_physics_frame():
		for s in _shapes:
			if is_instance_valid(s) and s.disabled != dis:
				s.set_deferred("disabled", dis)
		for p in _polys:
			if is_instance_valid(p) and p.disabled != dis:
				p.set_deferred("disabled", dis)
	else:
		for s in _shapes:
			if is_instance_valid(s) and s.disabled != dis:
				s.disabled = dis
		for p in _polys:
			if is_instance_valid(p) and p.disabled != dis:
				p.disabled = dis


func set_active(active: bool) -> void:
	_active = active
	monitoring = active
	monitorable = active if source_is_player else false
	_set_shapes_disabled(not active)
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
	for area_raw: Variant in get_overlapping_areas():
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
