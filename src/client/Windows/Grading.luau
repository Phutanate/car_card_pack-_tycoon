--!nonstrict
-- Card Grading station: pay cash to re-roll a card's mutation grade. It only ever goes up.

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

local M = { title = "CARD GRADING", color = Theme.Purple, size = Vector2.new(900, 600) }

function M.build(content)
	local data = State.data
	local _, mutationOdds = Formulas.packOdds(GameData.Brands[1].id, data)
	local odds = {}
	for _, m in mutationOdds do
		table.insert(odds, string.format("%s %.1f%%", m.id, m.chance * 100))
	end
	Util.text(content, {
		Text = "Re-roll a card's grade. Odds: " .. table.concat(odds, " · ") .. "  (never goes down)",
		TextColor3 = Theme.Grey,
		Size = UDim2.new(1, 0, 0, 26),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local scroll = Util.scroll(content, { Name = "GradeScroll", Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 1, -34) })
	Util.new("UIGridLayout", { CellSize = UDim2.fromOffset(150, 262), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })

	local list = {}
	for carId, card in data.cards do
		table.insert(list, { id = carId, card = card, income = Formulas.cardIncome(carId, card, data, data.passes) })
	end
	table.sort(list, function(a, b)
		return a.income > b.income
	end)
	if #list == 0 then
		Util.text(scroll, { Text = "Open some packs first!", Size = UDim2.fromOffset(400, 40) })
	end
	for i, e in list do
		local cell = Util.new("Frame", { BackgroundTransparency = 1, LayoutOrder = i, Parent = scroll })
		CardRenderer.create({ carId = e.id, card = e.card, income = e.income, size = UDim2.fromOffset(150, 208) }).Parent = cell
		local maxed = e.card.best == "Void"
		local cost = Formulas.gradeCost(e.id, e.card)
		Util.button(cell, {
			Text = maxed and "MAX GRADE" or ("Grade " .. Format.cash(cost)),
			Color = maxed and Theme.PanelLight or (State.cash >= cost and Theme.Purple or Color3.fromRGB(70, 30, 110)),
			Size = UDim2.fromOffset(150, 46),
			Position = UDim2.fromOffset(0, 214),
		}, function()
			if maxed then
				return
			end
			local r = Net.request("GradeCard", e.id)
			if not r.ok then
				Notify.toast(r.err or "Failed", "Red")
			elseif r.upgraded then
				Notify.banner("⭐ " .. GameData.CarById[e.id].name .. " graded up to " .. string.upper(r.rolled) .. "!", GameData.MutationById[r.rolled].color)
			else
				Notify.toast("Rolled " .. r.rolled .. " — grade stays " .. r.best, "White")
			end
		end)
	end
end

return M
