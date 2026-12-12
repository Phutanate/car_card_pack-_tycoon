--!nonstrict
-- Upgrades (cash or Robux), Achievements (claimable rewards) and the 10-Card Speed Dungeon.

local Shared = game:GetService("ReplicatedStorage").Shared
local GameData = require(Shared.GameData)
local Formulas = require(Shared.Formulas)
local Upgrades = require(Shared.Upgrades)
local Achievements = require(Shared.Achievements)
local Format = require(Shared.Format)
local Net = require(Shared.Net)

local DataService = require(script.Parent.DataService)
local BaseService = require(script.Parent.BaseService)
local PackService = require(script.Parent.PackService)
local MonetizationService = require(script.Parent.MonetizationService)

local ProgressionService = {}

local DUNGEON_COOLDOWN = 45
local DUNGEON_MAX_STAGES = 300
local dungeonNext = {}
local rng = Random.new()

-- UPGRADES ---------------------------------------------------------------

local function levelUp(player, data, id)
	data.upgrades[id] = (data.upgrades[id] or 0) + 1
	DataService.markDirty(player)
	BaseService.applyCharacter(player)
	BaseService.requestRefresh(player)
end

local function buyUpgrade(player, id)
	local data = DataService.get(player)
	local u = Upgrades.ById[id]
	if not u then
		return { ok = false }
	end
	local level = data.upgrades[id] or 0
	if level >= u.maxLevel then
		return { ok = false, err = "Max level" }
	end
	local cost = Upgrades.cost(id, level)
	if data.cash < cost then
		return { ok = false, err = "Not enough cash" }
	end
	data.cash -= cost
	levelUp(player, data, id)
	return { ok = true }
end

-- ACHIEVEMENTS --------------------------------------------------------------

local function claim(player, id)
	local data = DataService.get(player)
	local a = Achievements.ById[id]
	if not a then
		return { ok = false }
	end
	if data.achievements[id] then
		return { ok = false, err = "Already claimed" }
	end
	if Formulas.achievementStat(data, a.stat) < a.goal then
		return { ok = false, err = "Not completed yet" }
	end
	data.achievements[id] = true
	local reward = a.reward
	if reward.packs then
		for packId, n in reward.packs do
			PackService.givePack(player, packId, n)
		end
	end
	if reward.potions then
		data.potions += reward.potions
	end
	if reward.title and not table.find(data.titles, reward.title) then
		table.insert(data.titles, reward.title)
		data.title = reward.title
		BaseService.applyCharacter(player)
	end
	DataService.markDirty(player)
	BaseService.requestRefresh(player)
	return { ok = true }
end

-- DUNGEON ----------------------------------------------------------------------

local function sanitizeDeck(data, ids)
	local deck, seen = {}, {}
	if typeof(ids) ~= "table" then
		return deck
	end
	for _, id in ids do
		if typeof(id) == "string" and data.cards[id] and not seen[id] and #deck < GameData.DeckSize then
			seen[id] = true
			table.insert(deck, id)
		end
	end
	return deck
end

local function runDungeon(player)
	local session = DataService.getSession(player)
	local data = session.data
	local t = os.clock()
	if dungeonNext[player] and t < dungeonNext[player] then
		return { ok = false, err = "Cooldown: " .. math.ceil(dungeonNext[player] - t) .. "s" }
	end
	data.deck = sanitizeDeck(data, data.deck)
	if #data.deck == 0 then
		return { ok = false, err = "Your deck is empty — use Auto Select Best 10" }
	end
	dungeonNext[player] = t + DUNGEON_COOLDOWN
	local power = Formulas.deckSpeed(data)
	local income = Formulas.income(data, session.passes)
	local stages = {}
	local cash, potions = 0, 0
	local previousBest = data.stats.dungeonBest or 0
	local reached = 0
	for stage = 1, DUNGEON_MAX_STAGES do
		local mine = power * rng:NextNumber(0.9, 1.1)
		local bot = Formulas.botSpeed(stage) * rng:NextNumber(0.95, 1.05)
		local win = mine >= bot
		table.insert(stages, { stage = stage, player = math.floor(mine), bot = math.floor(bot), win = win })
		if not win then
			break
		end
		reached = stage
		cash += income * (3 + stage * 0.5) + 100 * stage
		if stage > previousBest and stage % 5 == 0 then
			potions += 1
		end
	end
	data.cash += cash
	data.potions += potions
	data.stats.dungeonRuns = (data.stats.dungeonRuns or 0) + 1
	if reached > previousBest then
		data.stats.dungeonBest = reached
	end
	DataService.markDirty(player)
	return {
		ok = true,
		power = power,
		stages = stages,
		reached = reached,
		newBest = reached > previousBest,
		cash = cash,
		potions = potions,
		cooldown = DUNGEON_COOLDOWN,
	}
end

function ProgressionService.start()
	Net.handle("BuyUpgrade", function(player, id)
		return buyUpgrade(player, id)
	end)

	MonetizationService.registerProduct("UpgradeLevel", function(player, session, id)
		local data = session.data
		local u = Upgrades.ById[id]
		if not u or (data.upgrades[id] or 0) >= u.maxLevel then
			-- fall back to the lowest-level upgrade that isn't maxed
			u = nil
			for _, cand in Upgrades.List do
				if (data.upgrades[cand.id] or 0) < cand.maxLevel and (not u or data.upgrades[cand.id] < data.upgrades[u.id]) then
					u = cand
				end
			end
			if not u then
				return false
			end
		end
		levelUp(player, data, u.id)
		return true
	end)

	Net.handle("ClaimAchievement", function(player, id)
		return claim(player, id)
	end)

	Net.handle("SetDeck", function(player, ids)
		local data = DataService.get(player)
		data.deck = sanitizeDeck(data, ids)
		DataService.markDirty(player)
		return { ok = true }
	end)

	Net.handle("AutoDeck", function(player)
		local data = DataService.get(player)
		data.deck = Formulas.bestCards(data, GameData.DeckSize, Formulas.cardSpeed)
		DataService.markDirty(player)
		return { ok = true }
	end)

	Net.handle("RunDungeon", function(player)
		local r = runDungeon(player)
		if r.ok and r.cash > 0 then
			Net.push(player, "Notify", { text = "Dungeon reward: " .. Format.cash(r.cash), color = "Green" })
		end
		return r
	end)

	DataService.onRemoving(function(player)
		dungeonNext[player] = nil
	end)
end

return ProgressionService
