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
var active_device: int = -1
var is_gamepad_active: bool = false

## Letzter bekannter Aim-Vektor vom rechten Stick
var right_stick: Vector2 = Vector2.ZERO

## Deadzone fuer rechten Stick (dynamisch aus SettingsManager gelesen)
var aim_deadzone: float = 0.2


func _ready() -> void:
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	call_deferred("_sync_settings")
	# Pruefen ob bereits ein Gamepad verbunden ist
	for i in range(4):
		if Input.get_joy_name(i) != "":
			_activate_gamepad(i)
			break


func _sync_settings() -> void:
	if SettingsManager:
		aim_deadzone = SettingsManager.get_gamepad_deadzone()


## Aufruf aus OptionsMenu wenn Deadzone-Slider geaendert wird.
func update_deadzone(val: float) -> void:
	aim_deadzone = val


## Loest einen kurzen Rumble aus (falls Gamepad aktiv + Rumble eingeschaltet).
func rumble(weak: float = 0.3, strong: float = 0.0, duration: float = 0.15) -> void:
	if active_device < 0:
		return
	if SettingsManager and not SettingsManager.get_gamepad_rumble():
		return
	Input.start_joy_vibration(active_device, weak, strong, duration)


func _process(_delta: float) -> void:
	if active_device < 0:
		right_stick = Vector2.ZERO
		return
	
	var rx := Input.get_joy_axis(active_device, JOY_AXIS_RIGHT_X)
	var ry := Input.get_joy_axis(active_device, JOY_AXIS_RIGHT_Y)
	var raw := Vector2(rx, ry)
	
	# Radiale Deadzone
	if raw.length() > aim_deadzone:
		right_stick = raw.normalized() * ((raw.length() - aim_deadzone) / (1.0 - aim_deadzone))
	else:
		right_stick = Vector2.ZERO
	
	# Input-Modus erkennen: wenn Maus/Tastatur benutzt wird → Mouse-Modus
	if Input.get_last_mouse_velocity().length() > 10.0:
		_set_gamepad_active(false)


func _exit_tree() -> void:
	if Input.joy_connection_changed.is_connected(_on_joy_connection_changed):
		Input.joy_connection_changed.disconnect(_on_joy_connection_changed)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		if not (event as InputEventJoypadButton).pressed:
			return
		if active_device < 0 and Input.get_connected_joypads().size() > 0:
			_activate_gamepad(Input.get_connected_joypads()[0])
		_set_gamepad_active(true)
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) <= aim_deadzone:
			return
		if active_device < 0 and Input.get_connected_joypads().size() > 0:
			_activate_gamepad(Input.get_connected_joypads()[0])
		_set_gamepad_active(true)
	elif event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion:
		if (event as InputEventMouseMotion) != null:
			var mm := event as InputEventMouseMotion
			if mm.relative.length() > 5.0:
				_set_gamepad_active(false)
		else:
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
		if active_device == device_id:
			active_device = -1
			_set_gamepad_active(false)
		gamepad_disconnected.emit(device_id)
