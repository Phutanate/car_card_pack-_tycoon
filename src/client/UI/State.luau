--!nonstrict
-- Client-side mirror of the player's state (read-only; the server is authoritative).

local State = {
	data = nil,
	cash = 0,
	income = 0,
	version = 0,
}

local listeners = {}
local cashListeners = {}

function State.onChange(fn)
	table.insert(listeners, fn)
	if State.data then
		task.spawn(fn, State.data)
	end
end

function State.onCash(fn)
	table.insert(cashListeners, fn)
end

function State.set(data)
	State.data = data
	State.cash = data.cash
	State.uncollected = data.uncollected or 0
	State.version += 1
	for _, fn in listeners do
		task.spawn(fn, data)
	end
	for _, fn in cashListeners do
		task.spawn(fn, State.cash, State.income)
	end
end

function State.setCash(cash, income, uncollected)
	State.cash = cash
	State.income = income
	State.uncollected = uncollected or 0
	if State.data then
		State.data.cash = cash
	end
	for _, fn in cashListeners do
		task.spawn(fn, cash, income)
	end
end

return State
