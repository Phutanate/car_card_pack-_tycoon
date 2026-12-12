--!nonstrict
-- Robux Shop: automation gamepasses, cash multipliers and developer products.

local Shared = game:GetService("ReplicatedStorage").Shared
local Theme = require(Shared.Theme)
local Monetization = require(Shared.Monetization)
local Net = require(Shared.Net)

local UI = script.Parent.Parent.UI
local Util = require(UI.Util)
local State = require(UI.State)
local Notify = require(UI.Notify)

local M = { title = "SHOP", color = Theme.Purple, size = Vector2.new(900, 600) }

local function err(r)
	if r and not r.ok and r.err then
		Notify.toast(r.err, "Red")
	end
end

function M.build(content)
	local data = State.data
	local scroll = Util.scroll(content, { Name = "ShopScroll", Size = UDim2.fromScale(1, 1) })
	Util.list(scroll, Enum.FillDirection.Vertical, 8)
	Util.text(scroll, { LayoutOrder = 0, Text = "GAMEPASSES", TextColor3 = Theme.Purple, Size = UDim2.new(1, -10, 0, 32), TextXAlignment = Enum.TextXAlignment.Left })
	local grid = Util.new("Frame", { BackgroundTransparency = 1, LayoutOrder = 1, Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = scroll })
	Util.new("UIGridLayout", { CellSize = UDim2.new(0.24, 0, 0, 150), CellPadding = UDim2.new(0.01, 0, 0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
	for i, pass in Monetization.Passes do
		local owned = data.passes[pass.id]
		local card = Util.panel(grid, { LayoutOrder = i }, owned and Theme.Green or Theme.Purple)
		Util.text(card, { Text = pass.name, Size = UDim2.new(1, -12, 0, 30), Position = UDim2.fromOffset(6, 6) })
		Util.text(card, { Text = pass.desc, TextColor3 = Theme.Grey, Size = UDim2.new(1, -12, 0, 40), Position = UDim2.fromOffset(6, 40) })
		Util.button(card, {
			Text = owned and "OWNED" or ("R$ " .. pass.price),
			Color = owned and Theme.Green or Theme.Purple,
			Size = UDim2.new(1, -12, 0, 44),
			Position = UDim2.new(0, 6, 1, -50),
		}, function()
			if not owned then
				err(Net.request("BuyPass", pass.id))
			end
		end)
	end
	Util.text(scroll, { LayoutOrder = 2, Text = "INSTANT ITEMS", TextColor3 = Theme.Purple, Size = UDim2.new(1, -10, 0, 32), TextXAlignment = Enum.TextXAlignment.Left })
	for i, p in Monetization.Products do
		if not (p.paidRandom and data.paidRandomRestricted) then
			local row = Util.panel(scroll, { LayoutOrder = 2 + i, Size = UDim2.new(1, -10, 0, 60) }, Theme.PanelLight)
			Util.text(row, { Text = p.name, Size = UDim2.new(0.6, 0, 0, 28), Position = UDim2.fromOffset(12, 4), TextXAlignment = Enum.TextXAlignment.Left })
			Util.text(row, { Text = p.desc .. (p.id == "InstantMarketPack" and " (buy from the Market window to see odds)" or p.id == "UpgradeLevel" and " (buy from the Upgrades window)" or ""), TextColor3 = Theme.Grey, Size = UDim2.new(0.7, 0, 0, 20), Position = UDim2.fromOffset(12, 34), TextXAlignment = Enum.TextXAlignment.Left })
			if p.id == "RestockMarket" then
				Util.button(row, { Text = "R$ " .. p.price, Color = Theme.Purple, Size = UDim2.fromOffset(140, 46), Position = UDim2.new(1, -150, 0, 7) }, function()
					err(Net.request("BuyProduct", { id = p.id }))
				end)
			end
		end
	end
end

return M
