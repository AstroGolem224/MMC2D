## GamepadManager — Erkennt Gamepad-Verbindungen und stellt den rechten Stick als Zielrichtung bereit.
## Autoload: Singleton. Wird von CharacterController und OptionsMenu abgefragt.
##
## Rechter Stick  → Zielrichtung (Aim)
## Linker Stick   → Bewegung (via project.godot Bindings bereits erledigt)
## UI-Navigation  → Godot Built-in ui_* Actions + D-Pad Bindings

extends Node

signal gamepad_connected(device_id: int)
signal gamepad_disconnected(device_id: int)
signal input_mode_changed(is_gamepad: bool)

## Aktueller Geraete-Index (−1 = kein Gamepad aktiv)
var active_device: int = -1:
	set(value):
		active_device = value
		if is_inside_tree():
			set_process(active_device >= 0)
var is_gamepad_active: bool = false

## Letzter bekannter Aim-Vektor vom rechten Stick
var right_stick: Vector2 = Vector2.ZERO

## Deadzone fuer rechten Stick (dynamisch aus SettingsManager gelesen)
var aim_deadzone: float = 0.2


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	call_deferred("_sync_settings")
	# Pruefen ob bereits ein Gamepad verbunden ist
	for i in range(4):
		if Input.get_joy_name(i) != "":
			_activate_gamepad(i)
			break
	set_process(active_device >= 0)


static func _sanitize_deadzone(val: float) -> float:
	if not is_finite(val):
		return 0.2
	return clampf(val, 0.05, 0.90)


func _sync_settings() -> void:
	if SettingsManager:
		aim_deadzone = _sanitize_deadzone(SettingsManager.get_gamepad_deadzone())


## Aufruf aus OptionsMenu wenn Deadzone-Slider geaendert wird.
func update_deadzone(val: float) -> void:
	aim_deadzone = _sanitize_deadzone(val)


## Loest einen kurzen Rumble aus (falls Gamepad aktiv + Rumble eingeschaltet).
func rumble(weak: float = 0.3, strong: float = 0.0, duration: float = 0.15) -> void:
	if active_device < 0:
		return
	if SettingsManager and not SettingsManager.get_gamepad_rumble():
		return
	var safe_weak: float = clampf(weak, 0.0, 1.0) if is_finite(weak) else 0.0
	var safe_strong: float = clampf(strong, 0.0, 1.0) if is_finite(strong) else 0.0
	var safe_dur: float = clampf(duration, 0.0, 2.0) if is_finite(duration) else 0.0
	if safe_dur <= 0.0 or (safe_weak <= 0.0 and safe_strong <= 0.0):
		return
	Input.start_joy_vibration(active_device, safe_weak, safe_strong, safe_dur)


func _process(_delta: float) -> void:
	if active_device < 0:
		right_stick = Vector2.ZERO
		return
	
	var rx := Input.get_joy_axis(active_device, JOY_AXIS_RIGHT_X)
	var ry := Input.get_joy_axis(active_device, JOY_AXIS_RIGHT_Y)
	var raw := Vector2(rx, ry)
	var dz := _sanitize_deadzone(aim_deadzone)
	
	# Radiale Deadzone
	var raw_len := raw.length()
	if raw_len > dz:
		var mag := clampf((raw_len - dz) / (1.0 - dz), 0.0, 1.0)
		right_stick = (raw / raw_len) * mag
	else:
		right_stick = Vector2.ZERO
	
	# Input-Modus erkennen: wenn Maus benutzt wird waehrend Gamepad aktiv → Mouse-Modus
	if is_gamepad_active and Input.get_last_mouse_velocity().length() > 10.0:
		_set_gamepad_active(false)


func _exit_tree() -> void:
	if active_device >= 0:
		Input.stop_joy_vibration(active_device)
	if is_gamepad_active:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if Input.joy_connection_changed.is_connected(_on_joy_connection_changed):
		Input.joy_connection_changed.disconnect(_on_joy_connection_changed)


## _input() (nicht _unhandled_input): erkennt Gamepad<->Maus/Tastatur-Wechsel auch in
## offenen Menues/Modals, deren UI-Controls Tasten/Buttons bereits konsumieren.
func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if not jb.pressed:
			return
		if active_device != jb.device and jb.device >= 0:
			active_device = jb.device
		elif active_device < 0 and Input.get_connected_joypads().size() > 0:
			_activate_gamepad(Input.get_connected_joypads()[0])
		_set_gamepad_active(true)
	elif event is InputEventJoypadMotion:
		var jm := event as InputEventJoypadMotion
		if absf(jm.axis_value) <= _sanitize_deadzone(aim_deadzone):
			return
		if active_device != jm.device and jm.device >= 0:
			active_device = jm.device
		elif active_device < 0 and Input.get_connected_joypads().size() > 0:
			_activate_gamepad(Input.get_connected_joypads()[0])
		_set_gamepad_active(true)
	elif event is InputEventKey:
		if not (event as InputEventKey).pressed:
			return
		_set_gamepad_active(false)
	elif event is InputEventMouseButton:
		if not (event as InputEventMouseButton).pressed:
			return
		_set_gamepad_active(false)
	elif event is InputEventMouseMotion:
		if (event as InputEventMouseMotion).relative.length() > 5.0:
			_set_gamepad_active(false)


## Liefert den Aim-Vektor fuer Gamepad (normalisiert, oder zero wenn Maus aktiv)
func get_aim_vector() -> Vector2:
	return right_stick


## Gibt true zurueck wenn ein Gamepad benutzt wird
func using_gamepad() -> bool:
	return is_gamepad_active


func _activate_gamepad(device_id: int) -> void:
	active_device = device_id
	_set_gamepad_active(true)
	push_warning("GamepadManager: Gamepad verbunden — " + Input.get_joy_name(device_id))


func _set_gamepad_active(state: bool) -> void:
	if is_gamepad_active == state:
		return
	is_gamepad_active = state
	input_mode_changed.emit(state)
	# Cursor ausblenden bei Gamepad, einblenden bei Maus
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if state else Input.MOUSE_MODE_VISIBLE


func _on_joy_connection_changed(device_id: int, connected: bool) -> void:
	if connected:
		_activate_gamepad(device_id)
		gamepad_connected.emit(device_id)
	else:
		Input.stop_joy_vibration(device_id)
		if active_device == device_id:
			var fallback_device: int = -1
			for pad_id in Input.get_connected_joypads():
				if pad_id != device_id:
					fallback_device = pad_id
					break
			if fallback_device >= 0:
				active_device = fallback_device
			else:
				active_device = -1
				right_stick = Vector2.ZERO
				_set_gamepad_active(false)
		gamepad_disconnected.emit(device_id)
