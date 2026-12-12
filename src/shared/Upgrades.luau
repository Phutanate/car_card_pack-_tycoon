--!nonstrict
-- Permanent upgrades (cash or Robux). `effect(level)` returns the bonus at that level.

local Upgrades = {}

Upgrades.List = {
	{
		id = "Luck",
		name = "Luck",
		desc = "Higher chance of rare cars",
		maxLevel = 25,
		baseCost = 500,
		growth = 2.2,
		effect = function(l)
			return l * 0.08
		end,
		format = function(v)
			return string.format("+%d%% rare odds", math.floor(v * 100 + 0.5))
		end,
	},
	{
		id = "HatchTime",
		name = "Hatch Time",
		desc = "Packs on the floor hatch faster",
		maxLevel = 20,
		baseCost = 400,
		growth = 2.1,
		effect = function(l)
			return l * 0.03
		end,
		format = function(v)
			return string.format("-%d%% hatch time", math.floor(v * 100 + 0.5))
		end,
	},
	{
		id = "Mutation",
		name = "Mutation Chance",
		desc = "More Gold / Diamond / Void cards",
		maxLevel = 25,
		baseCost = 800,
		growth = 2.25,
		effect = function(l)
			return l * 0.1
		end,
		format = function(v)
			return string.format("+%d%% mutation odds", math.floor(v * 100 + 0.5))
		end,
	},
	{
		id = "WalkSpeed",
		name = "Walk Speed",
		desc = "Move faster around the room",
		maxLevel = 10,
		baseCost = 250,
		growth = 2,
		effect = function(l)
			return l * 2
		end,
		format = function(v)
			return string.format("+%d walk speed", v)
		end,
	},
	{
		id = "BoostCapacity",
		name = "Boost Capacity",
		desc = "Hatch Potions you can use per pack",
		maxLevel = 5,
		baseCost = 1500,
		growth = 4,
		effect = function(l)
			return 1 + l
		end,
		format = function(v)
			return string.format("%d potions / pack", v)
		end,
	},
	{
		id = "CashMulti",
		name = "Cash Multiplier",
		desc = "Permanent bonus to all $/s",
		maxLevel = 50,
		baseCost = 1000,
		growth = 1.9,
		effect = function(l)
			return l * 0.1
		end,
		format = function(v)
			return string.format("+%d%% $/s", math.floor(v * 100 + 0.5))
		end,
	},
	{
		id = "FloorSlots",
		name = "Floor Slots",
		desc = "More pack slots on your base floor",
		maxLevel = 28,
		baseCost = 300,
		growth = 1.6,
		effect = function(l)
			return 4 + l
		end,
		format = function(v)
			return string.format("%d/32 slots", v)
		end,
	},
}

Upgrades.ById = {}
for _, u in Upgrades.List do
	Upgrades.ById[u.id] = u
end

function Upgrades.cost(id, level)
	local u = Upgrades.ById[id]
	return math.floor(u.baseCost * u.growth ^ level)
end

return Upgrades
