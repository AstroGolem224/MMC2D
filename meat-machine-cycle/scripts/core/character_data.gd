## CharacterData Resource: Daten fuer spielbare Charaktere im MMC
## Verwendet als .tres Resource-Files fuer Character Selection System
## Definiert Stats, Passives, UI-Darstellung fuer jeden Charakter
extends Resource
class_name CharacterData

@export var character_name: String = "Unknown"
@export var character_id: String = "unknown"

@export_group("Stats")
@export var max_health: int = 100
@export var movement_speed: int = 200
@export var base_damage: int = 10
@export var pickup_radius: int = 50
@export var crit_chance: float = 0.10
@export var crit_multiplier: float = 1.5
@export var dodge_chance: float = 0.05
@export var armor: float = 5.0

@export_group("UI Display")
@export var portrait_texture: Texture2D
@export var description: String = ""
@export var flavor_text: String = ""
@export var unlock_requirement: String = ""
@export var is_unlocked: bool = true

@export_group("Assets")
@export var spritesheet_path: String = ""
@export var card_sprite_path: String = ""

@export_group("Gameplay")
@export var scene_path: String = ""
## Bevorzugte Upgrade-Tags dieses Charakters (als int-Array von UpgradeData.Tag-Werten).
## Leer = Allrounder (Klaus). Bestimmt Unique-Unlock-Chance (viele Preferred → schneller).
@export var preferred_tags: Array[int] = []
@export var passive_ability_id: String = ""
@export var starting_weapon_id: String = ""
@export var sprite_hframes: int = 6
@export var sprite_vframes: int = 6
@export var sprite_total_frames: int = 0  ## >0: non-directional sheet, cycle all frames
@export var sprite_has_idle_col: bool = false  ## true: Col 0 = Idle, Cols 1..(hframes-1) = Walk loop
@export var passive_damage_mult: float = 1.0
@export var passive_luck: float = 0.0
@export var passive_xp_mult: float = 1.0
