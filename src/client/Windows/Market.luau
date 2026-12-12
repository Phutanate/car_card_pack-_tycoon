--!nonstrict
-- Card Market: limited stock offers, Buy / Buy All / Auto-Buy / Restock Now (Robux) / Drop Rates.

local Shared = game:GetService("ReplicatedStorage").Shared
local GameData = require(Shared.GameData)
local Format = require(Shared.Format)
local Theme = require(Shared.Theme)
local Monetization = require(Shared.Monetization)
local Net = require(Shared.Net)

local UI = script.Parent.Parent.UI
local Util = require(UI.Util)
local State = require(UI.State)
local Notify = require(UI.Notify)

local M = { title = "CARD MARKET", color = Theme.Purple, size = Vector2.new(920, 620) }

local market -- last GetMarket result
local content_, w_
local timerLabel

local function err(r)
	if r and not r.ok and r.err then
		Notify.toast(r.err, "Red")
	end
end

local function fetch()
	local r = Net.request("GetMarket")
	if r.ok then
		market = r
		if content_ and w_ and w_.frame.Visible then
			Util.clear(content_)
			M.build(content_, w_)
		end
	end
end

function M.onOpen()
	task.spawn(fetch)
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

function M.build(content, w)
	content_, w_ = content, w
	local data = State.data
	timerLabel = Util.text(content, { Text = "Restock in --:--", TextColor3 = Theme.White, Size = UDim2.fromOffset(300, 30), TextXAlignment = Enum.TextXAlignment.Left })
	if not market then
		Util.text(content, { Text = "Loading...", Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 0, 40) })
		return
	end

	local grid = Util.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 1, -110), Parent = content })
	Util.new("UIGridLayout", { CellSize = UDim2.new(0.32, 0, 0.48, 0), CellPadding = UDim2.new(0.015, 0, 0.03, 0), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
	for _, o in market.offers do
		local pack = GameData.Packs[o.packId]
		local card = Util.panel(grid, { LayoutOrder = o.index }, pack.color)
		Util.text(card, { Text = pack.name, TextColor3 = pack.color, Size = UDim2.new(1, -16, 0, 30), Position = UDim2.fromOffset(8, 6) })
		Util.text(card, { Text = "Stock: x" .. o.remaining, TextColor3 = o.remaining > 0 and Theme.White or Theme.Red, Size = UDim2.new(0.5, -8, 0, 22), Position = UDim2.fromOffset(8, 40), TextXAlignment = Enum.TextXAlignment.Left })
		if o.discount > 0 then
			local tag = Util.new("Frame", { BackgroundColor3 = Theme.Red, Size = UDim2.fromOffset(80, 26), Position = UDim2.new(1, -88, 0, 38), Parent = card })
			Util.corner(tag, 8)
			Util.text(tag, { Text = "-" .. math.floor(o.discount * 100) .. "%", Size = UDim2.fromScale(1, 1) })
		end
		Util.text(card, { Text = Format.cash(o.price), TextColor3 = Theme.Green, Size = UDim2.new(1, -16, 0, 30), Position = UDim2.fromOffset(8, 68) })
		local row = Util.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -16, 0, 40), Position = UDim2.new(0, 8, 1, -48), Parent = card })
		Util.list(row, Enum.FillDirection.Horizontal, 6)
		Util.button(row, { LayoutOrder = 1, Text = "Buy", Color = Theme.Green, Size = UDim2.new(0.38, 0, 1, 0) }, function()
			local r = Net.request("MarketBuy", o.index)
			err(r)
			fetch()
		end)
		Util.button(row, { LayoutOrder = 2, Text = "Odds", Color = Theme.PanelLight, Size = UDim2.new(0.28, 0, 1, 0) }, function()
			M.showOdds(o.packId)
		end)
		if not data.paidRandomRestricted then
			Util.button(row, { LayoutOrder = 3, Text = "R$" .. Monetization.ProductById.InstantMarketPack.price, Color = Theme.Purple, Size = UDim2.new(0.3, 0, 1, 0) }, function()
				-- odds are shown first, as required for paid random items
				M.showOdds(o.packId, function()
					err(Net.request("BuyProduct", { id = "InstantMarketPack", arg = o.index }))
				end)
			end)
		end
	end

	local footer = Util.new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 0, 1, -58), Size = UDim2.new(1, 0, 0, 54), Parent = content })
	Util.list(footer, Enum.FillDirection.Horizontal, 10)
	Util.button(footer, { LayoutOrder = 1, Text = "Buy All", Color = Theme.Green, Size = UDim2.fromOffset(190, 52) }, function()
		err(Net.request("MarketBuyAll"))
		fetch()
	end)
	local autoOn = data.toggles.autoBuy
	Util.button(footer, { LayoutOrder = 2, Text = "Auto-Buy: " .. (autoOn and "ON" or "OFF"), Color = autoOn and Theme.Cyan or Theme.PanelLight, Size = UDim2.fromOffset(220, 52) }, function()
		M.toggle("autoBuy")
	end)
	Util.button(footer, { LayoutOrder = 3, Text = "Restock Now  R$" .. Monetization.ProductById.RestockMarket.price, Color = Theme.Purple, Size = UDim2.fromOffset(280, 52) }, function()
		err(Net.request("BuyProduct", { id = "RestockMarket" }))
	end)
end

M.showOdds = function() end -- set by Main
M.toggle = function() end -- set by Main

return M
