--!nonstrict
-- Base assignment, the dual-brand showcase wall (2 brands per page, 3x3 each), Favorite/Best pedestals,
-- floor pad visuals, spawning at your base, walk speed and overhead titles.

local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameData = require(Shared.GameData)
local Formulas = require(Shared.Formulas)
local Format = require(Shared.Format)
local Theme = require(Shared.Theme)
local CardRenderer = require(Shared.CardRenderer)
local Net = require(Shared.Net)

local DataService = require(script.Parent.DataService)
local MapBuilder = require(script.Parent.MapBuilder)

local BaseService = {}

local PAGES = math.ceil(#GameData.Brands / 2)
local refreshQueue = {}
local thumbnails = {}

local function getBase(index)
	return MapBuilder.getMap().Bases:FindFirstChild("Base" .. index)
end
BaseService.getBase = getBase

function BaseService.getPlayerBase(player)
	local s = DataService.getSession(player)
	return s and s.baseIndex and getBase(s.baseIndex)
end

local function text(parent, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Theme.Font
	t.TextScaled = true
	t.TextColor3 = Theme.White
	for k, v in props do
		t[k] = v
	end
	local s = Instance.new("UIStroke")
	s.Thickness = 2
	s.Parent = t
	t.Parent = parent
	return t
end

local function clearGui(part, name)
	local g = part:FindFirstChild(name)
	if g then
		g:Destroy()
	end
end

local function renderShowcase(base, session)
	local wall = base.Showcase
	clearGui(wall, "ShowcaseGui")
	local gui = Instance.new("SurfaceGui")
	gui.Name = "ShowcaseGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.LightInfluence = 0
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Theme.Panel
	bg.BorderSizePixel = 0
	bg.Parent = gui

	if not session then
		text(bg, { Text = "EMPTY BASE", TextColor3 = Theme.Grey, Size = UDim2.fromScale(1, 0.3), Position = UDim2.fromScale(0, 0.35) })
		gui.Parent = wall
		return
	end

	local player = session.player
	local data = session.data
	local page = session.showcasePage or 1

	-- Banner: avatar, owner name, total collected, page, total $/s
	local banner = Instance.new("Frame")
	banner.Size = UDim2.fromScale(1, 0.16)
	banner.BackgroundColor3 = Color3.fromRGB(20, 16, 6)
	banner.BorderSizePixel = 0
	banner.Parent = bg
	local avatar = Instance.new("ImageLabel")
	avatar.Size = UDim2.fromScale(0.08, 0.9)
	avatar.Position = UDim2.fromScale(0.01, 0.05)
	avatar.BackgroundTransparency = 1
	avatar.Image = thumbnails[player.UserId] or ""
	avatar.Parent = banner
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.Parent = avatar
	text(banner, { Text = player.DisplayName .. "'s Collection", TextColor3 = Theme.Gold, Size = UDim2.fromScale(0.4, 0.6), Position = UDim2.fromScale(0.1, 0.05), TextXAlignment = Enum.TextXAlignment.Left })
	text(banner, { Text = string.format("Collected %d/%d   •   Page %d/%d", Formulas.uniqueCars(data.cards), GameData.TotalCars, page, PAGES), Size = UDim2.fromScale(0.5, 0.35), Position = UDim2.fromScale(0.1, 0.62), TextXAlignment = Enum.TextXAlignment.Left })
	text(banner, { Text = Format.perSec(Formulas.income(data, session.passes)), TextColor3 = Theme.Green, Size = UDim2.fromScale(0.36, 0.7), Position = UDim2.fromScale(0.62, 0.15), TextXAlignment = Enum.TextXAlignment.Right })

	for half = 0, 1 do
		local brand = GameData.Brands[(page - 1) * 2 + half + 1]
		if brand then
			local area = Instance.new("Frame")
			area.BackgroundTransparency = 1
			area.Size = UDim2.fromScale(0.48, 0.82)
			area.Position = UDim2.fromScale(0.01 + half * 0.5, 0.17)
			area.Parent = bg
			local owned = Formulas.brandOwnedCount(data.cards, brand.id)
			local complete = owned >= 9
			text(area, { Text = string.upper(brand.id) .. string.format("  %d/9", owned), TextColor3 = brand.color, Size = UDim2.fromScale(0.7, 0.09), Position = UDim2.fromScale(0, 0) , TextXAlignment = Enum.TextXAlignment.Left })
			if complete then
				text(area, { Text = "SET BONUS x" .. (1 + Formulas.BrandSetBonusPerSet), TextColor3 = Theme.Gold, Size = UDim2.fromScale(0.3, 0.09), Position = UDim2.fromScale(0.7, 0), TextXAlignment = Enum.TextXAlignment.Right })
			end
			local grid = Instance.new("Frame")
			grid.BackgroundTransparency = 1
			grid.Size = UDim2.fromScale(1, 0.9)
			grid.Position = UDim2.fromScale(0, 0.1)
			grid.Parent = area
			local layout = Instance.new("UIGridLayout")
			layout.CellSize = UDim2.fromScale(0.32, 0.32)
			layout.CellPadding = UDim2.fromScale(0.01, 0.01)
			layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
			layout.SortOrder = Enum.SortOrder.LayoutOrder
			layout.Parent = grid
			for _, car in brand.cars do
				local cell = Instance.new("Frame")
				cell.BackgroundTransparency = 1
				cell.LayoutOrder = car.slot
				cell.Parent = grid
				local card = data.cards[car.id]
				local c = CardRenderer.create({
					carId = car.id,
					card = card,
					locked = card == nil,
					compact = true,
					income = card and Formulas.cardIncome(car.id, card, data, session.passes),
					size = UDim2.fromScale(1, 1),
					position = UDim2.fromScale(0.5, 0.5),
					anchor = Vector2.new(0.5, 0.5),
				})
				c.Parent = cell
				if card then
					text(c, { Text = "Lv." .. card.level, TextColor3 = Theme.Cyan, Size = UDim2.fromScale(0.5, 0.08), Position = UDim2.fromScale(0.25, 0.82), ZIndex = 6 })
				end
			end
		end
	end
	gui.Parent = wall
end

local function bestCarId(session)
	local data = session.data
	local scoreFn = data.bestMode == "Speed" and Formulas.cardSpeed or Formulas.cardCash
	return Formulas.bestCards(data, 1, scoreFn)[1]
end

local function renderPedestal(panel, session, carId)
	clearGui(panel, "PedestalGui")
	if not session or not carId or not session.data.cards[carId] then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "PedestalGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local card = session.data.cards[carId]
	local c = CardRenderer.create({
		carId = carId,
		card = card,
		income = Formulas.cardIncome(carId, card, session.data, session.passes),
		size = UDim2.fromScale(1, 1),
	})
	c.Parent = gui
	gui.Parent = panel
end

-- Placement zone counter, owner plaque above the showcase and the owner sign over this base's conveyor.
local function ownerLabel(part)
	local gui = part and part:FindFirstChildWhichIsA("SurfaceGui")
	return gui and gui:FindFirstChildWhichIsA("TextLabel")
end

local function ensurePlaqueText(plaque)
	local label = ownerLabel(plaque)
	if not label then
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 20
		gui.LightInfluence = 0
		gui.Parent = plaque
		label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Theme.Font
		label.TextScaled = true
		label.TextColor3 = Theme.Gold
		local s = Instance.new("UIStroke")
		s.Thickness = 3
		s.Parent = label
		label.Parent = gui
	end
	return label
end

function BaseService.renderZone(base, session)
	local zone = base:FindFirstChild("PlaceZone")
	local index = string.match(base.Name, "%d+")
	local player = session and session.player
	if zone then
		if session then
			local placed = 0
			for _ in session.data.floor do
				placed += 1
			end
			local limit = Formulas.floorSlots(session.data)
			zone.ZoneGui.Count.Text = string.format("PACKS %d/%d", placed, limit)
			zone.ZoneGui.Count.TextColor3 = placed >= limit and Theme.Red or Theme.Green
			local toNext = Formulas.CardsPerExtraPlace - Formulas.uniqueCards(session.data) % Formulas.CardsPerExtraPlace
			zone.ZoneGui.Hint.Text = limit >= GameData.FloorSlotsMax and "MAX LIMIT" or string.format("%d more new card%s → +1 limit", toNext, toNext == 1 and "" or "s")
			zone.ZoneGui.Enabled = true
		else
			zone.ZoneGui.Enabled = false
		end
	end
	local plaque = base:FindFirstChild("OwnerSign")
	if plaque then
		ensurePlaqueText(plaque).Text = player and (player.DisplayName .. "'s LOT " .. index) or ("LOT " .. index .. " — FREE")
	end
	local conveyorText = ownerLabel(base:FindFirstChild("ConveyorSign"))
	if conveyorText then
		conveyorText.Text = player and (string.upper(player.DisplayName) .. "'S CONVEYOR") or ("LOT " .. index .. " CONVEYOR")
	end
end
local renderPads = BaseService.renderZone

function BaseService.render(player)
	local s = DataService.getSession(player)
	if not s or not s.baseIndex then
		return
	end
	local base = getBase(s.baseIndex)
	renderShowcase(base, s)
	renderPedestal(base.FavoritePedestal, s, s.data.favorite)
	renderPedestal(base.BestPedestal, s, bestCarId(s))
	renderPads(base, s)
	local btn = base:FindFirstChild("AutoBestButton")
	if btn then
		local label = btn:FindFirstChildWhichIsA("SurfaceGui"):FindFirstChildWhichIsA("TextLabel")
		label.Text = s.data.bestMode == "Speed" and "AUTO: SPEED" or "AUTO: $/s"
	end
end

function BaseService.requestRefresh(player)
	refreshQueue[player] = true
end

-- Decorative parked cars (from 3D assets) fill free lots; they leave when someone owns the lot
local parkedCars = {}
local function setParkedCars(base, visible)
	local folder = parkedCars[base] or base:FindFirstChild("ParkedCars")
	if not folder then
		return
	end
	parkedCars[base] = folder
	folder.Parent = visible and base or nil
end

local function clearBase(base)
	base:SetAttribute("OwnerUserId", 0)
	setParkedCars(base, true)
	renderShowcase(base, nil)
	clearGui(base.FavoritePedestal, "PedestalGui")
	clearGui(base.BestPedestal, "PedestalGui")
	renderPads(base, nil)
end

function BaseService.teleportToBase(player)
	local base = BaseService.getPlayerBase(player)
	local char = player.Character
	if base and char then
		char:PivotTo(base.SpawnPoint.CFrame)
	end
end

local function applyCharacter(player, session)
	local char = player.Character
	if not char then
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = Formulas.walkSpeed(session.data)
	end
	-- Overhead title
	local head = char:FindFirstChild("Head")
	if head then
		local old = head:FindFirstChild("TitleGui")
		if old then
			old:Destroy()
		end
		if session.data.title then
			local bb = Instance.new("BillboardGui")
			bb.Name = "TitleGui"
			bb.Size = UDim2.fromOffset(200, 30)
			bb.StudsOffset = Vector3.new(0, 2.6, 0)
			bb.MaxDistance = 80
			bb.Parent = head
			text(bb, { Text = "« " .. session.data.title .. " »", TextColor3 = Theme.Gold, Size = UDim2.fromScale(1, 1) })
		end
	end
end
BaseService.applyCharacter = function(player)
	local s = DataService.getSession(player)
	if s then
		applyCharacter(player, s)
	end
end

function BaseService.start()
	local map = MapBuilder.getMap()
	for _, base in map.Bases:GetChildren() do
		clearBase(base)
		base.PrevPage.ClickDetector.MouseClick:Connect(function(player)
			local s = DataService.getSession(player)
			if s and s.baseIndex and getBase(s.baseIndex) == base then
				s.showcasePage = ((s.showcasePage or 1) - 2) % PAGES + 1
				BaseService.render(player)
			end
		end)
		base.NextPage.ClickDetector.MouseClick:Connect(function(player)
			local s = DataService.getSession(player)
			if s and s.baseIndex and getBase(s.baseIndex) == base then
				s.showcasePage = (s.showcasePage or 1) % PAGES + 1
				BaseService.render(player)
			end
		end)
		base.AutoBestButton.ClickDetector.MouseClick:Connect(function(player)
			local s = DataService.getSession(player)
			if s and s.baseIndex and getBase(s.baseIndex) == base then
				s.data.bestMode = s.data.bestMode == "Speed" and "Cash" or "Speed"
				DataService.markDirty(player)
				BaseService.render(player)
			end
		end)
	end

	DataService.onLoaded(function(player, session)
		for _, base in map.Bases:GetChildren() do
			if base:GetAttribute("OwnerUserId") == 0 then
				base:SetAttribute("OwnerUserId", player.UserId)
				setParkedCars(base, false)
				session.baseIndex = tonumber(string.sub(base.Name, 5))
				break
			end
		end
		player:SetAttribute("BaseIndex", session.baseIndex or 0)
		session.dirty = true
		task.spawn(function()
			local ok, img = pcall(function()
				return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
			end)
			if ok then
				thumbnails[player.UserId] = img
				BaseService.requestRefresh(player)
			end
		end)
		BaseService.render(player)
		local function onCharacter()
			task.wait(0.2)
			BaseService.teleportToBase(player)
			applyCharacter(player, session)
		end
		player.CharacterAdded:Connect(onCharacter)
		if player.Character then
			task.spawn(onCharacter)
		end
	end)

	DataService.onRemoving(function(player, session)
		refreshQueue[player] = nil
		thumbnails[player.UserId] = nil
		if session.baseIndex then
			clearBase(getBase(session.baseIndex))
		end
	end)

	Net.handle("SetFavorite", function(player, carId)
		local s = DataService.getSession(player)
		if typeof(carId) ~= "string" or not s.data.cards[carId] then
			return { ok = false, err = "You don't own that card" }
		end
		s.data.favorite = carId
		DataService.markDirty(player)
		BaseService.render(player)
		return { ok = true }
	end)

	Net.handle("SetBestMode", function(player, mode)
		local s = DataService.getSession(player)
		if mode ~= "Cash" and mode ~= "Speed" then
			return { ok = false }
		end
		s.data.bestMode = mode
		DataService.markDirty(player)
		BaseService.render(player)
		return { ok = true }
	end)

	Net.handle("SetTitle", function(player, title)
		local s = DataService.getSession(player)
		if title ~= nil and not table.find(s.data.titles, title) then
			return { ok = false }
		end
		s.data.title = title
		DataService.markDirty(player)
		applyCharacter(player, s)
		return { ok = true }
	end)

	-- throttled refresh loop
	task.spawn(function()
		while true do
			task.wait(1)
			for player in refreshQueue do
				refreshQueue[player] = nil
				BaseService.render(player)
			end
		end
	end)
	-- banner income refresh every 10s
	task.spawn(function()
		while true do
			task.wait(10)
			for player in DataService.all() do
				refreshQueue[player] = true
			end
		end
	end)
end

return BaseService
