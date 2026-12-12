--!nonstrict
-- Achievements in 4 categories. `stat` is read from the player's stats table (see Formulas.achievementStat).
-- Rewards: permanent compounding bonus, free pack(s), potions and/or an overhead title.

local Achievements = {}

Achievements.Categories = {
	{ id = "Opener", name = "Pack Opener" },
	{ id = "Collector", name = "Brand Collector" },
	{ id = "Mutator", name = "Upgrade & Mutation Master" },
	{ id = "Racer", name = "Dungeon Speed King" },
}

local list = {}
local function add(a)
	table.insert(list, a)
end

for i, goal in { 10, 100, 1000, 10000, 100000 } do
	add({
		id = "Open_" .. goal,
		category = "Opener",
		name = "Open " .. goal .. " packs",
		stat = "packsOpened",
		goal = goal,
		reward = { bonus = { Luck = 0.03 * i }, packs = { Rustline = i }, title = i == 5 and "Pack Maniac" or nil },
	})
end
for i, goal in { 9, 30, 60, 90 } do
	add({
		id = "Unique_" .. goal,
		category = "Collector",
		name = "Collect " .. goal .. " unique cars",
		stat = "uniqueCars",
		goal = goal,
		reward = { bonus = { CashMulti = 0.05 * i }, potions = 2 * i, title = i == 4 and "Grand Collector" or nil },
	})
end
for i, goal in { 1, 5, 10 } do
	add({
		id = "Sets_" .. goal,
		category = "Collector",
		name = "Complete " .. goal .. " brand set" .. (goal > 1 and "s" or ""),
		stat = "completedBrands",
		goal = goal,
		reward = { bonus = { CashMulti = 0.1 * i }, title = i == 3 and "Brand Tycoon" or nil },
	})
end
for i, goal in { 10, 50, 120 } do
	add({
		id = "Upg_" .. goal,
		category = "Mutator",
		name = "Reach " .. goal .. " total upgrade levels",
		stat = "upgradeLevels",
		goal = goal,
		reward = { bonus = { HatchTime = 0.03 * i }, potions = 3 * i },
	})
end
for i, mut in { "Gold", "Diamond", "Void" } do
	add({
		id = "Mut_" .. mut,
		category = "Mutator",
		name = "Get a " .. mut .. " card",
		stat = "mut" .. mut,
		goal = 1,
		reward = { bonus = { Mutation = 0.1 * i }, title = mut == "Void" and "Void Walker" or nil },
	})
end
for i, goal in { 5, 15, 30, 50, 80 } do
	add({
		id = "Dungeon_" .. goal,
		category = "Racer",
		name = "Clear dungeon stage " .. goal,
		stat = "dungeonBest",
		goal = goal,
		reward = { bonus = { CashMulti = 0.05 * i }, potions = 2 * i, title = i == 5 and "Speed Demon" or nil },
	})
end

Achievements.List = list
Achievements.ById = {}
for _, a in list do
	Achievements.ById[a.id] = a
end

return Achievements
