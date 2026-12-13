--!nonstrict
-- Shared formulas. The server is authoritative; the client uses the same math for display only.
-- Total Cash/sec = Σ(Base Cash × Level Multi × Mutation Multi) × Brand Set Bonus × Upgrades × Gamepasses

local GameData = require(script.Parent.GameData)
local Upgrades = require(script.Parent.Upgrades)
local Achievements = require(script.Parent.Achievements)
local Monetization = require(script.Parent.Monetization)

local Formulas = {}

Formulas.BrandSetBonusPerSet = 0.5
Formulas.MaxCardLevel = 100
Formulas.SetHatchReduction = 0.3 -- completing a brand's 9/9 makes that brand's packs hatch 30% faster
Formulas.FreeRewardCooldown = 15 * 60

-- Card grading: pay cash to re-roll a card's mutation; it only ever upgrades.
function Formulas.gradeCost(carId, card)
	return math.max(500, math.floor(Formulas.cardCash(carId, card) * 300))
end

function Formulas.highestBrand(data)
	local best = 1
	for carId in data.cards do
		local car = GameData.CarById[carId]
		if car and car.brandIndex > best then
			best = car.brandIndex
		end
	end
	return best
end

function Formulas.levelMult(level)
	return 1 + 0.25 * (level - 1)
end

function Formulas.expToNext(level)
	return 2 + level * 2
end

-- EXP given by a duplicate pull. Mutated duplicates give more.
function Formulas.duplicateExp(mutationId)
	local m = GameData.MutationById[mutationId]
	return m and m.order or 1
end

function Formulas.cardCash(carId, card)
	local car = GameData.CarById[carId]
	if not car or not card then
		return 0
	end
	local mutation = GameData.MutationById[card.best or "Normal"]
	return car.baseCash * Formulas.levelMult(card.level or 1) * mutation.cashMult
end

function Formulas.cardSpeed(carId, card)
	local car = GameData.CarById[carId]
	if not car or not card then
		return 0
	end
	local mutation = GameData.MutationById[card.best or "Normal"]
	return math.floor(car.baseSpeed * (1 + 0.1 * ((card.level or 1) - 1)) * mutation.speedMult)
end

function Formulas.brandOwnedCount(cards, brandId)
	local brand = GameData.BrandById[brandId]
	local n = 0
	for _, car in brand.cars do
		if cards[car.id] then
			n += 1
		end
	end
	return n
end

function Formulas.completedBrands(cards)
	local n = 0
	for _, brand in GameData.Brands do
		if Formulas.brandOwnedCount(cards, brand.id) >= #brand.cars then
			n += 1
		end
	end
	return n
end

function Formulas.uniqueCars(cards)
	local n = 0
	for _ in cards do
		n += 1
	end
	return n
end

-- Sum of permanent bonuses from claimed achievements: { Luck = x, HatchTime = x, Mutation = x, CashMulti = x }
function Formulas.achievementBonuses(data)
	local b = { Luck = 0, HatchTime = 0, Mutation = 0, CashMulti = 0 }
	for id in data.achievements or {} do
		local a = Achievements.ById[id]
		if a and a.reward.bonus then
			for k, v in a.reward.bonus do
				b[k] = (b[k] or 0) + v
			end
		end
	end
	return b
end

function Formulas.upgradeEffect(data, id)
	return Upgrades.ById[id].effect(data.upgrades[id] or 0)
end

function Formulas.luck(data)
	return Formulas.upgradeEffect(data, "Luck") + Formulas.achievementBonuses(data).Luck
end

function Formulas.mutationBonus(data)
	return Formulas.upgradeEffect(data, "Mutation") + Formulas.achievementBonuses(data).Mutation
end

function Formulas.hatchDuration(packId, data)
	local pack = GameData.Packs[packId]
	local reduction = Formulas.upgradeEffect(data, "HatchTime") + Formulas.achievementBonuses(data).HatchTime
	local setMult = Formulas.brandOwnedCount(data.cards, pack.brand) >= 9 and (1 - Formulas.SetHatchReduction) or 1
	return pack.hatchTime * math.max(0.35, 1 - reduction) * setMult
end

-- How many packs may hatch at the same time: base 4 + Place Limit upgrade + 1 per 5 different cards collected.
Formulas.CardsPerExtraPlace = 5

function Formulas.uniqueCards(data)
	local n = 0
	for _ in data.cards do
		n += 1
	end
	return n
end

function Formulas.collectionPlaceBonus(data)
	return math.floor(Formulas.uniqueCards(data) / Formulas.CardsPerExtraPlace)
end

function Formulas.floorSlots(data)
	return math.min(GameData.FloorSlotsMax, Formulas.upgradeEffect(data, "FloorSlots") + Formulas.collectionPlaceBonus(data))
end

function Formulas.walkSpeed(data)
	return GameData.BaseWalkSpeed + Formulas.upgradeEffect(data, "WalkSpeed")
end

function Formulas.potionCapacity(data)
	return Formulas.upgradeEffect(data, "BoostCapacity")
end

function Formulas.gamepassCashMult(ownedPasses)
	local best = 1
	for id, owned in ownedPasses or {} do
		local p = Monetization.PassById[id]
		if owned and p and p.cashMult then
			best = math.max(best, p.cashMult)
		end
	end
	return best
end

function Formulas.multipliers(data, ownedPasses)
	local brandSet = 1 + Formulas.BrandSetBonusPerSet * Formulas.completedBrands(data.cards)
	local upgrades = 1 + Formulas.upgradeEffect(data, "CashMulti") + Formulas.achievementBonuses(data).CashMulti
	local passes = Formulas.gamepassCashMult(ownedPasses)
	return brandSet, upgrades, passes
end

function Formulas.income(data, ownedPasses)
	local sum = 0
	for carId, card in data.cards do
		sum += Formulas.cardCash(carId, card)
	end
	local brandSet, upgrades, passes = Formulas.multipliers(data, ownedPasses)
	return sum * brandSet * upgrades * passes
end

-- Card $/s including all global multipliers (what the player actually earns from it).
function Formulas.cardIncome(carId, card, data, ownedPasses)
	local brandSet, upgrades, passes = Formulas.multipliers(data, ownedPasses)
	return Formulas.cardCash(carId, card) * brandSet * upgrades * passes
end

-- Drop odds for a pack. Returns carOdds = { {car=, chance=} }, mutationOdds = { {id=, chance=} } (chance 0..1)
function Formulas.packOdds(packId, data)
	local pack = GameData.Packs[packId]
	local brand = GameData.BrandById[pack.brand]
	local luck = Formulas.luck(data)
	local tierCount = {}
	for _, car in brand.cars do
		tierCount[car.rarity] = (tierCount[car.rarity] or 0) + 1
	end
	local carOdds, total = {}, 0
	for _, car in brand.cars do
		local r = GameData.RarityById[car.rarity]
		local w = r.weight * (1 + luck * (r.order - 1) * 0.5) / tierCount[car.rarity]
		table.insert(carOdds, { car = car, weight = w })
		total += w
	end
	for _, e in carOdds do
		e.chance = e.weight / total
	end

	local minOrder = GameData.MutationById[GameData.PackKinds[pack.kind].minMutation].order
	local mutBonus = Formulas.mutationBonus(data)
	local mutationOdds, mtotal = {}, 0
	for _, m in GameData.Mutations do
		if m.order >= minOrder then
			local w = m.id == "Normal" and m.weight or m.weight * (1 + mutBonus)
			table.insert(mutationOdds, { id = m.id, weight = w })
			mtotal += w
		end
	end
	for _, e in mutationOdds do
		e.chance = e.weight / mtotal
	end
	return carOdds, mutationOdds
end

function Formulas.totalUpgradeLevels(data)
	local n = 0
	for _, l in data.upgrades do
		n += l
	end
	return n
end

function Formulas.achievementStat(data, stat)
	if stat == "uniqueCars" then
		return Formulas.uniqueCars(data.cards)
	elseif stat == "completedBrands" then
		return Formulas.completedBrands(data.cards)
	elseif stat == "upgradeLevels" then
		return Formulas.totalUpgradeLevels(data)
	end
	return data.stats[stat] or 0
end

function Formulas.achievementClaimable(data)
	local n = 0
	for _, a in Achievements.List do
		if not data.achievements[a.id] and Formulas.achievementStat(data, a.stat) >= a.goal then
			n += 1
		end
	end
	return n
end

-- Dungeon bot speed for a stage (total speed of a 10-car bot deck).
function Formulas.botSpeed(stage)
	return math.floor(900 * 1.18 ^ (stage - 1))
end

function Formulas.deckSpeed(data)
	local total = 0
	for _, carId in data.deck do
		local card = data.cards[carId]
		if card then
			total += Formulas.cardSpeed(carId, card)
		end
	end
	return total
end

-- Best N cars by a scoring function, returns array of carIds.
function Formulas.bestCards(data, n, scoreFn)
	local list = {}
	for carId, card in data.cards do
		table.insert(list, { id = carId, score = scoreFn(carId, card) })
	end
	table.sort(list, function(a, b)
		return a.score > b.score
	end)
	local out = {}
	for i = 1, math.min(n, #list) do
		out[i] = list[i].id
	end
	return out
end

return Formulas
