## BiomeData — editable sidecar for a single biome arena.
## Scraped fields (MAX_ENEMIES etc.) live in the in-memory BiomeView, not here.
@tool
class_name BiomeData
extends Resource

@export var id: StringName
@export var display_name: String
@export var display_order: int = 99            ## Reihenfolge in der Sidebar (niedriger = früher)
@export var arena_main_script: String
@export var tier: String = "medium"           # easy | medium | hard | boss-only
@export_multiline var description: String
@export var tags: PackedStringArray

@export_group("Metric Overrides (dashboard-side; game integration is v1.1)")
## -1 = use scraped value from arena_main.gd; anything else overrides it.
@export var override_max_enemies: int = -1
@export var override_wave_duration: float = -1.0
@export var override_spawn_distance_min: float = -1.0
@export var override_spawn_distance_max: float = -1.0

@export_group("Enemy Pool Overrides (v1.1 will apply at runtime)")
@export var extra_enemy_ids: PackedStringArray
@export var disabled_enemy_ids: PackedStringArray

@export_group("Decoration Pool Overrides")
@export var extra_decoration_ids: PackedStringArray
@export var disabled_decoration_ids: PackedStringArray

@export_group("Destructible Pool Overrides")
@export var extra_destructible_ids: PackedStringArray
@export var disabled_destructible_ids: PackedStringArray

@export_group("Soundtrack")
@export var arena_tracks: Array[AudioStream] = []
@export var boss_tracks: Array[AudioStream] = []

@export_group("Notes")
@export_multiline var notes: String
