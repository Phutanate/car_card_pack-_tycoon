--!nonstrict
-- In-world client logic: floor pack countdown + progress bars, free reward timer, hiding other players'
-- prompts, click-to-place with the held pack, station prompts, and auto-opening the market at the counter.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage").Shared
local Format = require(Shared.Format)
local Theme = require(Shared.Theme)
local Net = require(Shared.Net)
local Placement = require(Shared.Placement)

local World = {}

local player = Players.LocalPlayer
local MARKET_OPEN_DISTANCE = 15
local MARKET_CLOSE_DISTANCE = 24

local function isMine(inst)
	return inst:GetAttribute("OwnerUserId") == player.UserId
end

-- Each player's conveyor is their own: other players' packs are hidden on this client.
local function setupConveyorPack(p)
	if not isMine(p) then
		p.LocalTransparencyModifier = 1
		p.Transparency = 1
		for _, d in p:GetDescendants() do
			if d:IsA("BillboardGui") or d:IsA("ProximityPrompt") or d:IsA("Light") then
				d.Enabled = false
			end
		end
		p.DescendantAdded:Connect(function(d)
			if d:IsA("BillboardGui") or d:IsA("ProximityPrompt") or d:IsA("Light") then
				d.Enabled = false
			end
		end)
	end
end

-- Ghost tile that follows the mouse while you hold a pack: green = can place, red = can't.
local ghost
local function myBase()
	local map = workspace:FindFirstChild("Map")
	if not map then
		return nil
	end
	for _, base in map.Bases:GetChildren() do
		if isMine(base) then
			return base
		end
	end
	return nil
end

local function updateGhost()
	local char = player.Character
	local tool = char and char:FindFirstChild("HeldPack")
	local base = tool and myBase()
	if not base then
		if ghost then
			ghost.Parent = nil
		end
		return
	end
	if not ghost then
		ghost = Instance.new("Part")
		ghost.Name = "PlaceGhost"
		ghost.Anchored = true
		ghost.CanCollide = false
		ghost.CanQuery = false
		ghost.CanTouch = false
		ghost.Material = Enum.Material.Neon
		ghost.Size = Vector3.new(Placement.TileX, 0.3, Placement.TileZ)
		ghost.Transparency = 0.5
	end
	local mouse = player:GetMouse()
	mouse.TargetFilter = ghost
	local lx, lz = Placement.toLocal(base, mouse.Hit.Position)
	local spots = {}
	local packs = base:FindFirstChild("FloorPacks")
	if packs then
		for _, p in packs:GetChildren() do
			if p:GetAttribute("LX") then
				table.insert(spots, { p:GetAttribute("LX"), p:GetAttribute("LZ") })
			end
		end
	end
	local ok = Placement.isFree(lx, lz, spots)
	ghost.Color = ok and Theme.Green or Theme.Red
	local clampedX = math.clamp(lx, Placement.MinX - 6, Placement.MaxX + 6)
	local clampedZ = math.clamp(lz, Placement.MinZ - 6, Placement.MaxZ + 6)
	ghost.CFrame = CFrame.new(Placement.toWorld(base, clampedX, clampedZ) + Vector3.new(0, 0.25, 0))
	ghost.Parent = workspace
end

-- Held pack: clicking (or tapping) places it on the nearest free pad to where you clicked.
local function hookTool(tool, Notify)
	if not tool:IsA("Tool") or tool.Name ~= "HeldPack" then
		return
	end
	tool.Activated:Connect(function()
		local mouse = player:GetMouse()
		local r = Net.request("PlacePack", { id = tool:GetAttribute("PackId"), pos = mouse.Hit.Position })
		if not r.ok and r.err then
			Notify.toast(r.err, "Red")
		end
	end)
end

function World.init(Windows, Notify)
	for _, p in CollectionService:GetTagged("ConveyorPack") do
		task.spawn(setupConveyorPack, p)
	end
	CollectionService:GetInstanceAddedSignal("ConveyorPack"):Connect(setupConveyorPack)

	local function onCharacter(char)
		for _, c in char:GetChildren() do
			hookTool(c, Notify)
		end
		char.ChildAdded:Connect(function(c)
			hookTool(c, Notify)
		end)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end

	local marketOpenedByProximity = false
	local accumulator = 0
	RunService.RenderStepped:Connect(updateGhost)
	RunService.Heartbeat:Connect(function(dt)
		accumulator += dt
		if accumulator < 0.2 then
			return
		end
		accumulator = 0
		local now = workspace:GetServerTimeNow()

		-- floor packs
		for _, p in CollectionService:GetTagged("FloorPack") do
			local gui = p:FindFirstChild("PackGui")
			local timer = gui and gui:FindFirstChild("Timer")
			local bar = gui and gui:FindFirstChild("Bar")
			local openPrompt = p:FindFirstChild("OpenPrompt")
			local boostPrompt = p:FindFirstChild("BoostPrompt")
			local readyAt = p:GetAttribute("ReadyAt") or 0
			local duration = p:GetAttribute("Duration") or 1
			local left = readyAt - now
			local ready = left <= 0
			if timer then
				timer.Text = ready and "READY!" or Format.time(left)
				timer.TextColor3 = ready and Theme.Green or Theme.White
			end
			if bar then
				bar.Fill.Size = UDim2.fromScale(math.clamp(1 - left / duration, 0, 1), 1)
				bar.Fill.BackgroundColor3 = ready and Theme.Green or Theme.Cyan
			end
			local mine = isMine(p)
			if openPrompt then
				openPrompt.Enabled = mine and ready
			end
			if boostPrompt then
				boostPrompt.Enabled = mine and not ready
			end
		end

		-- free reward stands (only your own shows a timer / prompt)
		local map = workspace:FindFirstChild("Map")
		if map then
			for _, base in map.Bases:GetChildren() do
				local stand = base:FindFirstChild("FreeReward")
				if stand then
					local mine = isMine(base)
					local label = stand:FindFirstChild("RewardGui") and stand.RewardGui:FindFirstChild("Timer")
					local left = (stand:GetAttribute("NextAt") or 0) - now
					if label then
						label.Text = not mine and "" or (left <= 0 and "READY!" or Format.time(left))
						label.TextColor3 = left <= 0 and Theme.Green or Theme.White
					end
					local pp = stand:FindFirstChild("RewardPrompt")
					if pp then
						pp.Enabled = mine and left <= 0
					end
				end
			end

			-- market opens by itself when you walk up to the counter, closes when you walk away
			local counter = map.Hub:FindFirstChild("MarketCounter")
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if counter and root then
				local d = (root.Position - counter.Position).Magnitude
				if d < MARKET_OPEN_DISTANCE and not marketOpenedByProximity then
					marketOpenedByProximity = true
					Windows.open("Market")
				elseif d > MARKET_CLOSE_DISTANCE and marketOpenedByProximity then
					marketOpenedByProximity = false
					if Windows.current() == "Market" then
						Windows.close()
					end
				end
			end
		end
	end)

	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name == "UpgradePrompt" then
			Windows.open("Upgrades")
		elseif prompt.Name == "MarketPrompt" then
			Windows.open("Market")
		elseif prompt.Name == "DungeonPrompt" then
			Windows.open("Dungeon")
		elseif prompt.Name == "GradingPrompt" then
			Windows.open("Grading")
		end
	end)
end

return World
