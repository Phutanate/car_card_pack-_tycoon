--!nonstrict
-- Base stations: cash collect pad, open-all pad, free reward stand, card grading; plus instant-cash products.

local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameData = require(Shared.GameData)
local Formulas = require(Shared.Formulas)
local Format = require(Shared.Format)
local Monetization = require(Shared.Monetization)
local Net = require(Shared.Net)

local DataService = require(script.Parent.DataService)
local MapBuilder = require(script.Parent.MapBuilder)
local BaseService = require(script.Parent.BaseService)
local PackService = require(script.Parent.PackService)
local MonetizationService = require(script.Parent.MonetizationService)

local StationService = {}

local rng = Random.new()
local padDebounce = {} -- [player] = { [padName] = os.clock() }

local function ownerOfBase(base)
	local userId = base:GetAttribute("OwnerUserId")
	return userId and userId ~= 0 and Players:GetPlayerByUserId(userId)
end

local function debounced(player, key, seconds)
	padDebounce[player] = padDebounce[player] or {}
	local t = os.clock()
	if (padDebounce[player][key] or 0) > t then
		return true
	end
	padDebounce[player][key] = t + seconds
	return false
end

function StationService.collect(player)
	local data = DataService.get(player)
	local amount = data and (data.uncollected or 0) or 0
	if amount <= 0 then
		return
	end
	data.cash += amount
	data.uncollected = 0
	DataService.markDirty(player)
	Net.push(player, "Collected", { amount = amount })
end

function StationService.claimFreeReward(player)
	local data = DataService.get(player)
	local now = os.time()
	local left = (data.lastFreeReward or 0) + Formulas.FreeRewardCooldown - now
	if left > 0 then
		return { ok = false, err = "Next free reward in " .. Format.time(left) }
	end
	data.lastFreeReward = now
	-- a pack from your top brand, small chance of a Gold one, plus a potion
	local brand = GameData.Brands[Formulas.highestBrand(data)]
	local packId = rng:NextNumber() < 0.15 and (brand.id .. "_Gold") or brand.id
	PackService.givePack(player, packId, 1)
	data.potions += 1
	DataService.markDirty(player)
	StationService.updateRewardStand(player)
	Net.push(player, "Notify", { text = "Free reward: " .. GameData.Packs[packId].name .. " + 1 Hatch Potion", color = "Gold" })
	return { ok = true }
end

function StationService.updateRewardStand(player)
	local base = BaseService.getPlayerBase(player)
	local data = DataService.get(player)
	local stand = base and base:FindFirstChild("FreeReward")
	if stand and data then
		stand:SetAttribute("NextAt", (data.lastFreeReward or 0) + Formulas.FreeRewardCooldown)
	end
end

-- Grading: pay cash, roll a mutation (with your Mutation bonus). Only upgrades, never downgrades.
function StationService.grade(player, carId)
	local data = DataService.get(player)
	local card = typeof(carId) == "string" and data.cards[carId]
	if not card then
		return { ok = false, err = "You don't own that card" }
	end
	if card.best == "Void" then
		return { ok = false, err = "Already the highest grade" }
	end
	local cost = Formulas.gradeCost(carId, card)
	if data.cash < cost then
		return { ok = false, err = "Not enough cash" }
	end
	data.cash -= cost
	local _, mutationOdds = Formulas.packOdds(GameData.CarById[carId].brand, data)
	local total = 0
	for _, e in mutationOdds do
		total += e.weight
	end
	local r = rng:NextNumber() * total
	local rolled = "Normal"
	for _, e in mutationOdds do
		r -= e.weight
		if r <= 0 then
			rolled = e.id
			break
		end
	end
	local upgraded = GameData.MutationById[rolled].order > GameData.MutationById[card.best].order
	card.mutations[rolled] = true
	if upgraded then
		card.best = rolled
		local key = "mut" .. rolled
		data.stats[key] = (data.stats[key] or 0) + 1
	end
	DataService.markDirty(player)
	BaseService.requestRefresh(player)
	return { ok = true, rolled = rolled, upgraded = upgraded, best = card.best }
end

function StationService.start()
	local map = MapBuilder.getMap()
	for _, base in map.Bases:GetChildren() do
		base.CollectPad.Touched:Connect(function(hit)
			local player = ownerOfBase(base)
			if player and player.Character and hit:IsDescendantOf(player.Character) and not debounced(player, "collect", 0.5) then
				StationService.collect(player)
			end
		end)
		base.OpenAllPad.Touched:Connect(function(hit)
			local player = ownerOfBase(base)
			if player and player.Character and hit:IsDescendantOf(player.Character) and not debounced(player, "openall", 2) then
				local data = DataService.get(player)
				local now = workspace:GetServerTimeNow()
				for _, entry in data.floor do
					if entry.readyAt <= now then
						PackService.openAll(player)
						return
					end
				end
			end
		end)
		base.FreeReward.RewardPrompt.Triggered:Connect(function(player)
			if ownerOfBase(base) == player then
				local r = StationService.claimFreeReward(player)
				if not r.ok then
					Net.push(player, "Notify", { text = r.err, color = "Red" })
				end
			end
		end)
	end

	DataService.onLoaded(function(player)
		task.defer(StationService.updateRewardStand, player)
	end)
	DataService.onRemoving(function(player)
		padDebounce[player] = nil
	end)

	Net.handle("Collect", function(player)
		StationService.collect(player)
		return { ok = true }
	end)
	Net.handle("ClaimFreeReward", function(player)
		return StationService.claimFreeReward(player)
	end)
	Net.handle("GradeCard", function(player, carId)
		return StationService.grade(player, carId)
	end)

	for _, product in Monetization.Products do
		if product.cashMinutes then
			MonetizationService.registerProduct(product.id, function(player, session)
				local amount = Monetization.cashAmount(product, Formulas.income(session.data, session.passes))
				session.data.cash += amount
				Net.push(player, "Collected", { amount = amount })
				return true
			end)
		end
	end
end

return StationService
