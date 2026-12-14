@tool
## Data-Definition fuer Status-Effekte (GDD §5).
## Instanzen als .tres; referenziert von WeaponData.status_effect + AOEZoneBase.status_to_apply.
class_name StatusEffectData
extends Resource

## SHOCK ans Ende anhängen — Index-Stabilität für bereits serialisierte .tres (status_type als int).
enum StatusType { TOXIC, BURNING, FROZEN, OVERCLOCKED, CORRUPTED, SLOWED, WEAKENED, SILENCED, MARKED, BLEED, CONFUSED, SHOCK }

## Typ des Effekts
@export var status_type: StatusType = StatusType.TOXIC
## DPS fuer DoT-Typen (TOXIC, BURNING). 0 fuer reine Debuffs.
@export var dps: float = 0.0
## Gesamtdauer in Sekunden
@export var duration: float = 3.0
## Tick-Intervall fuer DoT (0 = kein Tick)
@export var tick_rate: float = 0.5
## Additiver Schadens-Bonus auf eingehenden Schaden (FROZEN: 0.3, CORRUPTED: 0.15/Stack)
@export var damage_bonus: float = 0.0
## Max stackbare Instanzen desselben Effekts
@export var max_stacks: int = 1
