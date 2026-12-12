--!nonstrict
-- Builds the 1-room server layout procedurally at runtime:
--   player bases on the left and right, a conveyor lane in front of each base row,
--   and the central hub (Card Market, Plaza with leaderboards, Speed Dungeon) in the middle.

local Theme = require(game:GetService("ReplicatedStorage").Shared.Theme)

local MapBuilder = {}

MapBuilder.BASES_PER_SIDE = 4
MapBuilder.BASE_SPACING = 90
MapBuilder.BASE_WIDTH = 84
MapBuilder.CONVEYOR_X = 88

local map

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		p[k] = v
	end
	return p
end

local function sign(parent, face, text, color, ppsOrSize)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = ppsOrSize or 20
	gui.LightInfluence = 0
	gui.Parent = parent
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = Theme.Font
	t.TextColor3 = color
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Parent = t
	t.Parent = gui
	return gui, t
end

local function prompt(parent, actionText, objectText, key, name)
	local pp = Instance.new("ProximityPrompt")
	pp.Name = name or "Prompt"
	pp.ActionText = actionText
	pp.ObjectText = objectText or ""
	pp.KeyboardKeyCode = key or Enum.KeyCode.E
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 12
	pp.RequiresLineOfSight = false
	pp.Parent = parent
	return pp
end

local function buildRoom()
	part({ Name = "Floor", Size = Vector3.new(440, 2, 380), Position = Vector3.new(0, -1, 0), Color = Color3.fromRGB(22, 24, 34), Parent = map })
	local wallColor = Color3.fromRGB(14, 16, 26)
	for _, d in { { Vector3.new(0, 25, -191), Vector3.new(440, 52, 2) }, { Vector3.new(0, 25, 191), Vector3.new(440, 52, 2) }, { Vector3.new(-221, 25, 0), Vector3.new(2, 52, 380) }, { Vector3.new(221, 25, 0), Vector3.new(2, 52, 380) } } do
		part({ Name = "Wall", Position = d[1], Size = d[2], Color = wallColor, Parent = map })
	end
	part({ Name = "Ceiling", Size = Vector3.new(440, 2, 380), Position = Vector3.new(0, 52, 0), Color = wallColor, Parent = map })
	-- neon trims along the walls
	for _, z in { -189.5, 189.5 } do
		part({ Name = "Trim", Size = Vector3.new(440, 0.6, 0.6), Position = Vector3.new(0, 6, z), Material = Enum.Material.Neon, Color = Theme.Purple, CanCollide = false, Parent = map })
	end
	-- ceiling lights
	for x = -160, 160, 80 do
		for z = -150, 150, 100 do
			local l = part({ Name = "Light", Size = Vector3.new(10, 0.5, 10), Position = Vector3.new(x, 50.5, z), Material = Enum.Material.Neon, Color = Color3.fromRGB(200, 210, 255), CanCollide = false, Parent = map })
			local pl = Instance.new("PointLight")
			pl.Range = 60
			pl.Brightness = 1.2
			pl.Parent = l
		end
	end
end

local function buildBase(index, side, z)
	local base = Instance.new("Model")
	base.Name = "Base" .. index
	base:SetAttribute("Side", side)
	base:SetAttribute("OwnerUserId", 0)
	base.Parent = map.Bases

	local cx = side * 150
	local floor = part({ Name = "BaseFloor", Size = Vector3.new(100, 1, MapBuilder.BASE_WIDTH), Position = Vector3.new(cx, 0.5, z), Color = Color3.fromRGB(30, 33, 46), Parent = base })
	base.PrimaryPart = floor
	-- border lines
	for _, dz in { -MapBuilder.BASE_WIDTH / 2, MapBuilder.BASE_WIDTH / 2 } do
		part({ Name = "Border", Size = Vector3.new(100, 0.3, 0.6), Position = Vector3.new(cx, 1.1, z + dz), Material = Enum.Material.Neon, Color = Theme.Green, CanCollide = false, Parent = base })
	end

	-- Dual brand showcase wall, facing the center of the room
	local wallPos = Vector3.new(side * 196, 18, z)
	local wall = part({ Name = "Showcase", Size = Vector3.new(80, 34, 2), CFrame = CFrame.lookAt(wallPos, wallPos + Vector3.new(-side, 0, 0)), Color = Color3.fromRGB(12, 14, 22), Parent = base })
	local frameTrim = part({ Name = "ShowcaseTrim", Size = Vector3.new(82, 36, 1), CFrame = wall.CFrame * CFrame.new(0, 0, 1.2), Material = Enum.Material.Neon, Color = Theme.Gold, CanCollide = false, Parent = base })
	frameTrim.CanQuery = false

	-- page arrows (< >) below the wall
	for _, info in { { "PrevPage", -1, "<" }, { "NextPage", 1, ">" } } do
		local p = part({ Name = info[1], Size = Vector3.new(6, 4, 1), CFrame = wall.CFrame * CFrame.new(info[2] * 34, -19, -2), Material = Enum.Material.Neon, Color = Theme.Cyan, Parent = base })
		sign(p, Enum.NormalId.Front, info[3], Theme.Black, 30)
		local cd = Instance.new("ClickDetector")
		cd.MaxActivationDistance = 40
		cd.Parent = p
	end

	-- Two display pedestals: Favorite & Best
	for _, info in { { "FavoritePedestal", -1, "FAVORITE" }, { "BestPedestal", 1, "BEST" } } do
		local pz = z + info[2] * 34
		local pedPos = Vector3.new(side * 172, 1, pz)
		part({ Name = info[1] .. "Base", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 12, 12), CFrame = CFrame.new(pedPos + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Neon, Color = Theme.Gold, Parent = base })
		local panelPos = pedPos + Vector3.new(0, 10, 0)
		local panel = part({ Name = info[1], Size = Vector3.new(10, 14, 0.5), CFrame = CFrame.lookAt(panelPos, panelPos + Vector3.new(-side, 0, 0)), Transparency = 1, CanCollide = false, Parent = base })
		local titlePos = panelPos + Vector3.new(0, 8.5, 0)
		local title = part({ Name = info[1] .. "Title", Size = Vector3.new(10, 2, 0.3), CFrame = CFrame.lookAt(titlePos, titlePos + Vector3.new(-side, 0, 0)), Transparency = 1, CanCollide = false, Parent = base })
		sign(title, Enum.NormalId.Front, info[3], Theme.Gold, 30)
		if info[1] == "BestPedestal" then
			local btnPos = pedPos + Vector3.new(-side * 7, 2, 0)
			local btn = part({ Name = "AutoBestButton", Size = Vector3.new(1, 2.5, 6), Position = btnPos, Material = Enum.Material.Neon, Color = Theme.Cyan, Parent = base })
			sign(btn, side == 1 and Enum.NormalId.Left or Enum.NormalId.Right, "AUTO: $/s", Theme.Black, 40)
			local cd = Instance.new("ClickDetector")
			cd.MaxActivationDistance = 25
			cd.Parent = btn
		end
	end

	-- Floor pads (32 max) in front of the showcase
	local pads = Instance.new("Folder")
	pads.Name = "Pads"
	pads.Parent = base
	local slot = 0
	for col = 0, 3 do
		for row = 0, 7 do
			slot += 1
			local px = side * (114 + col * 11)
			local pz = z - 31.5 + row * 9
			local pad = part({ Name = "Pad" .. slot, Size = Vector3.new(7, 0.4, 7), Position = Vector3.new(px, 1.2, pz), Material = Enum.Material.Neon, Color = Color3.fromRGB(40, 45, 60), Parent = pads })
			pad:SetAttribute("Slot", slot)
		end
	end

	-- Upgrade station at the front corner
	local upg = part({ Name = "UpgradeStation", Size = Vector3.new(8, 1, 8), Position = Vector3.new(side * 106, 1.5, z - 37), Material = Enum.Material.Neon, Color = Theme.Green, Parent = base })
	local upgSignPos = upg.Position + Vector3.new(0, 6, 0)
	local upgSign = part({ Name = "UpgradeSign", Size = Vector3.new(8, 3, 0.3), CFrame = CFrame.lookAt(upgSignPos, upgSignPos + Vector3.new(-side, 0, 0)), Transparency = 1, CanCollide = false, Parent = base })
	sign(upgSign, Enum.NormalId.Front, "UPGRADES", Theme.Green, 30)
	sign(upgSign, Enum.NormalId.Back, "UPGRADES", Theme.Green, 30)
	prompt(upg, "Upgrades", "Base", Enum.KeyCode.E, "UpgradePrompt")

	-- Spawn point for the owner
	local spawnPos = Vector3.new(side * 108, 4, z)
	local sp = part({ Name = "SpawnPoint", Size = Vector3.new(1, 1, 1), CFrame = CFrame.lookAt(spawnPos, spawnPos + Vector3.new(side, 0, 0)), Transparency = 1, CanCollide = false, CanQuery = false, Parent = base })
	sp:SetAttribute("Zone", "Base")

	-- Conveyor segment in front of this base (segments line up into one long rail per side)
	local belt = part({ Name = "Conveyor", Size = Vector3.new(8, 1, MapBuilder.BASE_SPACING), Position = Vector3.new(side * MapBuilder.CONVEYOR_X, 1, z), Material = Enum.Material.DiamondPlate, Color = Color3.fromRGB(45, 48, 60), Parent = base })
	for _, dx in { -4.3, 4.3 } do
		part({ Name = "Rail", Size = Vector3.new(0.6, 1.6, MapBuilder.BASE_SPACING), Position = belt.Position + Vector3.new(dx, 0.6, 0), Material = Enum.Material.Neon, Color = Theme.Cyan, Parent = base })
	end

	return base
end

local function buildHub()
	local hub = Instance.new("Folder")
	hub.Name = "Hub"
	hub.Parent = map

	-- PLAZA (center)
	part({ Name = "PlazaFloor", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 64, 64), CFrame = CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(40, 34, 18), Parent = hub })
	part({ Name = "PlazaRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, 66, 66), CFrame = CFrame.new(0, 0.45, 0) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Neon, Color = Theme.Gold, Parent = hub })
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "PlazaSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.Position = Vector3.new(0, 1.2, 0)
	spawn.Material = Enum.Material.Neon
	spawn.Color = Theme.Gold
	spawn.Duration = 0
	spawn.Parent = hub
	local plazaPoint = part({ Name = "PlazaPoint", Size = Vector3.new(1, 1, 1), Position = Vector3.new(0, 4, 8), Transparency = 1, CanCollide = false, CanQuery = false, Parent = hub })
	plazaPoint:SetAttribute("Zone", "Plaza")

	-- Leaderboards
	for _, info in { { "IncomeBoard", -22, "TOP $/s" }, { "DungeonBoard", 22, "TOP DUNGEON" } } do
		local pos = Vector3.new(info[2], 14, -26)
		local board = part({ Name = info[1], Size = Vector3.new(24, 24, 1), CFrame = CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1)), Color = Theme.Panel, Parent = hub })
		part({ Name = "BoardTrim", Size = Vector3.new(25, 25, 0.5), CFrame = board.CFrame * CFrame.new(0, 0, 0.6), Material = Enum.Material.Neon, Color = Theme.Gold, Parent = hub })
		board:SetAttribute("Title", info[3])
	end

	-- CARD MARKET (z = -120)
	part({ Name = "MarketFloor", Size = Vector3.new(60, 1, 44), Position = Vector3.new(0, 0.5, -130), Color = Color3.fromRGB(30, 18, 50), Parent = hub })
	part({ Name = "MarketTrim", Size = Vector3.new(62, 0.8, 46), Position = Vector3.new(0, 0.4, -130), Material = Enum.Material.Neon, Color = Theme.Purple, Parent = hub })
	local counter = part({ Name = "MarketCounter", Size = Vector3.new(30, 5, 4), Position = Vector3.new(0, 3.5, -140), Material = Enum.Material.Neon, Color = Theme.Purple, Parent = hub })
	local mSignPos = Vector3.new(0, 16, -146)
	local mSign = part({ Name = "MarketSign", Size = Vector3.new(36, 8, 1), CFrame = CFrame.lookAt(mSignPos, mSignPos + Vector3.new(0, 0, 1)), Color = Theme.Panel, Parent = hub })
	local _, mText = sign(mSign, Enum.NormalId.Front, "CARD MARKET", Theme.Purple, 20)
	mText.Name = "Title"
	local timerPos = Vector3.new(0, 10.5, -146)
	local timer = part({ Name = "MarketTimer", Size = Vector3.new(24, 3, 1), CFrame = CFrame.lookAt(timerPos, timerPos + Vector3.new(0, 0, 1)), Color = Theme.Panel, Parent = hub })
	local _, tText = sign(timer, Enum.NormalId.Front, "Restock in --:--", Theme.White, 20)
	tText.Name = "Timer"
	prompt(counter, "Open Market", "Card Market", Enum.KeyCode.E, "MarketPrompt").MaxActivationDistance = 16
	local marketPoint = part({ Name = "MarketPoint", Size = Vector3.new(1, 1, 1), CFrame = CFrame.lookAt(Vector3.new(0, 4, -128), Vector3.new(0, 4, -140)), Transparency = 1, CanCollide = false, CanQuery = false, Parent = hub })
	marketPoint:SetAttribute("Zone", "Market")

	-- SPEED DUNGEON (z = +125)
	part({ Name = "DungeonFloor", Size = Vector3.new(60, 1, 44), Position = Vector3.new(0, 0.5, 130), Color = Color3.fromRGB(40, 12, 18), Parent = hub })
	part({ Name = "DungeonTrim", Size = Vector3.new(62, 0.8, 46), Position = Vector3.new(0, 0.4, 130), Material = Enum.Material.Neon, Color = Theme.Red, Parent = hub })
	for _, x in { -14, 14 } do
		part({ Name = "GatePillar", Size = Vector3.new(4, 26, 4), Position = Vector3.new(x, 13, 145), Material = Enum.Material.Neon, Color = Theme.Red, Parent = hub })
	end
	local gateTopPos = Vector3.new(0, 28, 145)
	local gateTop = part({ Name = "GateTop", Size = Vector3.new(32, 5, 4), CFrame = CFrame.lookAt(gateTopPos, gateTopPos + Vector3.new(0, 0, -1)), Color = Theme.Panel, Parent = hub })
	sign(gateTop, Enum.NormalId.Front, "SPEED DUNGEON", Theme.Red, 20)
	local terminal = part({ Name = "DungeonTerminal", Size = Vector3.new(6, 6, 3), Position = Vector3.new(0, 4, 138), Material = Enum.Material.Neon, Color = Theme.Cyan, Parent = hub })
	prompt(terminal, "Enter Dungeon", "10-Card Speed Dungeon", Enum.KeyCode.E, "DungeonPrompt").MaxActivationDistance = 16
	local dungeonPoint = part({ Name = "DungeonPoint", Size = Vector3.new(1, 1, 1), CFrame = CFrame.lookAt(Vector3.new(0, 4, 126), Vector3.new(0, 4, 140)), Transparency = 1, CanCollide = false, CanQuery = false, Parent = hub })
	dungeonPoint:SetAttribute("Zone", "Dungeon")
end

function MapBuilder.build()
	local old = workspace:FindFirstChild("Map")
	if old then
		old:Destroy()
	end
	map = Instance.new("Folder")
	map.Name = "Map"
	local bases = Instance.new("Folder")
	bases.Name = "Bases"
	bases.Parent = map

	buildRoom()
	local index = 0
	for _, side in { -1, 1 } do
		for i = 1, MapBuilder.BASES_PER_SIDE do
			index += 1
			local z = -((MapBuilder.BASES_PER_SIDE - 1) * MapBuilder.BASE_SPACING) / 2 + (i - 1) * MapBuilder.BASE_SPACING
			buildBase(index, side, z)
		end
	end
	buildHub()
	map.Parent = workspace
	return map
end

function MapBuilder.getMap()
	return map
end

return MapBuilder
