--!nonstrict
-- UI construction helpers in the Neon Arcade style.

local Theme = require(game:GetService("ReplicatedStorage").Shared.Theme)

local Util = {}

function Util.new(className, props, children)
	local inst = Instance.new(className)
	local parent
	for k, v in props or {} do
		if k == "Parent" then
			parent = v
		else
			inst[k] = v
		end
	end
	for _, c in children or {} do
		c.Parent = inst
	end
	inst.Parent = parent
	return inst
end

function Util.stroke(inst, color, thickness)
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.Black
	s.Thickness = thickness or 2
	if inst:IsA("GuiButton") or inst:IsA("Frame") or inst:IsA("ScrollingFrame") then
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	end
	s.Parent = inst
	return s
end

function Util.corner(inst, px)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px or 10)
	c.Parent = inst
	return c
end

function Util.padding(inst, px)
	local p = Instance.new("UIPadding")
	local u = UDim.new(0, px)
	p.PaddingTop, p.PaddingBottom, p.PaddingLeft, p.PaddingRight = u, u, u, u
	p.Parent = inst
	return p
end

function Util.text(parent, props)
	local t = Util.new("TextLabel", {
		BackgroundTransparency = 1,
		Font = Theme.Font,
		TextScaled = true,
		TextColor3 = Theme.White,
		Parent = parent,
	})
	for k, v in props or {} do
		t[k] = v
	end
	local s = Instance.new("UIStroke")
	s.Thickness = 2
	s.Parent = t
	return t
end

function Util.panel(parent, props, accent)
	local f = Util.new("Frame", {
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = Theme.PanelTransparency,
		BorderSizePixel = 0,
		Parent = parent,
	})
	for k, v in props or {} do
		f[k] = v
	end
	Util.corner(f, 12)
	if accent then
		Util.stroke(f, accent, Theme.StrokeThickness)
	end
	return f
end

-- Neon button. props.Color = accent; onClick callback.
function Util.button(parent, props, onClick)
	local color = props.Color or Theme.Green
	local b = Util.new("TextButton", {
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		AutoButtonColor = true,
		Font = Theme.Font,
		TextScaled = true,
		TextColor3 = Theme.White,
		Text = "",
		Parent = parent,
	})
	for k, v in props do
		if k ~= "Color" then
			b[k] = v
		end
	end
	Util.corner(b, 10)
	local s = Instance.new("UIStroke")
	s.Thickness = 2
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Parent = b
	Util.padding(b, 4)
	if onClick then
		b.Activated:Connect(onClick)
	end
	return b
end

function Util.list(parent, direction, padding, align)
	return Util.new("UIListLayout", {
		FillDirection = direction or Enum.FillDirection.Vertical,
		Padding = UDim.new(0, padding or 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = align or Enum.HorizontalAlignment.Left,
		Parent = parent,
	})
end

function Util.scroll(parent, props)
	local s = Util.new("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = Theme.Cyan,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = parent,
	})
	for k, v in props or {} do
		s[k] = v
	end
	return s
end

function Util.clear(container)
	for _, c in container:GetChildren() do
		if not c:IsA("UIListLayout") and not c:IsA("UIGridLayout") and not c:IsA("UIPadding") then
			c:Destroy()
		end
	end
end

-- Progress bar; returns frame, fill
function Util.bar(parent, props, color, fraction)
	local bg = Util.new("Frame", { BackgroundColor3 = Color3.fromRGB(15, 20, 30), BorderSizePixel = 0, Parent = parent })
	for k, v in props do
		bg[k] = v
	end
	Util.corner(bg, 6)
	local fill = Util.new("Frame", {
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(math.clamp(fraction or 0, 0, 1), 1),
		Parent = bg,
	})
	Util.corner(fill, 6)
	return bg, fill
end

return Util
