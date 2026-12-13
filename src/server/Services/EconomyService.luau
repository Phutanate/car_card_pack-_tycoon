--!nonstrict
-- Income tick (every second), leaderstats and global leaderboards (OrderedDataStore) on the Plaza boards.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")

local Shared = game:GetService("ReplicatedStorage").Shared
local Formulas = require(Shared.Formulas)
local Format = require(Shared.Format)
local Theme = require(Shared.Theme)
local Net = require(Shared.Net)

local DataService = require(script.Parent.DataService)
local MapBuilder = require(script.Parent.MapBuilder)

local EconomyService = {}

local BOARD_REFRESH = 60
local BOARD_WRITE = 120
local MAX_SAFE = 2 ^ 53

local incomeStore, dungeonStore
pcall(function()
	incomeStore = DataStoreService:GetOrderedDataStore("Leaderboard_Income_v1")
	dungeonStore = DataStoreService:GetOrderedDataStore("Leaderboard_Dungeon_v1")
end)

local nameCache = {}
local function nameOf(userId)
	if nameCache[userId] then
		return nameCache[userId]
	end
	local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	nameCache[userId] = ok and name or ("User " .. userId)
	return nameCache[userId]
end

local function setupLeaderstats(player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local income = Instance.new("StringValue")
	income.Name = "$/s"
	income.Parent = ls
	local dungeon = Instance.new("IntValue")
	dungeon.Name = "Dungeon"
	dungeon.Parent = ls
	ls.Parent = player
end

local function renderBoard(board, rows)
	local gui = board:FindFirstChild("BoardGui")
	if gui then
		gui:Destroy()
	end
	gui = Instance.new("SurfaceGui")
	gui.Name = "BoardGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.LightInfluence = 0
	local list = Instance.new("Frame")
	list.Size = UDim2.fromScale(1, 1)
	list.BackgroundTransparency = 1
	list.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	local function row(i, text, color)
		local t = Instance.new("TextLabel")
		t.LayoutOrder = i
		t.Size = UDim2.fromScale(1, 1 / 12)
		t.BackgroundTransparency = 1
		t.Font = Theme.Font
		t.TextScaled = true
		t.Text = text
		t.TextColor3 = color
		local s = Instance.new("UIStroke")
		s.Thickness = 2
		s.Parent = t
		t.Parent = list
	end
	row(0, board:GetAttribute("Title"), Theme.Gold)
	for i, r in rows do
		row(i, string.format("#%d  %s  —  %s", i, r.name, r.value), i <= 3 and Theme.Gold or Theme.White)
	end
	gui.Parent = board
end

local function serverRows(scoreFn, fmt)
	local rows = {}
	for player, s in DataService.all() do
		table.insert(rows, { name = player.DisplayName, score = scoreFn(s) })
	end
	table.sort(rows, function(a, b)
		return a.score > b.score
	end)
	for i, r in rows do
		r.value = fmt(r.score)
		if i > 10 then
			rows[i] = nil
		end
	end
	return rows
end

local function globalRows(store, fmt)
	if not store then
		return nil
	end
	local ok, pages = pcall(store.GetSortedAsync, store, false, 10)
	if not ok then
		return nil
	end
	local rows = {}
	for _, entry in pages:GetCurrentPage() do
		local userId = tonumber(string.match(entry.key, "%d+"))
		table.insert(rows, { name = userId and nameOf(userId) or entry.key, value = fmt(entry.value) })
	end
	return #rows > 0 and rows or nil
end

local function refreshBoards()
	local hub = MapBuilder.getMap().Hub
	local incomeFmt = function(v)
		return Format.perSec(v)
	end
	local dungeonFmt = function(v)
		return "Stage " .. v
	end
	renderBoard(hub.IncomeBoard, globalRows(incomeStore, incomeFmt) or serverRows(function(s)
		return Formulas.income(s.data, s.passes)
	end, incomeFmt))
	renderBoard(hub.DungeonBoard, globalRows(dungeonStore, dungeonFmt) or serverRows(function(s)
		return s.data.stats.dungeonBest or 0
	end, dungeonFmt))
end

-- Statues of the top-3 earners on the Winners Podium (global board, falling back to this server).
local statueOwners = {}
local function topUserIds()
	local ids = {}
	if incomeStore then
		local ok, pages = pcall(incomeStore.GetSortedAsync, incomeStore, false, 3)
		if ok then
			for _, entry in pages:GetCurrentPage() do
				local id = tonumber(string.match(entry.key, "%d+"))
				if id then
					table.insert(ids, id)
				end
			end
		end
	end
	if #ids == 0 then
		local list = {}
		for player, s in DataService.all() do
			table.insert(list, { id = player.UserId, score = Formulas.income(s.data, s.passes) })
		end
		table.sort(list, function(a, b)
			return a.score > b.score
		end)
		for i = 1, math.min(3, #list) do
			ids[i] = list[i].id
		end
	end
	return ids
end

function EconomyService.refreshStatues()
	local folder = MapBuilder.getMap().Hub:FindFirstChild("Statues")
	if not folder then
		return
	end
	local ids = topUserIds()
	for rank = 1, 3 do
		local ped = folder:FindFirstChild("Pedestal" .. rank)
		local userId = ids[rank]
		if ped and statueOwners[rank] ~= userId then
			statueOwners[rank] = userId
			local old = folder:FindFirstChild("Statue" .. rank)
			if old then
				old:Destroy()
			end
			if userId then
				local ok, model = pcall(function()
					local create = Players.CreateHumanoidModelFromUserIdAsync or Players.CreateHumanoidModelFromUserId
					return create(Players, userId)
				end)
				if ok and model then
					model.Name = "Statue" .. rank
					for _, d in model:GetDescendants() do
						if d:IsA("BasePart") then
							d.Anchored = true
							d.CanCollide = false
						elseif d:IsA("Script") or d:IsA("LocalScript") then
							d:Destroy()
						end
					end
					local hum = model:FindFirstChildOfClass("Humanoid")
					if hum then
						hum.DisplayName = "#" .. rank .. " " .. nameOf(userId)
						hum.NameDisplayDistance = 60
					end
					local _, size = model:GetBoundingBox()
					local top = ped.Position.Y + ped.Size.X / 2
					model:PivotTo(CFrame.new(ped.Position.X, top + size.Y / 2, ped.Position.Z) * CFrame.Angles(0, math.pi, 0))
					model.Parent = folder
				end
			end
		end
	end
end

local function writeScores()
	for player, s in DataService.all() do
		local key = "User_" .. player.UserId
		local income = math.min(MAX_SAFE, math.floor(Formulas.income(s.data, s.passes)))
		local best = s.data.stats.dungeonBest or 0
		if incomeStore then
			pcall(incomeStore.SetAsync, incomeStore, key, income, { player.UserId })
		end
		if dungeonStore then
			pcall(dungeonStore.SetAsync, dungeonStore, key, best, { player.UserId })
		end
	end
end

function EconomyService.start()
	DataService.onLoaded(function(player)
		setupLeaderstats(player)
	end)

	task.spawn(function()
		while true do
			task.wait(1)
			for player, s in DataService.all() do
				local income = Formulas.income(s.data, s.passes)
				-- income piles up on the collect pad unless you own Auto-Collect
				if s.passes.AutoCollect then
					s.data.cash += income + (s.data.uncollected or 0)
					s.data.uncollected = 0
				else
					s.data.uncollected = (s.data.uncollected or 0) + income
				end
				s.data.totalEarned += income
				Net.push(player, "Cash", { cash = s.data.cash, income = income, uncollected = s.data.uncollected })
				local base = s.baseIndex and MapBuilder.getMap().Bases:FindFirstChild("Base" .. s.baseIndex)
				local pad = base and base:FindFirstChild("CollectPad")
				if pad then
					pad.CollectGui.Amount.Text = Format.cash(s.data.uncollected)
					pad.CollectGui.Hint.Text = s.passes.AutoCollect and "AUTO-COLLECT ON" or "STEP HERE TO COLLECT"
				end
				local ls = player:FindFirstChild("leaderstats")
				if ls then
					ls["$/s"].Value = Format.perSec(income)
					ls.Dungeon.Value = s.data.stats.dungeonBest or 0
				end
			end
		end
	end)

	task.spawn(function()
		task.wait(5)
		while true do
			pcall(refreshBoards)
			pcall(EconomyService.refreshStatues)
			task.wait(BOARD_REFRESH)
		end
	end)

	task.spawn(function()
		while true do
			task.wait(BOARD_WRITE)
			writeScores()
		end
	end)
end

return EconomyService
