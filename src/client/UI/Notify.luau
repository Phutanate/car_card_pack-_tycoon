--!nonstrict
-- Toasts (top center) and big banners (e.g. brand set 9/9 complete).

local TweenService = game:GetService("TweenService")
local Theme = require(game:GetService("ReplicatedStorage").Shared.Theme)
local Util = require(script.Parent.Util)

local Notify = {}

local holder, bannerHolder

function Notify.init(screen)
	holder = Util.new("Frame", {
		Name = "Toasts",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 90),
		Size = UDim2.fromOffset(520, 300),
		ZIndex = 50,
		Parent = screen,
	})
	Util.list(holder, Enum.FillDirection.Vertical, 6, Enum.HorizontalAlignment.Center)
	bannerHolder = Util.new("Frame", {
		Name = "Banners",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 60,
		Parent = screen,
	})
end

function Notify.toast(text, colorName)
	if not holder then
		return
	end
	local color = Theme[colorName or "White"] or Theme.White
	local f = Util.panel(holder, { Size = UDim2.fromOffset(460, 40), ZIndex = 50 }, color)
	Util.text(f, { Text = text, TextColor3 = color, Size = UDim2.new(1, -16, 1, -8), Position = UDim2.fromOffset(8, 4), ZIndex = 51 })
	task.delay(3, function()
		f:Destroy()
	end)
end

function Notify.banner(text, color)
	if not bannerHolder then
		return
	end
	local f = Util.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.18),
		Size = UDim2.new(1.2, 0, 0, 0),
		BackgroundColor3 = color or Theme.Gold,
		BorderSizePixel = 0,
		ZIndex = 60,
		Parent = bannerHolder,
	})
	Util.text(f, { Text = text, Size = UDim2.new(1, 0, 0.8, 0), Position = UDim2.fromScale(0, 0.1), ZIndex = 61 })
	TweenService:Create(f, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.new(1.2, 0, 0, 80) }):Play()
	task.delay(3.5, function()
		local t = TweenService:Create(f, TweenInfo.new(0.3), { Size = UDim2.new(1.2, 0, 0, 0) })
		t:Play()
		t.Completed:Wait()
		f:Destroy()
	end)
end

return Notify
