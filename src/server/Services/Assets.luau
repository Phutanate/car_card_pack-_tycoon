--!nonstrict
-- Optional 3D models that replace the map's part placeholders.
--
-- Models are looked up by slot name in ServerStorage.MapAssets (synced by Rojo from /assets)
-- and then ServerStorage.Assets (a folder you can fill directly in Studio). If a slot has no model,
-- the builders keep using plain parts, so the game always works.
--
-- Model rules (see docs/MODEL_WISHLIST.md):
--   * pivot at the bottom-centre of the model, front facing the pivot's -Z (LookVector)
--   * parts with the attribute Tint = true are recoloured (brand colour, pack colour, ...)
--   * attribute AutoFit = false keeps the authored size instead of scaling to the slot size
--   * a Folder of models (e.g. ParkedCars) gives random variants

local ServerStorage = game:GetService("ServerStorage")

local Assets = {}

local function folders()
	local list = {}
	for _, name in { "MapAssets", "Assets" } do
		local f = ServerStorage:FindFirstChild(name)
		if f then
			table.insert(list, f)
		end
	end
	return list
end

-- Returns the asset (Model or BasePart) for a slot, or nil.
function Assets.get(name)
	for _, f in folders() do
		local a = f:FindFirstChild(name)
		if a and (a:IsA("Model") or a:IsA("BasePart")) then
			return a
		end
	end
	return nil
end

function Assets.has(name)
	return Assets.get(name) ~= nil
end

-- Variants: every Model/BasePart inside a Folder named `name`, or the single asset itself.
function Assets.variants(name)
	for _, f in folders() do
		local a = f:FindFirstChild(name)
		if a and a:IsA("Folder") then
			local list = {}
			for _, c in a:GetChildren() do
				if c:IsA("Model") or c:IsA("BasePart") then
					table.insert(list, c)
				end
			end
			if #list > 0 then
				return list
			end
		end
	end
	local single = Assets.get(name)
	return single and { single } or {}
end

local function asModel(inst)
	if inst:IsA("Model") then
		return inst
	end
	local m = Instance.new("Model")
	m.Name = inst.Name
	inst.Parent = m
	m.PrimaryPart = inst
	return m
end

local function prepare(source, opts)
	local model = asModel(source:Clone())
	model:SetAttribute("FromAsset", source.Name)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = not opts.weldTo
			if opts.weldTo then
				d.CanCollide = false
				d.Massless = true
			end
			if opts.noCollide then
				d.CanCollide = false
			end
			if opts.color and d:GetAttribute("Tint") then
				d.Color = opts.color
			end
		elseif d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy() -- assets are visuals only
		end
	end
	-- optional: scale the model to fit the slot size
	if opts.fit and source:GetAttribute("AutoFit") ~= false then
		local _, size = model:GetBoundingBox()
		local ratio = math.min(opts.fit.X / size.X, opts.fit.Y / size.Y, opts.fit.Z / size.Z)
		if ratio > 0 and math.abs(ratio - 1) > 0.02 then
			model:ScaleTo(model:GetScale() * ratio)
		end
	end
	return model
end

-- Places a slot model with its pivot at `cframe`. Returns the model, or nil when the slot is empty.
-- opts: fit (Vector3), color (Color3), name, noCollide, variant (Instance from Assets.variants)
function Assets.place(name, cframe, parent, opts)
	opts = opts or {}
	local source = opts.variant or Assets.get(name)
	if not source then
		return nil
	end
	local model = prepare(source, opts)
	model.Name = opts.name or name
	model:PivotTo(cframe)
	model.Parent = parent
	return model
end

-- Dresses an existing placeholder part with a slot model: the model sits on the part's bottom face,
-- and the part turns invisible but keeps its prompts, GUIs, touch and script references.
-- opts: fit (Vector3 | true = the part size), color, weld (follow a moving part), keepPart,
--       keepCollision, offset (CFrame applied to the pivot), pivot (absolute CFrame, overrides)
function Assets.dress(part, name, opts)
	opts = opts or {}
	local source = opts.variant or Assets.get(name)
	if not source then
		return nil
	end
	local fit = opts.fit == true and part.Size or opts.fit
	local model = prepare(source, { fit = fit, color = opts.color, weldTo = opts.weld and part, noCollide = opts.weld })
	model.Name = name .. "Visual"
	model:PivotTo(opts.pivot or (part.CFrame * CFrame.new(0, -part.Size.Y / 2, 0) * (opts.offset or CFrame.identity)))
	if opts.weld then
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				local w = Instance.new("WeldConstraint")
				w.Part0 = part
				w.Part1 = d
				w.Parent = d
			end
		end
	end
	model.Parent = part
	if not opts.keepPart then
		part.Transparency = 1
		if not opts.keepCollision then
			part.CanCollide = false
		end
	end
	return model
end

-- Hides a list of placeholder parts (used after a slot model replaced a group of decorative parts).
function Assets.hide(parts)
	for _, p in parts do
		if p and p:IsA("BasePart") then
			p.Transparency = 1
			p.CanCollide = false
			p.CanQuery = false
			for _, d in p:GetChildren() do
				if d:IsA("SurfaceGui") or d:IsA("Light") then
					d.Enabled = false
				end
			end
		end
	end
end

return Assets
