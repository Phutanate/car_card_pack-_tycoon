--!nonstrict
-- Screen HUD (GDD 6.2): top warp bar, left sidebar, bottom cash + hotbar, right quick-boost panel.

local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameData = require(Shared.GameData)
local Formulas = require(Shared.Formulas)
local Format = require(Shared.Format)
local Theme = require(Shared.Theme)
local Net = require(Shared.Net)

local Util = require(script.Parent.Util)
local State = require(script.Parent.State)
local Notify = require(script.Parent.Notify)
local Windows = require(script.Parent.Windows)

local HUD = {}

local player = Players.LocalPlayer
local hotbarSlots = {}
HUD.hotbarPacks = {} -- [1..9] = packId

local function err(r)
	if r and not r.ok and r.err then
		Notify.toast(r.err, "Red")
	end
	return r
end

function HUD.warp(zone)
	local char = player.Character
	local map = workspace:FindFirstChild("Map")
	if not char or not map then
		return
	end
	local target
	if zone == "Base" then
		local base = map.Bases:FindFirstChild("Base" .. (player:GetAttribute("BaseIndex") or 0))
		target = base and base:FindFirstChild("SpawnPoint")
	else
		target = map.Hub:FindFirstChild(zone .. "Point")
	end
	if target then
		char:PivotTo(target.CFrame)
	end
end

-- Selecting a hotbar slot puts that pack in your hand (select again to put it away).
-- With a pack in hand, click a pad on your floor to place it.
function HUD.placeHotbar(i)
	local packId = HUD.hotbarPacks[i]
	if not packId then
		return
	end
	local held = State.data and State.data.heldPack
	err(Net.request("SelectPack", held ~= packId and packId or nil))
end

function HUD.toggle(name)
	local data = State.data
	local value = not data.toggles[name]
	local r = Net.request("SetToggle", { name = name, value = value })
	if not r.ok and r.err == "needPass" then
		Notify.toast("Requires the " .. r.pass .. " gamepass", "Purple")
		err(Net.request("BuyPass", r.pass))
	end
end

function HUD.init(screen)
	-- TOP NAV ---------------------------------------------------------------
	local top = Util.new("Frame", { Name = "TopNav", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(640, 56), Parent = screen })
	Util.list(top, Enum.FillDirection.Horizontal, 10, Enum.HorizontalAlignment.Center)
	for i, info in { { "Plaza", Theme.Gold, "Plaza" }, { "Base", Theme.Green, "Base" }, { "Market", Theme.Purple, "Market" }, { "Speed Dungeon", Theme.Red, "Dungeon" } } do
		Util.button(top, { LayoutOrder = i, Text = info[1], Color = info[2], Size = UDim2.fromOffset(150, 52) }, function()
			HUD.warp(info[3])
		end)
	end

	-- LEFT SIDEBAR ------------------------------------------------------------
	local left = Util.new("Frame", { Name = "Sidebar", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(110, 480), Parent = screen })
	Util.list(left, Enum.FillDirection.Vertical, 10)
	local achButton
	for i, info in { { "🛒\nShop", Theme.Purple, "Shop" }, { "🏆\nAwards", Theme.Gold, "Achievements" }, { "🎒\nBag", Theme.Cyan, "Inventory" }, { "📖\nIndex", Theme.Red, "Index" }, { "⬆\nUpgrade", Theme.Green, "Upgrades" } } do
		local b = Util.button(left, { LayoutOrder = i, Text = info[1], Color = info[2], Size = UDim2.fromOffset(96, 82) }, function()
			Windows.toggle(info[3])
		end)
		if info[3] == "Achievements" then
			achButton = b
		end
	end
	local alert = Util.new("TextLabel", {
		Name = "Alert",
		Text = "!",
		Font = Theme.FontBold,
		TextScaled = true,
		TextColor3 = Theme.White,
		BackgroundColor3 = Theme.Red,
		Size = UDim2.fromOffset(28, 28),
		Position = UDim2.new(1, -18, 0, -10),
		Visible = false,
		ZIndex = 5,
		Parent = achButton,
	})
	Util.corner(alert, 14)

	-- BOTTOM LEFT CASH ----------------------------------------------------------
	local cashPanel = Util.panel(screen, { Name = "Cash", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -12), Size = UDim2.fromOffset(330, 96) }, Theme.Green)
	local cashLabel = Util.text(cashPanel, { Text = "$0", TextColor3 = Theme.Green, Font = Theme.FontBold, Size = UDim2.new(1, -20, 0, 56), Position = UDim2.fromOffset(10, 4), TextXAlignment = Enum.TextXAlignment.Left })
	local incomeLabel = Util.text(cashPanel, { Text = "$0/s", TextColor3 = Theme.White, Size = UDim2.new(1, -20, 0, 28), Position = UDim2.fromOffset(10, 62), TextXAlignment = Enum.TextXAlignment.Left })
	State.onCash(function(cash, income)
		cashLabel.Text = Format.cash(cash)
		local waiting = State.uncollected or 0
		incomeLabel.Text = Format.perSec(income or 0) .. (waiting > 0 and ("  •  💰 " .. Format.cash(waiting) .. " to collect") or "")
	end)
	-- "+$X" pop above the cash when money is collected
	Net.on("Collected", function(p)
		local pop = Util.text(screen, {
			Text = "+" .. Format.cash(p.amount),
			TextColor3 = Theme.Green,
			Font = Theme.FontBold,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 22, 1, -112),
			Size = UDim2.fromOffset(300, 44),
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 30,
		})
		local tween = game:GetService("TweenService"):Create(pop, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(0, 22, 1, -170),
			TextTransparency = 1,
		})
		tween:Play()
		tween.Completed:Connect(function()
			pop:Destroy()
		end)
	end)

	-- BOTTOM CENTER HOTBAR ------------------------------------------------------
	local bottom = Util.new("Frame", { Name = "Hotbar", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(700, 140), Parent = screen })
	local infoRow = Util.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), Parent = bottom })
	local placedLabel = Util.text(infoRow, { Text = "Packs placed: 0/4", Size = UDim2.fromOffset(260, 32), Position = UDim2.fromOffset(0, 6), TextXAlignment = Enum.TextXAlignment.Left })
	local potionLabel = Util.text(infoRow, { Text = "🧪 x0", TextColor3 = Theme.Cyan, Size = UDim2.fromOffset(110, 32), Position = UDim2.fromOffset(268, 6) })
	Util.button(infoRow, { Text = "Open All Packs", Color = Theme.Green, AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(220, 42), Position = UDim2.new(1, 0, 0, 0) }, function()
		err(Net.request("OpenAll"))
	end)
	local slots = Util.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 0, 80), Parent = bottom })
	Util.list(slots, Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Center)
	for i = 1, GameData.HotbarSize do
		local b = Util.button(slots, { LayoutOrder = i, Text = "", Color = Theme.Panel, Size = UDim2.fromOffset(72, 78) }, function()
			HUD.placeHotbar(i)
		end)
		local slotStroke = Util.stroke(b, Theme.Cyan, 2)
		slotStroke.Name = "SlotStroke"
		Util.text(b, { Name = "Key", Text = tostring(i), TextColor3 = Theme.Grey, Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(0, 0), ZIndex = 3 })
		Util.text(b, { Name = "Tier", Text = "", Size = UDim2.new(0.7, 0, 0, 16), Position = UDim2.new(0.3, 0, 0, 0), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3 })
		Util.text(b, { Name = "PackName", Text = "", Size = UDim2.new(1, 0, 0.5, 0), Position = UDim2.fromScale(0, 0.2), TextWrapped = true, ZIndex = 3 })
		Util.text(b, { Name = "Count", Text = "", TextColor3 = Theme.Green, Size = UDim2.new(1, 0, 0.28, 0), Position = UDim2.fromScale(0, 0.7), ZIndex = 3 })
		hotbarSlots[i] = b
	end

	-- RIGHT QUICK-BOOST PANEL ----------------------------------------------------
	local right = Util.new("Frame", { Name = "QuickBoost", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.45, 0), Size = UDim2.fromOffset(150, 560), Parent = screen })
	Util.list(right, Enum.FillDirection.Vertical, 8, Enum.HorizontalAlignment.Right)
	local passButtons = {}
	for i, key in { "Cash2x", "Cash3x", "Cash12x" } do
		local label = string.gsub(key, "Cash", "") .. " Cash"
		passButtons[key] = Util.button(right, { LayoutOrder = i, Text = label, Color = Theme.Purple, Size = UDim2.fromOffset(140, 52) }, function()
			err(Net.request("BuyPass", key))
		end)
	end
	-- instant cash (Robux); amount shown from your current income
	local Monetization = require(game:GetService("ReplicatedStorage").Shared.Monetization)
	local cashButtons = {}
	for i, key in { "CashSmall", "CashMedium", "CashLarge" } do
		local product = Monetization.ProductById[key]
		cashButtons[key] = Util.button(right, { LayoutOrder = 4 + i, Text = "+$", Color = Color3.fromRGB(20, 120, 60), Size = UDim2.fromOffset(140, 40) }, function()
			err(Net.request("BuyProduct", { id = key }))
		end)
		cashButtons[key]:SetAttribute("Product", product.id)
	end
	State.onCash(function(_, income)
		for key, b in cashButtons do
			local product = Monetization.ProductById[key]
			b.Text = "+" .. Format.cash(Monetization.cashAmount(product, income or 0)) .. "  R$" .. product.price
			b.Visible = State.data ~= nil and not State.data.paidRandomRestricted
		end
	end)

	local autoPlay = Util.button(right, { LayoutOrder = 10, Text = "Auto Place/Open: OFF", Color = Theme.PanelLight, Size = UDim2.fromOffset(140, 62) }, function()
		local data = State.data
		local on = not (data.toggles.autoPlace or data.toggles.autoOpen)
		for _, name in { "autoPlace", "autoOpen" } do
			local r = Net.request("SetToggle", { name = name, value = on })
			if not r.ok and r.err == "needPass" then
				Notify.toast("Requires the " .. r.pass .. " gamepass", "Purple")
				Net.request("BuyPass", r.pass)
				break
			end
		end
	end)
	local autoBuy = Util.button(right, { LayoutOrder = 11, Text = "Auto-Buy: OFF", Color = Theme.PanelLight, Size = UDim2.fromOffset(140, 52) }, function()
		HUD.toggle("autoBuy")
	end)
	local minBrand = Util.button(right, { LayoutOrder = 12, Text = "Auto-Buy min: Rustline", Color = Theme.PanelLight, Size = UDim2.fromOffset(140, 44) }, function()
		local data = State.data
		local nextIndex = (data.autoBuyMinBrand or 1) % #GameData.Brands + 1
		err(Net.request("SetAutoBuyMin", nextIndex))
	end)

	-- STATE BINDING ---------------------------------------------------------------
	State.onChange(function(data)
		-- hotbar = first 9 pack types in your bag (best first)
		local list = {}
		for packId, count in data.packs do
			if count > 0 and GameData.Packs[packId] then
				table.insert(list, GameData.Packs[packId])
			end
		end
		table.sort(list, function(a, b)
			if a.brandIndex ~= b.brandIndex then
				return a.brandIndex > b.brandIndex
			end
			return a.price > b.price
		end)
		for i = 1, GameData.HotbarSize do
			local pack = list[i]
			HUD.hotbarPacks[i] = pack and pack.id
			local b = hotbarSlots[i]
			b.PackName.Text = pack and pack.brand or ""
			b.PackName.TextColor3 = pack and GameData.BrandById[pack.brand].color or Theme.White
			b.Count.Text = pack and ("x" .. data.packs[pack.id]) or ""
			b.Tier.Text = pack and pack.kind ~= "Standard" and string.upper(pack.kind) or ""
			b.Tier.TextColor3 = pack and pack.kind == "Diamond" and Theme.Cyan or Theme.Gold
			local selected = pack ~= nil and data.heldPack == pack.id
			b.SlotStroke.Color = selected and Theme.Gold or Theme.Cyan
			b.SlotStroke.Thickness = selected and 4 or 2
			b.BackgroundColor3 = selected and Color3.fromRGB(70, 55, 10) or Theme.Panel
		end
		local placed = 0
		for _ in data.floor do
			placed += 1
		end
		placedLabel.Text = string.format("Packs placed: %d/%d", placed, Formulas.floorSlots(data))
		potionLabel.Text = "🧪 x" .. data.potions

		alert.Visible = Formulas.achievementClaimable(data) > 0

		for key, b in passButtons do
			local owned = data.passes[key]
			b.Text = string.gsub(key, "Cash", "") .. (owned and " Cash ✓" or " Cash")
			b.BackgroundColor3 = owned and Theme.Green or Theme.Purple
		end
		local ap = data.toggles.autoPlace or data.toggles.autoOpen
		autoPlay.Text = "Auto Place/Open: " .. (ap and "ON" or "OFF")
		autoPlay.BackgroundColor3 = ap and Theme.Cyan or Theme.PanelLight
		autoBuy.Text = "Auto-Buy: " .. (data.toggles.autoBuy and "ON" or "OFF")
		autoBuy.BackgroundColor3 = data.toggles.autoBuy and Theme.Cyan or Theme.PanelLight
		minBrand.Text = "Auto-Buy min: " .. GameData.Brands[data.autoBuyMinBrand or 1].id
	end)
end

return HUD
