## HoverNameResolver — pure, static helpers for the asset-name-on-hover feature.
## Keine Scene-/Autoload-Abhängigkeit → headless unit-testbar.
class_name HoverNameResolver
extends RefCounted


## Gruppe → Priorität. Höchster Wert gewinnt, wenn mehrere Collider unter dem Cursor liegen.
const _GROUP_PRIORITY := {
    "player": 100,
    "boss": 90,
    "enemy": 80,
    "pickup": 60,
    "projectile": 40,
    "decoration": 20,
}


## Höchste Gruppenpriorität eines Nodes (0 wenn in keiner bekannten Gruppe).
static func priority_for(node: Node) -> int:
    if node == null or not is_instance_valid(node):
        return 0
    var best := 0
    for g in _GROUP_PRIORITY:
        if node.is_in_group(g):
            var p: int = _GROUP_PRIORITY[g]
            if p > best:
                best = p
    return best


## Wählt aus einer Liste von Nodes den mit höchster Priorität.
## Leeres/komplett invalides Array → null. Bei Gleichstand gewinnt der zuerst gefundene Node.
static func pick_best(nodes: Array) -> Node:
    var best: Node = null
    var best_p := -1
    for n: Variant in nodes:
        if not is_instance_valid(n) or not (n is Node):
            continue
        var node := n as Node
        var p := priority_for(node)
        if p > best_p:
            best_p = p
            best = node
    return best


## Löst den Anzeigenamen eines Nodes über die Prioritätskette auf.
static func resolve_display_name(node: Node) -> String:
    if node == null or not is_instance_valid(node):
        return ""
    if node.has_method("get_display_name"):
        var hooked_val: Variant = node.call("get_display_name")
        if hooked_val != null:
            var hooked: String = str(hooked_val)
            if hooked != "":
                return hooked
    var ed: Variant = node.get("enemy_data")
    if is_instance_valid(ed) and ed is Object:
        var dn: Variant = (ed as Object).get("display_name")
        if dn != null and str(dn) != "":
            return str(dn)
    if node.has_meta("display_name"):
        var meta_val: Variant = node.get_meta("display_name")
        if meta_val != null:
            var m := str(meta_val)
            if m != "":
                return m
    return humanize(node.name)


## Wandelt einen rohen Node-/ID-Namen in einen lesbaren Anzeigenamen.
## snake_case + camelCase/PascalCase → Title Case mit Leerzeichen.
## Godot-Dedup-Suffix ("@123") und Bindestriche werden behandelt.
static func humanize(raw: String) -> String:
    var s := raw
    # Godot-Auto-Namen abräumen: führendes "@" (z.B. "@StaticBody2D@7" -> "StaticBody2D@7")
    # und den Dedup-Suffix ab dem nächsten "@" (z.B. "Wall@3" -> "Wall").
    while s.begins_with("@"):
        s = s.substr(1)
    var at := s.find("@")
    if at != -1:
        s = s.substr(0, at)
    s = s.replace("_", " ").replace("-", " ")

    var out := ""
    for i in s.length():
        var c := s[i]
        if i > 0:
            var prev := s[i - 1]
            var c_upper := _is_upper(c)
            var prev_lower := _is_lower(prev)
            var prev_digit := _is_digit(prev)
            var next_lower := i + 1 < s.length() and _is_lower(s[i + 1])
            var upper_boundary := c_upper and (prev_lower or prev_digit or (_is_upper(prev) and next_lower))
            var digit_boundary := _is_digit(c) and (_is_upper(prev) or _is_lower(prev))
            var letter_after_digit := (_is_upper(c) or _is_lower(c)) and prev_digit
            if upper_boundary or digit_boundary or letter_after_digit:
                out += " "
        out += c

    var words := out.split(" ", false)
    var res: Array[String] = []
    for w in words:
        if w == w.to_upper():
            res.append(w)                       # Akronyme bleiben (XP, HR)
        else:
            res.append(w.substr(0, 1).to_upper() + w.substr(1))
    return " ".join(res)


static func _is_upper(c: String) -> bool:
    return c != c.to_lower() and c == c.to_upper()


static func _is_lower(c: String) -> bool:
    return c != c.to_upper() and c == c.to_lower()


static func _is_digit(c: String) -> bool:
    return c >= "0" and c <= "9"
