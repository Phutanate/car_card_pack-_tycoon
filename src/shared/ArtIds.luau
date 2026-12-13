--!strict
-- Image ids for the 2D card and pack art (AI-generated PNGs uploaded to Roblox as Images).
-- Paste "rbxassetid://<id>" next to each slot. Anything left "" falls back to the built-in placeholder look,
-- so you can fill these in one image at a time. See docs/CARD_ART.md for sizes and how to generate them.

local ArtIds = {}

-- Layer 1 — card background, one per rarity (1024 x 1422, no transparency)
ArtIds.Background = {
	Common = "",
	Uncommon = "",
	Rare = "",
	Epic = "",
	Legendary = "",
	Mythic = "",
}

-- Layer 1 (override) — background for mutated cards (Gold / Diamond / Void)
ArtIds.MutationBackground = {
	Gold = "",
	Diamond = "",
	Void = "",
}

-- Layer 3 — rarity frame, one per rarity (1024 x 1422 PNG, transparent window in the middle)
ArtIds.Frame = {
	Common = "",
	Uncommon = "",
	Rare = "",
	Epic = "",
	Legendary = "",
	Mythic = "",
}

-- Brand logos — flat logo printed on both faces of the pack (1024 x 1024 PNG, transparent background)
ArtIds.BrandLogo = {
	Rustline = "",
	Kitsune = "",
	Nordvik = "",
	Velocita = "",
	Ironclad = "",
	Solaris = "",
	Zephyr = "",
	Monarch = "",
	Thunderbolt = "",
	Titan = "",
}

-- Layer 2 — car subject, one per card id "<Brand>_<slot 1-9>" (1024 x 1024 PNG, transparent background,
-- 3/4 front view). Example: Car.Rustline_1 = "rbxassetid://123".
ArtIds.Car = {} :: { [string]: string }

return ArtIds
