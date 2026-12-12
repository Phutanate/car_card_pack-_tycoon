--!nonstrict
-- Pack Reveal Overlay: pulled cards pop up fanned & overlapping in the middle of the screen,
-- $/s above each card, Level + EXP bar + mutation grade below, banner when a brand hits 9/9.

local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameData = require(Shared.GameData)
local Formulas = require(Shared.Formulas)
local Format = require(Shared.Format)
local Theme = require(Shared.Theme)
local CardRenderer = require(Shared.CardRenderer)

local Util = require(script.Parent.Util)
local State = require(script.Parent.State)
local Notify = require(script.Parent.Notify)

local Reveal = {}

local overlay
local MAX_SHOWN = 10

function Reveal.init(screen)
	overlay = Util.new("TextButton", {
		Name = "RevealOverlay",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.35,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		ZIndex = 40,
		Parent = screen,
	})
	overlay.Activated:Connect(function()
		overlay.Visible = false
	end)
end

local function rank(r)
	local car = GameData.CarById[r.carId]
	return GameData.RarityById[car.rarity].order * 10 + GameData.MutationById[r.mutation].order
end

function Reveal.show(payload)
	local results = payload.results
	table.sort(results, function(a, b)
		return rank(a) > rank(b)
	end)

	for _, r in results do
		if r.setCompleted then
			Notify.banner("🏆 " .. string.upper(r.setCompleted) .. " SET COMPLETE 9/9!  Brand Set Bonus unlocked!", Theme.Gold)
		end
	end

	if payload.silent then
		local best = results[1]
		local car = GameData.CarById[best.carId]
		Notify.toast(string.format("Auto-opened %d pack%s — best: %s%s", #results, #results > 1 and "s" or "", best.mutation ~= "Normal" and (best.mutation .. " ") or "", car.name), best.mutation ~= "Normal" and "Purple" or "Cyan")
		return
	end

	for _, c in overlay:GetChildren() do
		c:Destroy()
	end
	overlay.Visible = true
	local data = State.data
	local n = math.min(#results, MAX_SHOWN)
	local cardW, cardH = 200, 278
	local spread = math.min(150, 900 / math.max(n, 1))
	for i = 1, n do
		local r = results[i]
		local offset = (i - (n + 1) / 2)
		local holder = Util.new("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, offset * spread, 0.5, math.abs(offset) * 8),
			Size = UDim2.fromOffset(0, 0),
			Rotation = offset * 4,
			ZIndex = 41 + i,
			Parent = overlay,
		})
		local cardData = { level = r.level, exp = r.exp, best = r.mutation, mutations = {} }
		local income = data and Formulas.cardIncome(r.carId, cardData, data, data.passes) or 0
		local card = CardRenderer.create({ carId = r.carId, card = cardData, mutation = r.mutation, income = income, size = UDim2.fromScale(1, 1) })
		card.Parent = holder
		-- $/s on top
		Util.text(holder, { Text = Format.perSec(income), TextColor3 = Theme.Green, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.new(0, 0, 0, -34) })
		-- status under the card
		local status = r.isNew and "NEW!" or (r.leveledUp and ("LEVEL UP! Lv." .. r.level) or ("+" .. (r.expGained or 1) .. " EXP"))
		Util.text(holder, { Text = status, TextColor3 = r.isNew and Theme.Gold or Theme.Cyan, Size = UDim2.new(1, 0, 0, 26), Position = UDim2.new(0, 0, 1, 4) })
		Util.bar(holder, { Size = UDim2.new(1, 0, 0, 10), Position = UDim2.new(0, 0, 1, 32) }, Theme.Cyan, r.exp / r.expNeeded)
		Util.text(holder, { Text = string.upper(r.mutation), TextColor3 = GameData.MutationById[r.mutation].color, Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 1, 46) })
		task.delay((i - 1) * 0.08, function()
			TweenService:Create(holder, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(cardW, cardH) }):Play()
		end)
	end
	if #results > MAX_SHOWN then
		Util.text(overlay, { Text = "+" .. (#results - MAX_SHOWN) .. " more cards", Size = UDim2.fromOffset(400, 34), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 230), ZIndex = 60 })
	end
	Util.text(overlay, { Text = "Tap anywhere to continue", TextColor3 = Theme.Grey, Size = UDim2.fromOffset(400, 28), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -110), ZIndex = 60 })
end

return Reveal
