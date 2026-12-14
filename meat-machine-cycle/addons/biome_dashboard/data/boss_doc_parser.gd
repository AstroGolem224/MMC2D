## BossDocParser — reads the class-level ## doc comment of a boss .gd file.
## Splits into: a free-text `description` (everything before the first "Phase ..." line),
## and `phases: Array[Dictionary]` with { label, condition, body }.
@tool
class_name BossDocParser
extends RefCounted


static func parse(script_path: String) -> Dictionary:
    var lines := _read_doc_lines(script_path)
    var description_parts: Array[String] = []
    var phases: Array[Dictionary] = []

    var phase_re := RegEx.new()
    # Matches: "Phase 1 (>50% HP): Chase + fireball every 2s."
    #           label ↑          condition ↑ body ↑
    phase_re.compile("^(Phase\\s+\\d+)\\s*\\(([^)]+)\\)\\s*:\\s*(.*)$")

    for raw_line in lines:
        var line := raw_line.strip_edges()
        if line.is_empty():
            continue
        var m := phase_re.search(line)
        if m == null:
            if phases.is_empty():
                description_parts.append(line)
            else:
                # Continuation of the previous phase — append to body with a space separator.
                var last: Dictionary = phases[-1]
                last.body = "%s %s" % [last.body, line]
        else:
            phases.append({
                "label": m.get_string(1),
                "condition": m.get_string(2),
                "body": m.get_string(3),
            })

    return {
        "description": "\n".join(description_parts),
        "phases": phases,
    }


static func _read_doc_lines(path: String) -> Array[String]:
    var out: Array[String] = []
    var f := FileAccess.open(path, FileAccess.READ)
    if f == null:
        return out
    while not f.eof_reached():
        var line := f.get_line()
        if line.begins_with("##"):
            # Strip the leading ## (one or two chars) and optional single space
            var stripped := line.substr(2)
            if stripped.begins_with(" "):
                stripped = stripped.substr(1)
            out.append(stripped)
        elif line.strip_edges().is_empty():
            # blank line within doc block is fine, keep going
            if not out.is_empty():
                out.append("")
            continue
        else:
            # First non-comment, non-blank line ends the doc block
            break
    return out
