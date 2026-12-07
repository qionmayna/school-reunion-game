--[[
  RealisticMaterials  (ModuleScript in ServerStorage > MapTools)
  ---------------------------------------------------------------
  A one-time map tool (it never runs during play). It does two things to
  everything inside Workspace > School:

  1. fixFlicker(): finds places where two parts of different colors share
     exactly the same surface (for example a purple door frame and the cream
     wall next to it). Roblox can't decide which one to draw, so the spot
     "blinks" when you walk past. The smaller part is pushed out a tiny bit
     (0.04 studs, too small to see) so it always wins.
  2. apply(): swaps flat plastic for real-looking materials: plaster walls,
     painted wood trim, metal lockers and window frames, glossy glass,
     ceramic classroom floors, roof shingles, and so on. Colors stay the same.

  Every part it changes remembers how it was (attributes starting with
  "Orig"), so restore() puts everything back exactly.

  Use (Command Bar or MCP):
    require(game.ServerStorage.MapTools.RealisticMaterials:Clone()).run()
    require(game.ServerStorage.MapTools.RealisticMaterials:Clone()).restore()
]]

local Tool = {}

local M = Enum.Material

-- part name -> new material. Only parts with these exact names change.
local BY_NAME = {
	-- walls and ceilings: plaster
	Wall = M.Plaster, WallAbove = M.Plaster, AboveDoor = M.Plaster, Gable = M.Plaster,
	Pillar = M.Plaster, Pilaster = M.Plaster, FloorBand = M.Plaster, RailingInside = M.Plaster,
	PostCap = M.Plaster, Ceiling = M.Plaster, PassageCeiling = M.Plaster,
	-- trim and frames: painted wood
	Trim = M.Wood, DoorFrame = M.Wood, Baseboard = M.Wood, PillarFoot = M.Wood, PillarCap = M.Wood,
	SkylightBeam = M.Wood, Wainscot = M.Wood, PilasterBase = M.Wood, PilasterCap = M.Wood,
	-- metal things
	WindowFrame = M.Metal, WindowBar = M.Metal, Mullion = M.Metal, Bar = M.Metal, Rail = M.Metal,
	ChairLegs = M.Metal, DeskLegs = M.Metal, BenchLegs = M.Metal, TableLeg = M.Metal,
	LockerBody = M.Metal, Vent = M.Metal, Railing = M.Metal, ArchRoof = M.Metal,
	-- stone, tiles and wood
	WindowSill = M.Marble, Sill = M.Marble, BayFloor = M.Marble,
	RoomFloor = M.CeramicTiles,
	DeskTop = M.Wood, TableTop = M.Wood,
	-- plastic chairs, cloth books
	Chair = M.Plastic, ChairBack = M.Plastic, Book = M.Fabric,
	-- roofs and street
	RoofSlope = M.RoofShingles, Curb = M.Concrete,
}

-- a few names are only changed when they are a certain color (so display figures etc. are left alone)
local BY_NAME_AND_COLOR = {
	{ Name = "Post", Color = "Really black", Material = M.Metal },
	{ Name = "Post", Color = "Black", Material = M.Metal },
	{ Name = "Leg", Color = "Black", Material = M.Metal },
	{ Name = "Base", Color = "Bright violet", Material = M.Concrete },
}

local GLASS_REFLECTANCE = 0.18

local function skip(part)
	-- leave characters (players, bots, display figures with a Humanoid) and see-through helpers alone
	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		if model:FindFirstChildOfClass("Humanoid") then return true end
		model = model.Parent and model.Parent:FindFirstAncestorOfClass("Model")
	end
	return part.Transparency >= 0.95
end

local function remember(part)
	if part:GetAttribute("OrigMaterial") == nil then
		part:SetAttribute("OrigMaterial", part.Material.Name)
		part:SetAttribute("OrigReflectance", part.Reflectance)
	end
end

function Tool.apply()
	local changed = 0
	for _, p in ipairs(workspace.School:GetDescendants()) do
		if p:IsA("BasePart") and not skip(p) then
			local mat = BY_NAME[p.Name]
			if not mat then
				for _, rule in ipairs(BY_NAME_AND_COLOR) do
					if p.Name == rule.Name and tostring(p.BrickColor) == rule.Color then mat = rule.Material end
				end
			end
			if mat and p.Material ~= mat then
				remember(p)
				p.Material = mat
				changed += 1
			end
			if p.Material == M.Glass and p.Reflectance < GLASS_REFLECTANCE then
				remember(p)
				p.Reflectance = GLASS_REFLECTANCE
				changed += 1
			end
		end
	end
	return changed
end

------------------------------------------------------------------------
-- Flicker (z-fighting) fix
------------------------------------------------------------------------
local AXES = { "X", "Y", "Z" }
local PUSH = 0.04

local function boxOf(p)
	-- only straight (not rotated at odd angles) blocks
	if not (p:IsA("Part") and p.Shape == Enum.PartType.Block) then return nil end
	local comps = { p.CFrame:GetComponents() }
	for i = 4, 12 do
		local v = math.abs(comps[i])
		if v > 0.001 and math.abs(v - 1) > 0.001 then return nil end
	end
	local half = p.CFrame:VectorToWorldSpace(p.Size / 2)
	half = Vector3.new(math.abs(half.X), math.abs(half.Y), math.abs(half.Z))
	return { Part = p, Min = p.Position - half, Max = p.Position + half, Volume = p.Size.X * p.Size.Y * p.Size.Z }
end

local function looksDifferent(a, b)
	return a.Color ~= b.Color or a.Material ~= b.Material or a.Transparency ~= b.Transparency
end

-- grow one face of a part outward by PUSH studs
local function pushFace(p, axis, side)
	if p:GetAttribute("OrigSize") == nil then
		p:SetAttribute("OrigSize", p.Size)
		p:SetAttribute("OrigCFrame", p.CFrame)
	end
	local worldDir = Vector3.new(axis == "X" and 1 or 0, axis == "Y" and 1 or 0, axis == "Z" and 1 or 0) * (side == "Max" and 1 or -1)
	local localDir = p.CFrame:VectorToObjectSpace(worldDir)
	local grow = Vector3.new(math.abs(localDir.X), math.abs(localDir.Y), math.abs(localDir.Z)) * PUSH
	p.Size += grow
	p.CFrame += worldDir * (PUSH / 2)
end

function Tool.fixFlicker()
	local boxes = {}
	for _, p in ipairs(workspace.School:GetDescendants()) do
		if p:IsA("BasePart") and not skip(p) then
			local b = boxOf(p)
			if b then table.insert(boxes, b) end
		end
	end
	table.sort(boxes, function(a, b) return a.Min.X < b.Min.X end)

	local pushes = {}   -- [part] = { ["X|Max"] = true }
	local count = 0
	for i = 1, #boxes do
		local A = boxes[i]
		for j = i + 1, #boxes do
			local B = boxes[j]
			if B.Min.X > A.Max.X + 0.01 then break end
			if A.Min.Y <= B.Max.Y + 0.01 and B.Min.Y <= A.Max.Y + 0.01 and A.Min.Z <= B.Max.Z + 0.01 and B.Min.Z <= A.Max.Z + 0.01
				and looksDifferent(A.Part, B.Part) then
				for k, axis in ipairs(AXES) do
					for _, side in ipairs({ "Min", "Max" }) do
						if math.abs(A[side][axis] - B[side][axis]) < 0.02 then
							local area = 1
							for k2, ax2 in ipairs(AXES) do
								if k2 ~= k then
									area *= math.max(math.min(A.Max[ax2], B.Max[ax2]) - math.max(A.Min[ax2], B.Min[ax2]), 0)
								end
							end
							if area > 0.01 then
								local small = (A.Volume <= B.Volume) and A or B
								local key = axis .. "|" .. side
								pushes[small.Part] = pushes[small.Part] or {}
								if not pushes[small.Part][key] then
									pushes[small.Part][key] = true
									count += 1
								end
							end
						end
					end
				end
			end
		end
		if i % 400 == 0 then task.wait() end
	end
	for part, faces in pairs(pushes) do
		for key in pairs(faces) do
			local axis, side = string.match(key, "(%a)|(%a+)")
			pushFace(part, axis, side)
		end
	end
	return count
end

function Tool.run()
	local m = Tool.apply()
	-- pushing a part out can line it up with a neighbour, so check again until nothing is left
	local f = 0
	for _ = 1, 8 do
		local n = Tool.fixFlicker()
		f += n
		if n == 0 then break end
	end
	-- let metal and glass pick up reflections from the sky
	game:GetService("Lighting").EnvironmentSpecularScale = 1
	return ("Materials changed: %d. Flicker spots fixed: %d."):format(m, f)
end

function Tool.restore()
	local n = 0
	for _, p in ipairs(workspace.School:GetDescendants()) do
		if p:IsA("BasePart") then
			local mat = p:GetAttribute("OrigMaterial")
			if mat then
				p.Material = Enum.Material[mat]
				p.Reflectance = p:GetAttribute("OrigReflectance") or 0
				p:SetAttribute("OrigMaterial", nil)
				p:SetAttribute("OrigReflectance", nil)
				n += 1
			end
			local size = p:GetAttribute("OrigSize")
			if size then
				p.Size = size
				p.CFrame = p:GetAttribute("OrigCFrame")
				p:SetAttribute("OrigSize", nil)
				p:SetAttribute("OrigCFrame", nil)
				n += 1
			end
		end
	end
	game:GetService("Lighting").EnvironmentSpecularScale = 0.6
	return "Restored " .. n .. " changes."
end

return Tool
