--!nonstrict
-- Draws a flat foil pack on a part: crimped (zigzag) seals top and bottom, the body in the
-- brand colour, and the brand logo (ArtIds.BrandLogo) or the brand name. The part itself is made
-- invisible so the zigzag edges form the pack's real outline. Gold / Diamond packs get a coloured border.

local GameData = require(script.Parent.GameData)
local Theme = require(script.Parent.Theme)

local PackFace = {}

local function face(part, normal, pack)
	local brand = GameData.BrandById[pack.brand]
	local sg = Instance.new("SurfaceGui")
	sg.Name = "PackFace_" .. normal.Name
	sg.Face = normal
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 60
	sg.LightInfluence = 0.4
	sg.Parent = part

	local root = Instance.new("Frame")
	root.Name = "Pack"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = sg

	-- crimped seals: a band plus a row of diamond teeth whose outer halves make the zigzag edge
	local crimpColor = pack.kind == "Gold" and Theme.Gold
		or pack.kind == "Diamond" and Theme.Cyan
		or pack.color:Lerp(Color3.new(1, 1, 1), 0.35)
	local TEETH = 12
	local EDGE = 0.035 -- distance of the tooth tips' centre line from the top / bottom
	local BAND = 0.07
	for _, top in { true, false } do
		local band = Instance.new("Frame")
		band.Name = top and "CrimpTop" or "CrimpBottom"
		band.BorderSizePixel = 0
		band.BackgroundColor3 = crimpColor
		band.AnchorPoint = Vector2.new(0, top and 0 or 1)
		band.Position = UDim2.fromScale(0, top and EDGE or 1 - EDGE)
		band.Size = UDim2.fromScale(1, BAND)
		band.Parent = root
		for i = 0, TEETH - 1 do
			local tooth = Instance.new("Frame")
			tooth.Name = "Tooth"
			tooth.BorderSizePixel = 0
			tooth.BackgroundColor3 = crimpColor
			tooth.AnchorPoint = Vector2.new(0.5, 0.5)
			tooth.SizeConstraint = Enum.SizeConstraint.RelativeXX
			tooth.Size = UDim2.fromScale(1 / TEETH / math.sqrt(2), 1 / TEETH / math.sqrt(2))
			tooth.Position = UDim2.fromScale((i + 0.5) / TEETH, top and EDGE or 1 - EDGE)
			tooth.Rotation = 45
			tooth.Parent = root
		end
		-- pressed ribs across the seal
		for i = 1, TEETH * 2 - 1 do
			local rib = Instance.new("Frame")
			rib.Name = "Rib"
			rib.BorderSizePixel = 0
			rib.BackgroundColor3 = Color3.new(0, 0, 0)
			rib.BackgroundTransparency = 0.75
			rib.Size = UDim2.new(0, 2, 1, 0)
			rib.Position = UDim2.fromScale(i / (TEETH * 2), 0)
			rib.Parent = band
		end
	end

	-- pack body between the seals
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BorderSizePixel = 0
	body.BackgroundColor3 = pack.color
	body.Position = UDim2.fromScale(0, EDGE + BAND)
	body.Size = UDim2.fromScale(1, 1 - 2 * (EDGE + BAND))
	body.Parent = root
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 150))
	grad.Rotation = 90
	grad.Parent = body
	if pack.kind ~= "Standard" then
		local border = Instance.new("UIStroke")
		border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		border.Thickness = 8
		border.Color = crimpColor
		border.Parent = body
	end

	if brand.logo ~= "" then
		local logo = Instance.new("ImageLabel")
		logo.Name = "Logo"
		logo.BackgroundTransparency = 1
		logo.Image = brand.logo
		logo.ScaleType = Enum.ScaleType.Fit
		logo.AnchorPoint = Vector2.new(0.5, 0.5)
		logo.Position = UDim2.fromScale(0.5, 0.45)
		logo.Size = UDim2.fromScale(0.85, 0.6)
		logo.Parent = root
	else
		local name = Instance.new("TextLabel")
		name.Name = "Logo"
		name.BackgroundTransparency = 1
		name.AnchorPoint = Vector2.new(0.5, 0.5)
		name.Position = UDim2.fromScale(0.5, 0.45)
		name.Size = UDim2.fromScale(0.9, 0.25)
		name.Font = Theme.Font
		name.TextScaled = true
		name.Text = string.upper(brand.id)
		name.TextColor3 = Theme.White
		name.Parent = root
		local st = Instance.new("UIStroke")
		st.Thickness = 3
		st.Parent = name
	end

	local tag = Instance.new("TextLabel")
	tag.Name = "Kind"
	tag.BackgroundTransparency = 1
	tag.AnchorPoint = Vector2.new(0.5, 1)
	tag.Position = UDim2.fromScale(0.5, 0.87) -- just above the bottom seal
	tag.Size = UDim2.fromScale(0.8, 0.1)
	tag.Font = Theme.Font
	tag.TextScaled = true
	tag.Text = pack.kind == "Standard" and "CARD PACK" or (string.upper(pack.kind) .. " PACK")
	tag.TextColor3 = Theme.White
	tag.Parent = root
	local ts = Instance.new("UIStroke")
	ts.Thickness = 2
	ts.Parent = tag
	return sg
end

-- faces: list of Enum.NormalId to print on (default front + back)
function PackFace.apply(part, pack, faces)
	part.Transparency = 1 -- the drawn pack (with its zigzag edges) is the visible shape
	for _, n in faces or { Enum.NormalId.Front, Enum.NormalId.Back } do
		face(part, n, pack)
	end
end

return PackFace
