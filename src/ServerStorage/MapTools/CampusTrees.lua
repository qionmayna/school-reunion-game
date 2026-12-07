--[[
  CampusTrees  (ModuleScript in ServerStorage > MapTools)
  ---------------------------------------------------------------
  Our own tropical tree and garden kit, built only from Roblox parts
  (no Toolbox, no uploaded meshes or textures). A one-time map tool: it
  never runs during play.

  Trees (each is a Model whose pivot sits on the ground, so you can move or
  copy it like one object):
    rainTree(cf, seed, scale)    big umbrella-shaped shade tree with forked
                                 branches and layered leaf pads
    mangoTree(cf, seed, scale)   short trunk, dense crown of long narrow leaves
    coconutPalm(cf, seed, scale) curved ringed trunk, arching fronds with leaflets
  Plants:
    santan(cf, seed, scale, white)  shrub with round clusters of small flowers
    fern(cf, seed, scale)           arching fern fronds
    tiPlant(cf, seed, scale)        red-leaf ti plant (cordyline)
    groundcover(cf, seed, radius)   low leafy patches
    fallenLeaves(cf, seed, radius, n)
  Hardscape:
    roundPlanter(cf, radius)     concrete ring with a smooth seating edge and soil
    plantingBed(cf, seed, radius) soil and mulch patch

  The "seed" number makes each tree different but repeatable: same seed,
  same tree. "scale" makes it bigger or smaller.

  Only trunks, planters and the seating edge can be bumped into. Leaves,
  branches and small plants have collision off, so they never block players.

  buildCourtyard() puts the finished garden in Workspace > School > Gardens
  and moves the old courtyard trees and bushes to ServerStorage > Backups >
  OriginalTrees. restoreCourtyard() puts the old ones back.

  Use (Command Bar or MCP):
    require(game.ServerStorage.MapTools.CampusTrees:Clone()).buildCourtyard()
    require(game.ServerStorage.MapTools.CampusTrees:Clone()).restoreCourtyard()
]]

local Kit = {}

local M = Enum.Material
local rad = math.rad

------------------------------------------------------------------------
-- Colors
------------------------------------------------------------------------
local BARK = { Color3.fromRGB(92, 66, 46), Color3.fromRGB(80, 57, 40), Color3.fromRGB(104, 76, 54) }
local RAIN_LEAF = { Color3.fromRGB(78, 112, 48), Color3.fromRGB(92, 126, 54), Color3.fromRGB(66, 98, 42), Color3.fromRGB(104, 136, 60), Color3.fromRGB(58, 88, 38) }
local MANGO_LEAF = { Color3.fromRGB(42, 76, 36), Color3.fromRGB(50, 88, 40), Color3.fromRGB(36, 66, 32), Color3.fromRGB(58, 96, 44) }
local MANGO_YOUNG = { Color3.fromRGB(118, 142, 66), Color3.fromRGB(132, 116, 70) }
local PALM_LEAF = { Color3.fromRGB(86, 124, 50), Color3.fromRGB(100, 134, 54), Color3.fromRGB(120, 144, 60) }
local PALM_TRUNK = { Color3.fromRGB(138, 120, 98), Color3.fromRGB(124, 108, 88) }
local SOIL = Color3.fromRGB(84, 60, 40)
local MULCH = Color3.fromRGB(104, 74, 48)
local CONCRETE = Color3.fromRGB(206, 198, 182)
local CONCRETE_CAP = Color3.fromRGB(222, 216, 202)

------------------------------------------------------------------------
-- Building blocks
------------------------------------------------------------------------
local function newPart(parent, name, size, cf, color, material, collide, shadow)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = collide == true
	p.CanTouch = false
	p.CanQuery = collide == true
	p.CastShadow = shadow ~= false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- a round branch from a to b
local function stick(parent, name, a, b, radius, color, material, collide, shadow)
	local d = b - a
	local len = d.Magnitude
	if len < 0.05 then return nil end
	local up = (math.abs(d.Unit.Y) > 0.98) and Vector3.xAxis or Vector3.yAxis
	local cf = CFrame.lookAt((a + b) / 2, b, up) * CFrame.Angles(0, rad(90), 0)
	local p = newPart(parent, name, Vector3.new(len, radius * 2, radius * 2), cf, color, material or M.Wood, collide, shadow)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function ball(parent, name, pos, diameter, color, material, shadow)
	local p = newPart(parent, name, Vector3.one * diameter, CFrame.new(pos), color, material or M.Wood, false, shadow)
	p.Shape = Enum.PartType.Ball
	return p
end

-- a leaf: a flat oval that starts at "base" and points along "dir"
local function leaf(parent, name, base, dir, upHint, width, thick, length, color, shadow)
	dir = dir.Unit
	local up = upHint
	if math.abs(dir:Dot(up.Unit)) > 0.98 then up = Vector3.xAxis end
	local cf = CFrame.lookAt(base + dir * (length / 2), base + dir * length, up)
	local p = newPart(parent, name, Vector3.new(width, thick, length), cf, color, M.SmoothPlastic, false, shadow)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- a flat round disc lying (roughly) level
local function disc(parent, name, center, diameter, thick, yaw, tiltX, tiltZ, color, material, shadow)
	local cf = CFrame.new(center) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(tiltX, 0, tiltZ) * CFrame.Angles(0, 0, rad(90))
	local p = newPart(parent, name, Vector3.new(thick, diameter, diameter), cf, color, material, false, shadow)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function dirFrom(yaw, elev)
	return Vector3.new(math.cos(elev) * math.sin(yaw), math.sin(elev), math.cos(elev) * math.cos(yaw))
end

local function pick(rng, list)
	return list[rng:NextInteger(1, #list)]
end

-- a branch made of several pieces that bend a little; returns the tip, and the
-- yaw/elevation it ends with. "elevStep" bends it up (+) or down (-) each piece.
local function branch(parent, rng, start, yaw, elev, length, r0, r1, pieces, elevStep, color, opts)
	opts = opts or {}
	local pos = start
	local points = { start }
	for i = 1, pieces do
		yaw += rng:NextNumber(-0.12, 0.12)
		elev += elevStep + rng:NextNumber(-0.05, 0.05)
		local nextPos = pos + dirFrom(yaw, elev) * (length / pieces)
		local r = r0 + (r1 - r0) * ((i - 0.5) / pieces)
		stick(parent, opts.name or "Branch", pos, nextPos, r, color, M.Wood, opts.collide, true)
		if opts.joints and i < pieces then ball(parent, "Knot", nextPos, r * 2.05, color, M.Wood, true) end
		pos = nextPos
		table.insert(points, pos)
	end
	return pos, yaw, elev, points
end

local function finishModel(model, cf, kind, seed)
	model.WorldPivot = cf
	model:SetAttribute("Kind", kind)
	model:SetAttribute("Seed", seed)
	return model
end

------------------------------------------------------------------------
-- Rain tree: broad umbrella crown made of layered leaf pads
------------------------------------------------------------------------
local function leafPad(parent, rng, center, s)
	local d = rng:NextNumber(4.2, 6.6) * s
	local yaw = rng:NextNumber(0, math.pi * 2)
	disc(parent, "LeafPad", center, d, 0.45 * s, yaw, rng:NextNumber(-0.18, 0.18), rng:NextNumber(-0.18, 0.18), pick(rng, RAIN_LEAF), M.LeafyGrass, true)
	local off = dirFrom(rng:NextNumber(0, 6.28), 0) * d * 0.28
	disc(parent, "LeafPad", center + off + Vector3.new(0, 0.45 * s, 0), d * 0.62, 0.4 * s, yaw + 1, rng:NextNumber(-0.2, 0.2), rng:NextNumber(-0.2, 0.2), pick(rng, RAIN_LEAF), M.LeafyGrass, true)
	-- feathery edges so the pad doesn't read as a plain disc
	for k = 1, 4 do
		local a = yaw + k * (math.pi / 2) + rng:NextNumber(-0.4, 0.4)
		local out = dirFrom(a, 0)
		local base = center + out * d * 0.38
		leaf(parent, "LeafSpray", base, (out + Vector3.new(0, -rng:NextNumber(0.15, 0.45), 0)), Vector3.yAxis, 1.3 * s, 0.14, rng:NextNumber(2.0, 3.0) * s, pick(rng, RAIN_LEAF), true)
	end
end

function Kit.rainTree(cf, seed, s)
	s = s or 1
	local rng = Random.new(seed)
	local model = Instance.new("Model")
	model.Name = "RainTree"
	local base = cf.Position
	local barkColor = pick(rng, BARK)

	-- trunk: thick at the bottom, leaning a little, collision on
	local leanYaw = rng:NextNumber(0, 6.28)
	local lean = dirFrom(leanYaw, 0) * 0.6 * s
	local p0 = base - Vector3.new(0, 0.4, 0)
	local p1 = base + lean * 0.4 + Vector3.new(0, 3.6 * s, 0)
	local fork = base + lean + Vector3.new(0, 7 * s, 0)
	stick(model, "Trunk", p0, p1, 1.75 * s, barkColor, M.Wood, true, true)
	ball(model, "Knot", p1, 3.2 * s, barkColor, M.Wood, true)
	stick(model, "Trunk", p1, fork, 1.4 * s, barkColor, M.Wood, true, true)
	ball(model, "Knot", fork, 2.9 * s, barkColor, M.Wood, true)

	-- spreading roots at the base
	for i = 1, 6 do
		local a = (i / 6) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local out = dirFrom(a, 0)
		local rStart = base + Vector3.new(0, 1.2 * s, 0) + out * 0.8 * s
		local rMid = base + out * rng:NextNumber(2.0, 2.6) * s + Vector3.new(0, 0.25 * s, 0)
		local rEnd = base + out * rng:NextNumber(3.2, 4.0) * s + Vector3.new(0, -0.3, 0)
		stick(model, "Root", rStart, rMid, 0.55 * s, barkColor, M.Wood, false, true)
		stick(model, "Root", rMid, rEnd, 0.32 * s, barkColor, M.Wood, false, true)
	end

	-- main limbs fork out, then flatten toward the edge (umbrella shape)
	local limbs = rng:NextInteger(4, 5)
	local startYaw = rng:NextNumber(0, 6.28)
	for i = 1, limbs do
		local yaw = startYaw + i * (math.pi * 2 / limbs) + rng:NextNumber(-0.3, 0.3)
		local elev = rad(rng:NextNumber(34, 46))
		local tip, tYaw, tElev, pts = branch(model, rng, fork, yaw, elev, rng:NextNumber(8.5, 10.5) * s, 1.0 * s, 0.5 * s, 3, -rad(9), barkColor, { joints = true, name = "Limb" })
		-- secondary branches from the limb's middle and tip
		local starts = { { pts[3], tYaw }, { tip, tYaw } }
		for _, st in ipairs(starts) do
			for k = 1, 2 do
				local y2 = st[2] + (k == 1 and 1 or -1) * rng:NextNumber(0.35, 0.8)
				local t2, y2b = branch(model, rng, st[1], y2, rad(rng:NextNumber(4, 18)), rng:NextNumber(4.5, 6.2) * s, 0.42 * s, 0.2 * s, 2, -rad(4), barkColor)
				-- twigs with leaf pads
				for _, side in ipairs({ 1, -1, 0 }) do
					local y3 = y2b + side * rng:NextNumber(0.3, 0.7)
					local t3 = branch(model, rng, t2, y3, rad(rng:NextNumber(0, 14)), rng:NextNumber(2.2, 3.2) * s, 0.17 * s, 0.1 * s, 1, 0, barkColor)
					leafPad(model, rng, t3 + Vector3.new(0, 0.5 * s, 0), s)
				end
			end
		end
		-- an inner, lower pad layer so the crown has depth
		leafPad(model, rng, pts[3] + Vector3.new(0, 1.2 * s, 0), s * 0.85)
	end
	model.Parent = nil
	return finishModel(model, cf, "RainTree", seed)
end

------------------------------------------------------------------------
-- Mango tree: short trunk, dense crown of long narrow drooping leaves
------------------------------------------------------------------------
local function whorl(parent, rng, center, s, count)
	local young = rng:NextNumber() < 0.14
	local startYaw = rng:NextNumber(0, 6.28)
	for k = 1, count do
		local yaw = startYaw + k * (math.pi * 2 / count) + rng:NextNumber(-0.2, 0.2)
		local dir = dirFrom(yaw, -rad(rng:NextNumber(18, 52)))
		local color = (young and k % 2 == 0) and pick(rng, MANGO_YOUNG) or pick(rng, MANGO_LEAF)
		leaf(parent, "Leaf", center, dir, Vector3.yAxis, 0.72 * s, 0.1, rng:NextNumber(2.5, 3.2) * s, color, true)
	end
end

function Kit.mangoTree(cf, seed, s, lite)
	s = s or 1
	local function wc(n) return lite and 5 or n end -- lite = fewer leaves
	local rng = Random.new(seed)
	local model = Instance.new("Model")
	model.Name = "MangoTree"
	local base = cf.Position
	local barkColor = pick(rng, BARK)

	local lean = dirFrom(rng:NextNumber(0, 6.28), 0) * 0.4 * s
	local fork = base + lean + Vector3.new(0, 3.8 * s, 0)
	stick(model, "Trunk", base - Vector3.new(0, 0.4, 0), fork, 1.05 * s, barkColor, M.Wood, true, true)
	ball(model, "Knot", fork, 2.0 * s, barkColor, M.Wood, true)
	for i = 1, 4 do
		local out = dirFrom(i * 1.57 + rng:NextNumber(-0.3, 0.3), 0)
		stick(model, "Root", base + Vector3.new(0, 0.8 * s, 0) + out * 0.5 * s, base + out * 2.1 * s - Vector3.new(0, 0.2, 0), 0.38 * s, barkColor, M.Wood, false, true)
	end

	local limbs = rng:NextInteger(4, 5)
	local startYaw = rng:NextNumber(0, 6.28)
	for i = 1, limbs do
		local yaw = startYaw + i * (math.pi * 2 / limbs) + rng:NextNumber(-0.35, 0.35)
		local tip, tYaw, _, pts = branch(model, rng, fork, yaw, rad(rng:NextNumber(48, 64)), rng:NextNumber(4.6, 6.2) * s, 0.62 * s, 0.32 * s, 2, -rad(6), barkColor, { joints = true, name = "Limb" })
		whorl(model, rng, pts[2] + dirFrom(tYaw, 0) * 0.8 * s + Vector3.new(0, 0.6 * s, 0), s, wc(6))
		for k = 1, 2 do
			local y2 = tYaw + (k == 1 and 1 or -1) * rng:NextNumber(0.3, 0.75)
			local t2, y2b, _, p2 = branch(model, rng, tip, y2, rad(rng:NextNumber(22, 44)), rng:NextNumber(3.0, 4.2) * s, 0.28 * s, 0.13 * s, 2, -rad(8), barkColor)
			whorl(model, rng, t2, s, wc(7))
			if lite then continue end
			whorl(model, rng, p2[2] + Vector3.new(0, 0.3 * s, 0), s, 6)
			-- a short side shoot for an irregular outline
			local t3 = branch(model, rng, p2[2], y2b + rng:NextNumber(-1, 1), rad(rng:NextNumber(10, 35)), rng:NextNumber(1.6, 2.6) * s, 0.12 * s, 0.08 * s, 1, 0, barkColor)
			whorl(model, rng, t3, s, 6)
		end
	end
	-- a few clusters on top to close the crown without making it a solid wall
	for _ = 1, 4 do
		local c = fork + dirFrom(rng:NextNumber(0, 6.28), 0) * rng:NextNumber(0, 3) * s + Vector3.new(0, rng:NextNumber(6.5, 8.5) * s, 0)
		whorl(model, rng, c, s, wc(7))
	end
	return finishModel(model, cf, "MangoTree", seed)
end

------------------------------------------------------------------------
-- Coconut palm: slender ringed trunk with a gentle curve, arching fronds
------------------------------------------------------------------------
local function frond(parent, rng, start, yaw, pitch, length, s, colorSet, dead, lite)
	local pieces = 5
	local pos = start
	local elev = pitch
	local rachisColor = dead and Color3.fromRGB(122, 92, 56) or Color3.fromRGB(150, 140, 72)
	for i = 1, pieces do
		local dir = dirFrom(yaw, elev)
		local nextPos = pos + dir * (length / pieces)
		stick(parent, "FrondStem", pos, nextPos, 0.12 * s, rachisColor, M.SmoothPlastic, false, true)
		-- leaflets on both sides, longest in the middle of the frond
		local side = dir:Cross(Vector3.yAxis)
		if side.Magnitude < 0.05 then side = Vector3.xAxis end
		side = side.Unit
		local frondUp = side:Cross(dir).Unit
		local t = i / pieces
		local leafLen = (1.6 + 1.5 * math.sin(math.pi * math.min(t * 1.1, 1))) * s
		for j = 0, lite and 0 or 1 do
			local at = pos + dir * (length / pieces) * (0.3 + j * 0.5)
			for _, sgn in ipairs({ -1, 1 }) do
				local ldir = (dir * 0.45 + side * sgn * 0.9 - frondUp * rng:NextNumber(0.25, 0.6))
				local color = dead and Color3.fromRGB(150, 116, 66) or pick(rng, colorSet)
				leaf(parent, "Leaflet", at, ldir, frondUp, (lite and 0.5 or 0.34) * s, 0.06, leafLen * rng:NextNumber(0.85, 1.1), color, true)
			end
		end
		pos = nextPos
		elev -= rad(dead and 14 or rng:NextNumber(14, 21))
	end
end

function Kit.coconutPalm(cf, seed, s, lite)
	s = s or 1
	local rng = Random.new(seed)
	local model = Instance.new("Model")
	model.Name = "CoconutPalm"
	local base = cf.Position
	local height = rng:NextNumber(20, 24) * s
	local bendDir = dirFrom(rng:NextNumber(0, 6.28), 0)
	local bend = rng:NextNumber(2.5, 4.5) * s
	local function trunkAt(t)
		return base + bendDir * bend * (t ^ 1.7) + Vector3.new(0, height * t, 0)
	end

	-- swollen base
	stick(model, "Trunk", base - Vector3.new(0, 0.4, 0), base + Vector3.new(0, 1.3 * s, 0), 1.0 * s, PALM_TRUNK[2], M.Wood, true, true)
	local pieces = 9
	for i = 1, pieces do
		local a, b = trunkAt((i - 1) / pieces), trunkAt(i / pieces)
		local r = (0.82 - 0.26 * (i / pieces)) * s
		stick(model, "Trunk", a, b, r, PALM_TRUNK[(i % 2) + 1], M.Wood, i <= 3, true)
		-- leaf-scar rings
		for _, f in ipairs(lite and { 1 } or { 0.5, 1 }) do
			local c = a:Lerp(b, f)
			local dir = (b - a).Unit
			stick(model, "Ring", c - dir * 0.07, c + dir * 0.07, r + 0.06 * s, Color3.fromRGB(98, 84, 68), M.Wood, false, false)
		end
	end
	local top = trunkAt(1)
	stick(model, "CrownShaft", top - Vector3.new(0, 0.4, 0), top + Vector3.new(0, 1.2 * s, 0), 0.62 * s, Color3.fromRGB(104, 112, 58), M.SmoothPlastic, false, true)

	-- coconuts under the crown
	for i = 1, rng:NextInteger(4, 7) do
		local a = i * 1.1 + rng:NextNumber(-0.3, 0.3)
		local color = (rng:NextNumber() < 0.7) and Color3.fromRGB(96, 118, 46) or Color3.fromRGB(116, 82, 44)
		ball(model, "Coconut", top + dirFrom(a, 0) * 0.75 * s + Vector3.new(0, rng:NextNumber(-0.6, 0.1) * s, 0), 1.05 * s, color, M.SmoothPlastic, true)
	end

	-- fronds: different angles and lengths, a couple of young upright ones, one old drooping one
	local count = lite and 10 or rng:NextInteger(12, 14)
	local startYaw = rng:NextNumber(0, 6.28)
	local crown = top + Vector3.new(0, 0.9 * s, 0)
	for i = 1, count do
		local yaw = startYaw + i * (math.pi * 2 / count) + rng:NextNumber(-0.18, 0.18)
		frond(model, rng, crown, yaw, rad(rng:NextNumber(12, 38)), rng:NextNumber(9.5, 12) * s, s, PALM_LEAF, false, lite)
	end
	for i = 1, lite and 0 or 2 do
		frond(model, rng, crown + Vector3.new(0, 0.3 * s, 0), startYaw + i * 3, rad(rng:NextNumber(55, 68)), 6.5 * s, s * 0.85, PALM_LEAF, false)
	end
	frond(model, rng, top, startYaw + 1.7, rad(-55), 8 * s, s * 0.9, PALM_LEAF, true, lite)
	return finishModel(model, cf, "CoconutPalm", seed)
end

------------------------------------------------------------------------
-- Small plants
------------------------------------------------------------------------
function Kit.santan(cf, seed, s, white)
	s = s or 1
	local rng = Random.new(seed)
	local model = Instance.new("Model")
	model.Name = white and "SantanWhite" or "Santan"
	local base = cf.Position
	local radius = 1.5 * s
	for i = 1, 16 do
		local yaw = rng:NextNumber(0, 6.28)
		local elev = rng:NextNumber(0.1, 1.2)
		local out = dirFrom(yaw, elev)
		local at = base + Vector3.new(0, 0.9 * s, 0) + out * radius * 0.55
		leaf(model, "Leaf", at, out + Vector3.new(0, -0.2, 0), Vector3.yAxis, 0.5 * s, 0.08, 1.4 * s, pick(rng, { Color3.fromRGB(40, 80, 38), Color3.fromRGB(52, 94, 44), Color3.fromRGB(36, 70, 34) }), false)
	end
	local flowerColors = white and { Color3.fromRGB(246, 242, 232), Color3.fromRGB(236, 232, 218) }
		or { Color3.fromRGB(236, 86, 42), Color3.fromRGB(242, 112, 50), Color3.fromRGB(222, 64, 40) }
	for i = 1, rng:NextInteger(4, 6) do
		local out = dirFrom(rng:NextNumber(0, 6.28), rng:NextNumber(0.5, 1.2))
		local c = base + Vector3.new(0, 0.9 * s, 0) + out * radius * 0.75
		ball(model, "Flower", c, 0.55 * s, pick(rng, flowerColors), M.SmoothPlastic, false)
		for k = 1, 4 do
			ball(model, "Flower", c + dirFrom(k * 1.57 + rng:NextNumber(-0.3, 0.3), rng:NextNumber(-0.2, 0.4)) * 0.3 * s, 0.36 * s, pick(rng, flowerColors), M.SmoothPlastic, false)
		end
	end
	return finishModel(model, cf, "Santan", seed)
end

function Kit.fern(cf, seed, s)
	s = s or 1
	local rng = Random.new(seed)
	local model = Instance.new("Model")
	model.Name = "Fern"
	local base = cf.Position + Vector3.new(0, 0.15, 0)
	local colors = { Color3.fromRGB(70, 118, 48), Color3.fromRGB(84, 132, 56), Color3.fromRGB(62, 104, 44) }
	local count = rng:NextInteger(7, 9)
	for i = 1, count do
		local yaw = i * (math.pi * 2 / count) + rng:NextNumber(-0.25, 0.25)
		local color = pick(rng, colors)
		local d1 = dirFrom(yaw, rad(rng:NextNumber(35, 55)))
		local len = rng:NextNumber(1.3, 1.8) * s
		leaf(model, "Frond", base, d1, Vector3.yAxis, 0.62 * s, 0.06, len, color, false)
		local tip = base + d1 * len * 0.95
		leaf(model, "Frond", tip, dirFrom(yaw, -rad(rng:NextNumber(10, 30))), Vector3.yAxis, 0.5 * s, 0.06, len * 0.9, color, false)
	end
	return finishModel(model, cf, "Fern", seed)
end

function Kit.tiPlant(cf, seed, s)
	s = s or 1
	local rng = Random.new(seed)
	local model = Instance.new("Model")
	model.Name = "TiPlant"
	local base = cf.Position
	stick(model, "Stem", base, base + Vector3.new(0, 0.9 * s, 0), 0.12 * s, Color3.fromRGB(96, 70, 50), M.Wood, false, false)
	local top = base + Vector3.new(0, 0.9 * s, 0)
	for i = 1, 9 do
		local color = pick(rng, { Color3.fromRGB(140, 30, 62), Color3.fromRGB(112, 22, 50), Color3.fromRGB(158, 52, 74) })
		leaf(model, "Leaf", top, dirFrom(i * 0.7 + rng:NextNumber(-0.2, 0.2), rad(rng:NextNumber(35, 75))), Vector3.yAxis, 0.48 * s, 0.07, rng:NextNumber(1.7, 2.4) * s, color, false)
	end
	return finishModel(model, cf, "TiPlant", seed)
end

function Kit.groundcover(cf, seed, radius)
	local rng = Random.new(seed)
	local model = Instance.new("Model")
	model.Name = "Groundcover"
	local base = cf.Position
	for _ = 1, 6 do
		local at = base + dirFrom(rng:NextNumber(0, 6.28), 0) * rng:NextNumber(0, radius) + Vector3.new(0, 0.12, 0)
		disc(model, "Patch", at, rng:NextNumber(1.3, 2.4), 0.3, rng:NextNumber(0, 6.28), rng:NextNumber(-0.06, 0.06), rng:NextNumber(-0.06, 0.06),
			pick(rng, { Color3.fromRGB(62, 100, 44), Color3.fromRGB(74, 112, 50), Color3.fromRGB(56, 92, 40) }), M.LeafyGrass, false)
	end
	return finishModel(model, cf, "Groundcover", seed)
end

function Kit.fallenLeaves(cf, seed, radius, n)
	local rng = Random.new(seed)
	local model = Instance.new("Model")
	model.Name = "FallenLeaves"
	local base = cf.Position
	for _ = 1, n or 12 do
		local at = base + dirFrom(rng:NextNumber(0, 6.28), 0) * rng:NextNumber(0, radius) + Vector3.new(0, 0.04, 0)
		leaf(model, "FallenLeaf", at, dirFrom(rng:NextNumber(0, 6.28), 0), Vector3.yAxis, 0.32, 0.03, rng:NextNumber(0.5, 0.8),
			pick(rng, { Color3.fromRGB(176, 140, 70), Color3.fromRGB(150, 110, 55), Color3.fromRGB(122, 128, 62), Color3.fromRGB(132, 92, 50) }), false)
	end
	return finishModel(model, cf, "FallenLeaves", seed)
end

------------------------------------------------------------------------
-- Planters and beds
------------------------------------------------------------------------
-- a smooth concrete ring (made by cutting a small cylinder out of a big one)
local function ring(parent, name, center, outerR, innerR, height, color)
	local axis = CFrame.Angles(0, 0, rad(90))
	local outer = newPart(parent, name, Vector3.new(height, outerR * 2, outerR * 2), CFrame.new(center) * axis, color, M.Concrete, true, true)
	outer.Shape = Enum.PartType.Cylinder
	local inner = newPart(parent, "Cut", Vector3.new(height + 2, innerR * 2, innerR * 2), CFrame.new(center) * axis, color, M.Concrete, true, true)
	inner.Shape = Enum.PartType.Cylinder
	local ok, result = pcall(function() return outer:SubtractAsync({ inner }) end)
	inner:Destroy()
	if ok and result then
		result.Name = name
		result.Anchored = true
		result.UsePartColor = true
		result.Color = color
		result.Material = M.Concrete
		result.CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition
		result.Parent = parent
		outer:Destroy()
		return result
	end
	-- fallback: blocks around the circle
	outer:Destroy()
	local segs = 28
	local mid = (outerR + innerR) / 2
	local width = 2 * math.pi * outerR / segs * 1.04
	for i = 1, segs do
		local a = i / segs * math.pi * 2
		newPart(parent, name, Vector3.new(width, height, outerR - innerR), CFrame.new(center) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -mid), color, M.Concrete, true, true)
	end
end

function Kit.roundPlanter(cf, radius)
	local model = Instance.new("Model")
	model.Name = "RoundPlanter"
	local base = cf.Position
	local wallH = 1.7
	ring(model, "PlanterWall", base + Vector3.new(0, wallH / 2, 0), radius, radius - 1.3, wallH, CONCRETE)
	-- smooth, slightly wider seating edge on top
	ring(model, "SeatEdge", base + Vector3.new(0, wallH + 0.17, 0), radius + 0.25, radius - 1.45, 0.34, CONCRETE_CAP)
	local soil = disc(model, "Soil", base + Vector3.new(0, wallH - 0.45, 0), (radius - 1.2) * 2, 0.5, 0, 0, 0, SOIL, M.Ground, false)
	soil.CanCollide = true
	soil.CanQuery = true
	model.Parent = nil
	return finishModel(model, cf, "RoundPlanter", 0), wallH - 0.2
end

function Kit.plantingBed(cf, seed, radius)
	local rng = Random.new(seed)
	local model = Instance.new("Model")
	model.Name = "PlantingBed"
	local base = cf.Position
	disc(model, "Soil", base + Vector3.new(0, 0.06, 0), radius * 2, 0.24, 0, 0, 0, SOIL, M.Ground, false)
	for _ = 1, 3 do
		local at = base + dirFrom(rng:NextNumber(0, 6.28), 0) * rng:NextNumber(0, radius * 0.5) + Vector3.new(0, 0.1, 0)
		disc(model, "Mulch", at, rng:NextNumber(radius * 0.7, radius * 1.2), 0.22, rng:NextNumber(0, 6.28), 0, 0, MULCH, M.Ground, false)
	end
	return finishModel(model, cf, "PlantingBed", seed)
end

------------------------------------------------------------------------
-- The courtyard garden (between the hallway EXIT and the basketball court)
------------------------------------------------------------------------
local OLD_SPOTS = {
	-- old trees and bushes that the new garden replaces (kept in ServerStorage > Backups > OriginalTrees)
	{ "ShadeTree", Vector3.new(-30, 0, -75) }, { "ShadeTree", Vector3.new(30, 0, -75) },
	{ "ShadeTree", Vector3.new(-55, 0, -60) }, { "ShadeTree", Vector3.new(60, 0, -60) },
	{ "ShadeTree", Vector3.new(65, 0, -82) },
	{ "Bush", Vector3.new(-14, 0, -64) }, { "Bush", Vector3.new(14, 0, -64) },
	{ "Bush", Vector3.new(-50, 0, -88) }, { "Bush", Vector3.new(50, 0, -88) }, { "Bush", Vector3.new(52, 0, -64) },
}

local function groundAt(x, z, ignore)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	local hit = workspace:Raycast(Vector3.new(x, 80, z), Vector3.new(0, -160, 0), params)
	return hit and hit.Position.Y or 0
end

local function place(model, parent, x, y, z, yaw)
	model:PivotTo(CFrame.new(x, y, z) * CFrame.Angles(0, yaw or 0, 0))
	model.Parent = parent
	return model
end

function Kit.buildCourtyard()
	local school = workspace.School
	local backups = game.ServerStorage:FindFirstChild("Backups") or Instance.new("Folder")
	backups.Name = "Backups"
	backups.Parent = game.ServerStorage
	local old = backups:FindFirstChild("OriginalTrees") or Instance.new("Folder")
	old.Name = "OriginalTrees"
	old.Parent = backups

	-- 1. move the old courtyard trees and bushes to the backup folder
	local moved = 0
	for _, spot in ipairs(OLD_SPOTS) do
		for _, m in ipairs(school.Campus:GetChildren()) do
			if m:IsA("Model") and m.Name == spot[1] then
				local p = m:GetPivot().Position
				if Vector2.new(p.X - spot[2].X, p.Z - spot[2].Z).Magnitude < 4 then
					m:SetAttribute("OriginalParent", m.Parent:GetFullName())
					m.Parent = old
					moved += 1
				end
			end
		end
	end

	local garden = school:FindFirstChild("Gardens")
	if garden then garden:Destroy() end
	garden = Instance.new("Folder")
	garden.Name = "Gardens"
	garden.Parent = school
	local ignore = { garden, workspace:FindFirstChild("GameplayMarkers") }
	for _, plr in ipairs(game:GetService("Players"):GetPlayers()) do
		if plr.Character then table.insert(ignore, plr.Character) end
	end
	local function y(x, z) return groundAt(x, z, ignore) end

	local function bedWith(name, x, z, radius, seed, plants)
		local folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = garden
		local gy = y(x, z)
		place(Kit.plantingBed(CFrame.new(), seed, radius), folder, x, gy, z)
		place(Kit.groundcover(CFrame.new(), seed + 1, radius * 0.8), folder, x, gy + 0.05, z)
		place(Kit.fallenLeaves(CFrame.new(), seed + 2, radius * 0.9, 10), folder, x, gy + 0.2, z)
		for i, pl in ipairs(plants) do
			local px, pz = x + pl[2], z + pl[3]
			local m
			if pl[1] == "santan" then m = Kit.santan(CFrame.new(), seed + 10 + i, pl[4] or 1, false)
			elseif pl[1] == "white" then m = Kit.santan(CFrame.new(), seed + 10 + i, pl[4] or 1, true)
			elseif pl[1] == "fern" then m = Kit.fern(CFrame.new(), seed + 10 + i, pl[4] or 1)
			elseif pl[1] == "ti" then m = Kit.tiPlant(CFrame.new(), seed + 10 + i, pl[4] or 1) end
			place(m, folder, px, gy + 0.15, pz, i)
		end
		return folder, gy
	end

	-- 2. feature: big rain tree in a round planter (west side of the path)
	local rx, rz = -29, -72 -- far enough from the lamp post and the court roof
	local feature = Instance.new("Folder")
	feature.Name = "RainTreePlanter"
	feature.Parent = garden
	local gy = y(rx, rz)
	local planter, soilTop = Kit.roundPlanter(CFrame.new(), 7.5)
	place(planter, feature, rx, gy, rz)
	place(Kit.rainTree(CFrame.new(), 11, 0.88), feature, rx, gy + soilTop, rz, 0.4)
	for i, pl in ipairs({ { "fern", 3.6, 1.5 }, { "fern", -3.2, 2.6 }, { "ti", 2.4, -3.4 }, { "fern", -2.0, -3.8 }, { "ti", -4.3, -0.6 }, { "fern", 0.6, 4.6 } }) do
		local m = (pl[1] == "fern") and Kit.fern(CFrame.new(), 30 + i, 1.1) or Kit.tiPlant(CFrame.new(), 30 + i, 1)
		place(m, feature, rx + pl[2], gy + soilTop + 0.05, rz + pl[3], i)
	end
	place(Kit.groundcover(CFrame.new(), 40, 4.8), feature, rx, gy + soilTop, rz)
	place(Kit.fallenLeaves(CFrame.new(), 41, 5.2, 16), feature, rx, gy + soilTop + 0.18, rz)

	-- 3. mango trees (east side), each in a small planting bed
	local _, my = bedWith("MangoBed", 28, -75, 4.2, 50, { { "santan", 3.0, 1.2 }, { "white", -2.6, 2.0, 0.9 }, { "fern", -1.2, -3.0 }, { "ti", 2.4, -2.4 } })
	place(Kit.mangoTree(CFrame.new(), 21, 1.0), garden.MangoBed, 28, my + 0.1, -75, 1.1)
	local _, my2 = bedWith("MangoBed2", 60, -63, 3.6, 60, { { "santan", -2.4, 1.6, 0.9 }, { "fern", 2.2, 1.8 } })
	place(Kit.mangoTree(CFrame.new(), 22, 0.82), garden.MangoBed2, 60, my2 + 0.1, -63, 2.3)
	local _, my3 = bedWith("MangoBed3", 65, -82, 4.0, 70, { { "white", 2.4, 2.4, 0.9 }, { "fern", -2.6, 1.4 } })
	place(Kit.mangoTree(CFrame.new(), 23, 0.9), garden.MangoBed3, 65, my3 + 0.1, -82, 4.0)

	-- 4. coconut palms toward the back, away from doors and the main path
	local _, cy = bedWith("PalmBed", -45, -81, 3.4, 80, { { "santan", 2.2, 1.2 }, { "santan", -2.0, -1.6, 0.85 }, { "fern", -1.4, 2.2 } })
	place(Kit.coconutPalm(CFrame.new(), 31, 1.0), garden.PalmBed, -45, cy + 0.1, -81, 0.7)
	local _, cy2 = bedWith("PalmBed2", -57, -63, 3.2, 90, { { "white", 2.0, 1.4, 0.9 }, { "ti", -2.0, 1.2 } })
	place(Kit.coconutPalm(CFrame.new(), 32, 0.88), garden.PalmBed2, -57, cy2 + 0.1, -63, 2.0)

	-- 5. santan beds by the EXIT path and near the court
	bedWith("SantanBedWest", -15, -65, 2.6, 100, { { "santan", -0.8, 0.4 }, { "white", 1.2, -0.6, 0.85 }, { "fern", 0.2, 1.4, 0.8 } })
	bedWith("SantanBedEast", 15, -65, 2.6, 110, { { "santan", 0.8, 0.4 }, { "santan", -1.2, -0.6, 0.85 }, { "fern", -0.2, 1.4, 0.8 } })
	bedWith("SantanBedCourt", 49, -85, 2.4, 120, { { "santan", 0, 0 }, { "fern", 1.4, 1.0, 0.8 } })

	local parts = 0
	for _, d in ipairs(garden:GetDescendants()) do
		if d:IsA("BasePart") then parts += 1 end
	end
	return ("Garden built: %d parts. Old trees/bushes backed up: %d."):format(parts, moved)
end

-- turns a path like "Workspace.School.Campus" (saved in "OriginalParent") back into the folder
local function findPath(path)
	if type(path) ~= "string" then return nil end
	local node = game
	for name in string.gmatch(path, "[^%.]+") do
		if node == game and name == "Workspace" then
			node = workspace
		else
			node = node:FindFirstChild(name)
		end
		if not node then return nil end
	end
	return node
end

-- where an old model touches the ground: its lowest part
local function footOf(model)
	local best, bestY
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			local y = p.Position.Y - p.Size.Y / 2
			if not bestY or y < bestY then best, bestY = p, y end
		end
	end
	return best and best.Position or model:GetPivot().Position, bestY or 0
end

------------------------------------------------------------------------
-- The rest of the campus: every old ShadeTree, PalmTree and Bush left in
-- Workspace > School gets a new plant on the same spot. These use the
-- "lite" versions (fewer leaves) so the whole campus stays fast on phones.
-- The old ones go to ServerStorage > Backups > OriginalTrees.
------------------------------------------------------------------------
-- turns a tree around its ground pivot and, if needed, shrinks it a little,
-- until it doesn't poke into walls, roofs, lamps or pillars.
-- Returns nil when it fits, or the names of what it still touches.
local function fitInPlace(model, ignore)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local floorY = model:GetPivot().Position.Y + 0.8
	local function touching()
		local found, n = {}, 0
		for _, p in ipairs(model:GetDescendants()) do
			if p:IsA("BasePart") then
				for _, h in ipairs(workspace:GetPartsInPart(p, params)) do
					-- ignore invisible boxes and the ground itself
					if h.Transparency < 1 and h.Position.Y + h.Size.Y / 2 > floorY and not found[h] then
						found[h] = true
						n += 1
					end
				end
			end
		end
		return n, found
	end
	local base = model:GetPivot()
	for _ = 1, 4 do
		local bestK, bestN = 0, math.huge
		for k = 0, 7 do
			model:PivotTo(base * CFrame.Angles(0, k * math.pi / 4, 0))
			local n = touching()
			if n < bestN then bestK, bestN = k, n end
			if n == 0 then break end
		end
		model:PivotTo(base * CFrame.Angles(0, bestK * math.pi / 4, 0))
		if bestN == 0 then return nil end
		model:ScaleTo(model:GetScale() * 0.88)
	end
	-- still touching: try sliding it a little to the side
	local here = model:GetPivot()
	for _, dist in ipairs({ 1.5, 3 }) do
		for k = 0, 7 do
			local a = k * math.pi / 4
			model:PivotTo(CFrame.new(math.sin(a) * dist, 0, math.cos(a) * dist) * here)
			if touching() == 0 then return nil end
		end
	end
	model:PivotTo(here)
	local n, found = touching()
	if n == 0 then return nil end
	local names = {}
	for h in pairs(found) do table.insert(names, h.Parent.Name .. "." .. h.Name) end
	return table.concat(names, "/")
end

function Kit.replaceCampus()
	local school = workspace.School
	local garden = school:FindFirstChild("Gardens")
	assert(garden, "Run buildCourtyard() first")
	local backups = game.ServerStorage.Backups.OriginalTrees
	local folder = garden:FindFirstChild("CampusTrees")
	if folder then folder:Destroy() end
	folder = Instance.new("Folder")
	folder.Name = "CampusTrees"
	folder.Parent = garden

	local old = {}
	for _, d in ipairs(school:GetDescendants()) do
		if d:IsA("Model") and (d.Name == "ShadeTree" or d.Name == "PalmTree" or d.Name == "Bush") and not d:IsDescendantOf(garden) then
			table.insert(old, d)
		end
	end
	local ignore = { garden, workspace:FindFirstChild("GameplayMarkers") }
	local counts = { ShadeTree = 0, PalmTree = 0, Bush = 0 }
	local stuck = {}
	for i, m in ipairs(old) do
		local foot, footY = footOf(m)
		m:SetAttribute("OriginalParent", m.Parent:GetFullName())
		m.Parent = backups
		local gy = groundAt(foot.X, foot.Z, ignore)
		if gy > footY + 3 then gy = math.max(footY, 0) end -- never land on a roof or a sign
		local seed = 200 + i
		local new
		if m.Name == "ShadeTree" then
			new = Kit.mangoTree(CFrame.new(), seed, 0.8 + (i % 3) * 0.06, true)
		elseif m.Name == "PalmTree" then
			new = Kit.coconutPalm(CFrame.new(), seed, 0.82 + (i % 4) * 0.05, true)
		else
			new = Kit.santan(CFrame.new(), seed, 1.35, i % 3 == 0)
		end
		place(new, folder, foot.X, gy + 0.05, foot.Z, i * 1.3)
		local left = fitInPlace(new, ignore)
		if left then table.insert(stuck, ("%s at %d,%d touches %s"):format(new.Name, math.floor(foot.X), math.floor(foot.Z), left)) end
		counts[m.Name] += 1
		if i % 6 == 0 then task.wait() end
	end
	local parts = 0
	for _, d in ipairs(folder:GetDescendants()) do
		if d:IsA("BasePart") then parts += 1 end
	end
	return ("Campus swapped: %d mango (was ShadeTree), %d coconut palms, %d santan (was Bush); %d new parts."):format(
		counts.ShadeTree, counts.PalmTree, counts.Bush, parts) .. (#stuck > 0 and ("\nStill touching: " .. table.concat(stuck, "; ")) or "")
end

function Kit.restoreCourtyard()
	local garden = workspace.School:FindFirstChild("Gardens")
	if garden then garden:Destroy() end
	local old = game.ServerStorage:FindFirstChild("Backups") and game.ServerStorage.Backups:FindFirstChild("OriginalTrees")
	local n = 0
	if old then
		for _, m in ipairs(old:GetChildren()) do
			m.Parent = findPath(m:GetAttribute("OriginalParent")) or workspace.School.Campus
			m:SetAttribute("OriginalParent", nil)
			n += 1
		end
	end
	return "Put back " .. n .. " original trees and bushes."
end

return Kit
