--!nonstrict
-- In-world client logic: floor pack countdown labels ("READY!"), hiding other players' prompts,
-- and opening windows from station prompts (Upgrades / Market / Dungeon).

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage").Shared
local Format = require(Shared.Format)
local Theme = require(Shared.Theme)

local World = {}

local player = Players.LocalPlayer

local function isMine(inst)
	return inst:GetAttribute("OwnerUserId") == player.UserId
end

local function setupConveyorPack(p)
	if not isMine(p) then
		local pp = p:WaitForChild("BuyPrompt", 5)
		if pp then
			pp.Enabled = false
		end
	end
end

function World.init(Windows)
	for _, p in CollectionService:GetTagged("ConveyorPack") do
		task.spawn(setupConveyorPack, p)
	end
	CollectionService:GetInstanceAddedSignal("ConveyorPack"):Connect(setupConveyorPack)

	-- floor pack timers
	local accumulator = 0
	RunService.Heartbeat:Connect(function(dt)
		accumulator += dt
		if accumulator < 0.2 then
			return
		end
		accumulator = 0
		local now = workspace:GetServerTimeNow()
		for _, p in CollectionService:GetTagged("FloorPack") do
			local gui = p:FindFirstChild("PackGui")
			local timer = gui and gui:FindFirstChild("Timer")
			local openPrompt = p:FindFirstChild("OpenPrompt")
			local boostPrompt = p:FindFirstChild("BoostPrompt")
			local readyAt = p:GetAttribute("ReadyAt") or 0
			local left = readyAt - now
			local ready = left <= 0
			if timer then
				timer.Text = ready and "READY!" or Format.time(left)
				timer.TextColor3 = ready and Theme.Green or Theme.White
			end
			local mine = isMine(p)
			if openPrompt then
				openPrompt.Enabled = mine and ready
			end
			if boostPrompt then
				boostPrompt.Enabled = mine and not ready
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
		end
	end)
end

return World
