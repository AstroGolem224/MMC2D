## CardColors — zentrale Farbpaletten für Karten-UI.
## Extrahiert aus upgrade_selection_controller.gd, damit CardView,
## PowerupCard und Controller dieselbe Quelle nutzen.
class_name CardColors

const RARITY: Dictionary = {
	0: Color("#888888"),  # COMMON
	1: Color("#0DE6F5"),  # UNCOMMON
	2: Color("#A855F8"),  # RARE
	3: Color("#D878F0"),  # EPIC
	4: Color("#C9962A"),  # LEGENDARY
	5: Color("#EF4444"),  # CURSED
	6: Color("#F2F2FF"),  # UNIQUE
}

const TAG: Dictionary = {
	0: Color("#FF4466"),  # FLESH
	1: Color("#88AACC"),  # CHROME
	2: Color("#44FFAA"),  # NERVE
	3: Color("#FFDD00"),  # VOLT
	4: Color("#FF88FF"),  # GLITCH
}

static func rarity_color(rarity: int) -> Color:
	return RARITY.get(rarity, Color("#888888"))

static func tag_color(tag: int) -> Color:
	return TAG.get(tag, Color("#FFFFFF"))
