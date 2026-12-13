--!nonstrict
-- Car Index: every brand, silhouettes for cars you don't own, and a mutation checklist per car.

local Shared = game:GetService("ReplicatedStorage").Shared
local GameData = require(Shared.GameData)
local Formulas = require(Shared.Formulas)
local Theme = require(Shared.Theme)
local CardRenderer = require(Shared.CardRenderer)

local UI = script.Parent.Parent.UI
local Util = require(UI.Util)
local State = require(UI.State)

local M = { title = "CAR INDEX", color = Theme.Red, size = Vector2.new(900, 620) }

local content_, w_
local function rebuild()
	Util.clear(content_)
	M.build(content_, w_)
end

function M.build(content, w)
	content_, w_ = content, w
	local data = State.data
	local selected = w.state.brand or GameData.Brands[1].id

	local side = Util.scroll(content, { Name = "BrandScroll", Size = UDim2.new(0, 210, 1, 0) })
	Util.list(side, Enum.FillDirection.Vertical, 6)
	for i, brand in GameData.Brands do
		local owned = Formulas.brandOwnedCount(data.cards, brand.id)
		Util.button(side, {
			LayoutOrder = i,
			Text = string.format("%s  %d/9%s", brand.id, owned, owned >= 9 and " ✓" or ""),
			Color = selected == brand.id and brand.color or Theme.PanelLight,
			Size = UDim2.new(1, -10, 0, 42),
		}, function()
			w.state.brand = brand.id
			rebuild()
		end)
	end

	local brand = GameData.BrandById[selected]
	local main = Util.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(222, 0), Size = UDim2.new(1, -222, 1, 0), Parent = content })
	Util.text(main, {
		Text = string.format("%s  —  %d/9  •  Total %d/%d", string.upper(brand.id), Formulas.brandOwnedCount(data.cards, brand.id), Formulas.uniqueCars(data.cards), GameData.TotalCars),
		TextColor3 = brand.color,
		Size = UDim2.new(1, 0, 0, 34),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local complete = Formulas.brandOwnedCount(data.cards, brand.id) >= 9
	Util.text(main, {
		Text = complete and string.format("✓ Set complete: x%.1f $/s and %s packs hatch %d%% faster", 1 + Formulas.BrandSetBonusPerSet, brand.id, Formulas.SetHatchReduction * 100)
			or string.format("Collect all 9 to unlock: x%.1f $/s and %d%% faster %s packs (permanent)", 1 + Formulas.BrandSetBonusPerSet, Formulas.SetHatchReduction * 100, brand.id),
		TextColor3 = complete and Theme.Green or Theme.Gold,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 26),
	})
	local scroll = Util.scroll(main, { Name = "IndexScroll", Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 1, -72) })
	Util.new("UIGridLayout", { CellSize = UDim2.fromOffset(150, 236), CellPadding = UDim2.fromOffset(12, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
	for _, car in brand.cars do
		local card = data.cards[car.id]
		local cell = Util.new("Frame", { BackgroundTransparency = 1, LayoutOrder = car.slot, Parent = scroll })
		CardRenderer.create({ carId = car.id, card = card, locked = card == nil, compact = card == nil, size = UDim2.fromOffset(150, 208) }).Parent = cell
		-- mutation checklist
		local row = Util.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 212), Size = UDim2.fromOffset(150, 22), Parent = cell })
		Util.list(row, Enum.FillDirection.Horizontal, 4, Enum.HorizontalAlignment.Center)
		for i, m in GameData.Mutations do
			local has = card and card.mutations[m.id]
			local dot = Util.new("TextLabel", {
				LayoutOrder = i,
				Size = UDim2.fromOffset(34, 20),
				BackgroundColor3 = has and m.color or Color3.fromRGB(30, 30, 40),
				Text = string.sub(m.id, 1, 1),
				Font = Theme.Font,
				TextScaled = true,
				TextColor3 = has and Theme.Black or Theme.Grey,
				Parent = row,
			})
			Util.corner(dot, 6)
		end
	end
end

return M
