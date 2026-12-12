--!nonstrict
-- Achievements: 4 categories, progress bars, Claim buttons.

local Shared = game:GetService("ReplicatedStorage").Shared
local Achievements = require(Shared.Achievements)
local Formulas = require(Shared.Formulas)
local Format = require(Shared.Format)
local Theme = require(Shared.Theme)
local Net = require(Shared.Net)

local UI = script.Parent.Parent.UI
local Util = require(UI.Util)
local State = require(UI.State)
local Notify = require(UI.Notify)

local M = { title = "ACHIEVEMENTS", color = Theme.Gold, size = Vector2.new(860, 600) }

local BONUS_NAMES = { Luck = "Luck", HatchTime = "Hatch Time", Mutation = "Mutation", CashMulti = "Cash" }

local function rewardText(r)
	local parts = {}
	for k, v in r.bonus or {} do
		table.insert(parts, string.format("%s%d%% %s", k == "HatchTime" and "-" or "+", math.floor(v * 100 + 0.5), BONUS_NAMES[k]))
	end
	for packId, n in r.packs or {} do
		table.insert(parts, n .. "x " .. packId .. " Pack")
	end
	if r.potions then
		table.insert(parts, r.potions .. " Potions")
	end
	if r.title then
		table.insert(parts, "Title: " .. r.title)
	end
	return table.concat(parts, " • ")
end

function M.build(content)
	local data = State.data
	local scroll = Util.scroll(content, { Name = "AchScroll", Size = UDim2.fromScale(1, 1) })
	Util.list(scroll, Enum.FillDirection.Vertical, 6)
	local order = 0
	for _, cat in Achievements.Categories do
		order += 1
		Util.text(scroll, { LayoutOrder = order, Text = cat.name, TextColor3 = Theme.Gold, Size = UDim2.new(1, -10, 0, 34), TextXAlignment = Enum.TextXAlignment.Left })
		for _, a in Achievements.List do
			if a.category == cat.id then
				order += 1
				local progress = Formulas.achievementStat(data, a.stat)
				local claimed = data.achievements[a.id]
				local done = progress >= a.goal
				local row = Util.panel(scroll, { LayoutOrder = order, Size = UDim2.new(1, -10, 0, 70) }, claimed and Theme.Grey or done and Theme.Red or Theme.PanelLight)
				Util.text(row, { Text = a.name, Size = UDim2.new(0.6, 0, 0, 26), Position = UDim2.fromOffset(12, 4), TextXAlignment = Enum.TextXAlignment.Left })
				Util.text(row, { Text = rewardText(a.reward), TextColor3 = Theme.Cyan, Size = UDim2.new(0.6, 0, 0, 18), Position = UDim2.fromOffset(12, 30), TextXAlignment = Enum.TextXAlignment.Left })
				local bar = Util.bar(row, { Size = UDim2.new(0.6, 0, 0, 10), Position = UDim2.fromOffset(12, 54) }, Theme.Gold, progress / a.goal)
				Util.text(row, { Text = Format.number(math.min(progress, a.goal)) .. "/" .. Format.number(a.goal), Size = UDim2.fromOffset(120, 18), Position = UDim2.new(0.6, 20, 0, 48), TextXAlignment = Enum.TextXAlignment.Left })
				local _ = bar
				Util.button(row, {
					Text = claimed and "Claimed" or done and "Claim!" or "Locked",
					Color = claimed and Theme.PanelLight or done and Theme.Green or Theme.PanelLight,
					Size = UDim2.fromOffset(130, 46),
					Position = UDim2.new(1, -142, 0, 12),
					Active = done and not claimed,
				}, function()
					if done and not claimed then
						local r = Net.request("ClaimAchievement", a.id)
						if r.ok then
							Notify.toast("Reward claimed: " .. rewardText(a.reward), "Gold")
						elseif r.err then
							Notify.toast(r.err, "Red")
						end
					end
				end)
			end
		end
	end
end

return M
