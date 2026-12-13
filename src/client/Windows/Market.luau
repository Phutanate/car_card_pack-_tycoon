--!nonstrict
-- Pit Shop / Card Market: vertical list of limited-stock offers (stock, discount tag, cash + Robux price),
-- a Drop Rates side panel next to the window, and Restock / Buy All / Auto-Buy in the footer.

local Shared = game:GetService("ReplicatedStorage").Shared
local GameData = require(Shared.GameData)
local Formulas = require(Shared.Formulas)
local Format = require(Shared.Format)
local Theme = require(Shared.Theme)
local Monetization = require(Shared.Monetization)
local CardRenderer = require(Shared.CardRenderer)
local Net = require(Shared.Net)

local UI = script.Parent.Parent.UI
local Util = require(UI.Util)
local State = require(UI.State)
local Notify = require(UI.Notify)

local M = { title = "PIT SHOP · CARD MARKET", color = Theme.Purple, size = Vector2.new(720, 620) }

local market -- last GetMarket result
local content_, w_
local timerLabel
local oddsPanel

local function err(r)
	if r and not r.ok and r.err then
		Notify.toast(r.err, "Red")
	end
end

local function rebuild()
	if content_ and w_ and w_.frame.Visible then
		Util.clear(content_)
		M.build(content_, w_)
	end
end

local function fetch()
	local r = Net.request("GetMarket")
	if r.ok then
		market = r
		rebuild()
	end
end

function M.onOpen()
	task.spawn(fetch)
end

function M.onClose(_, w)
	w.state.oddsPack = nil
	if oddsPanel then
		oddsPanel:Destroy()
		oddsPanel = nil
	end
end

Net.on("MarketChanged", function()
	if w_ and w_.frame.Visible then
		fetch()
	end
end)

task.spawn(function()
	while true do
		task.wait(1)
		if timerLabel and timerLabel.Parent and market then
			timerLabel.Text = "Restock in " .. Format.time(market.refreshAt - workspace:GetServerTimeNow())
		end
	end
end)

-- Drop Rates panel attached to the left side of the window: 3x3 cars with % above each.
local function buildOddsPanel(w, packId, onConfirm)
	if oddsPanel then
		oddsPanel:Destroy()
		oddsPanel = nil
	end
	if not packId then
		return
	end
	local pack = GameData.Packs[packId]
	local carOdds, mutationOdds = Formulas.packOdds(packId, State.data)
	oddsPanel = Util.panel(w.frame, {
		Name = "OddsPanel",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(0, -12, 0, 40),
		Size = UDim2.fromOffset(330, onConfirm and 560 or 500),
		ZIndex = 20,
	}, Theme.White)
	Util.text(oddsPanel, { Text = "ODDS · " .. pack.name, TextColor3 = pack.color, Size = UDim2.new(1, -16, 0, 30), Position = UDim2.fromOffset(8, 6), ZIndex = 21 })
	local grid = Util.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 42), Size = UDim2.new(1, -20, 0, 360), ZIndex = 21, Parent = oddsPanel })
	Util.new("UIGridLayout", { CellSize = UDim2.fromOffset(98, 118), CellPadding = UDim2.fromOffset(6, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
	for _, e in carOdds do
		local cell = Util.new("Frame", { BackgroundTransparency = 1, LayoutOrder = e.car.slot, ZIndex = 21, Parent = grid })
		Util.text(cell, { Text = string.format("%.2f%%", e.chance * 100), TextColor3 = Theme.Green, Size = UDim2.new(1, 0, 0, 16), ZIndex = 22 })
		CardRenderer.create({ carId = e.car.id, card = State.data.cards[e.car.id], compact = true, locked = State.data.cards[e.car.id] == nil, size = UDim2.fromOffset(72, 100), position = UDim2.new(0.5, 0, 0, 17), anchor = Vector2.new(0.5, 0) }).Parent = cell
	end
	local mutText = {}
	for _, m in mutationOdds do
		table.insert(mutText, string.format("%s %.1f%%", m.id, m.chance * 100))
	end
	Util.text(oddsPanel, { Text = "Grade: " .. table.concat(mutText, " · "), TextColor3 = Theme.Purple, TextWrapped = true, Size = UDim2.new(1, -16, 0, 40), Position = UDim2.fromOffset(8, 410), ZIndex = 21 })
	Util.button(oddsPanel, { Text = "Close odds", Color = Theme.PanelLight, Size = UDim2.new(1, -16, 0, 34), Position = UDim2.fromOffset(8, 456), ZIndex = 22 }, function()
		w.state.oddsPack = nil
		oddsPanel:Destroy()
		oddsPanel = nil
	end)
	if onConfirm then
		Util.button(oddsPanel, { Text = "I've seen the odds — Buy (R$)", Color = Theme.Purple, Size = UDim2.new(1, -16, 0, 50), Position = UDim2.fromOffset(8, 498), ZIndex = 22 }, onConfirm)
	end
end

function M.build(content, w)
	content_, w_ = content, w
	local data = State.data
	timerLabel = Util.text(content, { Text = "Restock in --:--", TextColor3 = Theme.Red, Size = UDim2.fromOffset(320, 30), TextXAlignment = Enum.TextXAlignment.Left })
	if not market then
		Util.text(content, { Text = "Loading...", Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 0, 40) })
		return
	end

	local scroll = Util.scroll(content, { Name = "MarketScroll", Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 1, -104) })
	Util.list(scroll, Enum.FillDirection.Vertical, 8)
	for _, o in market.offers do
		local pack = GameData.Packs[o.packId]
		local row = Util.panel(scroll, { LayoutOrder = o.index, Size = UDim2.new(1, -10, 0, 96) }, Theme.Green)
		-- icon tile with the pack tier under it
		local icon = Util.new("Frame", { BackgroundColor3 = pack.color, Size = UDim2.fromOffset(70, 70), Position = UDim2.fromOffset(10, 6), Parent = row })
		Util.corner(icon, 35)
		Util.stroke(icon, Theme.White, 2)
		Util.text(icon, { Text = "🏁", Size = UDim2.fromScale(0.8, 0.8), Position = UDim2.fromScale(0.1, 0.1) })
		Util.text(row, { Text = pack.kind == "Standard" and ("TIER " .. pack.brandIndex) or string.upper(pack.kind), TextColor3 = pack.kind == "Diamond" and Theme.Cyan or Theme.Gold, Size = UDim2.fromOffset(90, 18), Position = UDim2.fromOffset(0, 76) })
		Util.text(row, { Text = pack.name, Size = UDim2.new(1, -330, 0, 34), Position = UDim2.fromOffset(100, 8), TextXAlignment = Enum.TextXAlignment.Left })
		Util.text(row, { Text = "Stock: x" .. o.remaining, TextColor3 = o.remaining > 0 and Theme.Gold or Theme.Red, Size = UDim2.fromOffset(140, 26), Position = UDim2.fromOffset(100, 54), TextXAlignment = Enum.TextXAlignment.Left })
		Util.button(row, { Text = "Odds", Color = Color3.fromRGB(230, 190, 0), Size = UDim2.fromOffset(84, 32), Position = UDim2.fromOffset(250, 52) }, function()
			w.state.oddsPack = o.packId
			buildOddsPanel(w, o.packId)
		end)
		Util.button(row, {
			Text = o.remaining > 0 and Format.cash(o.price) or "SOLD OUT",
			Color = o.remaining > 0 and Theme.Green or Theme.PanelLight,
			Size = UDim2.fromOffset(180, 38),
			Position = UDim2.new(1, -192, 0, 8),
		}, function()
			err(Net.request("MarketBuy", o.index))
			fetch()
		end)
		if not data.paidRandomRestricted then
			Util.button(row, { Text = "R$ " .. Monetization.ProductById.InstantMarketPack.price, Color = Theme.Purple, Size = UDim2.fromOffset(180, 38), Position = UDim2.new(1, -192, 0, 50) }, function()
				-- paid random item: show the odds first, purchase from the panel
				w.state.oddsPack = o.packId
				buildOddsPanel(w, o.packId, function()
					err(Net.request("BuyProduct", { id = "InstantMarketPack", arg = o.index }))
				end)
			end)
		end
		if o.discount > 0 then
			local tag = Util.new("Frame", { BackgroundColor3 = Theme.Red, Size = UDim2.fromOffset(56, 22), Position = UDim2.new(1, -60, 0, -8), ZIndex = 5, Parent = row })
			Util.corner(tag, 6)
			Util.text(tag, { Text = "-" .. math.floor(o.discount * 100) .. "%", Size = UDim2.fromScale(1, 1), ZIndex = 6 })
		end
	end

	local footer = Util.new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 0, 1, -58), Size = UDim2.new(1, 0, 0, 54), Parent = content })
	Util.list(footer, Enum.FillDirection.Horizontal, 10, Enum.HorizontalAlignment.Center)
	Util.button(footer, { LayoutOrder = 1, Text = "Restock  R$" .. Monetization.ProductById.RestockMarket.price, Color = Theme.Cyan, Size = UDim2.fromOffset(210, 52) }, function()
		err(Net.request("BuyProduct", { id = "RestockMarket" }))
	end)
	Util.button(footer, { LayoutOrder = 2, Text = "Buy All", Color = Theme.Green, Size = UDim2.fromOffset(200, 52) }, function()
		err(Net.request("MarketBuyAll"))
		fetch()
	end)
	local autoOn = data.toggles.autoBuy
	Util.button(footer, { LayoutOrder = 3, Text = "Auto-Buy: " .. (autoOn and "ON" or "OFF"), Color = autoOn and Theme.Cyan or Theme.PanelLight, Size = UDim2.fromOffset(210, 52) }, function()
		M.toggle("autoBuy")
	end)

	if w.state.oddsPack and not oddsPanel then
		buildOddsPanel(w, w.state.oddsPack)
	end
end

M.showOdds = function() end -- set by Main (separate Odds window, used from Inventory)
M.toggle = function() end -- set by Main

return M
