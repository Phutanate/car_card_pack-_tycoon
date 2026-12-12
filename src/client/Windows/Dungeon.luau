--!nonstrict
-- 10-Card Speed Dungeon: build a deck of up to 10 cars, race bot stages that keep getting faster.

local TweenService = game:GetService("TweenService")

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

local M = { title = "SPEED DUNGEON", color = Theme.Red, size = Vector2.new(940, 640) }

local content_, w_
local cooldownUntil = 0

local function rebuild()
	if content_ and w_.frame.Visible then
		Util.clear(content_)
		M.build(content_, w_)
	end
end

function M.build(content, w)
	content_, w_ = content, w
	local data = State.data
	local power = Formulas.deckSpeed(data)
	local best = data.stats.dungeonBest or 0

	Util.text(content, {
		Text = string.format("Deck Speed ⚡%s   •   Best Stage %d   •   Next bot (stage %d): ⚡%s", Format.number(power), best, best + 1, Format.number(Formulas.botSpeed(best + 1))),
		Size = UDim2.new(1, 0, 0, 30),
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	-- deck row
	local deckRow = Util.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 0, 130), Parent = content })
	Util.list(deckRow, Enum.FillDirection.Horizontal, 6)
	for i = 1, GameData.DeckSize do
		local carId = data.deck[i]
		local slot = Util.new("Frame", { LayoutOrder = i, BackgroundColor3 = Theme.PanelLight, BackgroundTransparency = carId and 1 or 0.3, Size = UDim2.fromOffset(86, 124), Parent = deckRow })
		Util.corner(slot, 8)
		if carId and data.cards[carId] then
			CardRenderer.create({ carId = carId, card = data.cards[carId], compact = true, size = UDim2.fromScale(1, 1) }).Parent = slot
			Util.text(slot, { Text = "⚡" .. Format.number(Formulas.cardSpeed(carId, data.cards[carId])), Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 1, -18), ZIndex = 10 })
		else
			Util.text(slot, { Text = "+", TextColor3 = Theme.Grey, Size = UDim2.fromScale(1, 0.5), Position = UDim2.fromScale(0, 0.25) })
		end
	end

	local buttons = Util.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 176), Size = UDim2.new(1, 0, 0, 52), Parent = content })
	Util.list(buttons, Enum.FillDirection.Horizontal, 10)
	Util.button(buttons, { LayoutOrder = 1, Text = "Auto Select Best 10", Color = Theme.Cyan, Size = UDim2.fromOffset(260, 50) }, function()
		Net.request("AutoDeck")
	end)
	local left = cooldownUntil - os.clock()
	M.startButton = Util.button(buttons, {
		LayoutOrder = 2,
		Text = left > 0 and ("Cooldown " .. math.ceil(left) .. "s") or "START RACE!",
		Color = left > 0 and Theme.PanelLight or Theme.Red,
		Size = UDim2.fromOffset(260, 50),
	}, function()
		local r = Net.request("RunDungeon")
		if not r.ok then
			if r.err then
				Notify.toast(r.err, "Red")
			end
			return
		end
		cooldownUntil = os.clock() + (r.cooldown or 45)
		w.state.lastRun = r
		w.state.animate = true
		w.state.animUntil = os.clock() + 2.5
		rebuild()
	end)

	-- results
	local run = w.state.lastRun
	if run then
		local summary = string.format("Cleared %d stage%s%s   •   +%s   •   +%d potions", run.reached, run.reached == 1 and "" or "s", run.newBest and "  (NEW BEST!)" or "", Format.cash(run.cash), run.potions)
		Util.text(content, { Text = summary, TextColor3 = run.newBest and Theme.Gold or Theme.Green, Position = UDim2.fromOffset(0, 236), Size = UDim2.new(1, 0, 0, 30), TextXAlignment = Enum.TextXAlignment.Left })
		local scroll = Util.scroll(content, { Name = "RaceScroll", Position = UDim2.fromOffset(0, 272), Size = UDim2.new(1, 0, 1, -272) })
		Util.list(scroll, Enum.FillDirection.Vertical, 4)
		local animate = w.state.animate
		w.state.animate = false
		local shown = math.max(1, #run.stages - 12)
		for i = shown, #run.stages do
			local s = run.stages[i]
			local row = Util.new("Frame", { BackgroundTransparency = 1, LayoutOrder = i, Size = UDim2.new(1, -10, 0, 34), Parent = scroll })
			Util.text(row, { Text = "Stage " .. s.stage, TextColor3 = s.win and Theme.Green or Theme.Red, Size = UDim2.fromOffset(110, 30), TextXAlignment = Enum.TextXAlignment.Left })
			local maxV = math.max(s.player, s.bot)
			local _, mine = Util.bar(row, { Size = UDim2.new(1, -260, 0, 12), Position = UDim2.fromOffset(120, 2) }, Theme.Cyan, animate and 0 or s.player / maxV)
			local _, bot = Util.bar(row, { Size = UDim2.new(1, -260, 0, 12), Position = UDim2.fromOffset(120, 18) }, Theme.Red, animate and 0 or s.bot / maxV)
			Util.text(row, { Text = (s.win and "WIN " or "LOSE ") .. Format.number(s.player) .. " vs " .. Format.number(s.bot), TextColor3 = s.win and Theme.Green or Theme.Red, Size = UDim2.fromOffset(130, 30), Position = UDim2.new(1, -130, 0, 0) })
			if animate then
				local delay = (i - shown) * 0.12
				task.delay(delay, function()
					TweenService:Create(mine, TweenInfo.new(0.5), { Size = UDim2.fromScale(s.player / maxV, 1) }):Play()
					TweenService:Create(bot, TweenInfo.new(0.5), { Size = UDim2.fromScale(s.bot / maxV, 1) }):Play()
				end)
			end
		end
	else
		Util.text(content, { Text = "Race your 10 fastest cars against bots. Each cleared stage pays cash (scales with your $/s) and every 5 new stages gives a Hatch Potion.", TextColor3 = Theme.Grey, TextWrapped = true, Position = UDim2.fromOffset(0, 246), Size = UDim2.new(1, 0, 0, 60) })
	end
end

-- state changes rebuild the window, except while the race animation is playing
function M.refresh(content, w)
	if os.clock() < (w.state.animUntil or 0) then
		return
	end
	Util.clear(content)
	M.build(content, w)
end

-- refresh the cooldown label on the start button
task.spawn(function()
	while true do
		task.wait(0.5)
		local b = M.startButton
		if b and b.Parent then
			local left = cooldownUntil - os.clock()
			b.Text = left > 0 and ("Cooldown " .. math.ceil(left) .. "s") or "START RACE!"
			b.BackgroundColor3 = left > 0 and Theme.PanelLight or Theme.Red
		end
	end
end)

return M
