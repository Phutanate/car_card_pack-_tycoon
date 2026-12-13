--!nonstrict
-- Packs: inventory, placing on floor pads, hatch timers, potions, opening (Double RNG), duplicates -> EXP,
-- brand set completion, and the Auto-Open / Auto-Place gamepass loops.

local CollectionService = game:GetService("CollectionService")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameData = require(Shared.GameData)
local Formulas = require(Shared.Formulas)
local Theme = require(Shared.Theme)
local Placement = require(Shared.Placement)
local Net = require(Shared.Net)

local DataService = require(script.Parent.DataService)
local BaseService = require(script.Parent.BaseService)
local MonetizationService = require(script.Parent.MonetizationService)
local Assets = require(script.Parent.Assets)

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
	PackService.refreshHeld(player)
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
	local spot = Placement.toWorld(base, entry.lx or 0, entry.lz or 0)
	local folder = packFolder(base)
	local old = folder:FindFirstChild("Pack" .. slot)
	if old then
		old:Destroy()
	end
	local pack = GameData.Packs[entry.pack]
	local side = base:GetAttribute("Side")
	-- The pack lies flat on its pad as a big card tile
	local p = Instance.new("Part")
	p.Name = "Pack" .. slot
	p.Anchored = true
	p.CanCollide = false
	p.Size = Vector3.new(5.6, 0.3, 6.6)
	p.Material = Enum.Material.SmoothPlastic
	p.Color = pack.color
	p.CFrame = CFrame.lookAt(spot + Vector3.new(0, 0.2, 0), spot + Vector3.new(0, 0.2, 0) + Vector3.new(-side, 0, 0)) * CFrame.Angles(0, math.rad(90), 0)
	p:SetAttribute("LX", entry.lx)
	p:SetAttribute("LZ", entry.lz)
	p:SetAttribute("OwnerUserId", player.UserId)
	p:SetAttribute("Slot", slot)
	p:SetAttribute("PackId", entry.pack)
	p:SetAttribute("ReadyAt", entry.readyAt)
	p:SetAttribute("Duration", entry.duration or math.max(1, entry.readyAt - now()))
	p:SetAttribute("Potions", entry.potions or 0)

	-- card face on top
	local face = Instance.new("SurfaceGui")
	face.Face = Enum.NormalId.Top
	face.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	face.PixelsPerStud = 30
	face.LightInfluence = 0.3
	face.Parent = p
	local faceBg = Instance.new("Frame")
	faceBg.Size = UDim2.fromScale(1, 1)
	faceBg.BackgroundColor3 = pack.color
	faceBg.BorderSizePixel = 0
	faceBg.Parent = face
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(60, 60, 60))
	grad.Rotation = 90
	grad.Parent = faceBg
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 6
	stroke.Color = pack.kind == "Diamond" and Theme.Cyan or pack.kind == "Gold" and Theme.Gold or Color3.new(1, 1, 1)
	stroke.Parent = faceBg
	local faceText = Instance.new("TextLabel")
	faceText.BackgroundTransparency = 1
	faceText.Size = UDim2.fromScale(0.9, 0.5)
	faceText.Position = UDim2.fromScale(0.05, 0.25)
	faceText.Font = Theme.Font
	faceText.TextScaled = true
	faceText.Text = "🏁\n" .. string.upper(pack.brand)
	faceText.TextColor3 = Theme.White
	local fs = Instance.new("UIStroke")
	fs.Thickness = 3
	fs.Parent = faceText
	faceText.Parent = faceBg

	-- floating name, countdown and progress bar
	local bb = Instance.new("BillboardGui")
	bb.Name = "PackGui"
	bb.Size = UDim2.fromOffset(150, 62)
	bb.StudsOffset = Vector3.new(0, 4, 0)
	bb.MaxDistance = 60
	bb.Parent = p
	for i, info in { { "PackName", pack.name, pack.color }, { "Timer", "", Theme.White } } do
		local t = Instance.new("TextLabel")
		t.Name = info[1]
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 0.38)
		t.Position = UDim2.fromScale(0, (i - 1) * 0.38)
		t.Font = Theme.Font
		t.TextScaled = true
		t.Text = info[2]
		t.TextColor3 = info[3]
		local s = Instance.new("UIStroke")
		s.Thickness = 2
		s.Parent = t
		t.Parent = bb
	end
	local barBg = Instance.new("Frame")
	barBg.Name = "Bar"
	barBg.Size = UDim2.fromScale(0.9, 0.16)
	barBg.Position = UDim2.fromScale(0.05, 0.8)
	barBg.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
	barBg.BorderSizePixel = 0
	barBg.Parent = bb
	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(0.5, 0)
	barCorner.Parent = barBg
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Theme.Cyan
	fill.BorderSizePixel = 0
	fill.Parent = barBg
	local fillCorner = barCorner:Clone()
	fillCorner.Parent = fill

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

	Assets.dress(p, "FloorPackTile", { fit = Vector3.new(p.Size.X, 3, p.Size.Z), color = pack.color })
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

-- Held pack (Tool) ---------------------------------------------------------------
-- Selecting a hotbar slot puts that pack in the character's hand; clicking the floor places it.

local function removeHeld(player)
	for _, container in { player.Character, player:FindFirstChildOfClass("Backpack") } do
		if container then
			for _, t in container:GetChildren() do
				if t:IsA("Tool") and t.Name == "HeldPack" then
					t:Destroy()
				end
			end
		end
	end
end

local function makeHeldTool(pack, count)
	local tool = Instance.new("Tool")
	tool.Name = "HeldPack"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.ToolTip = pack.name
	tool.Grip = CFrame.new(0, -1.2, 0) * CFrame.Angles(math.rad(-90), 0, 0)
	tool:SetAttribute("PackId", pack.id)
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(2.4, 0.15, 3.2)
	handle.CanCollide = false
	handle.Massless = true
	handle.Material = Enum.Material.SmoothPlastic
	handle.Color = pack.color
	handle.Parent = tool
	-- 3D pack model held upright in the hand (handle is a flat card; stand the model up along it)
	local held = Vector3.new(2.4, 3.2, 1)
	if Assets.has("PackBox") then
		Assets.dress(handle, "PackBox", { weld = true, fit = held, color = pack.color, pivot = handle.CFrame * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.new(0, -held.Y / 2, 0) })
	end
	for _, faceId in { Enum.NormalId.Top, Enum.NormalId.Bottom } do
		local g = Instance.new("SurfaceGui")
		g.Face = faceId
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 50
		g.LightInfluence = 0.2
		g.Parent = handle
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Theme.Font
		t.TextScaled = true
		t.Text = "🏁 " .. string.upper(pack.brand) .. "\nx" .. count
		t.TextColor3 = Theme.White
		local s = Instance.new("UIStroke")
		s.Thickness = 3
		s.Parent = t
		t.Parent = g
	end
	return tool
end

function PackService.select(player, packId)
	local session = DataService.getSession(player)
	if not session then
		return { ok = false }
	end
	removeHeld(player)
	session.heldPack = nil
	if packId == nil then
		DataService.markDirty(player)
		return { ok = true }
	end
	local count = typeof(packId) == "string" and session.data.packs[packId] or 0
	if count <= 0 or not GameData.Packs[packId] then
		return { ok = false, err = "You don't have that pack" }
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return { ok = false }
	end
	session.heldPack = packId
	local tool = makeHeldTool(GameData.Packs[packId], count)
	tool.Parent = char -- parenting to the character equips it
	DataService.markDirty(player)
	return { ok = true }
end

-- Re-sync the held tool after the pack count changes (removes it when you run out).
function PackService.refreshHeld(player)
	local session = DataService.getSession(player)
	if session and session.heldPack then
		local packId = session.heldPack
		if (session.data.packs[packId] or 0) > 0 then
			PackService.select(player, packId)
		else
			PackService.select(player, nil)
		end
	end
end

-- Actions ----------------------------------------------------------------------

local function placedSpots(data)
	local spots = {}
	for _, e in data.floor do
		if e.lx then
			table.insert(spots, { e.lx, e.lz })
		end
	end
	return spots
end

local function nextFloorKey(data)
	local i = 1
	while data.floor[tostring(i)] do
		i += 1
	end
	return i
end

-- Places a pack anywhere inside your own base's placement zone (`pos` = where you clicked).
-- Without `pos` (Auto-Place) it picks the first free spot. Limited by Formulas.floorSlots.
function PackService.place(player, packId, pos)
	local data = DataService.get(player)
	local base = BaseService.getPlayerBase(player)
	if not data or not base then
		return { ok = false }
	end
	if typeof(packId) ~= "string" or not GameData.Packs[packId] or (data.packs[packId] or 0) <= 0 then
		return { ok = false, err = "You don't have that pack" }
	end
	local placed = 0
	for _ in data.floor do
		placed += 1
	end
	if placed >= Formulas.floorSlots(data) then
		return { ok = false, err = "Place limit reached! Collect more cards or upgrade Place Limit" }
	end
	local spots = placedSpots(data)
	local lx, lz
	if typeof(pos) == "Vector3" then
		lx, lz = Placement.toLocal(base, pos)
		if math.abs(pos.Y - base.BaseFloor.Position.Y) > 8 or not Placement.inZone(lx, lz) then
			return { ok = false, err = "Place packs in the parking stalls of your own lot" }
		end
		if Placement.overlaps(lx, lz, spots) then
			return { ok = false, err = "Too close to another pack" }
		end
	else
		lx, lz = Placement.findFree(spots)
		if not lx then
			return { ok = false, err = "No room left on your floor" }
		end
	end
	data.packs[packId] -= 1
	if data.packs[packId] <= 0 then
		data.packs[packId] = nil
	end
	local duration = Formulas.hatchDuration(packId, data)
	local key = nextFloorKey(data)
	local entry = { pack = packId, readyAt = now() + duration, duration = duration, potions = 0, lx = lx, lz = lz }
	data.floor[tostring(key)] = entry
	spawnFloorModel(player, key, entry)
	DataService.markDirty(player)
	PackService.refreshHeld(player)
	BaseService.renderZone(base, DataService.getSession(player))
	return { ok = true, slot = key }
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
				if not entry.lx or not Placement.inZone(entry.lx, entry.lz) then -- old saves / old zone: move to a free spot
					entry.lx, entry.lz = nil, nil
					entry.lx, entry.lz = Placement.findFree(placedSpots(session.data))
					entry.lx, entry.lz = entry.lx or 0, entry.lz or 0
				end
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

	Net.handle("PlacePack", function(player, payload)
		if typeof(payload) == "table" then
			return PackService.place(player, payload.id, payload.pos)
		end
		return PackService.place(player, payload)
	end)
	Net.handle("SelectPack", function(player, packId)
		return PackService.select(player, packId)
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
