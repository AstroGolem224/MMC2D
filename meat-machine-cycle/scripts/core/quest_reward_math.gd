class_name QuestRewardMath
extends RefCounted
## Multiply all factors before rounding, including the elite bonus.

const CHEST_COIN_MIN: int = 8
const CHEST_COIN_MAX: int = 12
const CHEST_BASE_XP: int = 20
const ELITE_REWARD_MULT: float = 2.5


static func chest_coin_count(time_mult: float, rng: RandomNumberGenerator) -> int:
	return roundi(rng.randi_range(CHEST_COIN_MIN, CHEST_COIN_MAX) * time_mult)


static func chest_xp_value(time_mult: float) -> int:
	return roundi(CHEST_BASE_XP * time_mult)


static func elite_coin_count(time_mult: float, rng: RandomNumberGenerator) -> int:
	return roundi(rng.randi_range(CHEST_COIN_MIN, CHEST_COIN_MAX) * time_mult * ELITE_REWARD_MULT)


static func elite_xp_value(time_mult: float) -> int:
	return roundi(CHEST_BASE_XP * time_mult * ELITE_REWARD_MULT)
