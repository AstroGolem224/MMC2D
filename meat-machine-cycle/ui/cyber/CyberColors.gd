## Zentrale Farb-Palette für das Cyber-Terminal-UI (Options-Menü).
## Alle Cyber*-Controls, das Theme und MMCOptions lesen von hier.
## Wireframe-Look: fast schwarze Panels, 1px cyan Linien, magenta nur für aktiv/focus.
class_name CyberColors
extends RefCounted

const BG            := Color("#030508")
const BG_PANEL      := Color(0.016, 0.035, 0.059, 0.96)  # #04090f @ 0.96
const BG_PANEL_DARK := Color(0.008, 0.016, 0.031, 0.98)  # #020408 @ 0.98
const BG_FIELD      := Color(0.024, 0.063, 0.094, 0.95)  # #061018 @ 0.95

const CYAN          := Color("#00d9ff")
const CYAN_LINE     := Color(0.0,   0.851, 1.0,   0.42)
const CYAN_DIM      := Color(0.039, 0.384, 0.439, 0.30)
const CYAN_DARK     := Color(0.016, 0.149, 0.176, 0.75)

const MAGENTA       := Color("#ff1ac8")
const MAGENTA_LINE  := Color(1.0,   0.102, 0.784, 0.65)
const MAGENTA_DIM   := Color(0.373, 0.071, 0.310, 0.55)

const GREEN         := Color("#00ffaa")
const AMBER         := Color("#ffb000")

const TEXT          := Color("#d2eef5")
const TEXT_DIM      := Color("#6f8b95")
const TEXT_FAINT    := Color("#38505a")
