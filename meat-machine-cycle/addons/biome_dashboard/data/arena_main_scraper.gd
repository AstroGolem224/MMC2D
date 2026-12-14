## ArenaMainScraper — extracts constants from a *_arena_main.gd source file via regex.
## Tolerant: missing constants return defaults, never crash.
## Output shape: { max_enemies, wave_duration, spawn_distance_min, spawn_distance_max,
##                 enemy_scene_keys: Array[String], boss_scene_paths: Array[String] }
@tool
class_name ArenaMainScraper
extends RefCounted


static func scrape(script_path: String) -> Dictionary:
    var src := _read(script_path)
    var const_bosses := _scrape_boss_scene_paths(src)
    var dict_bosses := _scrape_boss_scene_paths_from_enemy_dict(src)
    var wave_bosses := _scrape_boss_scene_paths_from_boss_wave_types(src)
    var filename_bosses := _scrape_boss_scene_paths_by_filename(src)
    var combined: Array[String] = []
    for p in const_bosses:
        if not combined.has(p):
            combined.append(p)
    for p in dict_bosses:
        if not combined.has(p):
            combined.append(p)
    for p in wave_bosses:
        if not combined.has(p):
            combined.append(p)
    for p in filename_bosses:
        if not combined.has(p):
            combined.append(p)
    return {
        "max_enemies":        _scrape_int(src, "MAX_ENEMIES", 0),
        "wave_duration":      _scrape_float(src, "WAVE_DURATION", 0.0),
        "spawn_distance_min": _scrape_float(src, "SPAWN_DISTANCE_MIN", 0.0),
        "spawn_distance_max": _scrape_float(src, "SPAWN_DISTANCE_MAX", 0.0),
        "enemy_scene_keys":   _scrape_enemy_scene_keys(src),
        "boss_scene_paths":   combined,
    }


static func _read(path: String) -> String:
    var f := FileAccess.open(path, FileAccess.READ)
    if f == null:
        return ""
    return f.get_as_text()


static func _scrape_int(src: String, name: String, fallback: int) -> int:
    var re := RegEx.new()
    re.compile("const\\s+%s\\s*:\\s*int\\s*=\\s*(-?\\d+)" % name)
    var m := re.search(src)
    return fallback if m == null else int(m.get_string(1))


static func _scrape_float(src: String, name: String, fallback: float) -> float:
    var re := RegEx.new()
    re.compile("const\\s+%s\\s*:\\s*float\\s*=\\s*(-?\\d+(?:\\.\\d+)?)" % name)
    var m := re.search(src)
    return fallback if m == null else float(m.get_string(1))


static func _scrape_enemy_scene_keys(src: String) -> Array[String]:
    var out: Array[String] = []
    var block_re := RegEx.new()
    block_re.compile("ENEMY_SCENES\\s*:?\\s*Dictionary?\\s*=\\s*\\{([\\s\\S]*?)\\}")
    var m := block_re.search(src)
    if m == null:
        return out
    var body := m.get_string(1)
    var key_re := RegEx.new()
    key_re.compile('"([^"]+)"\\s*:')
    for km in key_re.search_all(body):
        out.append(km.get_string(1))
    return out


static func _scrape_boss_scene_paths(src: String) -> Array[String]:
    var out: Array[String] = []
    var re := RegEx.new()
    # Match boss consts: any const that preloads a .tscn and has BOSS in the name
    re.compile('const\\s+[A-Z_0-9]*BOSS[A-Z_0-9]*\\s*(?::\\s*PackedScene)?\\s*:?=?\\s*preload\\(\\s*"([^"]+\\.tscn)"\\s*\\)')
    for m in re.search_all(src):
        out.append(m.get_string(1))
    return out


## Extracts boss scene paths from entries inside the ENEMY_SCENES dict whose key
## contains "boss" (e.g. `"printer_jam_boss": preload("…")`). Used for biomes like
## Büro that inline their boss scenes into the main enemy-scene dict.
static func _scrape_boss_scene_paths_from_enemy_dict(src: String) -> Array[String]:
    var out: Array[String] = []
    var block_re := RegEx.new()
    block_re.compile("ENEMY_SCENES\\s*:?\\s*Dictionary?\\s*=\\s*\\{([\\s\\S]*?)\\}")
    var m := block_re.search(src)
    if m == null:
        return out
    var body := m.get_string(1)
    var entry_re := RegEx.new()
    entry_re.compile('"([^"]*boss[^"]*)"\\s*:\\s*preload\\(\\s*"([^"]+\\.tscn)"\\s*\\)')
    for em in entry_re.search_all(body):
        out.append(em.get_string(2))
    return out


## Extracts boss scene paths by looking at BOSS_WAVE_TYPES (or similarly-named)
## string-array consts, then resolving each entry against ENEMY_SCENES by key.
## Catches bosses whose ENEMY_SCENES key does NOT contain "boss" (e.g. "ceo_mech").
static func _scrape_boss_scene_paths_from_boss_wave_types(src: String) -> Array[String]:
    var out: Array[String] = []
    # Find any const matching *BOSS*TYPES or *BOSS_WAVE* that is a string array
    var wave_re := RegEx.new()
    wave_re.compile('const\\s+[A-Z_0-9]*BOSS[A-Z_0-9]*\\s*(?::\\s*Array\\[String\\])?\\s*=\\s*\\[([^\\]]*)\\]')
    var boss_ids: Array[String] = []
    for m in wave_re.search_all(src):
        var body := m.get_string(1)
        var str_re := RegEx.new()
        str_re.compile('"([^"]+)"')
        for sm in str_re.search_all(body):
            var bid := sm.get_string(1)
            if not boss_ids.has(bid):
                boss_ids.append(bid)

    if boss_ids.is_empty():
        return out

    # Now parse ENEMY_SCENES and look up each boss_id's .tscn path
    var block_re := RegEx.new()
    block_re.compile("ENEMY_SCENES\\s*:?\\s*Dictionary?\\s*=\\s*\\{([\\s\\S]*?)\\}")
    var bm := block_re.search(src)
    if bm == null:
        return out
    var enemy_body := bm.get_string(1)
    for bid in boss_ids:
        var entry_re := RegEx.new()
        entry_re.compile('"%s"\\s*:\\s*preload\\(\\s*"([^"]+\\.tscn)"\\s*\\)' % _escape_regex(bid))
        var em := entry_re.search(enemy_body)
        if em != null:
            out.append(em.get_string(1))
    return out


## Final fallback: scans for ANY preload("…_boss.tscn") regardless of const name or
## enclosing context. Catches bosses like `const _CWO_SCENE := preload("…chief_wellbeing_officer_boss.tscn")`
## where the const has no BOSS marker but the scene filename does.
static func _scrape_boss_scene_paths_by_filename(src: String) -> Array[String]:
    var out: Array[String] = []
    var re := RegEx.new()
    re.compile('preload\\(\\s*"([^"]+_boss\\.tscn)"\\s*\\)')
    for m in re.search_all(src):
        out.append(m.get_string(1))
    return out


static func _escape_regex(s: String) -> String:
    var out := ""
    for i in range(s.length()):
        var c := s[i]
        if "\\^$.|?*+()[]{}".contains(c):
            out += "\\" + c
        else:
            out += c
    return out
