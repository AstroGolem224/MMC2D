## DebugLogger — schreibt Warnings/Errors in user://logs/error_report.md
## Nutzung: DebugLogger.warn("Context", "Nachricht")
##          DebugLogger.error("Context", "Nachricht")
## Die Datei liegt nach dem Spielstart unter:
##   Linux: ~/.local/share/godot/app_userdata/Meat-Machine-Cycle/logs/error_report.md
##   Windows: %APPDATA%\Godot\app_userdata\Meat-Machine-Cycle\logs\error_report.md
extends Node

## LOAD-404: Idle-Last-Politur. Früher flushte JEDER warn/error/info synchron auf
## Disk (FileAccess.flush() = Disk-Sync). Jetzt gepuffert mit Intervall-Flush:
## - error() flusht SOFORT (Crash-Safety: ein Crash muss den letzten Error sehen).
## - warn()/info() werden nur gestored und periodisch (FLUSH_INTERVAL) geflusht.
## - Zusätzlich Flush bei Exit (_exit_tree / WM_CLOSE_REQUEST) und im PREDELETE.
const FLUSH_INTERVAL: float = 5.0

var _file: FileAccess = null
var _warn_count: int = 0
var _error_count: int = 0
var _dirty: bool = false  # ungeflushte Buffer-Schreibvorgänge offen?
var _flush_timer: float = FLUSH_INTERVAL


func _ready() -> void:
	## Läuft auch während Pause-States, damit der periodische Flush nicht stehenbleibt.
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir() + "/logs")
	_file = FileAccess.open("user://logs/error_report.md", FileAccess.WRITE)
	if not _file:
		push_warning("DebugLogger: Konnte error_report.md nicht öffnen")
		return
	var ts := Time.get_datetime_string_from_system()
	_file.store_string("# MMC Error Report\n\n")
	_file.store_string("**Session:** %s  \n" % ts)
	_file.store_string("**Version:** %s  \n\n" % ProjectSettings.get_setting("application/config/version", "?"))
	_file.store_string("---\n\n")
	_file.flush()
	set_process(false)


func _process(delta: float) -> void:
	if not _dirty:
		set_process(false)
		return
	_flush_timer -= delta
	if _flush_timer <= 0.0:
		_flush_timer = FLUSH_INTERVAL
		_flush()


func warn(context: String, msg: String) -> void:
	push_warning("[%s] %s" % [context, msg])
	_write("⚠️ WARN", context, msg)
	_warn_count += 1


func error(context: String, msg: String) -> void:
	push_error("[%s] %s" % [context, msg])
	## Errors sofort flushen — ein folgender Crash muss den Error auf Disk haben.
	_write("❌ ERROR", context, msg, true)
	_error_count += 1


func info(context: String, msg: String) -> void:
	print("[%s] %s" % [context, msg])
	_write("ℹ️ INFO", context, msg)


## immediate=true erzwingt sofortigen Disk-Flush (Crash-Safety für Errors).
## Sonst nur store_string (gepuffert), Flush übernimmt _process / Exit.
func _write(level: String, context: String, msg: String, immediate: bool = false) -> void:
	if not _file:
		return
	var ts := Time.get_time_string_from_system()
	_file.store_string("**%s** `%s` [%s]  \n%s\n\n" % [level, ts, context, msg])
	if immediate:
		_file.flush()
		_dirty = false
		_flush_timer = FLUSH_INTERVAL
		set_process(false)
	else:
		_dirty = true
		set_process(true)


func _flush() -> void:
	if _file and _dirty:
		_file.flush()
		_dirty = false
	set_process(false)


func _exit_tree() -> void:
	_flush()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_flush()
	elif what == NOTIFICATION_PREDELETE and _file:
		_file.store_string("\n---\n\n**Summary:** %d warnings, %d errors\n" % [_warn_count, _error_count])
		_file.close()
		_file = null
