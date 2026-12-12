--!nonstrict
-- Permanent upgrades: buy with cash (green) or Robux (purple).

local Shared = game:GetService("ReplicatedStorage").Shared
local Upgrades = require(Shared.Upgrades)
local Format = require(Shared.Format)
local Theme = require(Shared.Theme)
local Monetization = require(Shared.Monetization)
local Net = require(Shared.Net)

local UI = script.Parent.Parent.UI
local Util = require(UI.Util)
local State = require(UI.State)
local Notify = require(UI.Notify)

local M = { title = "UPGRADES", color = Theme.Green, size = Vector2.new(860, 600) }

function M.build(content)
	local data = State.data
	local scroll = Util.scroll(content, { Name = "UpgScroll", Size = UDim2.fromScale(1, 1) })
	Util.list(scroll, Enum.FillDirection.Vertical, 8)
	for i, u in Upgrades.List do
		local level = data.upgrades[u.id] or 0
		local maxed = level >= u.maxLevel
		local cost = Upgrades.cost(u.id, level)
		local row = Util.panel(scroll, { LayoutOrder = i, Size = UDim2.new(1, -10, 0, 76) }, Theme.PanelLight)
		Util.text(row, { Text = string.format("%s  Lv.%d/%d", u.name, level, u.maxLevel), TextColor3 = Theme.Green, Size = UDim2.new(0.55, 0, 0, 28), Position = UDim2.fromOffset(12, 4), TextXAlignment = Enum.TextXAlignment.Left })
		Util.text(row, { Text = u.desc, TextColor3 = Theme.Grey, Size = UDim2.new(0.55, 0, 0, 18), Position = UDim2.fromOffset(12, 32), TextXAlignment = Enum.TextXAlignment.Left })
		Util.text(row, {
			Text = u.format(u.effect(level)) .. (maxed and "" or ("  →  " .. u.format(u.effect(level + 1)))),
			TextColor3 = Theme.Cyan,
			Size = UDim2.new(0.55, 0, 0, 20),
			Position = UDim2.fromOffset(12, 52),
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		Util.button(row, {
			Text = maxed and "MAX" or Format.cash(cost),
			Color = maxed and Theme.PanelLight or (State.cash >= cost and Theme.Green or Color3.fromRGB(40, 90, 55)),
			Size = UDim2.fromOffset(160, 50),
			Position = UDim2.new(1, -300, 0, 13),
		}, function()
			if not maxed then
				local r = Net.request("BuyUpgrade", u.id)
				if not r.ok and r.err then
					Notify.toast(r.err, "Red")
				end
			end
		end)
		if not maxed then
			Util.button(row, {
				Text = "R$ " .. Monetization.ProductById.UpgradeLevel.price,
				Color = Theme.Purple,
				Size = UDim2.fromOffset(120, 50),
				Position = UDim2.new(1, -132, 0, 13),
			}, function()
				local r = Net.request("BuyProduct", { id = "UpgradeLevel", arg = u.id })
				if not r.ok and r.err then
					Notify.toast(r.err, "Red")
				end
			end)
		end
	end
end

return M
