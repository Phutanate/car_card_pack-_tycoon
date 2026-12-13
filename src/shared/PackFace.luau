--!nonstrict
-- Prints a pack's face onto a flat part: the brand logo (ArtIds.BrandLogo) when uploaded,
-- otherwise the brand name. Gold / Diamond packs get a coloured border and a kind tag.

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
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundColor3 = pack.color
	root.BorderSizePixel = 0
	root.Parent = sg
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 150))
	grad.Rotation = 90
	grad.Parent = root

	if pack.kind ~= "Standard" then
		local border = Instance.new("UIStroke")
		border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		border.Thickness = 10
		border.Color = pack.kind == "Gold" and Theme.Gold or Theme.Cyan
		border.Parent = root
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
	tag.Position = UDim2.fromScale(0.5, 0.95)
	tag.Size = UDim2.fromScale(0.8, 0.12)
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
	for _, n in faces or { Enum.NormalId.Front, Enum.NormalId.Back } do
		face(part, n, pack)
	end
end

return PackFace
