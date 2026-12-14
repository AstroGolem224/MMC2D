## CyberTheme — Zentrale Cyber-Terminal-Farbpalette
## Einzige Quelle der Wahrheit fuer alle UI-Controller die das Cyber-Terminal-Look verwenden.
## Verwendung: const BG_VOID := CyberTheme.BG_VOID  (oder direkt CyberTheme.BG_VOID)
## Betroffene Dateien: unlock_shop_controller, biome_select_controller, character_select_new_controller
class_name CyberTheme

const BG_VOID          := Color(0.012, 0.02,  0.031, 1.0)   ## #030508 — tiefstes Schwarz
const BG_SURFACE       := Color(0.012, 0.027, 0.047, 0.97)  ## #030708 — Panel-Hintergrund
const ACCENT_CYAN      := Color(0.0,   0.851, 1.0,   1.0)   ## #00d9ff — primäre Hervorhebung
const ACCENT_CYAN_L    := Color(0.0,   0.851, 1.0,   0.42)  ## Cyan, halbtransparent
const ACCENT_MAGENTA   := Color(1.0,   0.102, 0.784, 1.0)   ## #ff1ac8 — aktiv / fokus
const ACCENT_MAGENTA_L := Color(1.0,   0.102, 0.784, 0.65)  ## Magenta, halbtransparent
const ACCENT_GOLD      := Color(1.0,   0.69,  0.0,   1.0)   ## Amber / Gold
const ACCENT_AMBER     := Color(1.0,   0.69,  0.0,   1.0)   ## Alias fuer ACCENT_GOLD
const ACCENT_GREEN     := Color(0.0,   1.0,   0.667, 1.0)   ## Gruen — positiv / unlock
const ACCENT_RED       := Color(1.0,   0.168, 0.352, 1.0)   ## Rot — warnung / gefahr (= UITheme.DANGER, SWARM-UX-05)
const TEXT_INK         := Color(0.824, 0.933, 0.961, 1.0)   ## #d2eef5 — primärer Text
const TEXT_DIM         := Color(0.435, 0.545, 0.584, 1.0)   ## #6f8b95 — sekundärer Text
const TEXT_FAINT       := Color(0.22,  0.314, 0.353, 1.0)   ## #38505a — deaktiviert
