--[[
  PerimeterWall  (ModuleScript in ServerStorage > MapTools)
  Builds the school wall ALL AROUND the campus, in the same style as the
  old front fence (cream low wall, black metal bars, brick posts with caps).

  Before: the fence only went around the front yard (x -75..65).
  After:  one wall around everything (buildings, court, party stage, gardens),
          from x -166 to 166 and z -218 to the street at z 141.
          The front gate (x -11..11) stays open, as before.
  An invisible, taller wall stands on the same line so nobody can jump over.

  The two old SIDE fences of the front yard (x -75 and x 65) would now be in
  the middle of the campus, so they are moved to ServerStorage.MapBackup.

  Run in the Command Bar:
    require(game.ServerStorage.MapTools.PerimeterWall).run()
  Undo (removes the new wall, brings the old side fences back):
    require(game.ServerStorage.MapTools.PerimeterWall).undo()
]]

local M = {}

local WEST, EAST = -166, 166
local BACK, FRONT = -218, 141
local GATE_HALF = 11          -- the front gate opening is x -11..11
local OLD_FRONT_WEST, OLD_FRONT_EAST = -75, 65   -- where the old front fence ends

local POST_GAP = 15.75
local BAR_GAP = 1.2
local BARRIER_HEIGHT = 16

local WALL_COLOR = Color3.fromRGB(225, 214, 190)
local POST_COLOR = Color3.fromRGB(140, 82, 66)
local CAP_COLOR = Color3.fromRGB(232, 222, 200)
local METAL = Color3.fromRGB(28, 28, 30)

local function part(parent, name, size, pos, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.Position = pos
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- one straight fence from a to b (they share x or z)
local function fenceLine(parent, a, b, skipStartPost, skipEndPost)
	local alongX = math.abs(b.X - a.X) > math.abs(b.Z - a.Z)
	local length = (b - a).Magnitude
	local dir = (b - a).Unit
	local segments = math.max(1, math.ceil(length / POST_GAP))
	local step = length / segments
	local model = Instance.new("Model")
	model.Name = "Fence"
	for i = 0, segments do
		if not (i == 0 and skipStartPost) and not (i == segments and skipEndPost) then
			local c = a + dir * (step * i)
			part(model, "Post", Vector3.new(2, 6.12, 2), Vector3.new(c.X, 2.94, c.Z), POST_COLOR, Enum.Material.Brick)
			part(model, "PostCap", Vector3.new(2.4, 0.5, 2.4), Vector3.new(c.X, 6.25, c.Z), CAP_COLOR, Enum.Material.Concrete)
		end
		if i < segments then
			local s0 = a + dir * (step * i + 1)
			local s1 = a + dir * (step * (i + 1) - 1)
			local mid = (s0 + s1) / 2
			local len = (s1 - s0).Magnitude
			local size = function(thick, h) return alongX and Vector3.new(len, h, thick) or Vector3.new(thick, h, len) end
			part(model, "LowWall", size(1.2, 2.58), Vector3.new(mid.X, 1.21, mid.Z), WALL_COLOR, Enum.Material.Concrete)
			part(model, "Rail", size(0.3, 0.3), Vector3.new(mid.X, 5, mid.Z), METAL, Enum.Material.Metal)
			local bars = math.floor(len / BAR_GAP)
			for k = 1, bars do
				local bp = s0 + dir * (k - 0.5) * (len / bars)
				part(model, "Bar", Vector3.new(0.2, 2.6, 0.2), Vector3.new(bp.X, 3.8, bp.Z), METAL, Enum.Material.Metal)
			end
		end
	end
	model.Parent = parent
	return model
end

local function barrier(parent, a, b)
	local alongX = math.abs(b.X - a.X) > math.abs(b.Z - a.Z)
	local len = (b - a).Magnitude
	local mid = (a + b) / 2
	local p = part(parent, "InvisibleWall", alongX and Vector3.new(len, BARRIER_HEIGHT, 1) or Vector3.new(1, BARRIER_HEIGHT, len),
		Vector3.new(mid.X, BARRIER_HEIGHT / 2, mid.Z), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
	p.Transparency = 1
	p.CastShadow = false
	p.CanQuery = false
end

function M.run()
	local school = workspace:WaitForChild("School")
	local yard = school:WaitForChild("FrontYard")
	if school:FindFirstChild("PerimeterWall") then
		warn("[PerimeterWall] already built. Run undo() first to rebuild.")
		return
	end

	-- move the old side fences (they would be inside the campus now) to a backup
	local backupRoot = game.ServerStorage:FindFirstChild("MapBackup") or Instance.new("Folder")
	backupRoot.Name = "MapBackup"
	backupRoot.Parent = game.ServerStorage
	local backup = Instance.new("Folder")
	backup.Name = "FrontYardSideFences"
	for _, f in ipairs(yard:GetChildren()) do
		if f.Name == "Fence" then
			local _, size = f:GetBoundingBox()
			if size.Z > size.X then f.Parent = backup end
		end
	end
	backup.Parent = backupRoot

	local folder = Instance.new("Folder")
	folder.Name = "PerimeterWall"
	local y = 0
	local function v(x, z) return Vector3.new(x, y, z) end

	-- front: continue the old front fence out to the corners
	fenceLine(folder, v(OLD_FRONT_WEST, FRONT), v(WEST, FRONT), true)
	fenceLine(folder, v(OLD_FRONT_EAST, FRONT), v(EAST, FRONT), true)
	task.wait()
	-- sides and back
	fenceLine(folder, v(WEST, FRONT), v(WEST, BACK), true)
	task.wait()
	fenceLine(folder, v(EAST, FRONT), v(EAST, BACK), true)
	task.wait()
	fenceLine(folder, v(WEST, BACK), v(EAST, BACK), true, true)
	task.wait()

	-- invisible tall wall on the same line (the gate stays open)
	local inv = Instance.new("Folder")
	inv.Name = "Barrier"
	barrier(inv, v(WEST, FRONT), v(-GATE_HALF, FRONT))
	barrier(inv, v(GATE_HALF, FRONT), v(EAST, FRONT))
	barrier(inv, v(WEST, FRONT), v(WEST, BACK))
	barrier(inv, v(EAST, FRONT), v(EAST, BACK))
	barrier(inv, v(WEST, BACK), v(EAST, BACK))
	inv.Parent = folder

	folder.Parent = school
	print("[PerimeterWall] built")
end

function M.undo()
	local school = workspace:WaitForChild("School")
	local wall = school:FindFirstChild("PerimeterWall")
	if wall then wall:Destroy() end
	local root = game.ServerStorage:FindFirstChild("MapBackup")
	local backup = root and root:FindFirstChild("FrontYardSideFences")
	if backup then
		for _, f in ipairs(backup:GetChildren()) do f.Parent = school.FrontYard end
		backup:Destroy()
	end
	print("[PerimeterWall] removed")
end

return M
