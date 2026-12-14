## UITheme — Globales Design-System fuer MMC.
## Stellt Farbkonstanten und Font-Preloads bereit.
## Als Autoload registrieren: UITheme -> res://scripts/core/ui_theme.gd
extends Node

# --- Semantische Farben (SWARM-UX-05: Single Source of Truth) ---
# Screens sollen NICHT eigene Hex-Toene fuer dieselbe Bedeutung definieren.
# In const-Initialisierern anderer Skripte (Autoload nicht compile-time
# erreichbar) den hier dokumentierten Wert 1:1 spiegeln und kommentieren.
const PRIMARY  := Color(1.0, 0.168, 0.839)        # Magenta — Marken-/Hauptakzent
const INFO     := Color(0.152, 0.898, 1.0)        # Cyan — neutrale Info/Sekundaerakzent
const DANGER   := Color(1.0, 0.168, 0.352)        # DAS kanonische Danger-Rot
const WARN     := Color(1.0, 0.812, 0.227)        # Amber — Warnung/Countdown
const OK       := Color(0.239, 1.0, 0.69)         # Gruen — positiv/Heilung
const CURRENCY := Color(1.0, 0.549, 0.0)          # #FF8C00 — Scrap/Meatcoins
const TEXT     := Color(0.916, 0.965, 1.0)        # Primaertext
const TEXT_DIM := Color(0.43, 0.48, 0.6)          # Sekundaertext

# --- Telegraph-Farbsystem (SWARM-UX-03) ---
# Schadenszonen/Telegraphs sind biomuebergreifend IMMER Rot/Orange — Gruen ist
# exklusiv fuer Heilung (FX_HEAL), Cyan fuer HUD-Info. Biom-Flavour gehoert in
# Boden-Sprite/Innenflaeche, der Warn-Ring bleibt identisch.
const TELEGRAPH_HOSTILE      := Color(1.0, 0.3, 0.15)   # Fuellung hostiler Zonen
const TELEGRAPH_HOSTILE_RING := Color(1.0, 0.45, 0.1)   # Warn-Ring/Outline
const FX_HEAL                := Color(0.2, 1.0, 0.4)    # Gruen NUR fuer Heilung

# --- Farben (Legacy-Namen) ---
const BG_VOID    := Color(0.031, 0.051, 0.075, 1.0)  # #080d13
const BG_SURFACE := Color(0.078, 0.106, 0.125, 1.0)  # #141b20

const ACCENT_CYAN   := Color(0.051, 0.910, 0.961, 1.0)  # #0de8f5
const ACCENT_VIOLET := Color(0.659, 0.333, 0.969, 1.0)  # #a855f7
const ACCENT_RED    := DANGER                            # SWARM-UX-05: auf kanonisches Danger-Rot vereinheitlicht
const ACCENT_GOLD   := Color(0.788, 0.592, 0.165, 1.0)  # #c9972a
const NEON_GREEN    := Color(0.298, 0.686, 0.314, 1.0)  # #4caf50
const TEXT_SECONDARY := Color(0.541, 0.522, 0.471, 1.0) # #8a8578

# --- Font-Rollenmodell (SWARM-UX-13) ---
# Display/Header = Orbitron · Daten/Mono = JetBrains Mono · Pixel-Akzent = Iceland.
# Neue Screens benutzen NUR diese drei Rollen; Exoten (ShareTechMono, Rajdhani,
# Dokdo, Rubikiso, Barlow, vt323) nicht neu referenzieren.
const FONT_ORBITRON   := "res://assets/fonts/orbitron_bold.woff2"
const FONT_JETBRAINS  := "res://assets/fonts/jetbrainsmono_regular.woff2"
const FONT_BARLOW     := "res://assets/fonts/barlowcondensed_extrabold.woff2"
const FONT_ICELAND    := "res://assets/fonts/iceland_regular.ttf"
const FONT_RUBIKISO   := "res://assets/fonts/rubikiso_regular.ttf"

var _font_cache: Dictionary = {}


func get_font(path: String) -> FontFile:
	if _font_cache.has(path):
		return _font_cache[path]
	var f := load(path) as FontFile
	_font_cache[path] = f
	return f


func orbitron() -> FontFile:
	return get_font(FONT_ORBITRON)


func jetbrains() -> FontFile:
	return get_font(FONT_JETBRAINS)


func barlow() -> FontFile:
	return get_font(FONT_BARLOW)


func iceland() -> FontFile:
	return get_font(FONT_ICELAND)


## Erstellt einen StyleBoxFlat fuer Glassmorphism-Panels.
## tint_alpha: Transparenz der Hintergrundfarbe (0.0 - 1.0)
## border_alpha: Transparenz des Rahmens
func make_glass_stylebox(corner_radius: int = 8, tint_alpha: float = 0.85,
		border_alpha: float = 0.18) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(BG_SURFACE.r, BG_SURFACE.g, BG_SURFACE.b, tint_alpha)
	sb.border_color = Color(1.0, 1.0, 1.0, border_alpha)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(corner_radius)
	return sb


## Erstellt einen Neon-Glow StyleBoxFlat (transparent, nur Schatten/Border).
func make_neon_stylebox(glow_color: Color, glow_intensity: float = 0.7,
		shadow_size: int = 16, corner_radius: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = Color(glow_color.r, glow_color.g, glow_color.b, glow_intensity)
	sb.set_border_width_all(2)
	sb.shadow_color = Color(glow_color.r, glow_color.g, glow_color.b, glow_intensity * 0.6)
	sb.shadow_size = shadow_size
	sb.set_corner_radius_all(corner_radius)
	sb.expand_margin_left = shadow_size * 0.5
	sb.expand_margin_right = shadow_size * 0.5
	sb.expand_margin_top = shadow_size * 0.5
	sb.expand_margin_bottom = shadow_size * 0.5
	return sb


## Erstellt ein Button-StyleSet fuer Menu-Buttons.
## Gibt Dictionary mit "normal", "hover", "pressed", "focus", "disabled" zurueck.
func make_menu_button_styles(hover_color: Color = ACCENT_CYAN) -> Dictionary:
	var normal := StyleBoxFlat.new()
	normal.draw_center = false
	normal.set_border_width_all(0)
	normal.content_margin_left = 20.0
	normal.content_margin_right = 20.0
	normal.content_margin_top = 6.0
	normal.content_margin_bottom = 6.0

	var hover := StyleBoxFlat.new()
	hover.draw_center = false
	hover.shadow_color = Color(hover_color.r, hover_color.g, hover_color.b, 0.65)
	hover.shadow_size = 18
	hover.expand_margin_left = 20.0
	hover.expand_margin_right = 20.0
	hover.expand_margin_top = 20.0
	hover.expand_margin_bottom = 20.0
	hover.content_margin_left = 20.0
	hover.content_margin_right = 20.0
	hover.content_margin_top = 6.0
	hover.content_margin_bottom = 6.0

	var pressed := StyleBoxFlat.new()
	pressed.draw_center = false
	pressed.shadow_color = Color(ACCENT_VIOLET.r, ACCENT_VIOLET.g, ACCENT_VIOLET.b, 0.55)
	pressed.shadow_size = 14
	pressed.expand_margin_left = 16.0
	pressed.expand_margin_right = 16.0
	pressed.expand_margin_top = 16.0
	pressed.expand_margin_bottom = 16.0
	pressed.content_margin_left = 20.0
	pressed.content_margin_right = 20.0
	pressed.content_margin_top = 6.0
	pressed.content_margin_bottom = 6.0

	return {
		"normal": normal,
		"hover": hover,
		"pressed": pressed,
		"focus": normal,
		"disabled": normal,
		"hover_pressed": pressed,
	}
