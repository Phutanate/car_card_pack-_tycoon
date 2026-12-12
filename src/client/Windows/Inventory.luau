--!nonstrict
-- Inventory: Cards (with Auto-Select Best 10 deck), Packs in bag, Potions & Titles.

local Shared = game:GetService("ReplicatedStorage").Shared
local GameData = require(Shared.GameData)
local Formulas = require(Shared.Formulas)
local Format = require(Shared.Format)
local Theme = require(Shared.Theme)
local CardRenderer = require(Shared.CardRenderer)
local Net = require(Shared.Net)

local UI = script.Parent.Parent.UI
local Util = require(UI.Util)
local State = require(UI.State)
local Notify = require(UI.Notify)

local M = { title = "INVENTORY", color = Theme.Cyan, size = Vector2.new(900, 600) }

local function result(r)
	if r and not r.ok and r.err then
		Notify.toast(r.err, "Red")
	end
end

local function tabs(content, w, names)
	local bar = Util.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), Parent = content })
	Util.list(bar, Enum.FillDirection.Horizontal, 8)
	for i, name in names do
		Util.button(bar, {
			Text = name,
			LayoutOrder = i,
			Color = (w.state.tab or names[1]) == name and Theme.Cyan or Theme.PanelLight,
			Size = UDim2.fromOffset(170, 38),
		}, function()
			w.state.tab = name
			M.rebuild()
		end)
	end
end

local function cardsTab(body, data)
	local top = Util.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), Parent = body })
	Util.button(top, { Text = "Auto Select Best 10", Color = Theme.Cyan, Size = UDim2.fromOffset(240, 38) }, function()
		result(Net.request("AutoDeck"))
	end)
	Util.text(top, {
		Text = string.format("Deck %d/%d  •  Deck Speed ⚡%s  •  %d/%d cars", #data.deck, GameData.DeckSize, Format.number(Formulas.deckSpeed(data)), Formulas.uniqueCars(data.cards), GameData.TotalCars),
		Position = UDim2.fromOffset(255, 4),
		Size = UDim2.new(1, -260, 0, 32),
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	local scroll = Util.scroll(body, { Name = "CardsScroll", Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 1, -48) })
	Util.new("UIGridLayout", { CellSize = UDim2.fromOffset(150, 250), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })

	local list = {}
	for carId, card in data.cards do
		table.insert(list, { id = carId, card = card, income = Formulas.cardIncome(carId, card, data, data.passes) })
	end
	table.sort(list, function(a, b)
		return a.income > b.income
	end)
	if #list == 0 then
		Util.text(scroll, { Text = "No cards yet — buy packs from the conveyor and open them!", Size = UDim2.fromOffset(600, 40) })
	end
	for i, e in list do
		local cell = Util.new("Frame", { BackgroundTransparency = 1, LayoutOrder = i, Parent = scroll })
		CardRenderer.create({ carId = e.id, card = e.card, income = e.income, size = UDim2.fromOffset(150, 208) }).Parent = cell
		local inDeck = table.find(data.deck, e.id) ~= nil
		Util.button(cell, {
			Text = inDeck and "In Deck ✓" or "+ Deck",
			Color = inDeck and Theme.Cyan or Theme.PanelLight,
			Size = UDim2.fromOffset(96, 34),
			Position = UDim2.fromOffset(0, 214),
		}, function()
			local deck = table.clone(data.deck)
			local idx = table.find(deck, e.id)
			if idx then
				table.remove(deck, idx)
			elseif #deck < GameData.DeckSize then
				table.insert(deck, e.id)
			else
				Notify.toast("Deck is full (10)", "Red")
				return
			end
			result(Net.request("SetDeck", deck))
		end)
		Util.button(cell, {
			Text = data.favorite == e.id and "★" or "☆",
			Color = Theme.Gold,
			Size = UDim2.fromOffset(48, 34),
			Position = UDim2.fromOffset(102, 214),
		}, function()
			result(Net.request("SetFavorite", e.id))
		end)
	end
end

local function packsTab(body, data)
	local scroll = Util.scroll(body, { Name = "PacksScroll", Size = UDim2.fromScale(1, 1) })
	Util.list(scroll, Enum.FillDirection.Vertical, 6)
	local any = false
	for i, pack in GameData.PackList do
		local count = data.packs[pack.id] or 0
		if count > 0 then
			any = true
			local row = Util.panel(scroll, { LayoutOrder = i, Size = UDim2.new(1, -10, 0, 56) }, pack.color)
			Util.text(row, { Text = pack.name, TextColor3 = pack.color, Size = UDim2.new(0.4, 0, 0, 30), Position = UDim2.fromOffset(12, 4), TextXAlignment = Enum.TextXAlignment.Left })
			Util.text(row, { Text = string.format("x%d  •  hatch %s", count, Format.time(Formulas.hatchDuration(pack.id, data))), Size = UDim2.new(0.4, 0, 0, 20), Position = UDim2.fromOffset(12, 32), TextXAlignment = Enum.TextXAlignment.Left })
			Util.button(row, { Text = "Odds", Color = Theme.Purple, Size = UDim2.fromOffset(90, 40), Position = UDim2.new(1, -310, 0, 8) }, function()
				M.showOdds(pack.id)
			end)
			Util.button(row, { Text = "Place 1", Color = Theme.Green, Size = UDim2.fromOffset(100, 40), Position = UDim2.new(1, -212, 0, 8) }, function()
				result(Net.request("PlacePack", pack.id))
			end)
			Util.button(row, { Text = "Place All", Color = Theme.Green, Size = UDim2.fromOffset(100, 40), Position = UDim2.new(1, -106, 0, 8) }, function()
				for _ = 1, count do
					local r = Net.request("PlacePack", pack.id)
					if not r.ok then
						result(r)
						break
					end
				end
			end)
		end
	end
	if not any then
		Util.text(scroll, { Text = "No packs in your bag. Buy some on the conveyor or in the Market!", Size = UDim2.new(1, 0, 0, 40) })
	end
end

local function itemsTab(body, data)
	local scroll = Util.scroll(body, { Name = "ItemsScroll", Size = UDim2.fromScale(1, 1) })
	Util.list(scroll, Enum.FillDirection.Vertical, 8)
	local potion = Util.panel(scroll, { LayoutOrder = 1, Size = UDim2.new(1, -10, 0, 70) }, Theme.Cyan)
	Util.text(potion, { Text = "🧪 Hatch Potion  x" .. data.potions, TextColor3 = Theme.Cyan, Size = UDim2.new(1, -20, 0, 34), Position = UDim2.fromOffset(10, 4), TextXAlignment = Enum.TextXAlignment.Left })
	Util.text(potion, { Text = string.format("Press F on a placed pack to halve its timer (max %d per pack — Boost Capacity upgrade)", Formulas.potionCapacity(data)), Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 40), TextXAlignment = Enum.TextXAlignment.Left })

	Util.text(scroll, { LayoutOrder = 2, Text = "TITLES", TextColor3 = Theme.Gold, Size = UDim2.new(1, 0, 0, 32), TextXAlignment = Enum.TextXAlignment.Left })
	if #data.titles == 0 then
		Util.text(scroll, { LayoutOrder = 3, Text = "Earn titles from Achievements", TextColor3 = Theme.Grey, Size = UDim2.new(1, 0, 0, 26), TextXAlignment = Enum.TextXAlignment.Left })
	end
	for i, title in data.titles do
		local equipped = data.title == title
		Util.button(scroll, {
			LayoutOrder = 3 + i,
			Text = (equipped and "✓ " or "") .. title,
			Color = equipped and Theme.Gold or Theme.PanelLight,
			Size = UDim2.fromOffset(300, 40),
		}, function()
			result(Net.request("SetTitle", (not equipped) and title or nil))
		end)
	end
end

local currentContent, currentWindow
function M.rebuild()
	if currentContent then
		Util.clear(currentContent)
		M.build(currentContent, currentWindow)
	end
end

function M.build(content, w)
	currentContent, currentWindow = content, w
	local data = State.data
	tabs(content, w, { "Cars", "Packs", "Potions & Titles" })
	local body = Util.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 1, -50), Parent = content })
	local tab = w.state.tab or "Cars"
	if tab == "Cars" then
		cardsTab(body, data)
	elseif tab == "Packs" then
		packsTab(body, data)
	else
		itemsTab(body, data)
	end
end

M.showOdds = function() end -- set by Main

return M
