--!nonstrict
-- Drop Rates window: exact % for every car and every mutation in a pack (includes your Luck / Mutation bonuses).

local Shared = game:GetService("ReplicatedStorage").Shared
local GameData = require(Shared.GameData)
local Formulas = require(Shared.Formulas)
local Theme = require(Shared.Theme)

local UI = script.Parent.Parent.UI
local Util = require(UI.Util)
local State = require(UI.State)

local M = { title = "DROP RATES", color = Theme.Purple, size = Vector2.new(640, 600) }

M.packId = nil
M.onConfirm = nil

local function pct(x)
	if x < 0.001 then
		return string.format("%.3f%%", x * 100)
	end
	return string.format("%.2f%%", x * 100)
end

function M.build(content)
	local pack = GameData.Packs[M.packId]
	if not pack then
		return
	end
	local carOdds, mutationOdds = Formulas.packOdds(pack.id, State.data)
	local scroll = Util.scroll(content, { Name = "OddsScroll", Size = UDim2.new(1, 0, 1, M.onConfirm and -64 or 0) })
	Util.list(scroll, Enum.FillDirection.Vertical, 4)
	Util.text(scroll, { LayoutOrder = 0, Text = pack.name .. " — Car (layer 1)", TextColor3 = pack.color, Size = UDim2.new(1, -10, 0, 30), TextXAlignment = Enum.TextXAlignment.Left })
	for i, e in carOdds do
		local r = GameData.RarityById[e.car.rarity]
		local row = Util.new("Frame", { BackgroundTransparency = 1, LayoutOrder = i, Size = UDim2.new(1, -10, 0, 24), Parent = scroll })
		Util.text(row, { Text = string.format("#%02d %s", e.car.slot, e.car.name), Size = UDim2.new(0.55, 0, 1, 0), TextXAlignment = Enum.TextXAlignment.Left })
		Util.text(row, { Text = e.car.rarity, TextColor3 = r.color, Size = UDim2.new(0.25, 0, 1, 0), Position = UDim2.fromScale(0.55, 0) })
		Util.text(row, { Text = pct(e.chance), TextColor3 = Theme.Green, Size = UDim2.new(0.2, 0, 1, 0), Position = UDim2.fromScale(0.8, 0), TextXAlignment = Enum.TextXAlignment.Right })
	end
	Util.text(scroll, { LayoutOrder = 100, Text = "Mutation (layer 2)", TextColor3 = Theme.Purple, Size = UDim2.new(1, -10, 0, 30), TextXAlignment = Enum.TextXAlignment.Left })
	for i, e in mutationOdds do
		local m = GameData.MutationById[e.id]
		local row = Util.new("Frame", { BackgroundTransparency = 1, LayoutOrder = 100 + i, Size = UDim2.new(1, -10, 0, 24), Parent = scroll })
		Util.text(row, { Text = string.format("%s  (x%d cash)", e.id, m.cashMult), TextColor3 = m.color, Size = UDim2.new(0.7, 0, 1, 0), TextXAlignment = Enum.TextXAlignment.Left })
		Util.text(row, { Text = pct(e.chance), TextColor3 = Theme.Green, Size = UDim2.new(0.3, 0, 1, 0), Position = UDim2.fromScale(0.7, 0), TextXAlignment = Enum.TextXAlignment.Right })
	end
	if M.onConfirm then
		local confirm = M.onConfirm
		Util.button(content, { Text = "I understand the odds — Buy with Robux", Color = Theme.Purple, Size = UDim2.new(1, 0, 0, 54), Position = UDim2.new(0, 0, 1, -56) }, function()
			M.onConfirm = nil
			confirm()
		end)
	end
end

return M
