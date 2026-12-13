--!nonstrict
-- Player data: load/save with a simple session lock, autosave, and state replication.
-- Keys follow the "User_<UserId>" pattern (with userIds metadata) so RTBF deletion can be automated.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameData = require(Shared.GameData)
local Upgrades = require(Shared.Upgrades)
local Net = require(Shared.Net)

local DataService = {}

local STORE_NAME = "PlayerData_v1"
local AUTOSAVE_INTERVAL = 60
local LOCK_EXPIRY = 600
local LOAD_ATTEMPTS = 5

local store
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("[DataService] DataStore unavailable (enable Studio API access to save in Studio): " .. tostring(result))
	end
end

local sessions = {} -- [player] = session
local loadedCallbacks = {}
local removingCallbacks = {}

local function defaultData()
	local upgrades = {}
	for _, u in Upgrades.List do
		upgrades[u.id] = 0
	end
	return {
		version = 1,
		cash = GameData.StartingCash,
		totalEarned = 0,
		cards = {}, -- [carId] = { level, exp, best, mutations = { [mutationId] = true }, count }
		packs = { Rustline = 1 }, -- [packId] = count
		potions = GameData.StartingPotions,
		upgrades = upgrades,
		achievements = {}, -- [id] = true (claimed)
		stats = { packsOpened = 0, mutGold = 0, mutDiamond = 0, mutVoid = 0, dungeonBest = 0, dungeonRuns = 0 },
		deck = {},
		favorite = nil,
		bestMode = "Cash",
		toggles = { autoOpen = false, autoPlace = false, autoBuy = false },
		autoBuyMinBrand = 1,
		titles = {},
		title = nil,
		floor = {}, -- [tostring(slot)] = { pack, readyAt, potions }
		market = { id = 0, bought = {} },
		uncollected = 0, -- income waiting on the collect pad
		lastFreeReward = 0, -- os.time() of the last free reward claim
		purchases = {}, -- [receiptId] = true
		purchaseOrder = {},
	}
end

local function reconcile(data, template)
	for k, v in template do
		if data[k] == nil then
			data[k] = typeof(v) == "table" and table.clone(v) or v
		elseif typeof(v) == "table" and typeof(data[k]) == "table" and next(v) ~= nil then
			reconcile(data[k], v)
		end
	end
	return data
end

local function keyFor(player)
	return "User_" .. player.UserId
end

local function load(player)
	if not store then
		return defaultData(), false
	end
	local key = keyFor(player)
	for attempt = 1, LOAD_ATTEMPTS do
		local locked = false
		local ok, result = pcall(function()
			return store:UpdateAsync(key, function(old)
				if old and old.__lock and old.__lock.jobId ~= game.JobId
					and os.time() - (old.__lock.time or 0) < LOCK_EXPIRY and attempt < LOAD_ATTEMPTS then
					locked = true
					return nil -- cancel, another server still owns this session
				end
				old = old or defaultData()
				old.__lock = { jobId = game.JobId, time = os.time() }
				return old, { player.UserId }
			end)
		end)
		if ok and not locked and result then
			result.__lock = nil
			return reconcile(result, defaultData()), true
		end
		if not ok then
			warn("[DataService] load attempt " .. attempt .. " failed: " .. tostring(result))
		end
		if not player.Parent then
			return nil, false
		end
		task.wait(attempt * 2)
	end
	return nil, false
end

local function save(session, release)
	if not store or not session.canSave then
		return true
	end
	local data = session.data
	local ok, err = pcall(function()
		store:UpdateAsync(keyFor(session.player), function(old)
			if old and old.__lock and old.__lock.jobId ~= game.JobId then
				return nil -- someone else took the session; don't overwrite
			end
			local copy = table.clone(data)
			copy.__lock = (not release) and { jobId = game.JobId, time = os.time() } or nil
			return copy, { session.player.UserId }
		end)
	end)
	if not ok then
		warn("[DataService] save failed for " .. session.player.Name .. ": " .. tostring(err))
	end
	return ok
end

-- Public API -------------------------------------------------------------

function DataService.getSession(player)
	return sessions[player]
end

function DataService.get(player)
	local s = sessions[player]
	return s and s.data
end

function DataService.all()
	return sessions
end

function DataService.markDirty(player)
	local s = sessions[player]
	if s then
		s.dirty = true
	end
end

function DataService.onLoaded(fn)
	table.insert(loadedCallbacks, fn)
	for _, s in sessions do
		task.spawn(fn, s.player, s)
	end
end

function DataService.onRemoving(fn)
	table.insert(removingCallbacks, fn)
end

function DataService.save(player)
	local s = sessions[player]
	if s then
		return save(s, false)
	end
end

-- Snapshot sent to the owning client (no receipts).
function DataService.snapshot(session)
	local d = session.data
	return {
		cash = d.cash,
		cards = d.cards,
		packs = d.packs,
		potions = d.potions,
		upgrades = d.upgrades,
		achievements = d.achievements,
		stats = d.stats,
		deck = d.deck,
		favorite = d.favorite,
		bestMode = d.bestMode,
		toggles = d.toggles,
		autoBuyMinBrand = d.autoBuyMinBrand,
		titles = d.titles,
		title = d.title,
		floor = d.floor,
		market = d.market,
		passes = session.passes,
		paidRandomRestricted = session.paidRandomRestricted,
		baseIndex = session.baseIndex,
		heldPack = session.heldPack,
		uncollected = d.uncollected,
		nextFreeReward = (d.lastFreeReward or 0) + 15 * 60,
	}
end

local function onPlayerAdded(player)
	local data, canSave = load(player)
	if not player.Parent then
		return
	end
	if not data then
		player:Kick("Could not load your data. Please rejoin in a moment.")
		return
	end
	local session = {
		player = player,
		data = data,
		canSave = canSave,
		passes = {},
		paidRandomRestricted = true,
		dirty = true,
		joinedAt = os.clock(),
	}
	sessions[player] = session
	player:SetAttribute("DataLoaded", true)
	for _, fn in loadedCallbacks do
		task.spawn(fn, player, session)
	end
end

local function onPlayerRemoving(player)
	local s = sessions[player]
	if not s then
		return
	end
	for _, fn in removingCallbacks do
		pcall(fn, player, s)
	end
	save(s, true)
	sessions[player] = nil
end

function DataService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, p in Players:GetPlayers() do
		task.spawn(onPlayerAdded, p)
	end

	game:BindToClose(function()
		local pending = 0
		for _, s in sessions do
			pending += 1
			task.spawn(function()
				save(s, true)
				pending -= 1
			end)
		end
		local t = os.clock()
		while pending > 0 and os.clock() - t < 25 do
			task.wait(0.2)
		end
	end)

	-- Autosave
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_INTERVAL)
			for _, s in sessions do
				task.spawn(save, s, false)
			end
		end
	end)

	-- Replicate dirty state (throttled)
	task.spawn(function()
		while true do
			task.wait(0.2)
			for player, s in sessions do
				if s.dirty then
					s.dirty = false
					Net.push(player, "State", DataService.snapshot(s))
				end
			end
		end
	end)

	Net.handle("GetState", function(player)
		local s = sessions[player]
		if not s then
			return { ok = false, err = "loading" }
		end
		return { ok = true, state = DataService.snapshot(s) }
	end)
end

DataService.newId = function()
	return HttpService:GenerateGUID(false)
end
DataService.isStudio = RunService:IsStudio()

return DataService
