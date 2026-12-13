--!nonstrict
-- Modular 5-layer card (GDD section 2). Works inside ScreenGui and SurfaceGui.
-- Image ids come from shared/ArtIds.luau (see docs/CARD_ART.md).
--   ZIndex 1  Background   (by rarity / mutation)
--   ZIndex 2  Car Subject  (transparent 3/4-view PNG, shared by every frame & grade)
--   ZIndex 3  VFX Overlay  (shine / holo for high grades)
--   ZIndex 4  Rarity Frame
--   ZIndex 5  Badges & Stats (name, brand, rarity, #0x/09, Speed, $/s, Lv, EXP bar)
-- When an image id is "" a styled placeholder is drawn instead, so the game works before art is uploaded.

local GameData = require(script.Parent.GameData)
local Formulas = require(script.Parent.Formulas)
local Format = require(script.Parent.Format)
local Theme = require(script.Parent.Theme)

local CardRenderer = {}

local BACKGROUNDS = {
	-- placeholder gradients: concrete garage, neon track, hi-tech hangar, gold/holo dimension
	Common = { Color3.fromRGB(70, 72, 78), Color3.fromRGB(35, 36, 40) },
	Uncommon = { Color3.fromRGB(30, 80, 50), Color3.fromRGB(15, 30, 22) },
	Rare = { Color3.fromRGB(20, 60, 120), Color3.fromRGB(10, 18, 40) },
	Epic = { Color3.fromRGB(80, 20, 130), Color3.fromRGB(20, 5, 40) },
	Legendary = { Color3.fromRGB(150, 100, 10), Color3.fromRGB(40, 20, 0) },
	Mythic = { Color3.fromRGB(150, 30, 120), Color3.fromRGB(20, 10, 60) },
}
local MUTATION_BG = {
	Gold = { Color3.fromRGB(255, 200, 60), Color3.fromRGB(120, 70, 0) },
	Diamond = { Color3.fromRGB(120, 240, 255), Color3.fromRGB(10, 60, 110) },
	Void = { Color3.fromRGB(60, 0, 110), Color3.fromRGB(5, 0, 15) },
}

local function stroke(parent, color, thickness)
	local s = Instance.new("UIStroke")
	s.Color = color or Color3.new(0, 0, 0)
	s.Thickness = thickness or 1.5
	s.Parent = parent
	return s
end

local function label(parent, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Theme.Font
	t.TextScaled = true
	t.TextColor3 = Theme.White
	for k, v in props do
		t[k] = v
	end
	stroke(t, Color3.new(0, 0, 0), 1.2)
	t.Parent = parent
	return t
end

local function gradient(parent, a, b, rotation)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(a, b)
	g.Rotation = rotation or 90
	g.Parent = parent
	return g
end

local function corner(parent, scale)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(scale or 0.06, 0)
	c.Parent = parent
end

--[[
	opts = {
		carId: string,
		card: { level, exp, best, mutations }?,   -- nil = not owned
		mutation: string?,                        -- override shown mutation (reveal)
		income: number?,                          -- $/s to display (defaults to card base cash)
		locked: boolean?,                         -- silhouette (Index)
		compact: boolean?,                        -- hide EXP bar & speed (small slots)
		size: UDim2?, position: UDim2?, anchor: Vector2?,
	}
]]
function CardRenderer.create(opts)
	local car = GameData.CarById[opts.carId]
	local rarity = GameData.RarityById[car.rarity]
	local card = opts.card
	local mutationId = opts.mutation or (card and card.best) or "Normal"
	local mutation = GameData.MutationById[mutationId]
	local locked = opts.locked

	local root = Instance.new("Frame")
	root.Name = "Card_" .. car.id
	root.Size = opts.size or UDim2.fromScale(1, 1)
	root.Position = opts.position or UDim2.new()
	root.AnchorPoint = opts.anchor or Vector2.zero
	root.BackgroundTransparency = 1
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 0.72
	aspect.Parent = root

	-- 1. Background
	local bg = Instance.new("ImageLabel")
	bg.Name = "L1_Background"
	bg.Size = UDim2.fromScale(1, 1)
	bg.ZIndex = 1
	bg.BackgroundColor3 = Color3.new(1, 1, 1)
	bg.BorderSizePixel = 0
	bg.ScaleType = Enum.ScaleType.Crop
	local bgImage = (mutationId ~= "Normal" and mutation.background ~= "" and mutation.background) or rarity.background
	bg.Image = bgImage or ""
	if bg.Image ~= "" then
		-- real art: show it as-is (darkened for locked cards)
		bg.BackgroundColor3 = Color3.fromRGB(12, 12, 16)
		bg.ImageColor3 = locked and Color3.fromRGB(60, 60, 70) or Color3.new(1, 1, 1)
	else
		local colors = MUTATION_BG[mutationId] or BACKGROUNDS[car.rarity]
		if locked then
			colors = { Color3.fromRGB(30, 30, 36), Color3.fromRGB(12, 12, 16) }
		end
		gradient(bg, colors[1], colors[2], 90)
	end
	corner(bg)
	bg.Parent = root

	-- 2. Car subject
	local subject
	if car.image ~= "" then
		subject = Instance.new("ImageLabel")
		subject.Image = car.image
		subject.ScaleType = Enum.ScaleType.Fit
		subject.ImageColor3 = locked and Color3.new(0, 0, 0) or Color3.new(1, 1, 1)
	else
		subject = Instance.new("TextLabel")
		subject.Text = locked and "?" or "🏎️"
		subject.TextScaled = true
		subject.Font = Theme.Font
		subject.TextColor3 = locked and Color3.fromRGB(70, 70, 80) or Color3.new(1, 1, 1)
	end
	subject.Name = "L2_Car"
	subject.BackgroundTransparency = 1
	subject.Size = UDim2.fromScale(0.86, 0.42)
	subject.Position = UDim2.fromScale(0.07, 0.2)
	subject.ZIndex = 2
	subject.Parent = root

	-- 3. VFX overlay (shine for Gold, holo for Diamond/Void and Legendary+)
	if not locked and (mutationId ~= "Normal" or rarity.order >= 5) then
		local vfx = Instance.new("Frame")
		vfx.Name = "L3_VFX"
		vfx.Size = UDim2.fromScale(1, 1)
		vfx.ZIndex = 3
		vfx.BackgroundColor3 = Color3.new(1, 1, 1)
		vfx.BackgroundTransparency = 0
		vfx.BorderSizePixel = 0
		corner(vfx)
		local g = Instance.new("UIGradient")
		g.Rotation = 35
		if mutationId == "Void" or mutationId == "Diamond" or car.rarity == "Mythic" then
			g.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
				ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 230, 80)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 255, 160)),
				ColorSequenceKeypoint.new(0.75, Color3.fromRGB(80, 160, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 80, 255)),
			})
		else
			g.Color = ColorSequence.new(Color3.fromRGB(255, 240, 180))
		end
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.4, 1),
			NumberSequenceKeypoint.new(0.5, 0.65),
			NumberSequenceKeypoint.new(0.6, 1),
			NumberSequenceKeypoint.new(1, 1),
		})
		g.Parent = vfx
		vfx.Parent = root
	end

	-- 4. Rarity frame: the frame PNG (transparent window) when uploaded, otherwise a coloured border
	if rarity.frameImage ~= "" then
		local frameImg = Instance.new("ImageLabel")
		frameImg.Name = "L4_Frame"
		frameImg.Size = UDim2.fromScale(1, 1)
		frameImg.BackgroundTransparency = 1
		frameImg.ScaleType = Enum.ScaleType.Stretch
		frameImg.Image = rarity.frameImage
		frameImg.ImageColor3 = locked and Color3.fromRGB(90, 90, 100) or Color3.new(1, 1, 1)
		frameImg.ZIndex = 4
		frameImg.Parent = root
	end
	local frame = Instance.new("Frame")
	frame.Name = rarity.frameImage ~= "" and "L4_FrameStroke" or "L4_Frame"
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.ZIndex = 4
	corner(frame)
	local fs = stroke(frame, locked and Color3.fromRGB(60, 60, 70) or rarity.color, 3)
	fs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	fs.Enabled = rarity.frameImage == ""
	if not locked and car.rarity == "Mythic" then
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 255, 200)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 90, 255)),
		})
		g.Parent = fs
	end
	frame.Parent = root

	-- 5. Badges & stats
	local badges = Instance.new("Frame")
	badges.Name = "L5_Badges"
	badges.Size = UDim2.fromScale(1, 1)
	badges.BackgroundTransparency = 1
	badges.ZIndex = 5
	badges.Parent = root

	label(badges, {
		Name = "Number",
		Text = string.format("#%02d/09", car.slot),
		Size = UDim2.fromScale(0.3, 0.07),
		Position = UDim2.fromScale(0.05, 0.03),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 5,
	})
	local rarityTag = label(badges, {
		Name = "Rarity",
		Text = locked and "???" or car.rarity,
		TextColor3 = locked and Theme.Grey or rarity.color,
		Size = UDim2.fromScale(0.55, 0.07),
		Position = UDim2.fromScale(0.4, 0.03),
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 5,
	})
	rarityTag.Name = "Rarity"
	label(badges, {
		Name = "Brand",
		Text = string.upper(car.brand),
		TextColor3 = locked and Theme.Grey or GameData.BrandById[car.brand].color,
		Size = UDim2.fromScale(0.9, 0.06),
		Position = UDim2.fromScale(0.05, 0.11),
		ZIndex = 5,
	})
	label(badges, {
		Name = "CarName",
		Text = locked and "???" or car.model,
		Size = UDim2.fromScale(0.9, 0.09),
		Position = UDim2.fromScale(0.05, 0.62),
		ZIndex = 5,
	})

	if not locked then
		if mutationId ~= "Normal" then
			label(badges, {
				Name = "Mutation",
				Text = string.upper(mutationId),
				TextColor3 = mutation.color,
				Size = UDim2.fromScale(0.9, 0.06),
				Position = UDim2.fromScale(0.05, 0.18),
				ZIndex = 5,
			})
		end
		local income = opts.income or (card and Formulas.cardCash(car.id, card)) or car.baseCash
		label(badges, {
			Name = "Cash",
			Text = Format.perSec(income),
			TextColor3 = Theme.Green,
			Size = UDim2.fromScale(0.9, 0.08),
			Position = UDim2.fromScale(0.05, 0.72),
			ZIndex = 5,
		})
		if not opts.compact then
			local speed = card and Formulas.cardSpeed(car.id, card) or car.baseSpeed
			label(badges, {
				Name = "Speed",
				Text = "⚡ " .. Format.number(speed),
				Size = UDim2.fromScale(0.45, 0.06),
				Position = UDim2.fromScale(0.05, 0.81),
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 5,
			})
			local level = card and card.level or 1
			label(badges, {
				Name = "Level",
				Text = "Lv." .. level,
				TextColor3 = Theme.Cyan,
				Size = UDim2.fromScale(0.45, 0.06),
				Position = UDim2.fromScale(0.5, 0.81),
				TextXAlignment = Enum.TextXAlignment.Right,
				ZIndex = 5,
			})
			local barBg = Instance.new("Frame")
			barBg.Name = "ExpBar"
			barBg.Size = UDim2.fromScale(0.9, 0.04)
			barBg.Position = UDim2.fromScale(0.05, 0.9)
			barBg.BackgroundColor3 = Color3.fromRGB(10, 20, 30)
			barBg.BorderSizePixel = 0
			barBg.ZIndex = 5
			corner(barBg, 0.5)
			barBg.Parent = badges
			local fill = Instance.new("Frame")
			fill.Name = "Fill"
			local exp = card and card.exp or 0
			fill.Size = UDim2.fromScale(math.clamp(exp / Formulas.expToNext(level), 0, 1), 1)
			fill.BackgroundColor3 = Theme.Cyan
			fill.BorderSizePixel = 0
			fill.ZIndex = 5
			corner(fill, 0.5)
			fill.Parent = barBg
		end
	end

	return root
end

return CardRenderer
