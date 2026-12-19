class_name PassivePraktikantenGlueck
extends PassiveEffectBase
## Kosta — Praktikanten-Glueck
## Bei jedem Level-Up: zufaelliger permanenter Stat-Bonus.
## Moegliche Boni: +2% Crit, +5 MoveSpeed, +1% Schaden, +2 Max-HP.
## Boss-Telegraph: Bei Boss-Phasenuebergaengen (HP < 66%/33%) kurze Unsichtbarkeit (1.2s).

enum LuckyBonus { CRIT, SPEED, DAMAGE, HP }

const CRIT_GAIN: float = 0.02
const SPEED_GAIN: float = 5.0
const DAMAGE_GAIN: float = 0.01
const HP_GAIN: float = 2.0
const TELEGRAPH_STEALTH_DURATION: float = 1.2

var _rng: RandomNumberGenerator
var _level_bonuses: Array[LuckyBonus] = []
var _stealth_thresholds: Array[float] = [0.66, 0.33]
var _stealth_timer: float = 0.0


func _on_passive_setup() -> void:
	_rng = RandomNumberGenerator.new()
	_rng.seed = int(Time.get_unix_time_from_system())
	if EventBus:
		EventBus.player_leveled_up.connect(_on_level_up)
		EventBus.boss_hp_changed.connect(_on_boss_hp_changed)
		EventBus.boss_died.connect(_on_boss_died)


func _on_level_up(_new_level: int) -> void:
	if EventBus and not EventBus.is_event_for_player(controller):
		return
	var vals := LuckyBonus.values()
	var bonus: LuckyBonus = vals[_rng.randi() % vals.size()] as LuckyBonus if _rng else vals.pick_random() as LuckyBonus
	_level_bonuses.append(bonus)
	var bonus_text: String = ""
	match bonus:
		LuckyBonus.CRIT:
			stats.crit_chance += CRIT_GAIN
			bonus_text = "+%.0f%% CRIT" % (CRIT_GAIN * 100.0)
		LuckyBonus.SPEED:
			stats.move_speed += SPEED_GAIN
			bonus_text = "+%.0f SPEED" % SPEED_GAIN
		LuckyBonus.DAMAGE:
			stats.damage_multiplier += DAMAGE_GAIN
			bonus_text = "+%.0f%% DMG" % (DAMAGE_GAIN * 100.0)
		LuckyBonus.HP:
			stats.max_hp += HP_GAIN
			if controller and is_instance_valid(controller):
				if controller.health_component:
					controller.health_component.set_max_hp(stats.max_hp, false)
				controller.heal(HP_GAIN)
			if EventBus:
				var prev_ep: Node = EventBus.active_event_player
				EventBus.active_event_player = controller
				EventBus.stats_recalculated.emit()
				EventBus.active_event_player = prev_ep
			bonus_text = "+%.0f MAX HP" % HP_GAIN
	if EventBus and not bonus_text.is_empty():
		var prev_ep2: Node = EventBus.active_event_player
		EventBus.active_event_player = controller
		EventBus.passive_bonus_gained.emit(bonus_text)
		EventBus.active_event_player = prev_ep2


func process(delta: float) -> void:
	if _stealth_timer > 0.0:
		_stealth_timer -= delta
		if _stealth_timer <= 0.0:
			stats.is_stealthed = false


func _on_boss_died() -> void:
	_stealth_thresholds = [0.66, 0.33]


func _on_boss_hp_changed(current: float, max_hp: float) -> void:
	if max_hp <= 0.0:
		return
	var fraction: float = current / max_hp
	for i in range(_stealth_thresholds.size()):
		if fraction <= _stealth_thresholds[i]:
			_stealth_thresholds.remove_at(i)
			stats.is_stealthed = true
			_stealth_timer = TELEGRAPH_STEALTH_DURATION
			if EventBus:
				var prev_ep: Node = EventBus.active_event_player
				EventBus.active_event_player = controller
				EventBus.passive_bonus_gained.emit("STEALTH %.0fs" % TELEGRAPH_STEALTH_DURATION)
				EventBus.active_event_player = prev_ep
			return


func cleanup() -> void:
	stats.is_stealthed = false
	_stealth_timer = 0.0
	var hp_changed := false
	for bonus in _level_bonuses:
		match bonus:
			LuckyBonus.CRIT:
				stats.crit_chance -= CRIT_GAIN
			LuckyBonus.SPEED:
				stats.move_speed -= SPEED_GAIN
			LuckyBonus.DAMAGE:
				stats.damage_multiplier -= DAMAGE_GAIN
			LuckyBonus.HP:
				stats.max_hp -= HP_GAIN
				hp_changed = true
	_level_bonuses.clear()
	if hp_changed and controller and is_instance_valid(controller) and controller.health_component:
		controller.health_component.set_max_hp(stats.max_hp, false)
	if EventBus and EventBus.player_leveled_up.is_connected(_on_level_up):
		EventBus.player_leveled_up.disconnect(_on_level_up)
	if EventBus and EventBus.boss_hp_changed.is_connected(_on_boss_hp_changed):
		EventBus.boss_hp_changed.disconnect(_on_boss_hp_changed)
	if EventBus and EventBus.boss_died.is_connected(_on_boss_died):
		EventBus.boss_died.disconnect(_on_boss_died)
