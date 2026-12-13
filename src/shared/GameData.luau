--!nonstrict
-- Static game data: rarities, mutations, brands, cars, packs.
-- All brand and car names are fictional (no real-world trademarks).
-- Image fields are "" until you upload your AI-generated 2D art; CardRenderer falls back to styled placeholders.

local GameData = {}

GameData.Rarities = {
	{ id = "Common", order = 1, weight = 45, cashMult = 1, speedBonus = 0, color = Color3.fromRGB(170, 176, 186), frame = "Steel", background = "" },
	{ id = "Uncommon", order = 2, weight = 28, cashMult = 2, speedBonus = 20, color = Color3.fromRGB(80, 210, 110), frame = "Green Copper", background = "" },
	{ id = "Rare", order = 3, weight = 15, cashMult = 4, speedBonus = 45, color = Color3.fromRGB(70, 170, 255), frame = "Silver Blue", background = "" },
	{ id = "Epic", order = 4, weight = 7, cashMult = 8, speedBonus = 80, color = Color3.fromRGB(170, 80, 255), frame = "Purple", background = "" },
	{ id = "Legendary", order = 5, weight = 4, cashMult = 16, speedBonus = 130, color = Color3.fromRGB(255, 184, 0), frame = "Engraved Gold", background = "" },
	{ id = "Mythic", order = 6, weight = 1, cashMult = 40, speedBonus = 220, color = Color3.fromRGB(255, 90, 200), frame = "Rainbow Crystal", background = "" },
}
GameData.RarityById = {}
for _, r in GameData.Rarities do
	GameData.RarityById[r.id] = r
end

-- Second RNG layer. `weight` is out of the total; non-Normal weights are boosted by Mutation Chance.
GameData.Mutations = {
	{ id = "Normal", order = 1, weight = 880, cashMult = 1, speedMult = 1, color = Color3.fromRGB(200, 200, 210), background = "" },
	{ id = "Gold", order = 2, weight = 90, cashMult = 2, speedMult = 1.2, color = Color3.fromRGB(255, 184, 0), background = "" },
	{ id = "Diamond", order = 3, weight = 25, cashMult = 5, speedMult = 1.5, color = Color3.fromRGB(0, 229, 255), background = "" },
	{ id = "Void", order = 4, weight = 5, cashMult = 12, speedMult = 2, color = Color3.fromRGB(157, 43, 255), background = "" },
}
GameData.MutationById = {}
for _, m in GameData.Mutations do
	GameData.MutationById[m.id] = m
end

-- Slot 1..9 in every brand: starter model on the top row, flagship on the bottom row.
GameData.SlotRarity = { "Common", "Common", "Uncommon", "Uncommon", "Rare", "Rare", "Epic", "Legendary", "Mythic" }

GameData.Brands = {
	{ id = "Rustline", color = Color3.fromRGB(190, 120, 70), logo = "", models = { "Pebble", "Mule", "Scout", "Ranger", "Dustrunner", "Canyon", "Ironjaw", "Sandstorm", "Old Faithful" } },
	{ id = "Kitsune", color = Color3.fromRGB(255, 120, 60), logo = "", models = { "Kit", "Ember", "Drift-R", "Sakura GT", "Kaze", "Ronin", "Onibi", "Shogun RS", "Nine-Tail" } },
	{ id = "Nordvik", color = Color3.fromRGB(120, 170, 220), logo = "", models = { "Fjord", "Tundra", "Frost", "Glacier", "Aurora", "Valkyr", "Mjolnir", "Ragnar", "Polaris X" } },
	{ id = "Velocita", color = Color3.fromRGB(230, 40, 50), logo = "", models = { "Piccola", "Strada", "Corsa", "Veloce", "Furia", "Tempesta", "Fulmine", "Leggenda", "Assoluta" } },
	{ id = "Ironclad", color = Color3.fromRGB(110, 115, 125), logo = "", models = { "Brick", "Hauler", "Bulwark", "Rampart", "Juggernaut", "Titanfist", "Warden", "Colossus", "Fortress Z" } },
	{ id = "Solaris", color = Color3.fromRGB(255, 200, 60), logo = "", models = { "Ray", "Flare", "Corona", "Helio", "Zenith", "Solstice", "Eclipse", "Supernova", "Sunforge" } },
	{ id = "Zephyr", color = Color3.fromRGB(90, 230, 200), logo = "", models = { "Breeze", "Gust", "Current", "Cyclone", "Jetstream", "Monsoon", "Typhoon", "Hurricane", "Skyborn" } },
	{ id = "Monarch", color = Color3.fromRGB(150, 90, 220), logo = "", models = { "Page", "Squire", "Baron", "Duke", "Regent", "Sovereign", "Emperor", "Crown GT", "Dynasty" } },
	{ id = "Thunderbolt", color = Color3.fromRGB(255, 240, 80), logo = "", models = { "Spark", "Static", "Volt", "Surge", "Arc", "Tesla-9", "Overload", "Stormcaller", "Zeus Prime" } },
	{ id = "Titan", color = Color3.fromRGB(60, 220, 120), logo = "", models = { "Atlas", "Kronos", "Hyperion", "Oceanus", "Rhea", "Theia", "Prometheus", "Olympus", "Genesis" } },
}

GameData.Cars = {} -- array
GameData.CarById = {} -- [carId] = car
GameData.BrandById = {}

for brandIndex, brand in GameData.Brands do
	brand.index = brandIndex
	brand.cars = {}
	GameData.BrandById[brand.id] = brand
	local brandScale = 6 ^ (brandIndex - 1)
	for slot, modelName in brand.models do
		local rarityId = GameData.SlotRarity[slot]
		local rarity = GameData.RarityById[rarityId]
		local car = {
			id = brand.id .. "_" .. slot,
			brand = brand.id,
			brandIndex = brandIndex,
			slot = slot,
			name = brand.id .. " " .. modelName,
			model = modelName,
			rarity = rarityId,
			baseCash = brandScale * rarity.cashMult * (1 + (slot - 1) * 0.1),
			baseSpeed = 80 + (brandIndex - 1) * 35 + rarity.speedBonus + slot * 3,
			image = "", -- rbxassetid of the transparent 3/4-view car PNG
		}
		table.insert(GameData.Cars, car)
		table.insert(brand.cars, car)
		GameData.CarById[car.id] = car
	end
end

GameData.TotalCars = #GameData.Cars

-- Pack kinds: "Standard" packs come down the conveyor; Gold/Diamond crates only appear in the Card Market.
GameData.PackKinds = {
	Standard = { id = "Standard", priceMult = 1, minMutation = "Normal", color = Color3.fromRGB(30, 232, 88) },
	Gold = { id = "Gold", priceMult = 5, minMutation = "Gold", color = Color3.fromRGB(255, 184, 0) },
	Diamond = { id = "Diamond", priceMult = 20, minMutation = "Diamond", color = Color3.fromRGB(0, 229, 255) },
}

GameData.Packs = {} -- [packId] = pack
GameData.PackList = {}
for _, brand in GameData.Brands do
	for _, kindId in { "Standard", "Gold", "Diamond" } do
		local kind = GameData.PackKinds[kindId]
		local id = kindId == "Standard" and brand.id or (brand.id .. "_" .. kindId)
		local pack = {
			id = id,
			brand = brand.id,
			brandIndex = brand.index,
			kind = kindId,
			name = (kindId == "Standard" and "" or (kindId .. " ")) .. brand.id .. " Pack",
			price = math.floor(150 * 7 ^ (brand.index - 1) * kind.priceMult),
			hatchTime = 10 + (brand.index - 1) * 5,
			color = kindId == "Standard" and brand.color or kind.color,
			image = "",
		}
		GameData.Packs[id] = pack
		table.insert(GameData.PackList, pack)
	end
end

GameData.FloorSlotsStart = 4
GameData.FloorSlotsMax = 36 -- how many floor packs fit in a lot (see Placement)
GameData.HotbarSize = 9
GameData.DeckSize = 10
GameData.StartingCash = 300
GameData.StartingPotions = 3
GameData.BaseWalkSpeed = 16

-- Fill image fields from ArtIds (2D card / pack art uploaded to Roblox)
local ArtIds = require(script.Parent.ArtIds)
for _, r in GameData.Rarities do
	r.background = ArtIds.Background[r.id] or ""
	r.frameImage = ArtIds.Frame[r.id] or ""
end
for _, m in GameData.Mutations do
	m.background = ArtIds.MutationBackground[m.id] or ""
end
for _, b in GameData.Brands do
	b.logo = ArtIds.BrandLogo[b.id] or ""
end
for _, car in GameData.Cars do
	car.image = ArtIds.Car[car.id] or ""
end
for _, pack in GameData.PackList do
	pack.image = GameData.BrandById[pack.brand].logo
end

return GameData
