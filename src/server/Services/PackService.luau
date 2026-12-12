--!nonstrict
-- Packs: inventory, placing on floor pads, hatch timers, potions, opening (Double RNG), duplicates -> EXP,
-- brand set completion, and the Auto-Open / Auto-Place gamepass loops.

local CollectionService = game:GetService("CollectionService")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameData = require(Shared.GameData)
local Formulas = require(Shared.Formulas)
local Theme = require(Shared.Theme)
local Net = require(Shared.Net)

local DataService = require(script.Parent.DataService)
local BaseService = require(script.Parent.BaseService)
local MonetizationService = require(script.Parent.MonetizationService)

local PackService = {}

local rng = Random.new()

local function now()
	return workspace:GetServerTimeNow()
end

-- RNG ----------------------------------------------------------------------

local function weightedPick(list)
	local total = 0
	for _, e in list do
		total += e.weight
	end
	local r = rng:NextNumber() * total
	for _, e in list do
		r -= e.weight
		if r <= 0 then
			return e
		end
	end
	return list[#list]
end

-- Layer 1: car + rarity. Layer 2: mutation grade.
function PackService.roll(packId, data)
	local carOdds, mutationOdds = Formulas.packOdds(packId, data)
	local car = weightedPick(carOdds).car
	local mutation = weightedPick(mutationOdds).id
	return car.id, mutation
end

-- Adds a pulled card to the collection. Returns a result table for the reveal UI.
function PackService.applyCard(data, carId, mutationId)
	local car = GameData.CarById[carId]
	local completedBefore = Formulas.brandOwnedCount(data.cards, car.brand) >= 9
	local card = data.cards[carId]
	local result = { carId = carId, mutation = mutationId }
	if not card then
		card = { level = 1, exp = 0, best = mutationId, mutations = { [mutationId] = true }, count = 1 }
		data.cards[carId] = card
		result.isNew = true
	else
		card.count = (card.count or 1) + 1
		local gained = Formulas.duplicateExp(mutationId)
		card.exp += gained
		result.expGained = gained
		local startLevel = card.level
		while card.level < Formulas.MaxCardLevel and card.exp >= Formulas.expToNext(card.level) do
			card.exp -= Formulas.expToNext(card.level)
			card.level += 1
		end
		result.leveledUp = card.level > startLevel
		if not card.mutations[mutationId] then
			card.mutations[mutationId] = true
			result.newMutation = true
		end
		if GameData.MutationById[mutationId].order > GameData.MutationById[card.best].order then
			card.best = mutationId
		end
	end
	result.level = card.level
	result.exp = card.exp
	result.expNeeded = Formulas.expToNext(card.level)
	result.best = card.best
	data.stats.packsOpened += 1
	if mutationId ~= "Normal" then
		local key = "mut" .. mutationId
		data.stats[key] = (data.stats[key] or 0) + 1
	end
	if not completedBefore and Formulas.brandOwnedCount(data.cards, car.brand) >= 9 then
		result.setCompleted = car.brand
	end
	return result
end

function PackService.givePack(player, packId, amount)
	local data = DataService.get(player)
	if not data or not GameData.Packs[packId] then
		return false
	end
	data.packs[packId] = (data.packs[packId] or 0) + (amount or 1)
	DataService.markDirty(player)
	return true
end

-- Floor visuals --------------------------------------------------------------

local function packFolder(base)
	local f = base:FindFirstChild("FloorPacks")
	if not f then
		f = Instance.new("Folder")
		f.Name = "FloorPacks"
		f.Parent = base
	end
	return f
end

local function spawnFloorModel(player, slot, entry)
	local base = BaseService.getPlayerBase(player)
	if not base then
		return
	end
	local pad = base.Pads:FindFirstChild("Pad" .. slot)
	local folder = packFolder(base)
	local old = folder:FindFirstChild("Pack" .. slot)
	if old then
		old:Destroy()
	end
	local pack = GameData.Packs[entry.pack]
	local side = base:GetAttribute("Side")
	local p = Instance.new("Part")
	p.Name = "Pack" .. slot
	p.Anchored = true
	p.CanCollide = false
	p.Size = Vector3.new(3.5, 5, 0.8)
	p.Material = Enum.Material.Neon
	p.Color = pack.color
	p.CFrame = CFrame.lookAt(pad.Position + Vector3.new(0, 3, 0), pad.Position + Vector3.new(0, 3, 0) + Vector3.new(-side, 0, 0))
	p:SetAttribute("OwnerUserId", player.UserId)
	p:SetAttribute("Slot", slot)
	p:SetAttribute("PackId", entry.pack)
	p:SetAttribute("ReadyAt", entry.readyAt)
	p:SetAttribute("Potions", entry.potions or 0)

	local bb = Instance.new("BillboardGui")
	bb.Name = "PackGui"
	bb.Size = UDim2.fromOffset(140, 50)
	bb.StudsOffset = Vector3.new(0, 4, 0)
	bb.MaxDistance = 60
	bb.Parent = p
	for i, info in { { "PackName", pack.name, pack.color }, { "Timer", "", Theme.White } } do
		local t = Instance.new("TextLabel")
		t.Name = info[1]
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 0.5)
		t.Position = UDim2.fromScale(0, (i - 1) * 0.5)
		t.Font = Theme.Font
		t.TextScaled = true
		t.Text = info[2]
		t.TextColor3 = info[3]
		local s = Instance.new("UIStroke")
		s.Thickness = 2
		s.Parent = t
		t.Parent = bb
	end

	local openPrompt = Instance.new("ProximityPrompt")
	openPrompt.Name = "OpenPrompt"
	openPrompt.ActionText = "Open"
	openPrompt.ObjectText = pack.name
	openPrompt.HoldDuration = 0
	openPrompt.MaxActivationDistance = 10
	openPrompt.RequiresLineOfSight = false
	openPrompt.Parent = p
	local boostPrompt = Instance.new("ProximityPrompt")
	boostPrompt.Name = "BoostPrompt"
	boostPrompt.ActionText = "Use Hatch Potion"
	boostPrompt.ObjectText = "Halves the remaining time"
	boostPrompt.KeyboardKeyCode = Enum.KeyCode.F
	boostPrompt.UIOffset = Vector2.new(0, 80)
	boostPrompt.HoldDuration = 0
	boostPrompt.MaxActivationDistance = 10
	boostPrompt.RequiresLineOfSight = false
	boostPrompt.Parent = p

	openPrompt.Triggered:Connect(function(who)
		if who == player then
			PackService.open(player, { slot })
		end
	end)
	boostPrompt.Triggered:Connect(function(who)
		if who == player then
			local r = PackService.usePotion(player, slot)
			if not r.ok then
				Net.push(player, "Notify", { text = r.err, color = "Red" })
			end
		end
	end)

	CollectionService:AddTag(p, "FloorPack")
	p.Parent = folder
end

local function removeFloorModel(player, slot)
	local base = BaseService.getPlayerBase(player)
	if base then
		local m = packFolder(base):FindFirstChild("Pack" .. slot)
		if m then
			m:Destroy()
		end
	end
end

-- Actions ----------------------------------------------------------------------

function PackService.place(player, packId)
	local data = DataService.get(player)
	if not data then
		return { ok = false }
	end
	if typeof(packId) ~= "string" or not GameData.Packs[packId] or (data.packs[packId] or 0) <= 0 then
		return { ok = false, err = "You don't have that pack" }
	end
	local slots = Formulas.floorSlots(data)
	local free
	for i = 1, slots do
		if not data.floor[tostring(i)] then
			free = i
			break
		end
	end
	if not free then
		return { ok = false, err = "Floor is full! Upgrade Floor Slots" }
	end
	data.packs[packId] -= 1
	if data.packs[packId] <= 0 then
		data.packs[packId] = nil
	end
	local entry = { pack = packId, readyAt = now() + Formulas.hatchDuration(packId, data), potions = 0 }
	data.floor[tostring(free)] = entry
	spawnFloorModel(player, free, entry)
	DataService.markDirty(player)
	return { ok = true, slot = free }
end

function PackService.usePotion(player, slot)
	local data = DataService.get(player)
	local entry = data and data.floor[tostring(slot)]
	if not entry then
		return { ok = false, err = "No pack there" }
	end
	if data.potions <= 0 then
		return { ok = false, err = "No Hatch Potions left" }
	end
	local remaining = entry.readyAt - now()
	if remaining <= 0 then
		return { ok = false, err = "Already ready!" }
	end
	if (entry.potions or 0) >= Formulas.potionCapacity(data) then
		return { ok = false, err = "Boost Capacity reached for this pack" }
	end
	data.potions -= 1
	entry.potions = (entry.potions or 0) + 1
	entry.readyAt = now() + remaining * 0.5
	local base = BaseService.getPlayerBase(player)
	local m = base and packFolder(base):FindFirstChild("Pack" .. slot)
	if m then
		m:SetAttribute("ReadyAt", entry.readyAt)
		m:SetAttribute("Potions", entry.potions)
	end
	DataService.markDirty(player)
	return { ok = true }
end

-- Opens the given slots (only ready ones). Pushes a "Reveal" to the client.
function PackService.open(player, slots, silent)
	local data = DataService.get(player)
	if not data then
		return { ok = false }
	end
	local results = {}
	local t = now()
	for _, slot in slots do
		local key = tostring(slot)
		local entry = data.floor[key]
		if entry and entry.readyAt <= t + 0.25 then
			data.floor[key] = nil
			removeFloorModel(player, slot)
			local carId, mutation = PackService.roll(entry.pack, data)
			local result = PackService.applyCard(data, carId, mutation)
			result.pack = entry.pack
			table.insert(results, result)
		end
	end
	if #results == 0 then
		return { ok = false, err = "Nothing is ready yet" }
	end
	DataService.markDirty(player)
	BaseService.requestRefresh(player)
	Net.push(player, "Reveal", { results = results, silent = silent })
	return { ok = true, count = #results }
end

function PackService.openAll(player, silent)
	local data = DataService.get(player)
	local slots = {}
	for key in data.floor do
		table.insert(slots, tonumber(key))
	end
	table.sort(slots)
	return PackService.open(player, slots, silent)
end

local function autoPlace(player, data)
	local slots = Formulas.floorSlots(data)
	local used = 0
	for _ in data.floor do
		used += 1
	end
	while used < slots do
		-- best pack first (highest brand, crates before standard)
		local bestId, bestScore
		for packId, count in data.packs do
			if count > 0 then
				local p = GameData.Packs[packId]
				local score = p.brandIndex * 10 + (p.kind == "Diamond" and 3 or p.kind == "Gold" and 2 or 1)
				if not bestScore or score > bestScore then
					bestId, bestScore = packId, score
				end
			end
		end
		if not bestId then
			return
		end
		if not PackService.place(player, bestId).ok then
			return
		end
		used += 1
	end
end

function PackService.start()
	DataService.onLoaded(function(player, session)
		-- respawn persisted floor packs (they keep hatching while you're offline)
		for key, entry in session.data.floor do
			if GameData.Packs[entry.pack] then
				spawnFloorModel(player, tonumber(key), entry)
			else
				session.data.floor[key] = nil
			end
		end
	end)

	DataService.onRemoving(function(player)
		local base = BaseService.getPlayerBase(player)
		if base then
			local f = base:FindFirstChild("FloorPacks")
			if f then
				f:ClearAllChildren()
			end
		end
	end)

	Net.handle("PlacePack", function(player, packId)
		return PackService.place(player, packId)
	end)
	Net.handle("OpenPack", function(player, slot)
		if typeof(slot) ~= "number" then
			return { ok = false }
		end
		return PackService.open(player, { slot })
	end)
	Net.handle("OpenAll", function(player)
		return PackService.openAll(player)
	end)
	Net.handle("UsePotion", function(player, slot)
		if typeof(slot) ~= "number" then
			return { ok = false }
		end
		return PackService.usePotion(player, slot)
	end)
	Net.handle("SetToggle", function(player, payload)
		local data = DataService.get(player)
		if typeof(payload) ~= "table" or data.toggles[payload.name] == nil then
			return { ok = false }
		end
		local needs = { autoOpen = "AutoOpen", autoPlace = "AutoPlace", autoBuy = "AutoBuy" }
		if payload.value and not MonetizationService.owns(player, needs[payload.name]) then
			return { ok = false, err = "needPass", pass = needs[payload.name] }
		end
		data.toggles[payload.name] = payload.value == true
		DataService.markDirty(player)
		return { ok = true }
	end)

	-- Auto-Place / Auto-Open loop
	task.spawn(function()
		while true do
			task.wait(1)
			for player, s in DataService.all() do
				local data = s.data
				if data.toggles.autoPlace and s.passes.AutoPlace then
					autoPlace(player, data)
				end
				if data.toggles.autoOpen and s.passes.AutoOpen then
					local t = now()
					local ready = {}
					for key, entry in data.floor do
						if entry.readyAt <= t then
							table.insert(ready, tonumber(key))
						end
					end
					if #ready > 0 then
						PackService.open(player, ready, true)
					end
				end
			end
		end
	end)
end

return PackService
