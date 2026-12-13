--!nonstrict
-- Conveyor: each base has its own belt along its side wall. Only the base owner sees and buys its packs.
-- Conveyor Speed x2 doubles the flow; Auto-Buy buys packs at or above the chosen brand when affordable.

local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameData = require(Shared.GameData)
local Format = require(Shared.Format)
local Theme = require(Shared.Theme)
local Net = require(Shared.Net)

local DataService = require(script.Parent.DataService)
local BaseService = require(script.Parent.BaseService)
local PackService = require(script.Parent.PackService)
local Assets = require(script.Parent.Assets)

local ConveyorService = {}

local SPAWN_INTERVAL = 4
local TRAVEL_TIME = 16

local rng = Random.new()

local function highestBrand(data)
	local best = 1
	for carId in data.cards do
		local car = GameData.CarById[carId]
		if car and car.brandIndex > best then
			best = car.brandIndex
		end
	end
	return best
end

-- Mostly packs around your progress, sometimes one tier higher to chase.
local function choosePack(data)
	local top = highestBrand(data)
	local r = rng:NextNumber()
	local brandIndex
	if r < 0.12 then
		brandIndex = math.min(#GameData.Brands, top + 1)
	elseif r < 0.55 then
		brandIndex = top
	else
		brandIndex = math.max(1, top - rng:NextInteger(0, 2))
	end
	-- pack tier roll: most packs are Standard, some arrive as Gold / Diamond tier packs
	local brandId = GameData.Brands[brandIndex].id
	local tierRoll = rng:NextNumber()
	if tierRoll < 0.015 then
		return brandId .. "_Diamond"
	elseif tierRoll < 0.085 then
		return brandId .. "_Gold"
	end
	return brandId
end

local function buy(player, part)
	local data = DataService.get(player)
	if not data or not part.Parent then
		return false, "Gone!"
	end
	local pack = GameData.Packs[part:GetAttribute("PackId")]
	if data.cash < pack.price then
		return false, "Not enough cash"
	end
	data.cash -= pack.price
	part:Destroy()
	PackService.givePack(player, pack.id, 1)
	Net.push(player, "Notify", { text = "Bought " .. pack.name, color = "Green" })
	return true
end

local function spawnPack(player, base)
	local data = DataService.get(player)
	local packId = choosePack(data)
	local pack = GameData.Packs[packId]
	local belt = base.Conveyor
	local half = belt.Size.Z / 2 - 2
	-- belt's local +Z end is the entrance, -Z end is by the showcase
	local startPos = (belt.CFrame * CFrame.new(0, 2.8, half)).Position
	local endPos = (belt.CFrame * CFrame.new(0, 2.8, -half)).Position
	local facing = Vector3.new(0, 0, -1) -- toward the middle of the base

	local p = Instance.new("Part")
	p.Name = "ConveyorPack"
	p.Size = Vector3.new(3.2, 4.5, 0.8)
	p.Anchored = true
	p.CanCollide = false
	p.Material = Enum.Material.Neon
	p.Color = pack.color
	p.CFrame = CFrame.lookAt(startPos, startPos + facing)
	p:SetAttribute("OwnerUserId", player.UserId)
	p:SetAttribute("PackId", packId)

	-- 3D pack model if one exists (PackBox_Gold / PackBox_Diamond / PackBox), tinted with the brand colour
	if pack.kind ~= "Standard" and Assets.has("PackBox_" .. pack.kind) then
		Assets.dress(p, "PackBox_" .. pack.kind, { weld = true, fit = true, color = pack.color })
	else
		Assets.dress(p, "PackBox", { weld = true, fit = true, color = pack.color })
	end

	-- light beam showing rarity tier
	local light = Instance.new("PointLight")
	light.Color = pack.color
	light.Range = 10
	light.Brightness = 2
	light.Parent = p

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(160, 75)
	bb.StudsOffset = Vector3.new(0, 4.5, 0)
	bb.MaxDistance = 70
	bb.Parent = p
	local tierText = pack.kind == "Standard" and ("TIER " .. pack.brandIndex) or string.upper(pack.kind)
	local tierColor = pack.kind == "Diamond" and Theme.Cyan or pack.kind == "Gold" and Theme.Gold or Theme.White
	for i, info in { { tierText, tierColor }, { pack.name, pack.color }, { Format.cash(pack.price), Theme.Green } } do
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1 / 3)
		t.Position = UDim2.fromScale(0, (i - 1) / 3)
		t.Font = Theme.Font
		t.TextScaled = true
		t.Text = info[1]
		t.TextColor3 = info[2]
		local s = Instance.new("UIStroke")
		s.Thickness = 2
		s.Parent = t
		t.Parent = bb
	end

	local pp = Instance.new("ProximityPrompt")
	pp.Name = "BuyPrompt"
	pp.ActionText = "Buy " .. Format.cash(pack.price)
	pp.ObjectText = pack.name
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 14
	pp.RequiresLineOfSight = false
	pp.Parent = p
	pp.Triggered:Connect(function(who)
		if who ~= player then
			return
		end
		local ok, err = buy(player, p)
		if not ok then
			Net.push(player, "Notify", { text = err, color = "Red" })
		end
	end)

	CollectionService:AddTag(p, "ConveyorPack")
	p.Parent = base:FindFirstChild("ConveyorPacks") or (function()
		local f = Instance.new("Folder")
		f.Name = "ConveyorPacks"
		f.Parent = base
		return f
	end)()

	local tween = TweenService:Create(p, TweenInfo.new(TRAVEL_TIME, Enum.EasingStyle.Linear), { CFrame = CFrame.lookAt(endPos, endPos + facing) })
	tween:Play()
	tween.Completed:Connect(function()
		if p.Parent then
			p:Destroy()
		end
	end)

	-- Auto-Buy
	local session = DataService.getSession(player)
	if session.passes.AutoBuy and data.toggles.autoBuy and pack.brandIndex >= (data.autoBuyMinBrand or 1) then
		task.delay(1, function()
			if p.Parent and data.cash >= pack.price then
				buy(player, p)
			end
		end)
	end
end

function ConveyorService.start()
	local timers = {}
	DataService.onRemoving(function(player)
		timers[player] = nil
		local base = BaseService.getPlayerBase(player)
		local f = base and base:FindFirstChild("ConveyorPacks")
		if f then
			f:ClearAllChildren()
		end
	end)

	Net.handle("SetAutoBuyMin", function(player, brandIndex)
		local data = DataService.get(player)
		if typeof(brandIndex) ~= "number" then
			return { ok = false }
		end
		data.autoBuyMinBrand = math.clamp(math.floor(brandIndex), 1, #GameData.Brands)
		DataService.markDirty(player)
		return { ok = true }
	end)

	task.spawn(function()
		while true do
			task.wait(0.5)
			for player, s in DataService.all() do
				local base = s.baseIndex and BaseService.getBase(s.baseIndex)
				if base then
					timers[player] = (timers[player] or SPAWN_INTERVAL) + 0.5
					local interval = s.passes.ConveyorX2 and SPAWN_INTERVAL / 2 or SPAWN_INTERVAL
					if timers[player] >= interval then
						timers[player] = 0
						task.spawn(spawnPack, player, base)
					end
				end
			end
		end
	end)
end

return ConveyorService
