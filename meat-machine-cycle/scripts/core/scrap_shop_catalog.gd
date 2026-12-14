class_name ScrapShopCatalog
extends RefCounted
## Rarity → Scrap-Preis für den Biom-Ende-Shop.
const PRICES: Dictionary = {
	UpgradeData.Rarity.COMMON: 50,
	UpgradeData.Rarity.UNCOMMON: 100,
	UpgradeData.Rarity.RARE: 150,
	UpgradeData.Rarity.EPIC: 300,
	UpgradeData.Rarity.LEGENDARY: 500,
	UpgradeData.Rarity.CURSED: 330,
	UpgradeData.Rarity.UNIQUE: 500,
}
static func price_for_rarity(rarity: int) -> int:
	return int(PRICES.get(rarity, 50))
