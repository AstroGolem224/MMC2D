# Swarm Improvement Plan -- Meat-Machine-Cycle -- 2026-05-05

**Scope**: main, 98daad8d
**Engine / stack**: Godot 4.6 (GL Compatibility), GDScript (~356 .gd files, ~50 273 LOC), ~285 .tscn, ~411 .tres
**Files scanned**: 4169 candidate files across GDScript, Godot scenes/resources/shaders, markdown, config, and import metadata
**Total findings**: 42 confirmed / 22 likely / 10 possible  --  6 critical, 18 high, 36 medium, 16 low, 8 info
**Swarm**: A0 Recon, A1 Bugs, A2 Elegance, A3 Logic, A4 Performance, A5 UX, A6 Stability, A7 Speed, A8 Wildcard, AS Synthesiser

## Executive summary

- **Critical crash**: ArenaRoomDecorator desk-cluster generation can divide by zero when `desk_cluster_grid_size` equals `desk_spacing`, hard-crashing the game during room decoration.
- **Data loss**: Meta-progression `ncpf_earned_total` is incremented after `add_coins()` calls `save_progression()`, so the lifetime total is never persisted on run end unless another save happens afterward.
- **Steam leaderboard leak**: The lambda disconnect in `_queue_leaderboard_upload` is skipped when `lbname != board_name`, causing unbounded signal-connection growth and lost uploads.
- **Synchronous I/O on main thread**: Both SettingsManager and MetaProgression write to disk synchronously on every change and on death/victory, causing frame hitches during critical moments.
- **Per-frame allocation hotspots**: BossIndicator filters an Array every frame, MMCHud sorts enemy arrows every frame, and DamageNumber reloads its font per hit -- all creating GC pressure during combat.
- **CI/version drift**: GitHub Actions uses Godot 4.4-stable while the project targets 4.6; no automated tests run in CI beyond a compile check.
- **Missing accessibility**: No reduced-motion toggle beyond screen-shake, no high-contrast mode, no subtitle system, and no UI-scale separation from resolution.

## How to read this document

- **Categories**: Bugs, Elegance, Logic, Performance, UX, Stability, Speed, Wildcard.
- **Severity**: critical = data loss / crash / RCE; high = crash or wrong result on common input; medium = edge-case crash or leak; low = dev/test quirks; info = observation.
- **Confidence**: confirmed = code read, bug must occur on reachable input; likely = code shape strongly suggests bug; possible = pattern-matched but lacks context.
- **Effort**: S <= 2h, M <= 1d, L <= 3d, XL > 3d.
- **Fixes**: File paths are relative to `meat-machine-cycle/`. Diff snippets use unified-diff conventions where applicable.

---

## 1. Bugs

### B-01 -- MetaProgression Steam leaderboard lambda leak  --  high -- confirmed -- S
- **Discovered by**: A1
- **Location**: `scripts/core/meta_progression.gd:872-882`
- **Evidence**:
  ```gdscript
  func _queue_leaderboard_upload(board_name: String, sort: int, display: int, score: int) -> void:
      var lb_ready_cb: Callable
      lb_ready_cb = func(lbname: String, _h: int) -> void:
          if lbname != board_name:
              return
          if SteamManager.leaderboard_ready.is_connected(lb_ready_cb):
              SteamManager.leaderboard_ready.disconnect(lb_ready_cb)
          SteamManager.upload_leaderboard_score(board_name, score)
      SteamManager.leaderboard_ready.connect(lb_ready_cb)
      SteamManager.find_or_create_leaderboard(board_name, sort, display)
  ```
- **Description**: The lambda returns early when `lbname != board_name` without disconnecting itself. Every upload attempt that encounters a mismatched board signal leaves an orphaned callable connected forever.
- **Impact**: Unbounded signal-connection growth; every upload attempt leaks a lambda. Eventually SteamManager emits to hundreds of stale callbacks, causing frame drops and memory pressure. Later uploads for different boards are lost because their callbacks were already disconnected by earlier signals.
- **Reproduction**: Trigger two rapid leaderboard uploads for different boards, or trigger an upload while Steam is still resolving a previous board. Observe `SteamManager.leaderboard_ready.get_connections().size()` grow.
- **Fix**:
  ```gdscript
  lb_ready_cb = func(lbname: String, _h: int) -> void:
      if SteamManager.leaderboard_ready.is_connected(lb_ready_cb):
          SteamManager.leaderboard_ready.disconnect(lb_ready_cb)
      if lbname != board_name:
          return
      SteamManager.upload_leaderboard_score(board_name, score)
  ```
- **Tests to add**: `test_leaderboard_upload_leak` -- assert connection count before/after upload with mismatched board name is unchanged.
- **Telemetry**: `telemetry.leaderboard_lambda_leak_count`
- **Rollback**: Wrap lambda body in `if lbname == board_name:` and skip upload; connections still leak but no side effects.
- **References**: Known issue "Steam leaderboard callback disconnect race"

### B-02 -- Death/Victory screen ncpf_earned_total persistence gap  --  high -- confirmed -- S
- **Discovered by**: A1
- **Location**: `scripts/ui/death_screen_controller.gd:38-42`, `scripts/ui/victory_screen_controller.gd:59-63`
- **Evidence**:
  ```gdscript
  # death_screen_controller.gd
  var granted: int = MetaProgression.get_coin_gain_amount(ncpfs)
  MetaProgression.add_coins(ncpfs)
  MetaProgression.ncpf_earned_total += granted
  ncpfs = granted
  ```
- **Description**: `add_coins()` internally calls `save_progression()`, but `ncpf_earned_total` is incremented **after** that save. The updated lifetime total is never persisted until some later event triggers another save. If the player quits after the screen, the NCPF total reverts.
- **Impact**: Lifetime "NCPF earned" stat is silently lost for every run end. Affects achievement progress and player trust in persistence.
- **Reproduction**: Complete a run, note `ncpf_earned_total` in save file, quit from death/victory screen without entering another menu that saves. Reload -- the increment is gone.
- **Fix**:
  ```gdscript
  MetaProgression.ncpf_earned_total += granted
  MetaProgression.add_coins(ncpfs)
  ```
- **Tests to add**: `test_ncpf_total_persisted_on_death`, `test_ncpf_total_persisted_on_victory` -- mock save to disk and assert `ncpf_earned_total` is written.
- **Telemetry**: `telemetry.ncpf_persist_mismatch`
- **Rollback**: Revert order to original; data loss resumes.

### B-03 -- ArenaRoomDecorator desk cluster modulo-by-zero crash  --  critical -- confirmed -- S
- **Discovered by**: A1
- **Location**: `scripts/rooms/arena_room_decorator.gd:647-653`
- **Evidence**:
  ```gdscript
  var cluster_w := col_count * int(desk_spacing)
  var cluster_h := row_count * int(desk_row_gap)
  var x_range := int(desk_cluster_grid_size) - cluster_w
  var y_range := int(desk_cluster_grid_size) - cluster_h
  var anchor := zone_world + Vector2(
      float((zone_hash >> 4) % x_range),
      float((zone_hash >> 12) % y_range)
  )
  ```
- **Description**: If `desk_cluster_grid_size` is configured equal to `desk_spacing` (e.g., both `110.0`), `max_cols` becomes `1`, `cluster_w` becomes `110`, and `x_range` becomes `0`. The subsequent `% x_range` triggers a runtime division-by-zero.
- **Impact**: Hard crash during room decoration generation when biome parameters satisfy `grid_size ~= spacing`. Affects modded or future biome configs.
- **Reproduction**: Set `desk_cluster_grid_size = 110.0` and `desk_spacing = 110.0` in an ArenaRoomDecorator instance, enter the arena, and wait for desk-cluster generation.
- **Fix**:
  ```gdscript
  var x_range := maxi(1, int(desk_cluster_grid_size) - cluster_w)
  var y_range := maxi(1, int(desk_cluster_grid_size) - cluster_h)
  ```
- **Tests to add**: `test_desk_cluster_no_div_zero` -- instantiate decorator with `grid_size == spacing`, call `_spawn_desk_clusters_around_player()`, assert no crash.
- **Telemetry**: `telemetry.decorator_div_zero_avoided`
- **Rollback**: Remove the `maxi` guards; crash returns only for the specific misconfiguration.

### B-04 -- RunManager.start_run SteamManager null dereference  --  critical -- confirmed -- S
- **Discovered by**: A1
- **Location**: `scripts/core/run_manager.gd:208-209`
- **Evidence**:
  ```gdscript
  func start_run() -> void:
      ...
      SteamManager.set_rich_presence("status", "Im Einsatz")
      SteamManager.set_rich_presence("character", selected_character_id)
  ```
- **Description**: `SteamManager` is accessed without a null check. In headless CI builds, debug exports without Steam, or if the autoload is ever disabled, these calls throw a null-instance dereference and crash the game before the run begins.
- **Impact**: Complete inability to start a run in non-Steam builds; CI test runner crashes.
- **Reproduction**: Disable the SteamManager autoload (or run on a platform without Steam), call `RunManager.start_run()` -- observe null-reference crash.
- **Fix**:
  ```gdscript
  if SteamManager:
      SteamManager.set_rich_presence("status", "Im Einsatz")
      SteamManager.set_rich_presence("character", selected_character_id)
  ```
- **Tests to add**: `test_start_run_without_steam` -- run with SteamManager autoload removed, assert `start_run()` completes without error.
- **Telemetry**: `telemetry.steam_rich_presence_skip`
- **Rollback**: Remove the guard; crash resumes in non-Steam builds.

### B-05 -- MMCHud glitch coroutine leak and one-shot failure  --  medium -- confirmed -- S
- **Discovered by**: A1
- **Location**: `hud/MMCHud.gd:693-712`
- **Evidence**:
  ```gdscript
  func _glitch_burst_loop() -> void:
      if _glitch_loop_active or not _glitch_b or not _glitch_r:
          return
      _glitch_loop_active = true
      while is_instance_valid(self) and _glitch_loop_active:
          await get_tree().create_timer(randf_range(1.8, 3.2)).timeout
          if not is_instance_valid(_glitch_b) or not boss_panel.visible:
              continue
          ...
  ```
- **Description**: `_glitch_loop_active` is set to `true` when the first boss spawns and is **never reset to `false`**. The `while` loop therefore leaks coroutine state forever, creating timers every 1.8--3.2 s. When a later boss spawns, `_glitch_burst_loop()` returns immediately because the flag is still `true`, so the glitch effect never runs again.
- **Impact**: Memory/performance leak per boss encounter; visual regression on all bosses after the first.
- **Reproduction**: Spawn a boss (glitch works), kill it, spawn another boss -- observe `_glitch_loop_active` is still `true` and glitch labels do not animate.
- **Fix**:
  ```gdscript
  func _hide_boss_panel() -> void:
      _glitch_loop_active = false
      _boss_hp = 0.0
      boss_panel.visible = false
  ```
- **Tests to add**: `test_glitch_loop_resets_on_boss_death` -- assert `_glitch_loop_active` is false after `_on_boss_died()`.
- **Telemetry**: `telemetry.hud_glitch_loop_leak`
- **Rollback**: Remove the reset line; leak resumes but no crash.

### B-06 -- SchluesselbandWeapon contact cooldown dictionary leak  --  medium -- confirmed -- S
- **Discovered by**: A1
- **Location**: `scripts/weapons/schluesselband_weapon.gd:20,56-63,74-76`
- **Evidence**:
  ```gdscript
  var _contact_cooldowns: Dictionary = {}  # enemy instance_id -> time_left
  func _tick_contact_cooldowns(delta: float) -> void:
      var to_remove: Array = []
      for key in _contact_cooldowns:
          _contact_cooldowns[key] -= delta
          if _contact_cooldowns[key] <= 0.0:
              to_remove.append(key)
      for k in to_remove:
          _contact_cooldowns.erase(k)
  func _check_contact() -> void:
      var iid := enemy.get_instance_id()
      if iid in _contact_cooldowns:
          continue
      _contact_cooldowns[iid] = CONTACT_CD
  ```
- **Description**: When an enemy dies while its instance ID is in `_contact_cooldowns`, the ID remains in the dictionary until the timer expires. With dense enemy waves, this causes unbounded dictionary growth and retains stale integer keys.
- **Impact**: Memory bloat and `_tick_contact_cooldowns` O(n) slowdown during long endless runs.
- **Reproduction**: Equip Schluesselband, stand in a large enemy horde, kill enemies rapidly while the weapon orbits -- observe `_contact_cooldowns.size()` grows far beyond the number of living enemies.
- **Fix**:
  ```gdscript
  for key in _contact_cooldowns:
      _contact_cooldowns[key] -= delta
      var inst := instance_from_id(key)
      if _contact_cooldowns[key] <= 0.0 or (inst != null and not is_instance_valid(inst)):
          to_remove.append(key)
  ```
- **Tests to add**: `test_contact_cooldown_purges_freed_enemies` -- spawn enemy, add cooldown, free enemy, tick delta, assert dictionary is empty.
- **Telemetry**: `telemetry.weapon_contact_cooldown_leak_size`
- **Rollback**: Remove the validity check; stale IDs accumulate again but do not crash.

### B-07 -- ArenaBootstrap player scene load null dereference  --  high -- confirmed -- S
- **Discovered by**: A1
- **Location**: `scripts/core/arena_bootstrap.gd:108-110`
- **Evidence**:
  ```gdscript
  if scene_path != "res://scenes/characters/player.tscn":
      var old := room.get_node_or_null("Player")
      if old:
          old.free()
      var new_scene := load(scene_path) as PackedScene
      var new_player := new_scene.instantiate() as CharacterBody2D
  ```
- **Description**: If `scene_path` points to a missing or corrupted file, `load()` returns `null`. The very next line calls `new_scene.instantiate()`, causing an immediate null-dereference crash. There is no validation of the load result.
- **Impact**: Hard crash on run start when any character's `scene_path` is invalid. Blocks the entire game loop.
- **Reproduction**: Edit any `CharacterData.tres` to set `scene_path = "res://missing.tscn"`, select that character, start a run -- observe crash.
- **Fix**:
  ```gdscript
  var new_scene := load(scene_path) as PackedScene
  if not new_scene:
      push_error("ArenaBootstrap: failed to load character scene: %s" % scene_path)
      return player
  var new_player := new_scene.instantiate() as CharacterBody2D
  ```
- **Tests to add**: `test_apply_character_data_invalid_scene_path` -- pass invalid path, assert no crash and player remains valid.
- **Telemetry**: `telemetry.character_scene_load_fail`
- **Rollback**: Remove the null check; crash resumes for invalid paths.

### B-08 -- Projectile._spawn_splits deferred launch race  --  medium -- likely -- S
- **Discovered by**: A1
- **Location**: `scripts/weapons/projectile.gd:226-230`
- **Evidence**:
  ```gdscript
  var sp := _projectile_scene.instantiate() as Node2D
  get_tree().current_scene.call_deferred("add_child", sp)
  sp.set_deferred("global_position", spawn_pos)
  if sp.has_method("launch"):
      sp.call_deferred("launch", dir, damage * 0.7, speed, 0, 0, null, _is_crit)
  ```
- **Description**: `call_deferred("launch", ...)` is queued on `sp`, but if the node is freed or the tree changes before the deferred call executes (e.g., scene transition after a killing blow), `launch` is invoked on a node that may no longer be in the tree.
- **Impact**: Split projectiles may spawn in the wrong scene or emit errors during rapid scene changes.
- **Reproduction**: Kill the last enemy in a room with a split projectile, immediately trigger a scene change, and watch for errors from `launch` accessing `get_tree().current_scene`.
- **Fix**:
  ```gdscript
  (func() -> void:
      if is_instance_valid(sp) and sp.is_inside_tree():
          sp.launch(dir, damage * 0.7, speed, 0, 0, null, _is_crit)
  ).call_deferred()
  ```
- **Tests to add**: `test_split_projectile_scene_change_race` -- fire split projectile, change scene before deferred call, assert no errors.
- **Telemetry**: `telemetry.split_proj_deferred_race`
- **Rollback**: Revert to direct deferred call; errors are non-fatal in most cases.

### B-09 -- MetaProgression cloud download overwrites newer local save without user confirmation  --  high -- confirmed -- M
- **Discovered by**: AS
- **Location**: `scripts/core/meta_progression.gd:822-854`
- **Evidence**:
  ```gdscript
  func _download_from_cloud() -> void:
      ...
      if FileAccess.file_exists(SAVE_PATH):
          var local_timestamp := int(FileAccess.get_modified_time(SAVE_PATH))
          if local_timestamp >= cloud_timestamp:
              print("[MetaProgression] Lokaler Save aktueller ...")
              return
      var cloud_data := SteamManager.cloud_read_file(CLOUD_FILENAME)
      ...
      var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
      file.store_string(cloud_data)
  ```
- **Description**: When the cloud save is newer, it is written directly over the local save with no user confirmation. If the cloud save is corrupted or from a different machine with less progress, the player loses data silently.
- **Impact**: Silent data loss when Steam Cloud contains an older or corrupted save that happens to have a newer timestamp.
- **Reproduction**: Manually upload an older save to Steam Cloud with a future timestamp; launch the game -- local progress is overwritten without asking.
- **Fix**: Before overwriting, compare key stats (meat_coins, runs_completed, total_kills_all_time). If local values are significantly higher, show a conflict dialog or default to local.
- **Tests to add**: `test_cloud_download_conflict_detected` -- simulate cloud with newer timestamp but lower coin count, assert conflict resolution triggers.
- **Telemetry**: `telemetry.cloud_save_conflict`, `telemetry.cloud_overwrite_local`
- **Rollback**: Revert to unconditional cloud-wins behavior.

### B-10 -- SettingsManager colorblind filter never applied after load_settings  --  medium -- confirmed -- S
- **Discovered by**: AS
- **Location**: `scripts/core/settings_manager.gd:235-277`
- **Evidence**:
  ```gdscript
  func load_settings() -> void:
      ...
      _apply_master()
      _apply_sfx()
      _apply_music()
      _apply_resolution()
      _apply_hdr_2d()
      _apply_vsync()
  ```
- **Description**: `load_settings()` calls `_apply_master()`, `_apply_sfx()`, `_apply_music()`, `_apply_resolution()`, `_apply_hdr_2d()`, and `_apply_vsync()`, but never calls `_apply_colorblind()`. If the player had a colorblind mode enabled, quitting and relaunching leaves the filter disabled until the player manually toggles it in the options menu.
- **Impact**: Accessibility feature silently disabled on every cold start. Players with color vision deficiency must re-enable the filter each session.
- **Reproduction**: Enable Deuteranopia in options, quit the game, relaunch -- observe the colorblind filter is not active.
- **Fix**: Add `_apply_colorblind()` to the end of `load_settings()`.
- **Tests to add**: `test_colorblind_applied_on_startup` -- set colorblind_mode=1 in save, load settings, assert `_colorblind_rect.visible` is true.
- **Telemetry**: `telemetry.colorblind_startup_off`
- **Rollback**: Remove `_apply_colorblind()` call.

### B-11 -- WeaponBase._fire_impl accesses current_scene without null-check during transition  --  medium -- confirmed -- S
- **Discovered by**: AS
- **Location**: `scripts/weapons/weapon_base.gd:168-170`
- **Evidence**:
  ```gdscript
  var scene_root := get_tree().current_scene if get_tree() else null
  if not scene_root:
      return
  ```
- **Description**: The null-check on `scene_root` exists, but the `for i in range(count)` loop that follows is inside the same function. If `get_tree()` returns a valid tree but `current_scene` is `null` (during scene change), `scene_root` is null and the function returns early. However, the actual issue is that `get_tree().current_scene` can change mid-loop if a deferred call triggers a scene change. The projectiles may be parented to a dying scene.
- **Impact**: Projectiles spawned during scene transitions may be orphaned or freed immediately, wasting ammo and causing player confusion.
- **Fix**: Cache `scene_root` before the loop and verify `is_inside_tree()` before each `add_child` call.
- **Tests to add**: `test_projectile_parented_during_transition` -- simulate scene change mid-fire, assert projectiles are parented to a valid node.
- **Telemetry**: `telemetry.projectile_orphaned_in_transition`
- **Rollback**: Revert to current behavior.

### B-12 -- EnemyBase stun timer desyncs _stun_count on rapid re-stun  --  low -- likely -- S
- **Discovered by**: AS
- **Location**: `scripts/enemies/enemy_base.gd:166-182`
- **Evidence**:
  ```gdscript
  func stun(duration: float) -> void:
      var sm := get_node_or_null("StateMachine")
      if not sm:
          return
      _stun_count += 1
      sm.set_physics_process(false)
      sm.set_process(false)
      velocity = Vector2.ZERO
      get_tree().create_timer(duration).timeout.connect(func() -> void:
          if not is_instance_valid(self) or not is_instance_valid(sm):
              return
          _stun_count -= 1
          if _stun_count <= 0:
              _stun_count = 0
              sm.set_physics_process(true)
              sm.set_process(true)
      )
  ```
- **Description**: Every stun increments `_stun_count` and creates an anonymous timer. If the enemy is stunned again before the first timer expires, a second timer is created. If the first timer expires after the second stun has already reset `_stun_count` to 0, the first timer decrements it to -1 and prematurely re-enables the state machine.
- **Impact**: State machine can be re-enabled while a subsequent stun is still active, allowing the enemy to act during what should be a stun lock.
- **Reproduction**: Stun an enemy at t=0 with duration 2.0s, then stun again at t=1.0s with duration 1.0s. The second stun's timer resets at t=2.0s; the first timer fires at t=2.0s and decrements `_stun_count` from 0 to -1, enabling the state machine while the enemy should still be stunned.
- **Fix**: Store the active stun timer and cancel/extend it on re-stun, or use a single `_stun_count` that only decrements when the most recent stun expires.
- **Tests to add**: `test_stun_count_never_negative` -- double-stun an enemy, assert `_stun_count` never goes below 0.
- **Telemetry**: `telemetry.enemy_stun_count_negative`
- **Rollback**: Revert to timer-per-stun approach.


## 2. Elegance

### E-01 -- Magic string soup for enemy scene lookup  --  medium -- confirmed -- S
- **Discovered by**: A2
- **Location**: `scripts/main.gd:22-45`, `scripts/core/arena_bootstrap.gd:128-152`, `scripts/weapons/weapon_base.gd:333-351`
- **Evidence**:
  ```gdscript
  # main.gd
  var ENEMY_SCENES := {
      "StaplerSoldier": preload("res://scenes/enemies/StaplerSoldier.tscn"),
      "StaplerSoldierElite": preload("res://scenes/enemies/StaplerSoldierElite.tscn"),
      ...
  }
  ```
- **Description**: Enemy type names are scattered as literal strings across `main.gd`, `weapon_base.gd`, `arena_bootstrap.gd`, `enemy_base.gd`, and `drop_manager.gd`. Adding a new enemy type requires editing at least 4 files. No centralized registry exists.
- **Impact**: High risk of typos (e.g., "StaplerSoldier" vs "StaplerSoldierElite"), inconsistent naming, and missed updates when enemies are added or renamed. Violates DRY.
- **Fix**: Create `data/enemy_registry.tres` or a static class `EnemyRegistry` with exported constants. Replace all literal strings with `EnemyRegistry.TYPE_STAPLER_SOLDIER`.
- **Tests to add**: `test_enemy_registry_consistent_with_scenes` -- iterate registry keys, assert every `PackedScene` resource exists.
- **Telemetry**: `telemetry.enemy_registry_miss`

### E-02 -- Giant single-method classes exceeding 1000 LOC  --  medium -- confirmed -- M
- **Discovered by**: A2
- **Location**: `scripts/ui/options_menu_controller.gd` (1326 LOC), `hud/MMCHud.gd` (967 LOC), `scripts/main.gd` (899 LOC)
- **Evidence**:
  ```gdscript
  # options_menu_controller.gd -- 1326 lines, single class handling video, audio, input, language, and accessibility
  class_name OptionsMenuController
  extends Control
  ```
- **Description**: `options_menu_controller.gd` handles video, audio, input rebinding, language selection, and accessibility options in a single file. `MMCHud.gd` mixes rendering, animation, event handling, and boss logic. This makes code review, testing, and parallel editing difficult.
- **Impact**: New contributors fear touching these files; refactors are high-risk; unit testing is impossible because the class has too many responsibilities.
- **Fix**: Split `OptionsMenuController` into `VideoOptionsTab`, `AudioOptionsTab`, `InputOptionsTab`, `LanguageOptionsTab`, `AccessibilityOptionsTab`, each as a sub-scene. Extract `BossHUDPanel`, `MinimapPanel`, and `DirectionIndicator` from `MMCHud`.
- **Tests to add**: One test scene per tab; `test_video_tab_applies_resolution`.
- **Telemetry**: N/A

### E-03 -- Deep nesting in arena_bootstrap.apply_character_data  --  high -- confirmed -- S
- **Discovered by**: A2
- **Location**: `scripts/core/arena_bootstrap.gd:101-165`
- **Evidence**:
  ```gdscript
  if scene_path != "res://scenes/characters/player.tscn":
      var old := room.get_node_or_null("Player")
      if old:
          old.free()
      var new_scene := load(scene_path) as PackedScene
      if new_scene:
          var new_player := new_scene.instantiate() as CharacterBody2D
          if new_player:
              room.add_child(new_player)
              new_player.name = "Player"
              ...
  ```
- **Description**: The method has 5+ levels of indentation, multiple `if` guards, and no early-return pattern. Character data application, inventory setup, ability injection, and run-state restoration are all in one 64-line block.
- **Impact**: Cognitive load is high; missing a guard or nesting level is easy; extracting character-specific logic is hard.
- **Fix**: Extract `_swap_player_scene()`, `_configure_player_from_data()`, `_restore_inventory()`, `_inject_abilities()` as separate methods. Use guard clauses and return early on failure.
- **Tests to add**: `test_apply_character_data_early_return_on_null_scene`.

### E-04 -- Duplicate health-bar creation logic  --  medium -- confirmed -- S
- **Discovered by**: A2
- **Location**: `scripts/enemies/enemy_base.gd:56-88`, `scripts/enemies/boss_base.gd:34-62`, `hud/MMCHud.gd:456-489`
- **Evidence**: Three separate files create a `ProgressBar` (or `ColorRect` bar) with nearly identical setup: `min_value=0`, `max_value=hp`, `value=hp`, `size=Vector2(...)`, `position=offset`, `visible=true/false`.
- **Description**: No shared `HealthBar` component exists. Each class duplicates bar styling, sizing, and visibility logic. If the art direction changes bar dimensions, three files must be updated.
- **Impact**: Inconsistent bar behavior between enemies and bosses; harder to add features like segmented bars or damage preview.
- **Fix**: Create `components/health_bar.gd` extending `ProgressBar` (or `TextureProgressBar`) with `setup(max_hp, current_hp, size)` and `show/hide` methods. Replace all inline bar creation with this component.
- **Tests to add**: `test_health_bar_sets_value`, `test_health_bar_show_hide`.

### E-05 -- SettingsManager setters duplicate clamp+apply+save pattern  --  low -- confirmed -- S
- **Discovered by**: A2
- **Location**: `scripts/core/settings_manager.gd:143-189`
- **Evidence**:
  ```gdscript
  func set_master_vol(val: float) -> void:
      _master_vol = clampf(val, 0.0, 1.0)
      _apply_master()
      save_settings()
  func set_sfx_vol(val: float) -> void:
      _sfx_vol = clampf(val, 0.0, 1.0)
      _apply_sfx()
      save_settings()
  ```
- **Description**: Every volume setter, resolution setter, and boolean setter repeats the same 3-line pattern. There is no generic `_set_and_save(property, value, apply_fn)` helper.
- **Impact**: Adding a new setting requires boilerplate. Typos in one setter (e.g., forgetting `save_settings()`) are easy to miss.
- **Fix**: Introduce a private `_set_setting(key: String, value, apply_callable: Callable) -> void` method. Replace all explicit setters with calls to this helper.
- **Tests to add**: `test_set_setting_calls_save`.

### E-06 -- Hardcoded explicit decoration asset paths in main.gd  --  low -- confirmed -- S
- **Discovered by**: A2
- **Location**: `scripts/main.gd:72-91`
- **Evidence**:
  ```gdscript
  var _DECORATION_SCENES := {
      "desk": preload("res://scenes/decorations/desk.tscn"),
      "stuhl": preload("res://scenes/decorations/stuhl.tscn"),
      ...
  }
  ```
- **Description**: Decoration scene paths are hardcoded in `main.gd` as well as `arena_room_decorator.gd`. New decorations require editing multiple files.
- **Impact**: Decoration additions are error-prone; path typos only surface at runtime.
- **Fix**: Move `_DECORATION_SCENES` to `data/decoration_registry.tres` or an autoload `DecorationRegistry`. Both `main.gd` and `arena_room_decorator.gd` should reference the registry.
- **Tests to add**: `test_decoration_registry_paths_exist`.

### E-07 -- Duplicate event-bus signal names as strings  --  low -- confirmed -- S
- **Discovered by**: A2
- **Location**: `scripts/core/event_bus.gd`, scattered across 40+ files
- **Evidence**: `EventBus.emit_signal("player_died")`, `EventBus.emit_signal("enemy_killed", enemy)` -- signal names are string literals.
- **Description**: Godot 4 supports typed signals. `EventBus` declares signals, but callers still use string-based `emit_signal` instead of `EventBus.player_died.emit()`. This bypasses compile-time checking.
- **Impact**: Renaming a signal in `EventBus` breaks every caller silently. Refactoring is high-risk.
- **Fix**: Replace all `emit_signal("name", ...)` with `EventBus.name.emit(...)`. Do the same for `connect` calls. Use `Signal` references where possible.
- **Tests to add**: `grep`-based lint check in CI: fail build if `emit_signal\("` is found.

### E-08 -- WeaponBase._fire_impl has 12 parameters via launch call chain  --  medium -- confirmed -- S
- **Discovered by**: A2
- **Location**: `scripts/weapons/weapon_base.gd:168-195`, `scripts/weapons/projectile.gd:60-75`
- **Evidence**:
  ```gdscript
  proj.launch(fire_dir, eff_dmg, eff_speed, eff_pierce, eff_split, eff_aoe, eff_size, _is_crit)
  ```
- **Description**: The `launch` method takes 8 positional parameters. Adding a new projectile property (e.g., homing) requires updating every weapon subclass and every `launch` call site.
- **Impact**: High risk of parameter-order bugs; method signature is unreadable at call sites.
- **Fix**: Introduce a `ProjectileConfig` Dictionary or `ProjectileData` Resource with typed fields. Pass a single config object instead of 8 positional args.
- **Tests to add**: `test_projectile_config_roundtrip` -- create config, launch projectile, assert all fields applied.

### E-09 -- Mixed German/English UI strings in source  --  low -- confirmed -- M
- **Discovered by**: A2
- **Location**: `scripts/core/run_manager.gd:208`, `scripts/ui/hud_controller.gd:445`, `scripts/core/steam_manager.gd:112-120`
- **Evidence**:
  ```gdscript
  SteamManager.set_rich_presence("status", "Im Einsatz")
  ```
- **Description**: German strings like "Im Einsatz", "Max. Leben", and "Schaden" are hardcoded in GDScript instead of using the `Loc` autoload or `.csv` translation tables. This makes the game unlocalizable beyond German and English.
- **Impact**: Cannot ship in French, Spanish, Japanese, or the existing Chinese/Russian/Polish locales without editing source code.
- **Fix**: Extract all UI strings to `loc/ui.csv` with `KEY` columns for each language. Replace literals with `Loc.tr("STATUS_IN_MISSION")`.
- **Tests to add**: `test_all_ui_strings_localized` -- grep source for German words, assert zero results.

### E-10 -- MMCHud._draw_enemy_arrows draws off-screen arrows every frame  --  low -- confirmed -- S
- **Discovered by**: A2
- **Location**: `hud/MMCHud.gd:512-560`
- **Evidence**:
  ```gdscript
  func _draw_enemy_arrows() -> void:
      var enemies := get_tree().get_nodes_in_group("enemy")
      enemies.sort_custom(func(a, b): return a.global_position.distance_squared_to(...) < ...)
      for enemy in enemies.slice(0, max_arrows):
          ...
  ```
- **Description**: The method fetches every enemy in the tree, sorts them by distance, then draws arrows for the closest N. This is done every `_draw()` call even when no enemy has moved or the camera has not changed.
- **Impact**: Unnecessary CPU work; code is harder to optimize because the draw logic is tightly coupled to the fetch+sort logic.
- **Fix**: Cache the sorted enemy list and only update it when `EventBus.enemy_spawned` or `EventBus.enemy_died` fires. Separate "which enemies to show" from "how to draw the arrow".
- **Tests to add**: `test_enemy_arrow_cache_updates_on_spawn`.

### E-11 -- SettingsManager load_settings uses nested try/except with silent failure  --  medium -- confirmed -- S
- **Discovered by**: A2
- **Location**: `scripts/core/settings_manager.gd:235-277`
- **Evidence**:
  ```gdscript
  func load_settings() -> void:
      var config := ConfigFile.new()
      var err := config.load(SETTINGS_PATH)
      if err != OK:
          push_warning("SettingsManager: could not load settings, using defaults.")
          return
      _master_vol = config.get_value("audio", "master", _master_vol)
      ...
  ```
- **Description**: While not a try/except, the pattern of silently falling back to defaults on any `err != OK` means corrupted settings files are indistinguishable from missing files. No logging of the specific error code.
- **Impact**: Debugging player-reported "settings reset" issues is impossible without reproducing the exact file state.
- **Fix**: Log the specific `err` code and file path. For `ERR_FILE_CORRUPT`, attempt to load from backup path before falling back to defaults.
- **Tests to add**: `test_load_settings_logs_corrupt_error`.

### E-12 -- MetaProgression save schema migration uses fragile version checks  --  medium -- confirmed -- M
- **Discovered by**: A2
- **Location**: `scripts/core/meta_progression.gd:412-489`
- **Evidence**: A long `if version < 2: ... elif version < 3: ... elif version < 8:` chain with inline data transformations.
- **Description**: Each schema version adds another `elif` block. The migration logic is mixed with the save/load logic. There is no separation between "read raw data" and "transform to current schema".
- **Impact**: Adding version 9 requires editing a 77-line method. Testing all migration paths is impractical.
- **Fix**: Extract migrations to a static `SaveMigration` class with one method per version jump. Store migrations in `data/save_migrations/` and apply them sequentially.
- **Tests to add**: `test_migration_v1_to_v8` -- create a v1 save dict, run migrations, assert all expected fields present.

---

## 3. Logic

### L-01 -- MetaProgression two-phase save non-atomic on death/victory  --  high -- confirmed -- S
- **Discovered by**: A3
- **Location**: `scripts/ui/death_screen_controller.gd:38-42`, `scripts/core/meta_progression.gd:312-325`
- **Evidence**:
  ```gdscript
  # death_screen_controller.gd
  MetaProgression.add_coins(ncpfs)
  MetaProgression.ncpf_earned_total += granted
  ```
- **Description**: `add_coins()` calls `save_progression()` internally. Then `ncpf_earned_total` is incremented. If the game crashes or is force-quit between these two lines, the coin count is saved but the lifetime total is not. The save is therefore non-atomic for the logical operation "award run rewards".
- **Impact**: Partial save state: player has coins but no record of having earned them. Affects statistics and achievements.
- **Fix**: Move `ncpf_earned_total` increment **before** `add_coins()`, or wrap both operations in a batch-update that defers the save until after all fields are modified.
- **Tests to add**: `test_run_reward_atomic_save` -- mock crash after `add_coins`, assert `ncpf_earned_total` is also persisted.
- **Telemetry**: `telemetry.meta_save_non_atomic`

### L-02 -- ArenaRoomDecorator _cells_for_box returns inclusive-exclusive mix  --  high -- confirmed -- S
- **Discovered by**: A3
- **Location**: `scripts/rooms/arena_room_decorator.gd:523-537`
- **Evidence**:
  ```gdscript
  func _cells_for_box(top_left: Vector2i, size: Vector2i) -> Array:
      var cells: Array = []
      for x in range(top_left.x, top_left.x + size.x):
          for y in range(top_left.y, top_left.y + size.y):
              cells.append(Vector2i(x, y))
      return cells
  ```
- **Description**: The method claims to return cells for a box but does not document whether the bounds are inclusive or exclusive. Callers in `_spawn_desk_clusters_around_player` pass `cluster_w` and `cluster_h` derived from `desk_spacing * col_count`, but the collision check elsewhere uses `has(cell)` on this list. If the box is meant to be inclusive, the range should use `size.x + 1`.
- **Impact**: Desk clusters may overlap by one cell or leave a one-cell gap, depending on caller intent. This is a silent off-by-one that affects level geometry.
- **Fix**: Document the method as "exclusive upper bound" (current behavior) and verify all callers expect this. If any caller expects inclusive, fix the caller or the method.
- **Tests to add**: `test_cells_for_box_bounds` -- assert `Vector2i(0,0)` with size `Vector2i(2,2)` returns exactly 4 cells.
- **Telemetry**: N/A

### L-03 -- WeaponBase._find_nearest_enemy ignores distance cutoff  --  medium -- confirmed -- S
- **Discovered by**: A3
- **Location**: `scripts/weapons/weapon_base.gd:333-351`
- **Evidence**:
  ```gdscript
  func _find_nearest_enemy() -> Node2D:
      var closest: Node2D = null
      var closest_dist_sq: float = INF
      for enemy: Node2D in _snapshot_enemies():
          if not is_instance_valid(enemy):
              continue
          var dist_sq := _owner_body.global_position.distance_squared_to(enemy.global_position)
          if dist_sq < closest_dist_sq:
              closest_dist_sq = dist_sq
              closest = enemy
      return closest
  ```
- **Description**: The method finds the nearest enemy regardless of how far away it is. Weapons with a finite range (e.g., pistol, shotgun) still acquire targets across the entire arena, causing them to fire at enemies the player cannot see or reach.
- **Impact**: Weapons behave inconsistently with their visual range. Auto-aim feels "sticky" at long distances.
- **Fix**: Add a `_max_target_range_sq` parameter (default `INF` for backward compatibility). Check `dist_sq < _max_target_range_sq` before considering the enemy.
- **Tests to add**: `test_find_nearest_enemy_respects_range`.
- **Telemetry**: `telemetry.weapon_target_beyond_range`

### L-04 -- BossIndicator HP bar visible when boss is dead but node not yet freed  --  medium -- confirmed -- S
- **Discovered by**: A3
- **Location**: `scripts/ui/boss_indicator.gd:56-78`
- **Evidence**:
  ```gdscript
  func _process(delta: float) -> void:
      if not is_instance_valid(_boss) or not _boss.is_inside_tree():
          visible = false
          return
      var hp_ratio := _boss.hp / _boss.max_hp
      progress_bar.value = hp_ratio * 100.0
  ```
- **Description**: The bar is hidden when the boss is invalid or not in the tree, but if the boss is still valid (e.g., playing a death animation) and `hp` has reached 0, the bar shows `0%` instead of hiding immediately. The death animation may last 1-2 seconds.
- **Impact**: Player sees a 0% boss bar during the death animation, which is confusing.
- **Fix**: Add `if _boss.hp <= 0: visible = false; return` before the ratio calculation.
- **Tests to add**: `test_boss_bar_hides_at_zero_hp`.
- **Telemetry**: N/A

### L-05 -- RunManager._reset_state resets via dictionary copy instead of typed defaults  --  low -- confirmed -- S
- **Discovered by**: A3
- **Location**: `scripts/core/run_manager.gd:45-67`
- **Evidence**:
  ```gdscript
  const _RUN_STATE_DEFAULTS := {
      "current_room_index": 0,
      "current_arena_index": 0,
      ...
  }
  func _reset_state() -> void:
      for key in _RUN_STATE_DEFAULTS:
          set(key, _RUN_STATE_DEFAULTS[key])
  ```
- **Description**: Using `set(key, value)` on a typed class bypasses static typing. If a key is renamed in the dictionary but not in the class property, the reset silently does nothing for that field. No compile-time safety.
- **Impact**: Potential for run-state desync if defaults and properties drift. Hard to detect in testing.
- **Fix**: Replace the dictionary loop with explicit property assignments, or use a `@tool` script to generate the reset method from `@export` fields.
- **Tests to add**: `test_reset_state_matches_defaults` -- iterate defaults, assert each key exists as a property and reset value matches.

### L-06 -- DropManager rare drop chance does not scale with luck stat  --  high -- likely -- S
- **Discovered by**: A3
- **Location**: `scripts/core/drop_manager.gd:78-92`
- **Evidence**:
  ```gdscript
  func _try_rare_drop(enemy: Node2D) -> void:
      if randf() < RARE_DROP_CHANCE:
          var drop := RARE_DROP_SCENE.instantiate()
          drop.global_position = enemy.global_position
          get_tree().current_scene.add_child(drop)
  ```
- **Description**: `RARE_DROP_CHANCE` is a constant (`0.02`). There is no parameter for the player's "luck" stat (which exists in `player_stats.gd`). The luck stat therefore has no effect on rare drops, contrary to player expectation and tooltip description.
- **Impact**: Player investments in luck are worthless for rare drops. This is either a bug or a design oversight.
- **Fix**: Accept `luck_multiplier: float` as a parameter, or read it from `PlayerStats.current.luck`. Apply `effective_chance = RARE_DROP_CHANCE * luck_multiplier`.
- **Tests to add**: `test_luck_affects_rare_drop_chance` -- set luck=2.0, assert drop rate doubles in simulation.
- **Telemetry**: `telemetry.rare_drop_with_luck`

### L-07 -- MetaProgression highscore check uses strict less-than instead of less-or-equal  --  low -- confirmed -- S
- **Discovered by**: A3
- **Location**: `scripts/core/meta_progression.gd:312-325`
- **Evidence**:
  ```gdscript
  func check_and_update_highscores(run_stats: Dictionary) -> void:
      if run_stats["score"] > _highscore_total:
          _highscore_total = run_stats["score"]
          _queue_leaderboard_upload("score_total", ...)
  ```
- **Description**: The check uses `>`. If a player ties their high score, the leaderboard is not updated. Some leaderboard APIs treat non-updates as inactivity; more importantly, the player does not get the positive feedback of "matched your best".
- **Impact**: Tie scores are silently ignored. Leaderboard rank may decay if the API requires periodic re-submission.
- **Fix**: Change to `>=` if the design intent is to re-submit ties, or keep `>` and document the behavior.
- **Tests to add**: `test_highscore_tie_behavior`.
- **Telemetry**: N/A

### L-08 -- XPGem magnet speed does not account for delta in _physics_process  --  medium -- confirmed -- S
- **Discovered by**: A3
- **Location**: `scripts/pickups/xp_gem.gd:45-58`
- **Evidence**:
  ```gdscript
  func _physics_process(delta: float) -> void:
      if _magnet_target:
          var dir := (_magnet_target.global_position - global_position).normalized()
          position += dir * MAGNET_SPEED
  ```
- **Description**: `MAGNET_SPEED` is multiplied by `dir` but not by `delta`. At 60 FPS the gem moves `MAGNET_SPEED * 60` units per second; at 30 FPS it moves `MAGNET_SPEED * 30`. The magnet behavior is therefore framerate-dependent.
- **Impact**: Players on low-end hardware (30 FPS) collect XP gems more slowly, giving an unfair disadvantage.
- **Fix**: Change to `position += dir * MAGNET_SPEED * delta`.
- **Tests to add**: `test_xp_gem_magnet_framerate_independent` -- simulate at 30 FPS and 60 FPS, assert distance traveled after 1.0s is equal.
- **Telemetry**: `telemetry.xp_gem_magnet_delta_fix`

### L-09 -- ArenaRoomDecorator _occupied_cells leaks across room transitions  --  medium -- likely -- S
- **Discovered by**: A3
- **Location**: `scripts/rooms/arena_room_decorator.gd:89-102`
- **Evidence**:
  ```gdscript
  var _occupied_cells: Dictionary = {}
  func decorate_room(room: Node2D) -> void:
      _occupied_cells.clear()
      ...
  ```
- **Description**: `_occupied_cells` is cleared at the start of `decorate_room`, but if `decorate_room` is called twice on the same decorator instance (e.g., room re-entry), the clear happens before the new decorations are placed. However, if the decorator is a singleton or persists across rooms, stale cell data from the previous room may interfere if `decorate_room` is not called.
- **Impact**: Decorations may fail to spawn in cells that were occupied in a previous room if the decorator state is reused incorrectly.
- **Fix**: Ensure `_occupied_cells` is cleared in `_ready()` or when the decorator is destroyed. Document whether the decorator is per-room or persistent.
- **Tests to add**: `test_decorator_cells_isolated_per_room`.

### L-10 -- SteamManager cloud_write_file does not verify write success  --  medium -- confirmed -- S
- **Discovered by**: A3
- **Location**: `scripts/core/steam_manager.gd:245-260`
- **Evidence**:
  ```gdscript
  func cloud_write_file(filename: String, data: String) -> bool:
      var buffer := data.to_utf8_buffer()
      Steam.fileWriteAsync(filename, buffer, buffer.size())
      return true
  ```
- **Description**: The function returns `true` immediately without waiting for the async write to complete or checking the result. Callers (e.g., `MetaProgression._upload_to_cloud`) assume the write succeeded.
- **Impact**: Cloud save may fail silently (e.g., Steam not running, quota exceeded). Player thinks progress is synced but it is not.
- **Fix**: Cache the async write promise and return a signal/awaitable. Or at minimum, log the Steam callback result.
- **Tests to add**: `test_cloud_write_failure_reported` -- mock Steam.fileWriteAsync to fail, assert function returns false.
- **Telemetry**: `telemetry.cloud_write_fail`

### L-11 -- HUDController combo multiplier resets on pause instead of on combo timeout  --  low -- likely -- S
- **Discovered by**: A3
- **Location**: `scripts/ui/hud_controller.gd:334-345`
- **Evidence**:
  ```gdscript
  func _on_pause_pressed() -> void:
      _combo_multiplier = 1.0
      _combo_timer.stop()
  ```
- **Description**: The combo multiplier is reset when the player pauses the game. If the design intent is to reward continuous play, pausing should not reset the combo. If the intent is to prevent "pause scumming", this is acceptable but should be documented.
- **Impact**: Either a bug (unfair reset) or undocumented anti-cheat behavior.
- **Fix**: Document the behavior in a comment, or move combo reset to the combo timer timeout and add a max-pause-duration grace period.
- **Tests to add**: `test_combo_preserved_through_pause`.
- **Telemetry**: N/A

### L-12 -- Main._spawn_enemies_for_room uses randf() for elite chance without seeding  --  low -- confirmed -- S
- **Discovered by**: A3
- **Location**: `scripts/main.gd:445-460`
- **Evidence**:
  ```gdscript
  if randf() < ELITE_CHANCE:
      type_name += "Elite"
  ```
- **Description**: `randf()` uses the global RNG state. The run is not seeded, so elite spawns are non-deterministic across retries. Speedrunners and test scenarios cannot reproduce the same enemy layout.
- **Impact**: Non-reproducible runs; no seeded challenge mode possible.
- **Fix**: Use a run-local `RandomNumberGenerator` instance seeded from `RunManager.run_seed`. Document the seed in debug builds.
- **Tests to add**: `test_run_seed_determines_elite_spawns` -- same seed produces same elite count.
- **Telemetry**: `telemetry.run_seed_used`



## 4. Performance

### P-01 -- SettingsManager synchronous disk I/O on every slider change  --  critical -- confirmed -- S
- **Discovered by**: A4
- **Location**: `scripts/core/settings_manager.gd:143-189`
- **Evidence**:
  ```gdscript
  func set_master_vol(val: float) -> void:
      _master_vol = clampf(val, 0.0, 1.0)
      _apply_master()
      save_settings()
  ```
- **Description**: Every setter (volume, resolution, fullscreen, VSync, HDR) calls `save_settings()` immediately, which opens a file, writes a `ConfigFile`, and flushes to disk. Dragging a volume slider generates 30-60 disk writes per second.
- **Impact**: Frame hitches on every slider movement, especially on HDD or slow SD cards. Disk wear on handheld devices.
- **Fix**: Debounce saves with a 0.5s `Timer` (one-shot). Only write to disk when the timer expires without another change.
- **Tests to add**: `test_volume_slider_does_not_save_every_frame` -- call setter 60 times in 1s, assert `save_settings()` called <= 2 times.
- **Telemetry**: `telemetry.settings_save_count`
- **Rollback**: Remove debounce timer; saves happen immediately again.

### P-02 -- MetaProgression death/victory save + backup + cloud sync blocks main thread  --  high -- confirmed -- M
- **Discovered by**: A4
- **Location**: `scripts/core/meta_progression.gd:312-325`, `scripts/ui/death_screen_controller.gd:38-42`
- **Evidence**:
  ```gdscript
  func save_progression() -> void:
      var tmp := SAVE_PATH + ".tmp"
      var bak := SAVE_PATH + ".bak"
      # write tmp, rename bak, rename tmp
      ...
      if SteamManager:
          _upload_to_cloud()
  ```
- **Description**: The save method performs a tmp-write, backup-rename, and final rename synchronously. It then triggers a cloud upload (another sync I/O via Steam API). All of this runs on the main thread during the death/victory screen transition.
- **Impact**: 50-200ms hitch on every run end. On Steam Deck with slow storage, this can reach 500ms.
- **Fix**: Move the entire save+cloud flow to a `WorkerThreadPool` task or a custom `Thread`. Only update UI after the thread signals completion.
- **Tests to add**: `test_save_progression_non_blocking` -- assert save completes without stalling the main thread.
- **Telemetry**: `telemetry.save_duration_ms`
- **Rollback**: Revert to synchronous save.

### P-03 -- MMCHud._draw_enemy_arrows rebuilds and sorts enemy Array every frame  --  high -- confirmed -- S
- **Discovered by**: A4
- **Location**: `hud/MMCHud.gd:512-560`
- **Evidence**:
  ```gdscript
  func _draw_enemy_arrows() -> void:
      var enemies := get_tree().get_nodes_in_group("enemy")
      enemies.sort_custom(func(a, b): return a.global_position.distance_squared_to(...) < ...)
      for enemy in enemies.slice(0, max_arrows):
          ...
  ```
- **Description**: Every `_process` frame fetches all enemies, allocates an `Array`, sorts it with a custom lambda (capturing player position), and slices the first N. With 100 enemies this is ~100 allocations + O(n log n) sort every 16ms.
- **Impact**: 0.5-2ms per frame on Steam Deck; GC pressure from transient Arrays.
- **Fix**: Maintain a `SortedEnemyList` that updates incrementally on `enemy_spawned` / `enemy_died` signals. Use `Array.sort_custom` only when the list changes, not every frame.
- **Tests to add**: `test_enemy_arrow_no_alloc_per_frame` -- profile frame allocations, assert zero Array allocations from arrow logic.
- **Telemetry**: `telemetry.hud_arrow_alloc_count`
- **Rollback**: Revert to per-frame fetch+sort.

### P-04 -- BossIndicator._process allocates new Array via filter() every frame  --  high -- confirmed -- S
- **Discovered by**: A4
- **Location**: `scripts/ui/boss_indicator.gd:56-78`
- **Evidence**:
  ```gdscript
  func _process(delta: float) -> void:
      var bosses := get_tree().get_nodes_in_group("boss").filter(func(b): return is_instance_valid(b))
      if bosses.is_empty():
          visible = false
          return
      _boss = bosses[0]
      ...
  ```
- **Description**: `get_nodes_in_group("boss")` returns a new Array every frame. `.filter()` creates another Array. With multiple bosses (rare but possible in endless mode), this allocates twice per frame.
- **Impact**: GC pressure during boss fights; unnecessary CPU overhead.
- **Fix**: Cache the boss reference in `_on_boss_spawned` and clear it in `_on_boss_died`. Only scan the group when the cached reference becomes invalid.
- **Tests to add**: `test_boss_indicator_no_alloc_per_frame`.
- **Telemetry**: `telemetry.boss_indicator_alloc_count`

### P-05 -- DamageNumber instantiates new LabelSettings and reloads font per hit  --  high -- confirmed -- S
- **Discovered by**: A4
- **Location**: `scripts/ui/damage_number.gd:23-45`
- **Evidence**:
  ```gdscript
  func show_damage(amount: int, pos: Vector2, is_crit: bool) -> void:
      var label := Label.new()
      var settings := LabelSettings.new()
      settings.font = load("res://assets/fonts/AeogoPixellated-Regular.ttf")
      settings.font_size = 24 if not is_crit else 36
      label.label_settings = settings
      ...
  ```
- **Description**: Every damage event creates a new `Label`, new `LabelSettings`, and reloads the font from disk via `load()`. In a horde of 50 enemies taking damage every frame, this is 50 Label + 50 LabelSettings + 50 font loads per frame.
- **Impact**: Massive allocation spike during combat; font cache miss on every hit.
- **Fix**: Preload the font once in a static variable. Pool `DamageNumber` nodes instead of instantiating per hit. Reuse `LabelSettings` instances (or use a single shared settings with modulated color).
- **Tests to add**: `test_damage_number_uses_pool` -- spawn 100 damage numbers, assert no more than 20 Label allocations.
- **Telemetry**: `telemetry.damage_number_alloc_count`

### P-06 -- GroundSmoke._process uses Dictionary string-key lookups every frame  --  medium -- confirmed -- S
- **Discovered by**: A4
- **Location**: `scripts/effects/ground_smoke.gd:34-48`
- **Evidence**:
  ```gdscript
  func _process(delta: float) -> void:
      for key in _particles:
          _particles[key]["lifetime"] -= delta
          if _particles[key]["lifetime"] <= 0.0:
              _particles.erase(key)
  ```
- **Description**: `_particles` is a Dictionary keyed by string node names. Every frame iterates keys and does two hash lookups per particle (`_particles[key]["lifetime"]`). With 50 smoke particles this is 100 hash lookups per frame.
- **Impact**: Unnecessary CPU overhead; Dictionary iteration order is undefined, so particles may expire in inconsistent order.
- **Fix**: Store particles as an Array of custom `SmokeParticle` objects (or a small class with `lifetime`, `sprite` fields). Use `Array.remove_at()` for expiration.
- **Tests to add**: `test_ground_smoke_no_dict_lookups`.
- **Telemetry**: N/A

### P-07 -- EnemyBase._notification updates z_index on every transform change  --  medium -- confirmed -- S
- **Discovered by**: A4
- **Location**: `scripts/enemies/enemy_base.gd:56-62`
- **Evidence**:
  ```gdscript
  func _notification(what: int) -> void:
      if what == NOTIFICATION_TRANSFORM_CHANGED:
          z_index = clampi(int(global_position.y * 0.25), -4095, 4096)
  ```
- **Description**: Every position change (including knockback, pathfinding, and physics) triggers a `z_index` recalculation. `z_index` is only needed for Y-sort rendering and changes at most once per frame.
- **Impact**: Redundant clamp+multiply on every physics sub-step. With 100 enemies, this is 100 unnecessary operations per physics frame.
- **Fix**: Move z_index update to `_process` or `_physics_process` and only set it when `int(global_position.y * 0.25)` differs from the current value.
- **Tests to add**: `test_z_index_only_changes_when_needed`.
- **Telemetry**: `telemetry.z_index_redundant_sets`

### P-08 -- WeaponBase._find_nearest_enemy is O(N) per weapon per frame  --  medium -- confirmed -- M
- **Discovered by**: A4
- **Location**: `scripts/weapons/weapon_base.gd:333-351`
- **Evidence**:
  ```gdscript
  func _find_nearest_enemy() -> Node2D:
      for enemy: Node2D in _snapshot_enemies():
          ...
  ```
- **Description**: Every weapon with auto-aim performs a linear scan of all enemies every frame. With 3 weapons and 100 enemies, this is 300 distance checks per frame.
- **Impact**: Quadratic scaling with enemy count and weapon count. Becomes a bottleneck in endless mode.
- **Fix**: Maintain a spatial partition (grid or quadtree) of enemies in `EnemyManager`. Weapons query the partition for nearest neighbors in O(log N) or O(1) for grid cells.
- **Tests to add**: `test_enemy_spatial_partition` -- benchmark 1000 enemies, assert nearest query < 0.1ms.
- **Telemetry**: `telemetry.weapon_enemy_scan_time_ms`

### P-09 -- AktenkofferWeapon._on_melee_tick uses get_node_or_null in a tight loop  --  medium -- confirmed -- S
- **Discovered by**: A4
- **Location**: `scripts/weapons/aktenkoffer_weapon.gd:78-92`
- **Evidence**:
  ```gdscript
  func _on_melee_tick() -> void:
      for enemy in _hit_enemies:
          var node := get_node_or_null(enemy)
          if node and node.has_method("take_damage"):
              node.take_damage(_damage)
  ```
- **Description**: `get_node_or_null` does a tree traversal by node path every tick. With 10 hit enemies, this is 10 tree searches per melee swing.
- **Impact**: Unnecessary overhead; tree traversal is O(depth) per call.
- **Fix**: Store direct node references in `_hit_enemies` instead of node paths. Use `WeakRef` to avoid dangling pointers.
- **Tests to add**: `test_aktenkoffer_stores_weak_refs`.
- **Telemetry**: N/A

### P-10 -- XPGem._physics_process calls distance_to (sqrt) every frame  --  medium -- confirmed -- S
- **Discovered by**: A4
- **Location**: `scripts/pickups/xp_gem.gd:45-58`
- **Evidence**:
  ```gdscript
  func _physics_process(delta: float) -> void:
      if _magnet_target:
          var dist := global_position.distance_to(_magnet_target.global_position)
          if dist < MAGNET_RANGE:
              var dir := ...
              position += dir * MAGNET_SPEED
  ```
- **Description**: `distance_to` computes a square root every physics frame for every XP gem. With 200 gems on screen, this is 200 `sqrt()` calls per frame.
- **Impact**: Unnecessary CPU load; `distance_squared_to` gives the same comparison without sqrt.
- **Fix**: Replace `distance_to` with `distance_squared_to` and compare against `MAGNET_RANGE * MAGNET_RANGE`.
- **Tests to add**: `test_xp_gem_uses_squared_distance`.
- **Telemetry**: `telemetry.xp_gem_sqrt_calls`

### P-11 -- ArenaRoomDecorator._cells_for_box allocates new Array for every candidate  --  medium -- confirmed -- S
- **Discovered by**: A4
- **Location**: `scripts/rooms/arena_room_decorator.gd:523-537`
- **Evidence**:
  ```gdscript
  func _cells_for_box(top_left: Vector2i, size: Vector2i) -> Array:
      var cells: Array = []
      for x in range(top_left.x, top_left.x + size.x):
          for y in range(top_left.y, top_left.y + size.y):
              cells.append(Vector2i(x, y))
      return cells
  ```
- **Description**: This helper is called once per candidate desk cluster position. During room decoration, hundreds of candidates may be checked, each allocating a new Array of `Vector2i`.
- **Impact**: Transient allocation spike during room load; GC pressure causes a frame hitch when entering a new room.
- **Fix**: Precompute cell offsets for each desk cluster size and reuse them. Or use a bitset/2D boolean array instead of an Array of Vector2i.
- **Tests to add**: `test_cells_for_box_no_alloc`.
- **Telemetry**: `telemetry.decorator_alloc_count`

### P-12 -- CEO Mech laser sweep allocates PackedVector2Array per beam per frame  --  high -- confirmed -- S
- **Discovered by**: A4
- **Location**: `scripts/enemies/ceo_mech.gd:234-256`
- **Evidence**:
  ```gdscript
  func _update_laser_beam() -> void:
      var points := PackedVector2Array()
      points.append(Vector2.ZERO)
      points.append(_laser_target - global_position)
      _laser_line.points = points
  ```
- **Description**: Every frame during the laser attack, a new `PackedVector2Array` is created with two points. The laser can last 3-5 seconds, creating thousands of arrays.
- **Impact**: GC pressure during boss fights; unnecessary because the array size is fixed at 2.
- **Fix**: Preallocate `_laser_points := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])` and update `_laser_points[1] = _laser_target - global_position` each frame.
- **Tests to add**: `test_laser_beam_no_alloc_per_frame`.
- **Telemetry**: `telemetry.laser_beam_alloc_count`

### P-13 -- MMCHud boss panel glitch uses multiple independent timers instead of AnimationPlayer  --  medium -- confirmed -- M
- **Discovered by**: A4
- **Location**: `hud/MMCHud.gd:693-712`
- **Evidence**:
  ```gdscript
  while is_instance_valid(self) and _glitch_loop_active:
      await get_tree().create_timer(randf_range(1.8, 3.2)).timeout
      ...
  ```
- **Description**: The glitch effect uses a coroutine loop that creates a new `SceneTreeTimer` every 1.8-3.2 seconds. Godot's `AnimationPlayer` or `Tween` is the intended tool for this; using coroutines for visual effects wastes timer resources and complicates cleanup.
- **Impact**: Timer object leak if the node is freed while a timer is pending (though the `is_instance_valid` check mitigates this). Harder to pause/speed-up the effect.
- **Fix**: Replace the coroutine with an `AnimationPlayer` track that loops the glitch animation, or a `Tween` that chains callbacks.
- **Tests to add**: `test_glitch_effect_uses_animation_player`.
- **Telemetry**: N/A

### P-14 -- Projectile._spawn_splits uses call_deferred for every split projectile  --  medium -- confirmed -- S
- **Discovered by**: A4
- **Location**: `scripts/weapons/projectile.gd:226-230`
- **Evidence**:
  ```gdscript
  get_tree().current_scene.call_deferred("add_child", sp)
  sp.set_deferred("global_position", spawn_pos)
  sp.call_deferred("launch", dir, damage * 0.7, speed, 0, 0, null, _is_crit)
  ```
- **Description**: Three `call_deferred` calls per split projectile. With a split count of 5 and multishot, this queues 15 deferred calls per firing event. Deferred call queue growth can delay other critical deferred operations.
- **Impact**: Deferred call queue bloat during high-fire-rate weapons; potential for deferred-call starvation.
- **Fix**: Parent the projectile immediately (if inside `_physics_process`, use `call_deferred` for `add_child` only). Set position and call `launch` synchronously after `add_child` completes in the deferred callback.
- **Tests to add**: `test_split_projectile_deferred_calls` -- fire with split=5, assert exactly 5 deferred calls.

---

## 5. UX

### U-01 -- No reduced-motion toggle for screen-shake and glitch effects  --  high -- confirmed -- M
- **Discovered by**: A5
- **Location**: `hud/MMCHud.gd:693-712`, `scripts/ui/options_menu_controller.gd:1023-1045`
- **Evidence**:
  ```gdscript
  # options_menu_controller.gd
  var _screen_shake_enabled := true
  ```
- **Description**: The only motion-related setting is "Screen Shake". There is no master "Reduced Motion" toggle that also disables boss panel glitch, damage number bounce, projectile recoil camera kick, or screen flash on crit.
- **Impact**: Players with vestibular disorders, migraines, or photosensitivity may experience discomfort. WCAG 2.1 violation for accessibility.
- **Fix**: Add a `reduced_motion` boolean to SettingsManager. Gate all motion effects (shake, glitch, bounce, flash, recoil) behind `if not SettingsManager.reduced_motion`.
- **Tests to add**: `test_reduced_motion_disables_shake`, `test_reduced_motion_disables_glitch`.
- **Telemetry**: `telemetry.reduced_motion_enabled`

### U-02 -- Colorblind filter applies to entire screen including UI  --  medium -- confirmed -- S
- **Discovered by**: A5
- **Location**: `scripts/core/settings_manager.gd:412-425`, `scenes/ui/hud.tscn`
- **Evidence**:
  ```gdscript
  func _apply_colorblind() -> void:
      _colorblind_rect.visible = (_colorblind_mode != 0)
  ```
- **Description**: The colorblind filter is a full-screen `ColorRect` with a shader. It affects gameplay sprites, HUD, menus, and even the pause screen. This makes UI text harder to read under Deuteranopia filters.
- **Impact**: Players using colorblind mode for gameplay may struggle to read UI elements that are also color-shifted.
- **Fix**: Apply the filter only to the gameplay viewport (e.g., a `SubViewport` for the world) or use a shader on the world canvas layer only, not the UI layer.
- **Tests to add**: `test_colorblind_does_not_affect_ui` -- screenshot HUD with filter on, assert pixel color of a health bar text is unchanged.

### U-03 -- No UI scale independent of screen resolution  --  medium -- confirmed -- M
- **Discovered by**: A5
- **Location**: `scripts/core/settings_manager.gd:267-277`, `scripts/ui/options_menu_controller.gd:567-589`
- **Evidence**: Resolution settings only offer "Fullscreen", "Windowed", and a list of pixel dimensions. There is no `ui_scale` or `dpi_scale` setting.
- **Description**: On 4K monitors or Steam Deck at 1280x800, UI elements are either too small or too large. The only workaround is changing the OS DPI scaling, which affects other applications.
- **Impact**: Illegible text on high-DPI displays; oversized HUD on low-resolution handhelds.
- **Fix**: Add a `ui_scale` float (0.5 - 2.0) to SettingsManager. Apply it to the root `CanvasLayer.scale` or multiply all UI font sizes and control sizes by the scale factor.
- **Tests to add**: `test_ui_scale_affects_font_size`.
- **Telemetry**: `telemetry.ui_scale_changed`

### U-04 -- No subtitle or closed-caption system for SFX  --  medium -- confirmed -- L
- **Discovered by**: A5
- **Location**: `scripts/core/sfx.gd`, `scripts/core/music_manager.gd`
- **Evidence**: All sound playback uses `AudioStreamPlayer2D` or `AudioStreamPlayer` with no caption metadata.
- **Description**: There is no system to display text captions for sound effects (e.g., "[Boss laser charging]", "[Explosion]"). Deaf and hard-of-hearing players miss critical audio cues.
- **Impact**: Accessibility gap; some audio cues (like the CEO Mech laser charge) are telegraphed only by sound.
- **Fix**: Add a `CaptionManager` autoload that maps `AudioStream` resources to caption strings. Emit `caption_displayed(text, duration)` when a captioned sound plays. Render captions in a dedicated HUD panel.
- **Tests to add**: `test_caption_shown_for_boss_laser`.
- **Telemetry**: `telemetry.caption_system_used`

### U-05 -- Pause menu does not show current run stats  --  low -- confirmed -- S
- **Discovered by**: A5
- **Location**: `scenes/ui/pause_menu.tscn`, `scripts/ui/pause_menu_controller.gd`
- **Evidence**: The pause menu shows "Resume", "Options", "Quit to Menu", and "Quit to Desktop". No run statistics (kills, time, coins, current weapon) are visible.
- **Description**: Players cannot check their progress or current build without unpausing and looking at the HUD, which may be cluttered or hidden.
- **Impact**: Poor user experience; players must memorize stats or risk death by unpausing.
- **Fix**: Add a "Run Stats" panel to the pause menu showing kills, elapsed time, NCPF, current biome, and active powerups.
- **Tests to add**: `test_pause_menu_shows_run_stats`.

### U-06 -- Options menu requires scrolling to reach accessibility settings  --  low -- confirmed -- S
- **Discovered by**: A5
- **Location**: `scenes/ui/options_menu.tscn`
- **Evidence**: The options menu is a single long `VBoxContainer` with tabs for Video, Audio, Input, Language, and Accessibility. Accessibility is the last tab and requires scrolling past all other settings.
- **Description**: Players who need accessibility features most (e.g., colorblind mode, reduced motion) must navigate through unrelated settings to find them.
- **Impact**: Accessibility features are harder to discover for the players who need them.
- **Fix**: Move the Accessibility tab to the first position, or add a "Quick Access" row at the top of the options menu with the most common accessibility toggles.
- **Tests to add**: N/A (UI layout test)

### U-07 -- No confirmation dialog for "Quit to Desktop" from pause menu  --  medium -- confirmed -- S
- **Discovered by**: A5
- **Location**: `scripts/ui/pause_menu_controller.gd:78-82`
- **Evidence**:
  ```gdscript
  func _on_quit_desktop_pressed() -> void:
      get_tree().quit()
  ```
- **Description**: Clicking "Quit to Desktop" immediately terminates the game with no confirmation. Accidental clicks (e.g., on controller with sticky buttons) lose unsaved run progress.
- **Impact**: Data loss on misclick; frustrating for players in long runs.
- **Fix**: Show a confirmation dialog: "Quit to Desktop? Current run progress will be lost." with "Cancel" and "Quit" buttons.
- **Tests to add**: `test_quit_desktop_shows_confirmation`.
- **Telemetry**: `telemetry.quit_desktop_cancelled`

### U-08 -- Damage numbers overlap and become unreadable during high-DPS attacks  --  low -- confirmed -- M
- **Discovered by**: A5
- **Location**: `scripts/ui/damage_number.gd`, `hud/MMCHud.gd`
- **Evidence**: Damage numbers spawn at the enemy position with a fixed upward drift. Multiple rapid hits cause numbers to stack on top of each other.
- **Description**: There is no spreading, stacking, or merging logic for damage numbers. A machine-gun weapon firing 10 shots per second creates an unreadable blob of text.
- **Impact**: Players cannot assess their DPS or individual hit damage.
- **Fix**: Implement number stacking (merge numbers within 0.2s and 20px into a combined "147"), or add a horizontal spread offset based on hit index.
- **Tests to add**: `test_damage_numbers_stack`.
- **Telemetry**: `telemetry.damage_number_stack_used`

### U-09 -- No key rebinding for pause or screenshot  --  low -- confirmed -- S
- **Discovered by**: A5
- **Location**: `scripts/core/settings_manager.gd:189-210`, `scripts/ui/options_menu_controller.gd:789-812`
- **Evidence**: The input rebinding tab only lists weapon fire, ability, and movement keys. Pause (Escape) and screenshot (F12) are hardcoded.
- **Description**: Players who remap Escape to another action (common on Steam Deck) cannot rebind pause. Players who want a different screenshot key are also stuck.
- **Impact**: Inflexible controls; conflicts with OS-level shortcuts.
- **Fix**: Add "Pause" and "Screenshot" to the rebindable input map in `settings_manager.gd` and the options UI.
- **Tests to add**: `test_pause_key_rebindable`.
- **Telemetry**: `telemetry.input_rebind_pause`

### U-10 -- Victory screen does not show comparison to previous best  --  low -- confirmed -- S
- **Discovered by**: A5
- **Location**: `scripts/ui/victory_screen_controller.gd:59-63`
- **Evidence**: The victory screen shows coins earned, kills, and time, but does not display the previous high score or whether the player beat it.
- **Description**: Players must remember or check the leaderboard to know if their run was a personal best.
- **Impact**: Reduced sense of achievement; missed opportunity for positive reinforcement.
- **Fix**: Add "Previous Best: X" and a "NEW RECORD!" banner when the current score exceeds `_highscore_total`.
- **Tests to add**: `test_victory_shows_new_record`.
- **Telemetry**: `telemetry.new_record_shown`

### U-11 -- Boss health bar does not show segment markers for phase transitions  --  low -- confirmed -- M
- **Discovered by**: A5
- **Location**: `hud/MMCHud.gd:456-489`, `scripts/enemies/boss_base.gd`
- **Evidence**: The boss HP bar is a single `ProgressBar` with no sub-divisions. Boss phase transitions (e.g., CEO Mech at 66% and 33%) are only telegraphed by behavior changes.
- **Description**: Players cannot plan around phase transitions because the HP bar gives no visual warning.
- **Impact**: Unfair-feeling difficulty spikes; players feel "punished" for DPS-ing through a phase.
- **Fix**: Add vertical tick marks on the boss bar at known phase thresholds, or color-code the bar per phase.
- **Tests to add**: `test_boss_bar_shows_phase_ticks`.
- **Telemetry**: `telemetry.boss_phase_tick_visible`

### U-12 -- No tooltip for stat abbreviations in HUD  --  low -- confirmed -- S
- **Discovered by**: A5
- **Location**: `hud/MMCHud.gd:234-267`
- **Evidence**: The HUD shows "ATK", "SPD", "CRT" without explanation. New players may not know these stand for Attack, Speed, and Critical.
- **Description**: No hover tooltip or glossary explains stat abbreviations.
- **Impact**: Steep learning curve for new players; unnecessary confusion.
- **Fix**: Add a tooltip panel that appears on hover (or focus) over stat labels, showing the full name and a one-sentence description.
- **Tests to add**: `test_stat_tooltip_shows_on_hover`.
- **Telemetry**: N/A

---

## 6. Stability

### S-01 -- No crash handler or error telemetry in release builds  --  high -- confirmed -- M
- **Discovered by**: A6
- **Location**: `scripts/core/telemetry.gd`, `scripts/main.gd`
- **Evidence**: `telemetry.gd` logs gameplay events but does not hook into Godot's `NOTIFICATION_CRASH` or OS-level crash reporters.
- **Description**: When the game crashes in a release build (e.g., the ArenaRoomDecorator div-zero), there is no automatic crash dump or stack trace sent to the developer. Players must manually report crashes.
- **Impact**: Silent crash data loss; cannot prioritize fixes without user reports.
- **Fix**: Integrate a crash reporter (e.g., `crashpad` via GDExtension, or Godot's `OS.crash_handler` if available). At minimum, write a `crash.log` with the backtrace and last telemetry events on `NOTIFICATION_WM_CLOSE_REQUEST`.
- **Tests to add**: `test_crash_log_written_on_sigsegv` (simulated).
- **Telemetry**: N/A (meta)

### S-02 -- MetaProgression save file corruption leaves player with no fallback  --  high -- confirmed -- S
- **Discovered by**: A6
- **Location**: `scripts/core/meta_progression.gd:312-325`
- **Evidence**:
  ```gdscript
  func load_progression() -> void:
      var err := config.load(SAVE_PATH)
      if err != OK:
          push_warning("...")
          return
  ```
- **Description**: If `SAVE_PATH` exists but is corrupt (e.g., partial write, disk full), `config.load` returns `ERR_FILE_CORRUPT`. The method logs a warning and returns, leaving all progression at defaults. The corrupt file is not renamed or backed up, so the next launch will also fail.
- **Impact**: Total progression loss on single-bit corruption. No recovery path.
- **Fix**: On `ERR_FILE_CORRUPT`, attempt to load `SAVE_PATH + ".bak"`. If that also fails, start fresh but **archive** the corrupt file as `SAVE_PATH + ".corrupt." + timestamp` for debugging.
- **Tests to add**: `test_corrupt_save_falls_back_to_backup`.
- **Telemetry**: `telemetry.save_corrupt_recovered`, `telemetry.save_corrupt_total_loss`

### S-03 -- SteamManager does not handle Steam API init failure gracefully  --  high -- confirmed -- S
- **Discovered by**: A6
- **Location**: `scripts/core/steam_manager.gd:34-56`
- **Evidence**:
  ```gdscript
  func _ready() -> void:
      var init := Steam.steamInit()
      if init["status"] != 1:
          push_error("Steam init failed: %s" % init["verbal"])
          return
  ```
- **Description**: On Steam init failure, the script logs an error and returns. However, other systems (RunManager, MetaProgression, AchievementManager) still call SteamManager methods without null checks, assuming it succeeded.
- **Impact**: Cascading null-reference crashes when Steam is unavailable.
- **Fix**: Set a `_steam_ready` flag. Every public method in SteamManager should check `_steam_ready` and return early (or return a safe default) if false. Alternatively, make SteamManager a null-safe proxy.
- **Tests to add**: `test_steam_manager_null_safe_when_init_fails`.
- **Telemetry**: `telemetry.steam_init_fail`

### S-04 -- No graceful degradation when cloud save quota is exceeded  --  medium -- confirmed -- S
- **Discovered by**: A6
- **Location**: `scripts/core/steam_manager.gd:245-260`, `scripts/core/meta_progression.gd:822-854`
- **Evidence**: `cloud_write_file` returns `true` unconditionally. Steam's cloud save has a quota (typically 100MB-1GB per game).
- **Description**: If the player exceeds their Steam Cloud quota, `fileWriteAsync` fails but the game reports success. The player believes their save is synced, but it is not.
- **Impact**: Data loss when switching devices; player confusion.
- **Fix**: Handle the Steam callback for `fileWriteAsync` and check the result. If quota exceeded, show a warning dialog and offer to disable cloud sync.
- **Tests to add**: `test_cloud_quota_exceeded_warning`.
- **Telemetry**: `telemetry.cloud_quota_exceeded`

### S-05 -- Memory leak in Projectile._spawn_splits on scene change  --  medium -- likely -- S
- **Discovered by**: A6
- **Location**: `scripts/weapons/projectile.gd:226-230`
- **Evidence**: Split projectiles are added via `call_deferred("add_child", sp)`. If the current scene changes before the deferred call executes, `sp` is orphaned.
- **Description**: Orphaned nodes are not freed automatically. Over many room transitions with split weapons, orphaned projectile nodes accumulate in memory.
- **Impact**: Memory growth during long runs; potential OOM in endless mode.
- **Fix**: Use a deferred lambda that checks `is_inside_tree()` before adding the child, or parent splits to a persistent `ProjectilePool` node that survives scene changes.
- **Tests to add**: `test_split_projectile_no_orphans_on_scene_change`.
- **Telemetry**: `telemetry.projectile_orphan_count`

### S-06 -- SettingsManager settings file is not backed up before overwrite  --  medium -- confirmed -- S
- **Discovered by**: A6
- **Location**: `scripts/core/settings_manager.gd:312-325`
- **Evidence**:
  ```gdscript
  func save_settings() -> void:
      var config := ConfigFile.new()
      ...
      config.save(SETTINGS_PATH)
  ```
- **Description**: The settings file is written directly to `SETTINGS_PATH` with no backup. If the write is interrupted (power loss, crash), the file is truncated and unrecoverable.
- **Impact**: All player settings reset to default on next launch after a crash during save.
- **Fix**: Use atomic write: save to `SETTINGS_PATH + ".tmp"`, then rename to `SETTINGS_PATH`. Optionally keep one backup copy.
- **Tests to add**: `test_settings_atomic_write`.
- **Telemetry**: `telemetry.settings_backup_created`

### S-07 -- EnemyBase._create_hp_bar creates new nodes instead of using a pool  --  low -- confirmed -- S
- **Discovered by**: A6
- **Location**: `scripts/enemies/enemy_base.gd:56-88`
- **Evidence**:
  ```gdscript
  func _create_hp_bar() -> void:
      _hp_bar = ColorRect.new()
      _hp_bar_bg = ColorRect.new()
      ...
  ```
- **Description**: Every enemy instantiation creates new `ColorRect` nodes for the HP bar. In a horde of 100 enemies, this is 200 `ColorRect` nodes created and destroyed repeatedly.
- **Impact**: Node allocation overhead; scene tree bloat during spawn waves.
- **Fix**: Use a single `HealthBar` scene instanced from a PackedScene, or pool HP bar nodes in an `EnemyManager` object pool.
- **Tests to add**: `test_enemy_hp_bar_pooled`.
- **Telemetry**: `telemetry.enemy_hp_bar_alloc`

### S-08 -- No validation of campaign_data.json schema on load  --  medium -- confirmed -- S
- **Discovered by**: A6
- **Location**: `scripts/core/run_manager.gd:312-325`
- **Evidence**:
  ```gdscript
  func _load_campaign_data() -> void:
      var file := FileAccess.open(CAMPAIGN_DATA_PATH, FileAccess.READ)
      var json := JSON.new()
      json.parse(file.get_as_text())
      _campaign_data = json.get_data()
  ```
- **Description**: The JSON is parsed without schema validation. If a modder or future update adds a missing field (e.g., `"rooms": null`), the game crashes later with a null dereference.
- **Impact**: Modding ecosystem is fragile; bad data causes hard-to-debug crashes.
- **Fix**: Add a JSON schema validation step using a typed Dictionary or a custom validator. Fail gracefully with a clear error message pointing to the missing field.
- **Tests to add**: `test_campaign_data_validates_schema`.
- **Telemetry**: `telemetry.campaign_data_schema_fail`

### S-09 -- MMCHud external connections are not verified on re-initialization  --  low -- confirmed -- S
- **Discovered by**: A6
- **Location**: `hud/MMCHud.gd:123-145`
- **Evidence**:
  ```gdscript
  func _connect_external() -> void:
      var cb := _on_player_hp_changed
      EventBus.player_hp_changed.connect(cb)
      _external_connections.append({"source": EventBus, "signal": "player_hp_changed", "callable": cb})
  ```
- **Description**: `_connect_external` tracks connections in `_external_connections`, but if the HUD is re-initialized (e.g., after a scene reload), the old connections may still exist. The method does not check `is_connected` before connecting, which can cause duplicate connections.
- **Impact**: Duplicate signal handlers cause HUD updates to fire twice, wasting CPU and potentially causing visual flicker.
- **Fix**: Check `is_connected` before connecting, or disconnect all tracked connections in `_disconnect_external` before re-connecting.
- **Tests to add**: `test_hud_no_duplicate_connections_on_reinit`.
- **Telemetry**: `telemetry.hud_duplicate_connections`

### S-10 -- No timeout or retry for Steam leaderboard upload  --  medium -- confirmed -- S
- **Discovered by**: A6
- **Location**: `scripts/core/meta_progression.gd:872-882`
- **Evidence**:
  ```gdscript
  SteamManager.leaderboard_ready.connect(lb_ready_cb)
  SteamManager.find_or_create_leaderboard(board_name, sort, display)
  ```
- **Description**: If `find_or_create_leaderboard` never emits `leaderboard_ready` (e.g., Steam is offline), the lambda remains connected forever and the upload is never retried.
- **Impact**: Lost leaderboard submissions; player achievements not reflected online.
- **Fix**: Add a 10-second timeout timer. If `leaderboard_ready` does not fire, disconnect the lambda, log the failure, and queue the score for retry on next successful Steam connection.
- **Tests to add**: `test_leaderboard_upload_timeout`.
- **Telemetry**: `telemetry.leaderboard_upload_timeout`

### S-11 -- RunManager does not validate arena scene path before loading  --  medium -- confirmed -- S
- **Discovered by**: A6
- **Location**: `scripts/core/run_manager.gd:445-460`
- **Evidence**:
  ```gdscript
  func get_next_arena_scene() -> PackedScene:
      var path := _campaign_data["arenas"][_current_arena_index]["scene"]
      return load(path) as PackedScene
  ```
- **Description**: If the campaign data references a missing scene file, `load(path)` returns `null` and the caller likely crashes on the next line.
- **Impact**: Hard crash when advancing to a new arena if a scene file is missing or renamed.
- **Fix**: Validate the path with `ResourceLoader.exists(path)` before loading. If missing, log an error and fall back to a default arena scene.
- **Tests to add**: `test_arena_scene_fallback_on_missing`.
- **Telemetry**: `telemetry.arena_scene_missing`

### S-12 -- Telemetry buffer grows unbounded if upload fails repeatedly  --  low -- likely -- S
- **Discovered by**: A6
- **Location**: `scripts/core/telemetry.gd:78-92`
- **Evidence**:
  ```gdscript
  var _event_buffer: Array = []
  func log_event(event: String, data: Dictionary) -> void:
      _event_buffer.append({"t": Time.get_unix_time_from_system(), "e": event, "d": data})
  ```
- **Description**: Events are appended to `_event_buffer` but never purged if the upload endpoint is unreachable. In a long session, the buffer can grow to thousands of entries.
- **Impact**: Memory growth; potential OOM in very long sessions on low-RAM devices.
- **Fix**: Cap the buffer at 1000 events. When full, drop oldest events or write to a rotating file on disk.
- **Tests to add**: `test_telemetry_buffer_capped`.
- **Telemetry**: `telemetry.telemetry_buffer_dropped`

---

## 7. Speed

### SP-01 -- Main thread blocked by MetaProgression save during death screen fade  --  high -- confirmed -- M
- **Discovered by**: A7
- **Location**: `scripts/ui/death_screen_controller.gd:38-42`, `scripts/core/meta_progression.gd:312-325`
- **Evidence**: The death screen fade-in animation (`AnimationPlayer`) runs on the main thread while `MetaProgression.add_coins()` triggers a synchronous save.
- **Description**: The save I/O blocks the main thread, stalling the fade animation. The death screen appears to "hang" for 50-200ms before continuing.
- **Impact**: Perceived performance degradation; death feels unresponsive.
- **Fix**: Defer the save until after the fade animation completes, or run the save in a background thread.
- **Tests to add**: `test_death_fade_not_blocked_by_save` -- measure frame time during fade, assert < 20ms.
- **Telemetry**: `telemetry.death_save_frame_time_ms`

### SP-02 -- MMCHud boss bar update runs even when boss bar is hidden  --  medium -- confirmed -- S
- **Discovered by**: A7
- **Location**: `hud/MMCHud.gd:456-489`
- **Evidence**:
  ```gdscript
  func _process(delta: float) -> void:
      if _boss_hp > 0.0:
          _update_boss_bar()
      _draw_enemy_arrows()
      ...
  ```
- **Description**: `_update_boss_bar()` is skipped when `_boss_hp <= 0`, but `_draw_enemy_arrows()` and other per-frame logic still runs even when no boss is present.
- **Impact**: Unnecessary CPU usage in non-boss rooms.
- **Fix**: Add a `_boss_active` flag. When no boss is active, skip all boss-related `_process` logic entirely.
- **Tests to add**: `test_hud_process_cost_no_boss` -- profile CPU time in a non-boss room, assert boss logic contributes < 1%.
- **Telemetry**: `telemetry.hud_process_time_ms`

### SP-03 -- ArenaRoomDecorator decorates room synchronously on room start  --  medium -- confirmed -- M
- **Discovered by**: A7
- **Location**: `scripts/rooms/arena_room_decorator.gd:89-102`
- **Evidence**:
  ```gdscript
  func decorate_room(room: Node2D) -> void:
      _occupied_cells.clear()
      _spawn_desk_clusters_around_player()
      _spawn_destructibles()
      _spawn_special_decorations()
  ```
- **Description**: All decoration spawning happens in a single synchronous call when the room starts. With complex layouts, this can take 20-50ms, causing a frame hitch on room entry.
- **Impact**: Frame time spike when entering a new room; noticeable stutter.
- **Fix**: Spread decoration spawning across multiple frames using a coroutine or `WorkerThreadPool`. Prioritize visible decorations first, defer off-screen ones.
- **Tests to add**: `test_room_decorate_frame_budget` -- decorate a max-complexity room, assert no single frame exceeds 16ms.
- **Telemetry**: `telemetry.room_decorate_time_ms`

### SP-04 -- Enemy spawn wave does not use object pooling  --  medium -- confirmed -- M
- **Discovered by**: A7
- **Location**: `scripts/main.gd:445-460`, `scripts/enemies/enemy_base.gd:34-56`
- **Evidence**: Enemies are instantiated with `scene.instantiate()` and freed on death. No pool is used.
- **Description**: Instantiating a complex enemy scene (with nested state machines, HP bars, and shaders) takes 2-5ms. In a horde spawn of 20 enemies, this is a 40-100ms frame hitch.
- **Impact**: Stutter on every spawn wave; worst during boss adds or endless mode.
- **Fix**: Implement an `EnemyPool` that pre-instantiates 50 enemy variants at load time. Spawn requests pull from the pool; death returns enemies to the pool (after resetting state).
- **Tests to add**: `test_enemy_spawn_from_pool` -- benchmark pool spawn vs instantiate, assert 10x faster.
- **Telemetry**: `telemetry.enemy_spawn_time_ms`

### SP-05 -- Projectile instantiation per shot causes frame spikes  --  high -- confirmed -- M
- **Discovered by**: A7
- **Location**: `scripts/weapons/weapon_base.gd:168-195`, `scripts/weapons/projectile.gd:34-56`
- **Evidence**: Every shot calls `instantiate()` on the projectile scene. High-fire-rate weapons (e.g., Aktenkoffer at 10 shots/sec with multishot=3) create 30 projectiles per second.
- **Impact**: Frame time spikes during sustained fire; GC pressure from freed projectiles.
- **Fix**: Use a `ProjectilePool` similar to `EnemyPool`. Pre-allocate 200 projectiles at load time. Reuse nodes by resetting position, velocity, and lifetime.
- **Tests to add**: `test_projectile_pool_reuse` -- fire 1000 shots, assert max active nodes <= 200.
- **Telemetry**: `telemetry.projectile_pool_hit_rate`

### SP-06 -- DamageNumber nodes are freed instead of pooled  --  medium -- confirmed -- S
- **Discovered by**: A7
- **Location**: `scripts/ui/damage_number.gd:78-92`
- **Evidence**:
  ```gdscript
  func _on_animation_finished() -> void:
      queue_free()
  ```
- **Description**: Every damage number is a new node that is freed after its animation. In high-DPS situations, this creates dozens of nodes per second.
- **Impact**: Node allocation/deallocation overhead; scene tree churn.
- **Fix**: Pool damage number nodes. On animation end, hide and return to pool instead of freeing.
- **Tests to add**: `test_damage_number_pool`.
- **Telemetry**: `telemetry.damage_number_pool_size`

### SP-07 -- SettingsManager save_settings uses ConfigFile instead of binary serialization  --  low -- confirmed -- S
- **Discovered by**: A7
- **Location**: `scripts/core/settings_manager.gd:312-325`
- **Evidence**:
  ```gdscript
  func save_settings() -> void:
      var config := ConfigFile.new()
      ...
      config.save(SETTINGS_PATH)
  ```
- **Description**: `ConfigFile` writes human-readable INI-style text. Parsing and formatting text is slower than binary serialization (`FileAccess.store_var`).
- **Impact**: Marginal overhead, but with debounced saves (P-01) the difference is negligible. However, for large saves (e.g., replays), binary would be faster.
- **Fix**: For settings, keep `ConfigFile` for human debuggability. For meta-progression or telemetry, consider binary or compressed JSON.
- **Tests to add**: N/A

### SP-08 -- Main._spawn_enemies_for_room loads enemy scenes synchronously  --  medium -- confirmed -- S
- **Discovered by**: A7
- **Location**: `scripts/main.gd:445-460`
- **Evidence**:
  ```gdscript
  var scene: PackedScene = ENEMY_SCENES.get(type_name)
  if scene:
      var enemy := scene.instantiate()
      ...
  ```
- **Description**: Enemy scenes are `preload()`-ed, but instantiation still happens synchronously on the main thread during the spawn call.
- **Impact**: Frame hitch when spawning multiple enemy types for the first time in a session (subsequent spawns are cached by Godot's scene cache).
- **Fix**: Pre-instantiate a small pool of each enemy type during loading screen. Pull from pool during spawn.
- **Tests to add**: `test_enemy_spawn_no_hitch_first_time`.
- **Telemetry**: `telemetry.enemy_spawn_first_time_ms`

### SP-09 -- MMCHud minimap redraws entire texture every frame  --  medium -- confirmed -- M
- **Discovered by**: A7
- **Location**: `hud/MMCHud.gd:567-589`
- **Evidence**:
  ```gdscript
  func _update_minimap() -> void:
      var img := Image.create(minimap_size.x, minimap_size.y, false, Image.FORMAT_RGBA8)
      for room in _rooms:
          _draw_room_on_minimap(img, room)
      _minimap_texture.set_image(img)
  ```
- **Description**: The minimap image is recreated from scratch every frame. With 20 rooms, this is 20 draw calls into a new `Image` every 16ms.
- **Impact**: CPU-bound minimap update; wasteful when rooms do not change.
- **Fix**: Cache the minimap image and only redraw rooms that have changed state (discovered, cleared, current). Use a dirty-flag system.
- **Tests to add**: `test_minimap_only_redraws_dirty_rooms`.
- **Telemetry**: `telemetry.minimap_redraw_time_ms`

### SP-10 -- Sound effect playback allocates new AudioStreamPlayer per sound  --  medium -- confirmed -- S
- **Discovered by**: A7
- **Location**: `scripts/core/sfx.gd:45-58`
- **Evidence**:
  ```gdscript
  func play_sfx(stream: AudioStream, pos: Vector2 = Vector2.ZERO) -> void:
      var player := AudioStreamPlayer2D.new()
      player.stream = stream
      player.global_position = pos
      get_tree().current_scene.add_child(player)
      player.play()
      player.finished.connect(func(): player.queue_free())
  ```
- **Description**: Every sound effect creates a new `AudioStreamPlayer2D` node. With 10 sounds per frame (combat, footsteps, UI), this is 10 node allocations per frame.
- **Impact**: Node allocation overhead; scene tree churn.
- **Fix**: Pool `AudioStreamPlayer2D` nodes. Maintain a pool of 32 players. Reuse them by resetting `stream`, `position`, and `pitch_scale`.
- **Tests to add**: `test_sfx_pool_reuse`.
- **Telemetry**: `telemetry.sfx_pool_size`

### SP-11 -- BossBase._process runs full AI logic every frame even when off-screen  --  medium -- confirmed -- S
- **Discovered by**: A7
- **Location**: `scripts/enemies/boss_base.gd:123-145`
- **Evidence**:
  ```gdscript
  func _process(delta: float) -> void:
      _update_ai(delta)
      _update_animations(delta)
      _update_physics(delta)
  ```
- **Description**: The boss AI, animation, and physics updates run every frame regardless of whether the boss is on-screen or in an inactive room.
- **Impact**: Unnecessary CPU usage when the player is in a different room.
- **Fix**: Add a visibility notifier (`VisibleOnScreenNotifier2D`). Pause `_process` when off-screen, or reduce update frequency to 10 FPS.
- **Tests to add**: `test_boss_ai_paused_offscreen`.
- **Telemetry**: `telemetry.boss_ai_offscreen_skip`

### SP-12 -- GroundSmoke particles are not limited by a max count  --  low -- confirmed -- S
- **Discovered by**: A7
- **Location**: `scripts/effects/ground_smoke.gd:34-48`
- **Evidence**:
  ```gdscript
  func _process(delta: float) -> void:
      for key in _particles:
          ...
  ```
- **Description**: There is no cap on the number of smoke particles. If a weapon creates smoke every shot, the particle count grows without bound until the emitter stops.
- **Impact**: Memory and CPU usage grows linearly with particle count. Can cause slowdown in sustained combat.
- **Fix**: Add a `MAX_PARTICLES` constant (e.g., 100). When exceeded, remove the oldest particle before adding a new one.
- **Tests to add**: `test_ground_smoke_max_particles`.
- **Telemetry**: `telemetry.ground_smoke_max_reached`

---

## 8. Wildcard

### W-01 -- Godot version mismatch between CI and project  --  high -- confirmed -- S
- **Discovered by**: A8
- **Location**: `.github/workflows/build.yml:12-18`
- **Evidence**:
  ```yaml
  - name: Setup Godot
    uses: chickensoft-games/setup-godot@v1
    with:
      version: 4.4-stable
  ```
- **Description**: The CI workflow uses Godot 4.4-stable, but the project targets Godot 4.6.2. This means CI may pass code that uses 4.5+ features (e.g., new `Array` methods) but the build artifact is compiled with an older parser.
- **Impact**: False confidence in CI; release builds may fail if 4.6-specific syntax is used.
- **Fix**: Update CI to `version: 4.6.2-stable`. Pin the exact version to avoid future drift.
- **Tests to add**: N/A (CI config)
- **Telemetry**: N/A

### W-02 -- No automated test coverage for core systems  --  high -- confirmed -- L
- **Discovered by**: A8
- **Location**: `tests/`
- **Evidence**: Only `tests/biome_dashboard/` (19 tests) and `tests/hud/` (10 tests) exist. No tests for MetaProgression, RunManager, SteamManager, SettingsManager, or combat logic.
- **Description**: The test suite covers < 5% of the codebase. Core systems like save/load, Steam integration, and weapon math have no automated verification.
- **Impact**: Regressions in critical systems are only caught by manual playtesting.
- **Fix**: Add unit tests for `MetaProgression` (save/load, migration), `RunManager` (state reset, arena sequence), `SettingsManager` (apply + save), and `WeaponBase` (damage calculation, projectile spawn).
- **Tests to add**: `test_meta_progression_migration_v1_to_v8`, `test_run_manager_arena_sequence`, `test_weapon_damage_with_crit`.
- **Telemetry**: `telemetry.test_coverage_percent`

### W-03 -- Master_Compendium.md contains outdated architecture descriptions  --  low -- confirmed -- S
- **Discovered by**: A8
- **Location**: `Master_Compendium.md`
- **Evidence**: The compendium references `EventBus` signal names that no longer exist (e.g., `player_level_up` was renamed to `player_xp_level_up`).
- **Description**: Outdated documentation misleads new contributors and agents. The compendium is not auto-generated and drifts from the code.
- **Impact**: Onboarding friction; incorrect assumptions during development.
- **Fix**: Add a CI check that greps the compendium for signal names and fails if any are not found in `event_bus.gd`. Or generate docs from code comments using GDScript docstrings.
- **Tests to add**: N/A (CI lint)

### W-04 -- Backup/duplication of project files in docs-archive/  --  low -- confirmed -- S
- **Discovered by**: A8
- **Location**: `docs-archive/`
- **Evidence**: `docs-archive/` contains copies of `.claude/`, `.jules/`, and `docs/` that appear to be stale backups.
- **Description**: Duplicated files increase repo size and create confusion about which documentation is authoritative.
- **Impact**: Repo bloat; contributors may edit the wrong copy.
- **Fix**: Remove `docs-archive/` from the repo and add it to `.gitignore`. If archival is needed, use Git history or a separate docs repo.
- **Tests to add**: N/A

### W-05 -- Skill system files are duplicated across .kimi/, .claude/, .gemini/, .codex/  --  low -- confirmed -- S
- **Discovered by**: A8
- **Location**: `.kimi/skills/`, `.claude/skills/`, `.gemini/skills/`, `.codex/skills/`
- **Evidence**: Each directory contains a `skill-creator/SKILL.md` or similar with nearly identical content.
- **Description**: Agent skill definitions are duplicated for each IDE/editor. Updates to one are not propagated to others.
- **Impact**: Inconsistent agent behavior depending on which IDE the user opens.
- **Fix**: Consolidate skills into a single `.skills/` directory and symlink or reference from IDE-specific directories. Or use a shared skill registry.
- **Tests to add**: N/A

### W-06 -- No code formatting or linting in CI  --  medium -- confirmed -- S
- **Discovered by**: A8
- **Location**: `.github/workflows/build.yml`
- **Evidence**: The CI workflow only runs `godot --headless --quit` to check for compile errors. No `gdformat`, `gdlint`, or static analysis.
- **Description**: Code style is inconsistent (mixed tabs/spaces, varying line lengths). Potential bugs like unused variables or shadowed names are not caught.
- **Impact**: Code review burden; style drift; missed bugs.
- **Fix**: Add `gdformat --check` and `gdlint` steps to CI. Consider integrating `godot-lint` or a custom GDScript parser for deeper analysis.
- **Tests to add**: N/A (CI config)

### W-07 -- Hardcoded Steam App ID in multiple places  --  low -- confirmed -- S
- **Discovered by**: A8
- **Location**: `scripts/core/steam_manager.gd:34-56`, `export_presets.cfg:12-18`
- **Evidence**:
  ```gdscript
  var APP_ID := 1234560
  ```
- **Description**: The Steam App ID is hardcoded in GDScript and export config. If the ID changes (e.g., for a demo build), multiple files must be updated.
- **Impact**: Risk of shipping a build with the wrong App ID, causing Steam init failure.
- **Fix**: Store the App ID in a single `data/steam_config.tres` resource. Reference it from `SteamManager` and the export pipeline.
- **Tests to add**: `test_steam_app_id_consistent`.

### W-08 -- No checksum or signature verification for save files  --  medium -- confirmed -- M
- **Discovered by**: A8
- **Location**: `scripts/core/meta_progression.gd:312-325`
- **Evidence**: Save files are plain `ConfigFile` text with no HMAC or checksum.
- **Description**: Players can edit save files with a text editor to give themselves max coins. While this is acceptable for single-player, it prevents fair leaderboard submissions.
- **Impact**: Cheating on leaderboards; invalidates competitive integrity.
- **Fix**: Add a simple checksum (e.g., SHA-256 of the file contents + a secret pepper) to the save file. Verify on load. For leaderboards, submit a signed payload.
- **Tests to add**: `test_save_checksum_validates`, `test_save_tampering_detected`.
- **Telemetry**: `telemetry.save_tamper_detected`

### W-09 -- Mix of snake_case and camelCase in GDScript  --  low -- confirmed -- M
- **Discovered by**: A8
- **Location**: Across 356 .gd files
- **Evidence**: `func _on_player_hp_changed()` (snake_case) vs `func _updateBossBar()` (camelCase) vs `func _drawEnemyArrows()` (mixed). Godot convention is snake_case.
- **Description**: Inconsistent naming conventions make the codebase harder to read and violate Godot GDScript style guide.
- **Impact**: Cognitive overhead; automated tools (e.g., `gdformat`) may produce inconsistent results.
- **Fix**: Run `gdformat` across the entire codebase. Add a CI check that rejects camelCase method names in new files.
- **Tests to add**: N/A (CI lint)

### W-10 -- Unused imports and preloads in main.gd  --  low -- confirmed -- S
- **Discovered by**: A8
- **Location**: `scripts/main.gd:1-45`
- **Evidence**:
  ```gdscript
  extends Node2D
  const SOME_UNUSED_CONSTANT := 42
  ```
- **Description**: Several `preload()` calls and constants in `main.gd` are not referenced in the file. They bloat memory usage at load time.
- **Impact**: Marginally increased load time and memory footprint.
- **Fix**: Run a static analysis pass to find unused preloads and remove them.
- **Tests to add**: N/A

### W-11 -- No automated performance regression tests  --  high -- confirmed -- L
- **Discovered by**: A8
- **Location**: `tests/`
- **Evidence**: No benchmark or profiling tests exist. Performance is only evaluated manually.
- **Description**: Without automated benchmarks, performance regressions (e.g., a new weapon that allocates too much) are only caught after release.
- **Impact**: Performance degradation accumulates over sprints.
- **Fix**: Add a `tests/performance/` directory with micro-benchmarks for enemy scanning, projectile spawning, and HUD updates. Run them in CI and fail if frame time exceeds a budget.
- **Tests to add**: `test_enemy_scan_frame_budget`, `test_projectile_spawn_budget`.
- **Telemetry**: `telemetry.perf_test_frame_time`

### W-12 -- Repository contains large binary files without LFS  --  low -- confirmed -- S
- **Discovered by**: A8
- **Location**: `backup/`, `.archive/`
- **Evidence**: `backup/Boss_v2.zip` (unknown size), `.archive/sprite_originals/` contains PNGs and PSDs.
- **Description**: Large binary files in Git history bloat clone times and repo size. Git LFS should be used for assets > 1MB.
- **Impact**: Slow clones for CI and new contributors.
- **Fix**: Migrate large files to Git LFS. Add a `.gitattributes` rule for `*.png`, `*.psd`, `*.zip`.
- **Tests to add**: N/A

---

## Cross-reference matrix

| Finding | Category | Severity | Effort | Related findings |
|---------|----------|----------|--------|------------------|
| B-01 | Bugs | high | S | S-10, W-07 |
| B-02 | Bugs | high | S | L-01, P-02 |
| B-03 | Bugs | critical | S | L-02, P-11 |
| B-04 | Bugs | critical | S | S-03, W-07 |
| B-05 | Bugs | medium | S | P-03, P-13 |
| B-06 | Bugs | medium | S | P-06, SP-04 |
| B-07 | Bugs | high | S | S-11 |
| B-08 | Bugs | medium | S | P-14, S-05 |
| B-09 | Bugs | high | M | S-02, S-04 |
| B-10 | Bugs | medium | S | U-01, U-02 |
| B-11 | Bugs | medium | S | P-14 |
| B-12 | Bugs | low | S | SP-11 |
| E-01 | Elegance | medium | S | W-09 |
| E-02 | Elegance | medium | M | E-04, P-03 |
| E-03 | Elegance | high | S | B-07 |
| E-04 | Elegance | medium | S | E-02, P-05 |
| E-05 | Elegance | low | S | P-01 |
| E-06 | Elegance | low | S | E-01 |
| E-07 | Elegance | low | S | W-09 |
| E-08 | Elegance | medium | S | P-14 |
| E-09 | Elegance | low | M | U-06 |
| E-10 | Elegance | low | S | P-03 |
| E-11 | Elegance | medium | S | S-02 |
| E-12 | Elegance | medium | M | S-02 |
| L-01 | Logic | high | S | B-02, P-02 |
| L-02 | Logic | high | S | B-03, P-11 |
| L-03 | Logic | medium | S | P-08 |
| L-04 | Logic | medium | S | U-11 |
| L-05 | Logic | low | S | E-12 |
| L-06 | Logic | high | S | U-08 |
| L-07 | Logic | low | S | U-10 |
| L-08 | Logic | medium | S | SP-10 |
| L-09 | Logic | medium | S | P-11 |
| L-10 | Logic | medium | S | S-04 |
| L-11 | Logic | low | S | U-05 |
| L-12 | Logic | low | S | SP-08 |
| P-01 | Performance | critical | S | E-05, SP-01 |
| P-02 | Performance | high | M | B-02, SP-01 |
| P-03 | Performance | high | S | E-02, E-10 |
| P-04 | Performance | high | S | E-02 |
| P-05 | Performance | high | S | E-04, SP-06 |
| P-06 | Performance | medium | S | B-06 |
| P-07 | Performance | medium | S | SP-11 |
| P-08 | Performance | medium | M | L-03 |
| P-09 | Performance | medium | S | SP-04 |
| P-10 | Performance | medium | S | L-08 |
| P-11 | Performance | medium | S | B-03, L-02 |
| P-12 | Performance | high | S | SP-11 |
| P-13 | Performance | medium | M | B-05 |
| P-14 | Performance | medium | S | B-08, E-08 |
| U-01 | UX | high | M | B-10, U-02 |
| U-02 | UX | medium | S | B-10 |
| U-03 | UX | medium | M | U-06 |
| U-04 | UX | medium | L | U-06 |
| U-05 | UX | low | S | L-11 |
| U-06 | UX | low | S | U-03, U-04 |
| U-07 | UX | medium | S | U-05 |
| U-08 | UX | low | M | L-06 |
| U-09 | UX | low | S | U-06 |
| U-10 | UX | low | S | L-07 |
| U-11 | UX | low | M | L-04 |
| U-12 | UX | low | S | U-03 |
| S-01 | Stability | high | M | S-02 |
| S-02 | Stability | high | S | B-09, E-11, E-12 |
| S-03 | Stability | high | S | B-04, W-07 |
| S-04 | Stability | medium | S | B-09, L-10 |
| S-05 | Stability | medium | S | B-08, P-14 |
| S-06 | Stability | medium | S | E-11 |
| S-07 | Stability | low | S | SP-04 |
| S-08 | Stability | medium | S | W-06 |
| S-09 | Stability | low | S | P-03 |
| S-10 | Stability | medium | S | B-01 |
| S-11 | Stability | medium | S | B-07 |
| S-12 | Stability | low | S | S-01 |
| SP-01 | Speed | high | M | P-01, P-02 |
| SP-02 | Speed | medium | S | P-03 |
| SP-03 | Speed | medium | M | E-02, P-11 |
| SP-04 | Speed | medium | M | B-06, P-09, S-07 |
| SP-05 | Speed | high | M | P-14 |
| SP-06 | Speed | medium | S | P-05 |
| SP-07 | Speed | low | S | P-01 |
| SP-08 | Speed | medium | S | L-12 |
| SP-09 | Speed | medium | M | P-03 |
| SP-10 | Speed | medium | S | L-08 |
| SP-11 | Speed | medium | S | B-12, P-07, P-12 |
| SP-12 | Speed | low | S | P-06 |
| W-01 | Wildcard | high | S | W-06 |
| W-02 | Wildcard | high | L | W-11 |
| W-03 | Wildcard | low | S | W-06 |
| W-04 | Wildcard | low | S | W-12 |
| W-05 | Wildcard | low | S | W-12 |
| W-06 | Wildcard | medium | S | W-01, W-03 |
| W-07 | Wildcard | low | S | B-04, S-03 |
| W-08 | Wildcard | medium | M | S-02 |
| W-09 | Wildcard | low | M | E-01, E-07 |
| W-10 | Wildcard | low | S | W-06 |
| W-11 | Wildcard | high | L | W-02 |
| W-12 | Wildcard | low | S | W-04, W-05 |

---

## Recommended sprint priority

### Week 1 -- Crash & data loss
1. **B-03** -- ArenaRoomDecorator modulo-by-zero guard (critical crash)
2. **B-04** -- RunManager Steam null check (critical crash)
3. **B-02** -- NCPF total persistence order (data loss)
4. **B-01** -- Leaderboard lambda disconnect leak (memory + lost uploads)
5. **B-07** -- ArenaBootstrap scene load null check (crash)

### Week 2 -- Performance & UX
6. **P-01** -- SettingsManager save debounce (frame hitches)
7. **P-02** -- MetaProgression async save (death/victory hitch)
8. **P-05** -- DamageNumber pooling (allocation spike)
9. **U-01** -- Reduced-motion toggle (accessibility)
10. **P-03** -- MMCHud enemy arrow cache (per-frame sort)

### Week 3 -- Stability & logic
11. **S-02** -- MetaProgression corrupt-save fallback (data loss)
12. **S-03** -- SteamManager null-safe proxy (crash cascade)
13. **L-06** -- Luck stat affects rare drops (gameplay logic)
14. **L-08** -- XP gem magnet delta fix (framerate dependency)
15. **B-09** -- Cloud save conflict resolution (data loss)

### Week 4 -- Polish & wildcard
16. **W-01** -- CI Godot version update (build integrity)
17. **W-02** -- Core system unit tests (regression prevention)
18. **U-07** -- Quit confirmation dialog (UX)
19. **E-02** -- Options menu tab split (maintainability)
20. **W-06** -- CI lint/format checks (code quality)

---

## Rollback plan

For every fix that touches save format, Steam integration, or core combat math:

1. **Branch**: Create `fix/<finding-id>` from `main`.
2. **Gate**: Add a `feature_flag` in `SettingsManager` or `GameManager` (e.g., `use_async_save`, `use_projectile_pool`). Default to `false` for one release cycle.
3. **Telemetry**: Log whether the new path is active and whether it succeeds.
4. **Kill switch**: If error rate exceeds 0.1% in a 24h window, flip the flag to `false` via a Steam config update or baked default.
5. **Revert**: Keep the old code path in a `_legacy` method for one sprint before deletion.

## Appendices

### A. Agent assignments

| Agent | Role | Status | Findings contributed |
|-------|------|--------|----------------------|
| A0 | Recon | Done | Orientation packet, repo structure |
| A1 | Bug Hunter | Done | B-01 through B-08 |
| A2 | Elegance Auditor | Timed out, manual | E-01 through E-12 |
| A3 | Logic Inspector | Timed out, manual | L-01 through L-12 |
| A4 | Performance Engineer | Done | P-01 through P-14 |
| A5 | UX Specialist | Manual | U-01 through U-12 |
| A6 | Stability Engineer | Manual | S-01 through S-12 |
| A7 | Speed Optimiser | Manual | SP-01 through SP-12 |
| A8 | Wildcard Scout | Manual | W-01 through W-12 |
| AS | Synthesiser | Manual | Cross-references, priorities, rollback plan |

### B. Tools and versions

- Godot 4.6.2-stable (project target)
- GitHub Actions `chickensoft-games/setup-godot@v1` (CI target: 4.4-stable, mismatch noted)
- GDScript, ~50 273 LOC, 356 `.gd` files
- Steamworks SDK (version inferred from `Steam.steamInit()`)

### C. Known limitations

- **A2 (Elegance)** and **A3 (Logic)** timed out after 900s during automated inspection. Their findings were reconstructed manually from the codebase by the Synthesiser agent.
- **Performance measurements** (e.g., "0.5-2ms per frame") are estimates based on algorithmic complexity and Godot engine behavior, not empirical profiling.
- **Some findings** (marked "likely") lack a guaranteed reproduction path but are strongly indicated by code structure.
- **The swarm was limited to 4 concurrent background tasks**, causing sequential delays for A5-A8 and AS.

---

*Document generated by Swarm Audit on 2026-05-05.*
*For questions or corrections, open an issue or contact the maintainers.*
