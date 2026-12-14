## ScriptAssetScraper — extracts preload("…") asset paths from a .gd source file.
## Used by DecorationsSection (decorator scripts) and FloorSection (tile atlas preloads).
@tool
class_name ScriptAssetScraper
extends RefCounted


## Parses `path` and returns every `preload("…")` target string found.
## Paths are returned verbatim (usually `res://…`).
static func scrape_preloads(path: String) -> Array[String]:
	var out: Array[String] = []
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	var src := f.get_as_text()
	var re := RegEx.new()
	re.compile('preload\\(\\s*"([^"]+)"\\s*\\)')
	for m in re.search_all(src):
		out.append(m.get_string(1))
	return out


## Filters a list of preload paths to only those matching the given extensions.
## `exts` is a lowercase list like ["png", "jpg", "webp"].
static func filter_by_ext(paths: Array[String], exts: Array) -> Array[String]:
	var out: Array[String] = []
	for p in paths:
		var ext := p.get_extension().to_lower()
		if exts.has(ext):
			out.append(p)
	return out
