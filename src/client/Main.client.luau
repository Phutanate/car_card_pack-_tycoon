--!nonstrict
-- Client entry point: builds the HUD and windows, syncs state, binds hotbar keys 1-9.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)

local Client = script.Parent
local UI = Client.UI
local WindowModules = Client.Windows
local Util = require(UI.Util)
local State = require(UI.State)
local Notify = require(UI.Notify)
local Windows = require(UI.Windows)
local HUD = require(UI.HUD)
local Reveal = require(UI.Reveal)
local World = require(Client.World)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

pcall(function()
	game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

local screen = Util.new("ScreenGui", {
	Name = "CarCardHUD",
	ResetOnSpawn = false,
	IgnoreGuiInset = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = playerGui,
})

-- Scale the whole UI with the screen height (designed at 900px tall)
local uiScale = Util.new("UIScale", { Parent = screen })
local function rescale()
	local camera = workspace.CurrentCamera
	if camera then
		uiScale.Scale = math.clamp(camera.ViewportSize.Y / 900, 0.55, 1.25)
	end
end
rescale()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

Net.startClient()
Notify.init(screen)
Windows.init(screen)
HUD.init(screen)

local Inventory = require(WindowModules.Inventory)
local Market = require(WindowModules.Market)
local Odds = require(WindowModules.Odds)

local function showOdds(packId, onConfirm)
	Odds.packId = packId
	Odds.onConfirm = onConfirm
	Windows.open("Odds")
end
Inventory.showOdds = showOdds
Market.showOdds = showOdds
Market.toggle = HUD.toggle

Windows.register("Inventory", Inventory)
Windows.register("Index", require(WindowModules.Index))
Windows.register("Achievements", require(WindowModules.Achievements))
Windows.register("Upgrades", require(WindowModules.Upgrades))
Windows.register("Market", Market)
Windows.register("Odds", Odds)
Windows.register("Shop", require(WindowModules.Shop))
Windows.register("Dungeon", require(WindowModules.Dungeon))
Windows.register("Grading", require(WindowModules.Grading))

Reveal.init(screen)
World.init(Windows, Notify)

-- Server pushes
Net.on("State", function(data)
	State.set(data)
end)
Net.on("Cash", function(p)
	State.setCash(p.cash, p.income, p.uncollected)
end)
Net.on("Notify", function(p)
	Notify.toast(p.text, p.color)
end)
Net.on("Reveal", function(p)
	Reveal.show(p)
end)

-- Initial state (retry until the server has loaded our data)
task.spawn(function()
	while not State.data do
		local r = Net.request("GetState")
		if r.ok then
			State.set(r.state)
			break
		end
		task.wait(1)
	end
end)

-- Hotbar keys 1-9 via the Input Action System (falls back to UserInputService if unavailable)
local KEYS = {
	Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five,
	Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight, Enum.KeyCode.Nine,
}
local ok = pcall(function()
	local context = Instance.new("InputContext")
	context.Name = "HotbarContext"
	for i, key in KEYS do
		local action = Instance.new("InputAction")
		action.Name = "Hotbar" .. i
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = action
		action.Pressed:Connect(function()
			if not UserInputService:GetFocusedTextBox() then
				HUD.placeHotbar(i)
			end
		end)
		action.Parent = context
	end
	context.Parent = playerGui
end)
if not ok then
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local i = table.find(KEYS, input.KeyCode)
		if i then
			HUD.placeHotbar(i)
		end
	end)
end
