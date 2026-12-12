--!nonstrict
-- Window manager: one popup window at a time, rebuilt when state changes while open.

local Theme = require(game:GetService("ReplicatedStorage").Shared.Theme)
local Util = require(script.Parent.Util)
local State = require(script.Parent.State)

local Windows = {}

local screen
local registry = {} -- [name] = { module, frame, content }
local current
local lastVersion = -1
local pendingRefresh = false

function Windows.init(gui)
	screen = gui
	State.onChange(function()
		pendingRefresh = true
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			if pendingRefresh and current then
				pendingRefresh = false
				if State.version ~= lastVersion then
					Windows.refresh()
				end
			end
		end
	end)
end

-- module: { title, color, size (Vector2 px), build(content, window), refresh?(content, window) }
function Windows.register(name, module)
	local size = module.size or Vector2.new(820, 560)
	local frame = Util.panel(screen, {
		Name = name .. "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromOffset(size.X, size.Y),
		Visible = false,
		ZIndex = 20,
	}, module.color or Theme.Cyan)
	Util.text(frame, {
		Text = module.title,
		TextColor3 = module.color or Theme.Cyan,
		Size = UDim2.new(1, -120, 0, 44),
		Position = UDim2.fromOffset(16, 8),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 21,
	})
	Util.button(frame, {
		Text = "X",
		Color = Theme.Red,
		Size = UDim2.fromOffset(44, 44),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 8),
		ZIndex = 22,
	}, function()
		Windows.close()
	end)
	local content = Util.new("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, 60),
		Size = UDim2.new(1, -28, 1, -74),
		ZIndex = 21,
		Parent = frame,
	})
	registry[name] = { module = module, frame = frame, content = content, built = false }
end

function Windows.refresh()
	local w = current and registry[current]
	if not w or not State.data then
		return
	end
	lastVersion = State.version
	if w.module.refresh and w.built then
		w.module.refresh(w.content, w)
	else
		-- keep scroll positions across rebuilds (ScrollingFrames are matched by Name)
		local scrolls = {}
		for _, d in w.content:GetDescendants() do
			if d:IsA("ScrollingFrame") then
				scrolls[d.Name] = d.CanvasPosition
			end
		end
		Util.clear(w.content)
		w.state = w.state or {}
		w.module.build(w.content, w)
		w.built = not not w.module.refresh
		task.defer(function()
			for _, d in w.content:GetDescendants() do
				if d:IsA("ScrollingFrame") and scrolls[d.Name] then
					d.CanvasPosition = scrolls[d.Name]
				end
			end
		end)
	end
end

function Windows.open(name)
	if current and current ~= name then
		registry[current].frame.Visible = false
	end
	local w = registry[name]
	if not w then
		return
	end
	current = name
	w.frame.Visible = true
	w.built = false
	if w.module.onOpen then
		w.module.onOpen(w.content, w)
	end
	Windows.refresh()
end

function Windows.close()
	if current then
		local w = registry[current]
		w.frame.Visible = false
		if w.module.onClose then
			w.module.onClose(w.content, w)
		end
	end
	current = nil
end

function Windows.toggle(name)
	if current == name then
		Windows.close()
	else
		Windows.open(name)
	end
end

function Windows.current()
	return current
end

return Windows
