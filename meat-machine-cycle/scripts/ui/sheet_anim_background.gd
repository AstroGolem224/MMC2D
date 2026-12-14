extends TextureRect
class_name SheetAnimBackground
## Animierter Spritesheet-Hintergrund fuer UI (Control-Tree).
##
## Cycelt durch die NxM-Zellen eines Sheets via AtlasTexture-Region-Swap mit fester
## FPS — analog zum Karten-Anim-Loop in character_select_new_controller.gd, aber
## generisch und als eigenstaendiger TextureRect nutzbar (Anchors/Stretch bleiben
## erhalten). Genutzt fuers Hauptmenue (regen-loop ueber der Stadt, sauberer Innenraum).
##
## Das Sheet wird zeilenweise gelesen (Frame 0 = oben links). total_frames erlaubt
## leere Endzellen (z.B. 9 echte Frames in einem 3x3-Grid).

@export var sheet: Texture2D
@export var hframes: int = 3
@export var vframes: int = 3
## 0 = hframes*vframes; >0 = nur die ersten N Zellen abspielen.
@export var total_frames: int = 9
## Abspielgeschwindigkeit in Frames pro Sekunde.
@export var loop_fps: float = 4.0

var _atlas: AtlasTexture = null
var _frames: int = 1
var _frame: int = 0
var _frame_timer: float = 0.0
var _fw: float = 0.0
var _fh: float = 0.0


func _ready() -> void:
	if sheet == null:
		set_process(false)
		return
	_frames = maxi(total_frames if total_frames > 0 else hframes * vframes, 1)
	_fw = float(sheet.get_width()) / float(maxi(hframes, 1))
	_fh = float(sheet.get_height()) / float(maxi(vframes, 1))
	_atlas = AtlasTexture.new()
	_atlas.atlas = sheet
	_atlas.region = _region(0)
	texture = _atlas
	# Statisch, falls nur 1 Frame oder fps<=0 — spart den _process-Tick im Menue-Idle.
	set_process(_frames > 1 and loop_fps > 0.0)


func _region(f: int) -> Rect2:
	var i := f % maxi(_frames, 1)
	var col := i % maxi(hframes, 1)
	@warning_ignore("integer_division")
	var row := i / maxi(hframes, 1)
	return Rect2(col * _fw, row * _fh, _fw, _fh)


func _process(delta: float) -> void:
	_frame_timer += delta
	var frame_dur: float = 1.0 / loop_fps
	if _frame_timer < frame_dur:
		return
	_frame_timer -= frame_dur
	_frame = (_frame + 1) % _frames
	_atlas.region = _region(_frame)
