## SidecarLoader — save/load/ensure for sidecar .tres resources.
## Auto-creates parent directories. Never touches .gd files.
@tool
class_name BiomeDashboardSidecarLoader
extends RefCounted


## Save a resource to `path`. Auto-creates parent dirs. Returns true on success.
static func save(resource: Resource, path: String) -> bool:
    _ensure_parent_dir(path)
    var err := ResourceSaver.save(resource, path)
    return err == OK


## Load a resource from `path`. Returns null if file missing or parse failed.
static func load(path: String) -> Resource:
    if not ResourceLoader.exists(path):
        return null
    var res := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
    if res == null:
        push_error("SidecarLoader.load: failed to load resource at %s (file exists but could not be parsed)" % path)
    return res


## If `path` exists, load it. Otherwise create a new instance of `script` and save it.
static func ensure(path: String, script: Script) -> Resource:
    if ResourceLoader.exists(path):
        return load(path)
    var res: Resource = script.new()
    if not save(res, path):
        push_error("SidecarLoader.ensure: failed to save new resource to %s" % path)
        return null
    return res


## List every .tres file in `dir_path` (non-recursive). Returns absolute res:// paths.
static func list_dir(dir_path: String) -> Array[String]:
    var out: Array[String] = []
    var da := DirAccess.open(dir_path)
    if da == null:
        return out
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if entry.ends_with(".tres"):
            out.append(dir_path.path_join(entry))
        entry = da.get_next()
    da.list_dir_end()
    return out


static func _ensure_parent_dir(path: String) -> void:
    var parent := path.get_base_dir()
    if parent == "":
        return
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(parent))
