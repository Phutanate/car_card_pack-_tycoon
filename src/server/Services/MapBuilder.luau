--!nonstrict
-- Builds the 1-room server layout procedurally at runtime:
--   player bases on the left and right, a conveyor lane in front of each base row,
--   and the central hub (Card Market, Plaza with leaderboards, Speed Dungeon) in the middle.

local Theme = require(game:GetService("ReplicatedStorage").Shared.Theme)
local Placement = require(game:GetService("ReplicatedStorage").Shared.Placement)

local MapBuilder = {}

MapBuilder.BASES_PER_SIDE = 4
MapBuilder.BASE_SPACING = 90
MapBuilder.BASE_WIDTH = 84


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

local ASPHALT = Color3.fromRGB(38, 38, 42)
local KERB_RED = Color3.fromRGB(210, 30, 40)
local KERB_WHITE = Color3.fromRGB(235, 235, 235)

-- Alternating red/white kerb blocks along a straight line from a to b (Y is the top of the ground).
local function kerb(parent, a, b, width)
	local dir = b - a
	local length = dir.Magnitude
	local count = math.max(1, math.floor(length / 4))
	local step = length / count
	for i = 0, count - 1 do
		local center = a + dir.Unit * (step * (i + 0.5))
		part({ Name = "Kerb", Size = Vector3.new(width or 2, 0.4, step), CFrame = CFrame.lookAt(center, center + dir), Color = i % 2 == 0 and KERB_RED or KERB_WHITE, Parent = parent })
	end
end

local function tireStack(parent, pos, height)
	for i = 0, (height or 3) - 1 do
		part({ Name = "Tire", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 3.4, 3.4), CFrame = CFrame.new(pos + Vector3.new(0, 0.6 + i * 1.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Fabric, Color = Color3.fromRGB(20, 20, 22), Parent = parent })
	end
end

local function floodlight(parent, pos, lookAt)
	part({ Name = "LightPole", Size = Vector3.new(1.5, 50, 1.5), Position = pos + Vector3.new(0, 25, 0), Material = Enum.Material.Metal, Color = Color3.fromRGB(120, 125, 130), Parent = parent })
	local headPos = pos + Vector3.new(0, 51, 0)
	local head = part({ Name = "LightHead", Size = Vector3.new(10, 6, 1.5), CFrame = CFrame.lookAt(headPos, lookAt), Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 250, 230), Parent = parent })
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Front
	spot.Range = 60
	spot.Angle = 70
	spot.Brightness = 3
	spot.Color = Color3.fromRGB(255, 245, 225)
	spot.Parent = head
end

local function grandstand(parent, centerZ, facing)
	-- stepped seating rows facing the track (facing = +1 looks toward +Z)
	local stand = Instance.new("Model")
	stand.Name = "Grandstand"
	stand.Parent = parent
	for row = 0, 5 do
		local z = centerZ - facing * row * 3
		part({ Name = "Step", Size = Vector3.new(150, 1.5 + row * 1.5, 3), Position = Vector3.new(0, (1.5 + row * 1.5) / 2, z), Color = Color3.fromRGB(70, 72, 80), Material = Enum.Material.Concrete, Parent = stand })
		part({ Name = "Seats", Size = Vector3.new(148, 0.6, 1.4), Position = Vector3.new(0, 1.5 + row * 1.5 + 0.3, z + facing * 0.5), Color = row % 2 == 0 and Color3.fromRGB(30, 90, 200) or Color3.fromRGB(220, 220, 225), Parent = stand })
	end
	local roofZ = centerZ - facing * 7.5
	part({ Name = "Roof", Size = Vector3.new(154, 1, 22), Position = Vector3.new(0, 18, roofZ), Color = Color3.fromRGB(230, 232, 236), Material = Enum.Material.Metal, Parent = stand })
	for x = -75, 75, 30 do
		part({ Name = "Column", Size = Vector3.new(1, 18, 1), Position = Vector3.new(x, 9, centerZ - facing * 16), Color = Color3.fromRGB(150, 150, 155), Material = Enum.Material.Metal, Parent = stand })
	end
end

-- Race-track roads are the walkways: light asphalt, white edge lines, red/white kerbs.
local ROAD = Color3.fromRGB(78, 78, 86)
local ROAD_Y = 0.1

local function road(parent, name, center, size)
	part({ Name = name, Size = Vector3.new(size.X, 0.2, size.Y), Position = Vector3.new(center.X, ROAD_Y, center.Y), Material = Enum.Material.Asphalt, Color = ROAD, Parent = parent })
end

local function line(parent, a, b, color, width)
	local mid = (a + b) / 2
	local len = (b - a).Magnitude
	part({ Name = "RoadLine", Size = Vector3.new(width or 0.6, 0.05, len), CFrame = CFrame.lookAt(mid, mid + (b - a)), Material = Enum.Material.SmoothPlastic, Color = color or KERB_WHITE, CanCollide = false, CanQuery = false, Parent = parent })
end

-- painted arrow (chevron) on the road surface pointing along `dir`
local function arrow(parent, pos, dir, color)
	dir = dir.Unit
	local tip = pos + dir * 1.6
	for _, a in { -40, 40 } do
		local back = (CFrame.Angles(0, math.rad(a), 0) * CFrame.new(Vector3.zero, dir)).LookVector
		local center = tip - back * 1.8
		local p = part({ Name = "RoadArrow", Size = Vector3.new(0.9, 0.05, 3.8), CFrame = CFrame.lookAt(center, tip), Material = Enum.Material.Neon, Color = color, CanCollide = false, CanQuery = false, Parent = parent })
		p.CastShadow = false
	end
end

local DESTINATIONS = {
	{ z = -130, name = "PIT SHOP", color = Color3.fromRGB(157, 43, 255) },
	{ z = 0, name = "PLAZA", color = Color3.fromRGB(255, 184, 0) },
	{ z = 130, name = "DRAG STRIP", color = Color3.fromRGB(255, 42, 75) },
}
local CROSS_HALF = 10 -- cross roads are 20 wide
local STRAIGHT_HALF = 14 -- main straight is 28 wide
local PIT_INNER, PIT_OUTER = 76, 100 -- pit lane spans |x| 76..100 (meets the garages)

-- z ranges between the cross roads (where edge lines / kerbs run)
local function zSegments()
	local segs, from = {}, -182
	for _, d in DESTINATIONS do
		table.insert(segs, { from, d.z - CROSS_HALF })
		from = d.z + CROSS_HALF
	end
	table.insert(segs, { from, 182 })
	return segs
end

local function buildRoom()
	local roads = Instance.new("Folder")
	roads.Name = "Roads"
	roads.Parent = map
	part({ Name = "Ground", Size = Vector3.new(440, 2, 380), Position = Vector3.new(0, -1, 0), Material = Enum.Material.Grass, Color = Color3.fromRGB(64, 138, 58), Parent = map })

	-- main straight down the middle: Pit Shop -> Plaza -> Drag Strip
	road(roads, "MainStraight", Vector2.new(0, 0), Vector2.new(STRAIGHT_HALF * 2, 364))
	for z = -176, 176, 10 do
		line(roads, Vector3.new(0, 0.22, z - 2.5), Vector3.new(0, 0.22, z + 2.5), KERB_WHITE, 0.5)
	end
	for _, seg in zSegments() do
		for _, sx in { -1, 1 } do
			local x = sx * STRAIGHT_HALF
			line(roads, Vector3.new(x - sx * 0.8, 0.22, seg[1]), Vector3.new(x - sx * 0.8, 0.22, seg[2]))
			kerb(roads, Vector3.new(x + sx * 1, 0.25, seg[1]), Vector3.new(x + sx * 1, 0.25, seg[2]), 2)
		end
	end

	for _, side in { -1, 1 } do
		-- pit lane in front of each garage row
		road(roads, "PitLane", Vector2.new(side * (PIT_INNER + PIT_OUTER) / 2, 0), Vector2.new(PIT_OUTER - PIT_INNER, 364))
		for _, seg in zSegments() do
			line(roads, Vector3.new(side * (PIT_INNER + 0.8), 0.22, seg[1]), Vector3.new(side * (PIT_INNER + 0.8), 0.22, seg[2]))
			kerb(roads, Vector3.new(side * (PIT_INNER - 1), 0.25, seg[1]), Vector3.new(side * (PIT_INNER - 1), 0.25, seg[2]), 2)
		end
		for z = -176, 176, 10 do
			line(roads, Vector3.new(side * 88, 0.22, z - 2.5), Vector3.new(side * 88, 0.22, z + 2.5), Color3.fromRGB(255, 210, 0), 0.4)
		end

		-- cross roads from the pit lane to each destination, with colored arrows and an overhead sign
		for _, d in DESTINATIONS do
			local x0, x1 = side * STRAIGHT_HALF, side * PIT_INNER
			road(roads, "CrossRoad", Vector2.new((x0 + x1) / 2, d.z), Vector2.new(PIT_INNER - STRAIGHT_HALF, CROSS_HALF * 2))
			for _, sz in { -1, 1 } do
				local zl = d.z + sz * (CROSS_HALF - 0.8)
				line(roads, Vector3.new(x0 + side * 2, 0.22, zl), Vector3.new(x1 - side * 2, 0.22, zl))
				kerb(roads, Vector3.new(x0 + side * 2, 0.25, d.z + sz * (CROSS_HALF + 1)), Vector3.new(x1 - side * 2, 0.25, d.z + sz * (CROSS_HALF + 1)), 2)
			end
			for x = PIT_INNER - 8, STRAIGHT_HALF + 8, -9 do
				arrow(roads, Vector3.new(side * x, 0.24, d.z), Vector3.new(-side, 0, 0), d.color)
			end
			-- overhead direction sign at the pit lane end, readable from the garages
			local signPos = Vector3.new(side * (PIT_INNER - 4), 15, d.z)
			for _, sz in { -1, 1 } do
				part({ Name = "SignPost", Size = Vector3.new(1, 15, 1), Position = Vector3.new(signPos.X, 7.5, d.z + sz * (CROSS_HALF + 0.5)), Material = Enum.Material.Metal, Color = Color3.fromRGB(70, 70, 78), Parent = roads })
			end
			local board = part({ Name = "DirectionSign", Size = Vector3.new(1, 5, CROSS_HALF * 2 + 2), Position = signPos, Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(18, 18, 24), Parent = roads })
			local face = side == 1 and Enum.NormalId.Right or Enum.NormalId.Left
			local _, t = sign(board, face, d.name, d.color, 12)
			t.Text = d.name
			part({ Name = "DirectionSignTrim", Size = Vector3.new(0.6, 5.6, CROSS_HALF * 2 + 2.6), Position = signPos, Material = Enum.Material.Neon, Color = d.color, CanCollide = false, Parent = roads })
		end
	end

	-- concrete barrier walls with red/white tops around the circuit (plus invisible walls so players stay in)
	local barrier = Color3.fromRGB(190, 190, 195)
	for _, d in { { Vector3.new(0, 2, -190), Vector3.new(440, 4, 2) }, { Vector3.new(0, 2, 190), Vector3.new(440, 4, 2) }, { Vector3.new(-220, 2, 0), Vector3.new(2, 4, 380) }, { Vector3.new(220, 2, 0), Vector3.new(2, 4, 380) } } do
		part({ Name = "Barrier", Position = d[1], Size = d[2], Material = Enum.Material.Concrete, Color = barrier, Parent = map })
		part({ Name = "InvisibleWall", Position = d[1] + Vector3.new(0, 40, 0), Size = d[2] + Vector3.new(0, 76, 0), Transparency = 1, Parent = map })
	end
	kerb(map, Vector3.new(-220, 4.2, -190), Vector3.new(220, 4.2, -190), 2.2)
	kerb(map, Vector3.new(-220, 4.2, 190), Vector3.new(220, 4.2, 190), 2.2)

	-- grandstands behind the barriers at both ends
	grandstand(map, -205, 1)
	grandstand(map, 205, -1)

	-- floodlight towers
	for _, p in { Vector3.new(-212, 0, -182), Vector3.new(212, 0, -182), Vector3.new(-212, 0, 182), Vector3.new(212, 0, 182), Vector3.new(-212, 0, 0), Vector3.new(212, 0, 0) } do
		floodlight(map, p, Vector3.new(0, 0, p.Z * 0.5))
	end
	-- tire stacks on the grass corners
	for _, x in { -50, 50 } do
		for _, z in { -182, 182 } do
			for i = 0, 2 do
				tireStack(map, Vector3.new(x - math.sign(x) * i * 3.6, 0, z), 3)
			end
		end
	end

	-- start / finish line across the main straight with an overhead gantry
	local lineZ = 60
	for i = 0, 13 do
		for j = 0, 1 do
			part({ Name = "Checker", Size = Vector3.new(2, 0.06, 2), Position = Vector3.new(-13 + i * 2, 0.24, lineZ + j * 2), Color = (i + j) % 2 == 0 and Color3.new(1, 1, 1) or Color3.new(0.05, 0.05, 0.05), CanCollide = false, Parent = map })
		end
	end
	for _, x in { -STRAIGHT_HALF - 3, STRAIGHT_HALF + 3 } do
		part({ Name = "GantryLeg", Size = Vector3.new(2, 20, 2), Position = Vector3.new(x, 10, lineZ + 1), Material = Enum.Material.Metal, Color = Color3.fromRGB(60, 60, 66), Parent = map })
	end
	local gantryPos = Vector3.new(0, 20, lineZ + 1)
	local gantry = part({ Name = "Gantry", Size = Vector3.new(STRAIGHT_HALF * 2 + 8, 4, 2), CFrame = CFrame.lookAt(gantryPos, gantryPos + Vector3.new(0, 0, -1)), Material = Enum.Material.Metal, Color = Color3.fromRGB(25, 25, 28), Parent = map })
	sign(gantry, Enum.NormalId.Front, "START ▮▯ FINISH", Theme.White, 12)
	sign(gantry, Enum.NormalId.Back, "START ▮▯ FINISH", Theme.White, 12)
end

local function buildBase(index, side, z)
	local base = Instance.new("Model")
	base.Name = "Base" .. index
	base:SetAttribute("Side", side)
	base:SetAttribute("OwnerUserId", 0)
	base.Parent = map.Bases

	local cx = side * 150
	-- Pit garage: epoxy floor, side walls, roof canopy and a garage number
	local floor = part({ Name = "BaseFloor", Size = Vector3.new(100, 1, MapBuilder.BASE_WIDTH), Position = Vector3.new(cx, 0.5, z), Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(70, 74, 82), Parent = base })
	base.PrimaryPart = floor
	for _, dz in { -MapBuilder.BASE_WIDTH / 2, MapBuilder.BASE_WIDTH / 2 } do
		part({ Name = "Border", Size = Vector3.new(100, 0.3, 0.6), Position = Vector3.new(cx, 1.1, z + dz), Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(255, 210, 0), CanCollide = false, Parent = base })
		part({ Name = "GarageWall", Size = Vector3.new(40, 36, 1.5), Position = Vector3.new(side * 180, 19, z + dz), Material = Enum.Material.Concrete, Color = Color3.fromRGB(215, 218, 224), Parent = base })
		part({ Name = "GarageStripe", Size = Vector3.new(40, 2, 1.7), Position = Vector3.new(side * 180, 30, z + dz), Material = Enum.Material.SmoothPlastic, Color = KERB_RED, Parent = base })
	end
	part({ Name = "GarageRoof", Size = Vector3.new(44, 1.5, MapBuilder.BASE_WIDTH + 2), Position = Vector3.new(side * 180, 37.5, z), Material = Enum.Material.Metal, Color = Color3.fromRGB(40, 42, 48), Parent = base })
	local numPos = Vector3.new(side * 158.5, 34, z)
	local numBoard = part({ Name = "GarageNumber", Size = Vector3.new(14, 5, 0.5), CFrame = CFrame.lookAt(numPos, numPos + Vector3.new(-side, 0, 0)), Color = Color3.fromRGB(20, 20, 24), Parent = base })
	sign(numBoard, Enum.NormalId.Front, "PIT " .. index, Color3.fromRGB(255, 210, 0), 20)
	-- pit-box markings on the floor
	part({ Name = "PitBoxLine", Size = Vector3.new(0.6, 0.05, MapBuilder.BASE_WIDTH - 4), Position = Vector3.new(side * 101.5, 1.02, z), Color = KERB_WHITE, CanCollide = false, Parent = base })
	tireStack(base, Vector3.new(side * 196, 1, z - 39), 4)
	tireStack(base, Vector3.new(side * 196, 1, z + 39), 4)

	-- Dual brand showcase wall, facing the center of the room
	local wallPos = Vector3.new(side * 196, 18, z)
	local wall = part({ Name = "Showcase", Size = Vector3.new(72, 34, 2), CFrame = CFrame.lookAt(wallPos, wallPos + Vector3.new(-side, 0, 0)), Color = Color3.fromRGB(12, 14, 22), Parent = base })
	local frameTrim = part({ Name = "ShowcaseTrim", Size = Vector3.new(74, 36, 1), CFrame = wall.CFrame * CFrame.new(0, 0, 1.2), Material = Enum.Material.Neon, Color = Theme.Gold, CanCollide = false, Parent = base })
	frameTrim.CanQuery = false

	-- big page arrow tiles (< >) on both sides of the wall
	for _, info in { { "PrevPage", -1, "<" }, { "NextPage", 1, ">" } } do
		local p = part({ Name = info[1], Size = Vector3.new(5, 9, 1), CFrame = wall.CFrame * CFrame.new(info[2] * 39, -4, -1), Material = Enum.Material.Neon, Color = Theme.White, Parent = base })
		sign(p, Enum.NormalId.Front, info[3], Theme.Black, 30)
		local cd = Instance.new("ClickDetector")
		cd.MaxActivationDistance = 50
		cd.Parent = p
	end

	-- floating owner plaque above the wall
	local plaque = part({ Name = "OwnerSign", Size = Vector3.new(30, 6, 0.5), CFrame = wall.CFrame * CFrame.new(0, 22, 0), Color = Theme.Panel, CanCollide = false, Parent = base })
	part({ Name = "OwnerSignTrim", Size = Vector3.new(31, 7, 0.3), CFrame = plaque.CFrame * CFrame.new(0, 0, 0.4), Material = Enum.Material.Neon, Color = Theme.Gold, CanCollide = false, Parent = base })

	-- Two display pedestals: Favorite & Best
	for _, info in { { "FavoritePedestal", -1, "FAVORITE" }, { "BestPedestal", 1, "BEST" } } do
		local pz = z - 33 -- both pedestals stand along the side opposite the conveyor
		local pedPos = Vector3.new(side * (info[2] < 0 and 164 or 182), 1, pz)
		part({ Name = info[1] .. "Base", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 12, 12), CFrame = CFrame.new(pedPos + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Neon, Color = Theme.Gold, Parent = base })
		local panelPos = pedPos + Vector3.new(0, 10, 0)
		local panel = part({ Name = info[1], Size = Vector3.new(10, 14, 0.5), CFrame = CFrame.lookAt(panelPos, Vector3.new(side * 120, panelPos.Y, z)), Transparency = 1, CanCollide = false, Parent = base })
		local titlePos = panelPos + Vector3.new(0, 8.5, 0)
		local title = part({ Name = info[1] .. "Title", Size = Vector3.new(10, 2, 0.3), CFrame = CFrame.lookAt(titlePos, Vector3.new(side * 120, titlePos.Y, z)), Transparency = 1, CanCollide = false, Parent = base })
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

	-- Free placement zone: drop packs anywhere inside the dashed box
	local zw = Placement.MaxX - Placement.MinX + Placement.SizeX
	local zd = Placement.MaxZ - Placement.MinZ + Placement.SizeZ
	local zoneCx = side * (150 + (Placement.MinX + Placement.MaxX) / 2)
	local zoneCz = z + (Placement.MinZ + Placement.MaxZ) / 2
	local zone = part({ Name = "PlaceZone", Size = Vector3.new(zw, 0.1, zd), Position = Vector3.new(zoneCx, 1.03, zoneCz), Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(25, 120, 60), Transparency = 0.75, CanCollide = false, Parent = base })
	zone.CastShadow = false
	for _, dz in { -1, 1 } do
		part({ Name = "ZoneEdge", Size = Vector3.new(zw, 0.12, 0.5), Position = Vector3.new(zoneCx, 1.06, zoneCz + dz * zd / 2), Material = Enum.Material.Neon, Color = Theme.Green, CanCollide = false, CanQuery = false, Parent = base })
	end
	for _, dx in { -1, 1 } do
		part({ Name = "ZoneEdge", Size = Vector3.new(0.5, 0.12, zd), Position = Vector3.new(zoneCx + dx * zw / 2, 1.06, zoneCz), Material = Enum.Material.Neon, Color = Theme.Green, CanCollide = false, CanQuery = false, Parent = base })
	end
	local zoneGui = Instance.new("BillboardGui")
	zoneGui.Name = "ZoneGui"
	zoneGui.Size = UDim2.fromOffset(260, 60)
	zoneGui.StudsOffset = Vector3.new(0, 9, 0)
	zoneGui.MaxDistance = 90
	zoneGui.Parent = zone
	for i, info in { { "Count", "PACKS 0/4", Theme.Green }, { "Hint", "+1 limit every 5 cards", Theme.White } } do
		local t = Instance.new("TextLabel")
		t.Name = info[1]
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, i == 1 and 0.6 or 0.4)
		t.Position = UDim2.fromScale(0, i == 1 and 0 or 0.6)
		t.Font = Theme.Font
		t.TextScaled = true
		t.Text = info[2]
		t.TextColor3 = info[3]
		local s = Instance.new("UIStroke")
		s.Thickness = 2
		s.Parent = t
		t.Parent = zoneGui
	end

	-- Station consoles along the side wall opposite the conveyor, facing into the pit
	local function console(name, u, color, title, icon)
		local pos = Vector3.new(side * u, 1, z - 36)
		local cf = CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1))
		local body = part({ Name = name, Size = Vector3.new(6, 4.5, 3), CFrame = cf * CFrame.new(0, 2.25, 0), Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(24, 26, 36), Parent = base })
		part({ Name = name .. "Glow", Size = Vector3.new(6.4, 0.3, 3.4), CFrame = cf * CFrame.new(0, 0.15, 0), Material = Enum.Material.Neon, Color = color, CanCollide = false, Parent = base })
		part({ Name = name .. "Stripe", Size = Vector3.new(6.05, 0.4, 3.05), CFrame = cf * CFrame.new(0, 3.2, 0), Material = Enum.Material.Neon, Color = color, CanCollide = false, Parent = base })
		-- slanted screen on top, tilted toward the player
		local screen = part({ Name = name .. "Screen", Size = Vector3.new(5.6, 0.3, 3.2), CFrame = cf * CFrame.new(0, 4.75, -0.2) * CFrame.Angles(math.rad(-35), 0, 0), Material = Enum.Material.Glass, Color = Color3.fromRGB(10, 12, 20), Parent = base })
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Top
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 40
		sg.LightInfluence = 0
		sg.Parent = screen
		local bg = Instance.new("Frame")
		bg.Size = UDim2.fromScale(1, 1)
		bg.BackgroundColor3 = Color3.fromRGB(10, 14, 26)
		bg.BorderSizePixel = 0
		bg.Parent = sg
		local st = Instance.new("UIStroke")
		st.Thickness = 6
		st.Color = color
		st.Parent = bg
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(0.9, 0.8)
		t.Position = UDim2.fromScale(0.05, 0.1)
		t.Font = Theme.Font
		t.TextScaled = true
		t.Text = icon
		t.TextColor3 = color
		t.Parent = bg
		-- tall back panel with a glowing marquee
		part({ Name = name .. "Trim", Size = Vector3.new(6.4, 6.4, 0.4), CFrame = cf * CFrame.new(0, 7.2, 1.75), Material = Enum.Material.Neon, Color = color, CanCollide = false, Parent = base })
		local panel = part({ Name = name .. "Panel", Size = Vector3.new(6, 6, 0.6), CFrame = cf * CFrame.new(0, 7.2, 1.4), Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(16, 18, 28), Parent = base })
		sign(panel, Enum.NormalId.Front, title, color, 30)
		return body
	end
	prompt(console("UpgradeStation", 108, Theme.Green, "UPGRADES", "⬆"), "Upgrades", "Base", Enum.KeyCode.E, "UpgradePrompt")
	prompt(console("GradingStation", 117, Theme.Purple, "CARD GRADING", "★"), "Grade Cards", "Re-roll mutations", Enum.KeyCode.E, "GradingPrompt")

	-- Cash collect pad: income piles up here until the owner steps on it
	local collect = part({ Name = "CollectPad", Size = Vector3.new(9, 0.6, 9), Position = Vector3.new(side * 106, 1.3, z + 22), Material = Enum.Material.Neon, Color = Theme.Green, Parent = base })
	local collectGui = Instance.new("BillboardGui")
	collectGui.Name = "CollectGui"
	collectGui.Size = UDim2.fromOffset(220, 70)
	collectGui.StudsOffset = Vector3.new(0, 5, 0)
	collectGui.MaxDistance = 90
	collectGui.Parent = collect
	for i, info in { { "Amount", "$0", Theme.Green }, { "Hint", "STEP HERE TO COLLECT", Theme.White } } do
		local t = Instance.new("TextLabel")
		t.Name = info[1]
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, i == 1 and 0.62 or 0.38)
		t.Position = UDim2.fromScale(0, i == 1 and 0 or 0.62)
		t.Font = Theme.Font
		t.TextScaled = true
		t.Text = info[2]
		t.TextColor3 = info[3]
		local s = Instance.new("UIStroke")
		s.Thickness = 2.5
		s.Parent = t
		t.Parent = collectGui
	end

	-- Open-all pad: step on it to open every ready pack
	local openAll = part({ Name = "OpenAllPad", Size = Vector3.new(7, 0.6, 7), Position = Vector3.new(side * 106, 1.3, z + 12), Material = Enum.Material.Neon, Color = Theme.Cyan, Parent = base })
	local oaPos = openAll.Position + Vector3.new(0, 4.5, 0)
	local oaSign = part({ Name = "OpenAllSign", Size = Vector3.new(8, 2.2, 0.3), CFrame = CFrame.lookAt(oaPos, oaPos + Vector3.new(-side, 0, 0)), Transparency = 1, CanCollide = false, Parent = base })
	sign(oaSign, Enum.NormalId.Front, "OPEN ALL PACKS", Theme.Cyan, 30)
	sign(oaSign, Enum.NormalId.Back, "OPEN ALL PACKS", Theme.Cyan, 30)

	-- Free reward stand (in front of the showcase)
	local gift = part({ Name = "FreeReward", Size = Vector3.new(4, 4, 4), Position = Vector3.new(side * 106, 3, z + 35), Material = Enum.Material.Neon, Color = Theme.Gold, Parent = base })
	part({ Name = "FreeRewardRibbon", Size = Vector3.new(4.2, 4.2, 0.8), Position = gift.Position, Material = Enum.Material.Neon, Color = Theme.Red, CanCollide = false, Parent = base })
	part({ Name = "FreeRewardBase", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 8, 8), CFrame = CFrame.new(gift.Position.X, 1.2, gift.Position.Z) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Neon, Color = Theme.Purple, Parent = base })
	local giftGui = Instance.new("BillboardGui")
	giftGui.Name = "RewardGui"
	giftGui.Size = UDim2.fromOffset(180, 56)
	giftGui.StudsOffset = Vector3.new(0, 4.5, 0)
	giftGui.MaxDistance = 80
	giftGui.Parent = gift
	for i, info in { { "Title", "FREE REWARD", Theme.Gold }, { "Timer", "READY!", Theme.Green } } do
		local t = Instance.new("TextLabel")
		t.Name = info[1]
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 0.5)
		t.Position = UDim2.fromScale(0, (i - 1) * 0.5)
		t.Font = Theme.Font
		t.TextScaled = true
		t.Text = info[2]
		t.TextColor3 = info[3]
		local s = Instance.new("UIStroke")
		s.Thickness = 2
		s.Parent = t
		t.Parent = giftGui
	end
	prompt(gift, "Claim", "Free Reward", Enum.KeyCode.E, "RewardPrompt")

	-- Spawn point for the owner
	local spawnPos = Vector3.new(side * 108, 4, z)
	local sp = part({ Name = "SpawnPoint", Size = Vector3.new(1, 1, 1), CFrame = CFrame.lookAt(spawnPos, spawnPos + Vector3.new(side, 0, 0)), Transparency = 1, CanCollide = false, CanQuery = false, Parent = base })
	sp:SetAttribute("Zone", "Base")

	-- This base's own conveyor, inside the pit along one side wall. Packs ride from the entrance
	-- toward the showcase and face the middle of the base.
	local BELT_LEN = 74
	local beltCenter = Vector3.new(side * 151, 1, z + 35)
	local belt = part({ Name = "Conveyor", Size = Vector3.new(8, 1, BELT_LEN), CFrame = CFrame.lookAt(beltCenter, beltCenter + Vector3.new(side, 0, 0)), Material = Enum.Material.DiamondPlate, Color = Color3.fromRGB(45, 48, 60), Parent = base })
	for _, dx in { -4.3, 4.3 } do
		part({ Name = "Rail", Size = Vector3.new(0.6, 1.6, BELT_LEN), CFrame = belt.CFrame * CFrame.new(dx, 0.6, 0), Material = Enum.Material.Neon, Color = Theme.Gold, Parent = base })
	end
	-- white chevrons pointing in the travel direction
	for dz = -BELT_LEN / 2 + 4, BELT_LEN / 2 - 4, 8 do
		for _, dx in { -1, 1 } do
			local c = part({ Name = "Chevron", Size = Vector3.new(0.5, 0.1, 3), CFrame = belt.CFrame * CFrame.new(dx * 1.1, 0.55, dz) * CFrame.Angles(0, math.rad(dx * 40), 0), Material = Enum.Material.Neon, Color = Theme.White, CanCollide = false, CanQuery = false, Parent = base })
			c.CastShadow = false
		end
	end
	-- end bumpers
	for _, dz in { -1, 1 } do
		part({ Name = "BeltBumper", Size = Vector3.new(10, 2.4, 1.2), CFrame = belt.CFrame * CFrame.new(0, 0.9, dz * (BELT_LEN / 2 + 0.6)), Material = Enum.Material.SmoothPlastic, Color = dz > 0 and KERB_RED or KERB_WHITE, Parent = base })
	end
	-- floating pack-tier signs with light beams above the belt
	for i, info in { { "STANDARD", "any card", Theme.Green }, { "GOLD  x5 $", "Gold+ card", Theme.Gold }, { "DIAMOND  x20 $", "Diamond+ card", Theme.Cyan } } do
		local pos = Vector3.new(side * (125 + (i - 1) * 25), 15, z + 35)
		local board = part({ Name = "TierSign", Size = Vector3.new(12, 4, 0.3), CFrame = CFrame.lookAt(pos, pos + Vector3.new(0, 0, -1)), Transparency = 1, CanCollide = false, CanQuery = false, Parent = base })
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 30
		gui.LightInfluence = 0
		gui.Parent = board
		for row, text in { info[1], info[2] } do
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.Size = UDim2.fromScale(1, row == 1 and 0.6 or 0.4)
			t.Position = UDim2.fromScale(0, row == 1 and 0 or 0.6)
			t.Font = Theme.Font
			t.TextScaled = true
			t.Text = text
			t.TextColor3 = row == 1 and info[3] or Theme.White
			local s = Instance.new("UIStroke")
			s.Thickness = 2
			s.Parent = t
			t.Parent = gui
		end
		local beam = part({ Name = "TierBeam", Size = Vector3.new(2.2, 12, 2.2), Position = Vector3.new(pos.X, 7, z + 39.3), Material = Enum.Material.Neon, Color = info[3], Transparency = 0.6, CanCollide = false, CanQuery = false, Parent = base })
		beam.CastShadow = false
	end
	-- owner sign over the belt entrance, facing the pit lane
	local ownerPos = Vector3.new(side * 112, 9, z + 35)
	local ownerBoard = part({ Name = "ConveyorSign", Size = Vector3.new(12, 3, 0.4), CFrame = CFrame.lookAt(ownerPos, ownerPos + Vector3.new(-side, 0, 0)), Color = Theme.Panel, CanCollide = false, Parent = base })
	local _, ownerText = sign(ownerBoard, Enum.NormalId.Front, "PIT " .. index .. " CONVEYOR", Theme.Gold, 30)
	ownerText.Name = "OwnerText"
	for _, dz in { -5.6, 5.6 } do
		part({ Name = "ConveyorSignPost", Size = Vector3.new(0.4, 8, 0.4), Position = Vector3.new(side * 112, 4, z + 35 + dz), Material = Enum.Material.Metal, Color = Color3.fromRGB(80, 80, 88), Parent = base })
	end
	return base
end

local function buildHub()
	local hub = Instance.new("Folder")
	hub.Name = "Hub"
	hub.Parent = map

	-- PLAZA (center)
	part({ Name = "PlazaFloor", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 64, 64), CFrame = CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Asphalt, Color = Color3.fromRGB(32, 32, 36), Parent = hub })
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
	-- Winners podium backdrop with a trophy on top
	local backPos = Vector3.new(0, 11, -36)
	local backdrop = part({ Name = "PodiumBackdrop", Size = Vector3.new(22, 20, 1), CFrame = CFrame.lookAt(backPos, backPos + Vector3.new(0, 0, 1)), Color = Color3.fromRGB(20, 20, 24), Parent = hub })
	sign(backdrop, Enum.NormalId.Front, "WINNERS\nPODIUM", Theme.Gold, 12)
	part({ Name = "TrophyCup", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 4, 4), CFrame = CFrame.new(0, 24, -36) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Metal, Color = Theme.Gold, Parent = hub })
	part({ Name = "TrophyStem", Size = Vector3.new(1, 2.5, 1), Position = Vector3.new(0, 21.2, -36), Material = Enum.Material.Metal, Color = Theme.Gold, Parent = hub })
	-- Top-3 player statue pedestals (#2, #1, #3)
	local statues = Instance.new("Folder")
	statues.Name = "Statues"
	statues.Parent = hub
	for _, info in { { 2, -10, 1.5, Color3.fromRGB(200, 205, 215) }, { 1, 0, 3, Theme.Gold }, { 3, 10, 1, Color3.fromRGB(205, 127, 50) } } do
		local h = info[3]
		local ped = part({ Name = "Pedestal" .. info[1], Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 7, 7), CFrame = CFrame.new(info[2], 1 + h / 2, -30) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Neon, Color = info[4], Parent = statues })
		ped:SetAttribute("Rank", info[1])
	end

	-- PIT SHOP / CARD MARKET (z = -130): a pit-wall garage with a counter and a canopy
	part({ Name = "MarketFloor", Size = Vector3.new(60, 1, 44), Position = Vector3.new(0, 0.5, -130), Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(60, 50, 80), Parent = hub })
	part({ Name = "MarketTrim", Size = Vector3.new(62, 0.8, 46), Position = Vector3.new(0, 0.4, -130), Material = Enum.Material.Neon, Color = Theme.Purple, Parent = hub })
	part({ Name = "ShopBackWall", Size = Vector3.new(50, 22, 2), Position = Vector3.new(0, 11, -150), Material = Enum.Material.Concrete, Color = Color3.fromRGB(215, 218, 224), Parent = hub })
	part({ Name = "ShopCanopy", Size = Vector3.new(54, 1.2, 16), CFrame = CFrame.new(0, 22, -143) * CFrame.Angles(math.rad(-8), 0, 0), Material = Enum.Material.Metal, Color = Theme.Purple, Parent = hub })
	for _, x in { -22, 22 } do
		part({ Name = "CanopyPost", Size = Vector3.new(1, 21, 1), Position = Vector3.new(x, 10.5, -136), Material = Enum.Material.Metal, Color = Color3.fromRGB(150, 150, 155), Parent = hub })
	end
	-- racks of tires and fuel cans behind the counter
	for x = -18, 18, 6 do
		tireStack(hub, Vector3.new(x, 1, -147), x % 12 == 0 and 4 or 3)
	end
	local counter = part({ Name = "MarketCounter", Size = Vector3.new(30, 5, 4), Position = Vector3.new(0, 3.5, -140), Material = Enum.Material.Neon, Color = Theme.Purple, Parent = hub })
	local mSignPos = Vector3.new(0, 16, -148.5)
	local mSign = part({ Name = "MarketSign", Size = Vector3.new(36, 8, 1), CFrame = CFrame.lookAt(mSignPos, mSignPos + Vector3.new(0, 0, 1)), Color = Theme.Panel, Parent = hub })
	local _, mText = sign(mSign, Enum.NormalId.Front, "PIT SHOP · CARD MARKET", Theme.Purple, 20)
	mText.Name = "Title"
	local timerPos = Vector3.new(0, 10.5, -148.5)
	local timer = part({ Name = "MarketTimer", Size = Vector3.new(24, 3, 1), CFrame = CFrame.lookAt(timerPos, timerPos + Vector3.new(0, 0, 1)), Color = Theme.Panel, Parent = hub })
	local _, tText = sign(timer, Enum.NormalId.Front, "Restock in --:--", Theme.White, 20)
	tText.Name = "Timer"
	prompt(counter, "Open Market", "Card Market", Enum.KeyCode.E, "MarketPrompt").MaxActivationDistance = 16
	local marketPoint = part({ Name = "MarketPoint", Size = Vector3.new(1, 1, 1), CFrame = CFrame.lookAt(Vector3.new(0, 4, -128), Vector3.new(0, 4, -140)), Transparency = 1, CanCollide = false, CanQuery = false, Parent = hub })
	marketPoint:SetAttribute("Zone", "Market")

	-- DRAG STRIP (Speed Dungeon, z = +130): two drag lanes and a start-light tree
	part({ Name = "DungeonFloor", Size = Vector3.new(60, 1, 44), Position = Vector3.new(0, 0.5, 130), Material = Enum.Material.Asphalt, Color = Color3.fromRGB(30, 30, 34), Parent = hub })
	part({ Name = "DungeonTrim", Size = Vector3.new(62, 0.8, 46), Position = Vector3.new(0, 0.4, 130), Material = Enum.Material.Neon, Color = Theme.Red, Parent = hub })
	for _, x in { -18, 0, 18 } do
		part({ Name = "DragLaneLine", Size = Vector3.new(0.6, 0.05, 42), Position = Vector3.new(x, 1.03, 130), Color = x == 0 and Color3.fromRGB(255, 210, 0) or KERB_WHITE, CanCollide = false, Parent = hub })
	end
	for i = 0, 14 do
		part({ Name = "DragStartChecker", Size = Vector3.new(2.4, 0.06, 2), Position = Vector3.new(-17 + i * 2.4, 1.04, 117), Color = i % 2 == 0 and Color3.new(1, 1, 1) or Color3.new(0.05, 0.05, 0.05), CanCollide = false, Parent = hub })
	end
	-- start-light "tree" between the lanes
	part({ Name = "TreePole", Size = Vector3.new(1, 14, 1), Position = Vector3.new(0, 8, 119), Material = Enum.Material.Metal, Color = Color3.fromRGB(60, 60, 66), Parent = hub })
	for i, c in { Color3.fromRGB(255, 40, 40), Color3.fromRGB(255, 200, 0), Color3.fromRGB(255, 200, 0), Color3.fromRGB(40, 255, 90) } do
		for _, dx in { -1.3, 1.3 } do
			part({ Name = "TreeLight", Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), Position = Vector3.new(dx, 15.5 - i * 1.7, 118.6), Material = Enum.Material.Neon, Color = c, CanCollide = false, Parent = hub })
		end
	end
	for _, x in { -30.5, 30.5 } do
		part({ Name = "GatePillar", Size = Vector3.new(3, 26, 3), Position = Vector3.new(x, 13, 150), Material = Enum.Material.Metal, Color = Color3.fromRGB(60, 60, 66), Parent = hub })
	end
	local gateTopPos = Vector3.new(0, 26, 150)
	local gateTop = part({ Name = "GateTop", Size = Vector3.new(58, 6, 2), CFrame = CFrame.lookAt(gateTopPos, gateTopPos + Vector3.new(0, 0, -1)), Color = Theme.Panel, Parent = hub })
	sign(gateTop, Enum.NormalId.Front, "DRAG STRIP · SPEED DUNGEON", Theme.Red, 15)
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
