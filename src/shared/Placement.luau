--!strict
-- Free pack placement inside your own base. Positions are stored in base-local coordinates
-- (lx = outward from the track, lz = along the base) so they survive moving to a different base/side.

local Placement = {}

-- placement area on the base floor (relative to BaseFloor center)
-- (tile centres; the zone edges stay fixed: X -48.9..42.9, Z -35.4..38.4)
Placement.MinX = -46.1
Placement.MaxX = 40.1
Placement.MinZ = -29.2
Placement.MaxZ = 32.2
-- floor card tile size, and its footprint (world X / Z) used for overlap checks
-- long slim pack (about 1 : 2, like a real foil pack) lying along Z
Placement.TileX = 5.5
Placement.TileZ = 12
Placement.SizeX = 5.9
Placement.SizeZ = 12.4

function Placement.toLocal(base: Model, pos: Vector3): (number, number)
	local floor = base:FindFirstChild("BaseFloor") :: BasePart
	local side = base:GetAttribute("Side") :: number
	return (pos.X - floor.Position.X) * side, pos.Z - floor.Position.Z
end

function Placement.toWorld(base: Model, lx: number, lz: number): Vector3
	local floor = base:FindFirstChild("BaseFloor") :: BasePart
	local side = base:GetAttribute("Side") :: number
	return Vector3.new(floor.Position.X + lx * side, floor.Position.Y + floor.Size.Y / 2, floor.Position.Z + lz)
end

function Placement.inZone(lx: number, lz: number): boolean
	return lx >= Placement.MinX and lx <= Placement.MaxX and lz >= Placement.MinZ and lz <= Placement.MaxZ
end

-- `others` is a list of {lx, lz}
function Placement.overlaps(lx: number, lz: number, others: { { number } }): boolean
	for _, o in others do
		if math.abs(o[1] - lx) < Placement.SizeX and math.abs(o[2] - lz) < Placement.SizeZ then
			return true
		end
	end
	return false
end

function Placement.isFree(lx: number, lz: number, others: { { number } }): boolean
	return Placement.inZone(lx, lz) and not Placement.overlaps(lx, lz, others)
end

-- First free spot on a tidy grid (used by Auto-Place and old saves that have no position).
function Placement.findFree(others: { { number } }): (number?, number?)
	local lx = Placement.MinX
	while lx <= Placement.MaxX do
		local lz = Placement.MinZ
		while lz <= Placement.MaxZ do
			if not Placement.overlaps(lx, lz, others) then
				return lx, lz
			end
			lz += Placement.SizeZ + 0.3
		end
		lx += Placement.SizeX + 0.4
	end
	return nil, nil
end

return Placement
