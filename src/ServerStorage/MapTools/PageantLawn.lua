--[[
  PageantLawn  (ModuleScript in ServerStorage.MapTools)
  Builds the "Muse & Escort of the Week" lawn between the covered court,
  the yellow school building and the white east building (place v54).

   - Pageant Runway: a stage with a big Top 3 screen, a catwalk with
     flower arches and spotlights, and benches for the audience
   - Ballot Booth: where you vote (ServerScriptService.PageantServer adds the prompt)
   - Candidate Wall: who is running this week, and where you sign up
   - Throne Gazebo: last week's Muse and Escort
   - Hall of Fame: winners of past weeks
   - an entrance arch
  The screens and boards are filled in by PageantServer while the game runs.
  One coconut palm that stood where the stage goes is moved behind it.

  Run once from the command bar:
      require(game.ServerStorage.MapTools.PageantLawn).run()
  Undo:
      require(game.ServerStorage.MapTools.PageantLawn).undo()
]]

local M = {}

local NAME = "PageantLawn"

local CX = 88                       -- middle of the runway (x)
local STAGE_BACK, STAGE_FRONT = -170, -158
local STAGE_W = 32
local STAGE_H = 3
local WALK_W = 6
local WALK_END = -126               -- the catwalk runs from the stage to here
local GAZEBO = Vector3.new(73, 0, -140)
local BOOTH = Vector3.new(101, 0, -140)
local CANDIDATE_WALL = Vector3.new(100, 0, -112)
local HALL_WALL = Vector3.new(74, 0, -112)
local ARCH_Z = -77

local PALMS = {
	{ Near = Vector3.new(100, 0, -160), To = Vector3.new(108, 0, -175) },
}

local GOLD = Color3.fromRGB(222, 178, 70)
local PLUM = Color3.fromRGB(66, 44, 72)
local PLUM_DARK = Color3.fromRGB(40, 26, 46)
local MAROON = Color3.fromRGB(150, 34, 58)
local PINK = Color3.fromRGB(240, 150, 190)
local WHITE = Color3.fromRGB(250, 246, 238)
local WOOD = Color3.fromRGB(150, 104, 64)
local DARK_WOOD = Color3.fromRGB(96, 64, 40)
local STEEL = Color3.fromRGB(70, 70, 76)

------------------------------------------------------------------ helpers
local function P(parent, name, size, cf, color, material, class)
	local p = Instance.new(class or "Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = typeof(cf) == "Vector3" and CFrame.new(cf) or cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- a part you can't bump into (decoration)
local function D(parent, name, size, cf, color, material, class)
	local p = P(parent, name, size, cf, color, material, class)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	if math.max(size.X, size.Y, size.Z) < 3 then p.CastShadow = false end
	return p
end

local function ball(parent, pos, d, color, material)
	local p = D(parent, "Flower", Vector3.new(d, d, d), pos, color, material or Enum.Material.SmoothPlastic)
	p.Shape = Enum.PartType.Ball
	return p
end

local function cylinderUp(parent, name, height, dia, pos, color, material, solid)
	local f = solid and P or D
	local p = f(parent, name, Vector3.new(height, dia, dia), CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2), color, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function facing(pos, dir)
	return CFrame.lookAt(pos, pos + dir)
end

-- a sign with text on its front face
local function sign(parent, name, size, cf, bg, text, fg, font)
	local p = D(parent, name, size, cf, bg)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0.3
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = font or Enum.Font.GothamBlack
	t.TextColor3 = fg or GOLD
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.12, 0)
	pad.PaddingBottom = UDim.new(0.12, 0)
	pad.PaddingLeft = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.04, 0)
	pad.Parent = t
	t.Parent = g
	g.Parent = p
	return p
end

------------------------------------------------------------------ runway
local function buildRunway(m)
	local R = Instance.new("Model")
	R.Name = "Runway"
	local x0, x1 = CX - STAGE_W / 2, CX + STAGE_W / 2
	local zc = (STAGE_BACK + STAGE_FRONT) / 2
	local d = STAGE_FRONT - STAGE_BACK
	-- stage
	P(R, "Stage", Vector3.new(STAGE_W, STAGE_H, d), Vector3.new(CX, STAGE_H / 2, zc), WOOD, Enum.Material.WoodPlanks)
	D(R, "StageSkirt", Vector3.new(STAGE_W + 0.2, STAGE_H - 0.4, 0.2), Vector3.new(CX, STAGE_H / 2 - 0.2, STAGE_FRONT + 0.05), MAROON, Enum.Material.Fabric)
	D(R, "StageTrim", Vector3.new(STAGE_W + 0.3, 0.3, 0.3), Vector3.new(CX, STAGE_H - 0.1, STAGE_FRONT + 0.1), GOLD, Enum.Material.Metal)
	-- steps up to the stage on both sides
	for _, sx in ipairs({ -1, 1 }) do
		for i = 1, 2 do
			P(R, "Step", Vector3.new(2, i, 4), Vector3.new(CX + sx * (STAGE_W / 2 + 1 + (2 - i) * 2), i / 2, zc + 2), WOOD, Enum.Material.WoodPlanks)
		end
	end
	-- backdrop with the Top 3 screen
	P(R, "Backdrop", Vector3.new(STAGE_W, 22, 1), Vector3.new(CX, STAGE_H + 11, STAGE_BACK - 0.5), PLUM_DARK, Enum.Material.Fabric)
	D(R, "BackdropTrim", Vector3.new(STAGE_W + 0.6, 0.6, 1.4), Vector3.new(CX, STAGE_H + 22, STAGE_BACK - 0.5), GOLD, Enum.Material.Metal)
	local screen = D(R, "TopScreen", Vector3.new(26, 13, 0.3), facing(Vector3.new(CX, STAGE_H + 10, STAGE_BACK + 0.2), Vector3.new(0, 0, 1)), Color3.fromRGB(20, 14, 26))
	screen:SetAttribute("PageantScreen", "Top3")
	D(R, "ScreenFrame", Vector3.new(27, 14, 0.2), facing(Vector3.new(CX, STAGE_H + 10, STAGE_BACK + 0.05), Vector3.new(0, 0, 1)), GOLD, Enum.Material.Metal)
	sign(R, "StageSign", Vector3.new(20, 2.6, 0.3), facing(Vector3.new(CX, STAGE_H + 19.5, STAGE_BACK + 0.2), Vector3.new(0, 0, 1)), MAROON,
		"♛  MUSE & ESCORT OF THE WEEK  ♛", GOLD)
	-- flower pots on the stage front corners
	for _, sx in ipairs({ -1, 1 }) do
		local pot = Vector3.new(CX + sx * (STAGE_W / 2 - 1.5), STAGE_H, STAGE_FRONT - 1.5)
		cylinderUp(R, "Pot", 1.6, 1.8, pot + Vector3.new(0, 0.8, 0), WHITE, Enum.Material.Concrete)
		for k = 0, 4 do
			local a = k / 5 * math.pi * 2
			ball(R, pot + Vector3.new(math.cos(a) * 0.6, 2.1 + (k % 2) * 0.3, math.sin(a) * 0.6), 0.9, (k % 2 == 0) and PINK or WHITE)
		end
	end

	-- catwalk
	local len = WALK_END - STAGE_FRONT
	local wz = STAGE_FRONT + len / 2
	P(R, "Catwalk", Vector3.new(WALK_W, STAGE_H, math.abs(len)), Vector3.new(CX, STAGE_H / 2, wz), WHITE, Enum.Material.Marble)
	D(R, "CarpetRed", Vector3.new(WALK_W - 2, 0.05, math.abs(len)), Vector3.new(CX, STAGE_H + 0.03, wz), MAROON, Enum.Material.Fabric)
	for _, sx in ipairs({ -1, 1 }) do
		local strip = D(R, "LightStrip", Vector3.new(0.2, 0.2, math.abs(len)), Vector3.new(CX + sx * (WALK_W / 2 - 0.15), STAGE_H + 0.05, wz), GOLD, Enum.Material.Neon)
		strip:SetAttribute("PageantGlow", true)
	end
	for i = 1, 2 do
		P(R, "Step", Vector3.new(WALK_W, STAGE_H - i, 1.5), Vector3.new(CX, (STAGE_H - i) / 2, WALK_END + 0.75 + (i - 1) * 1.5), WHITE, Enum.Material.Marble)
	end

	-- flower arches over the catwalk
	for _, z in ipairs({ -152, -142, -132 }) do
		local A = Instance.new("Model")
		A.Name = "FlowerArch"
		for _, sx in ipairs({ -1, 1 }) do
			cylinderUp(A, "Post", 13, 0.6, Vector3.new(CX + sx * (WALK_W / 2 + 1), 6.5, z), GOLD, Enum.Material.Metal, true)
		end
		D(A, "Beam", Vector3.new(WALK_W + 2.6, 0.5, 0.5), Vector3.new(CX, 13, z), GOLD, Enum.Material.Metal)
		for k = 0, 8 do
			local x = CX - (WALK_W / 2 + 1) + k * (WALK_W + 2) / 8
			ball(A, Vector3.new(x, 13.3 + math.sin(k / 8 * math.pi) * 0.6, z), 1, (k % 2 == 0) and PINK or WHITE)
		end
		local lamp = D(A, "Lamp", Vector3.new(1, 0.6, 1), Vector3.new(CX, 12.5, z), WHITE, Enum.Material.Neon)
		local light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Bottom
		light.Angle = 70
		light.Range = 16
		light.Brightness = 2
		light.Color = Color3.fromRGB(255, 225, 200)
		light.Parent = lamp
		A.Parent = R
	end

	-- two big spotlights on poles aimed at the catwalk
	for _, sx in ipairs({ -1, 1 }) do
		local base = Vector3.new(CX + sx * (STAGE_W / 2 + 2), 0, STAGE_FRONT + 8)
		cylinderUp(R, "LightPole", 16, 0.7, base + Vector3.new(0, 8, 0), STEEL, Enum.Material.Metal, true)
		local head = D(R, "SpotHead", Vector3.new(1.6, 1.6, 2.4), CFrame.lookAt(base + Vector3.new(0, 16, 0), Vector3.new(CX, STAGE_H, -138)), PLUM_DARK, Enum.Material.Metal)
		local lens = D(R, "SpotLens", Vector3.new(1.3, 1.3, 0.2), head.CFrame * CFrame.new(0, 0, -1.25), Color3.fromRGB(255, 240, 210), Enum.Material.Neon)
		local light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Front
		light.Angle = 35
		light.Range = 40
		light.Brightness = 3
		light.Parent = lens
	end

	-- benches for the audience on both sides of the catwalk, facing it
	for _, sx in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -152, -144, -136 }) do
			local B = Instance.new("Model")
			B.Name = "AudienceBench"
			local x = CX + sx * 7
			local dir = Vector3.new(-sx, 0, 0)
			local seat = P(B, "BenchSeat", Vector3.new(6, 0.4, 1.6), facing(Vector3.new(x, 1.8, z), dir), WOOD, Enum.Material.Wood, "Seat")
			seat.Anchored = true
			D(B, "BenchBack", Vector3.new(6, 1.6, 0.3), facing(Vector3.new(x + sx * 0.75, 2.9, z), dir), WOOD, Enum.Material.Wood)
			for _, dz in ipairs({ -2.4, 2.4 }) do
				P(B, "Leg", Vector3.new(1.4, 1.6, 0.3), Vector3.new(x, 0.8, z + dz), DARK_WOOD, Enum.Material.Wood)
			end
			B.Parent = R
		end
	end

	-- confetti comes from here at the coronation
	local c = D(R, "ConfettiPoint", Vector3.new(STAGE_W, 1, 20), Vector3.new(CX, 18, -150), WHITE)
	c.Transparency = 1
	R.Parent = m
end

------------------------------------------------------------------ throne gazebo
local function buildGazebo(m)
	local G = Instance.new("Model")
	G.Name = "ThroneGazebo"
	local c = GAZEBO
	cylinderUp(G, "Floor", 1, 13, c + Vector3.new(0, 0.5, 0), WHITE, Enum.Material.Marble, true)
	cylinderUp(G, "FloorTrim", 0.3, 13.4, c + Vector3.new(0, 0.85, 0), GOLD, Enum.Material.Metal)
	for k = 0, 3 do
		local a = math.rad(45 + k * 90)
		local pos = c + Vector3.new(math.cos(a) * 5, 0, math.sin(a) * 5)
		cylinderUp(G, "Post", 10, 0.7, pos + Vector3.new(0, 6, 0), WHITE, Enum.Material.Marble, true)
		-- flowers climbing the post
		for h = 0, 3 do
			ball(G, pos + Vector3.new(0.4 * math.cos(h * 1.7), 3 + h * 2.2, 0.4 * math.sin(h * 1.7)), 0.8, (h % 2 == 0) and PINK or WHITE)
		end
	end
	cylinderUp(G, "Roof", 0.8, 13.5, c + Vector3.new(0, 11.4, 0), PINK, Enum.Material.SmoothPlastic)
	cylinderUp(G, "RoofTop", 1.2, 9, c + Vector3.new(0, 12.4, 0), PINK, Enum.Material.SmoothPlastic)
	cylinderUp(G, "RoofTop2", 1.2, 5, c + Vector3.new(0, 13.6, 0), PINK, Enum.Material.SmoothPlastic)
	ball(G, c + Vector3.new(0, 14.8, 0), 1.4, GOLD, Enum.Material.Metal)
	cylinderUp(G, "RoofTrim", 0.3, 13.8, c + Vector3.new(0, 11, 0), GOLD, Enum.Material.Metal)

	-- two gold thrones, facing the entrance (+Z)
	for i, cat in ipairs({ "Muse", "Escort" }) do
		local x = c.X + (i == 1 and -2.2 or 2.2)
		local z = c.Z - 1
		local seat = P(G, cat .. "Throne", Vector3.new(2.6, 0.6, 2.4), facing(Vector3.new(x, 2.3, z), Vector3.new(0, 0, 1)), Color3.fromRGB(180, 30, 50), Enum.Material.Fabric, "Seat")
		seat.Anchored = true
		P(G, "ThroneBase", Vector3.new(2.8, 1.2, 2.6), Vector3.new(x, 1.5, z), GOLD, Enum.Material.Metal)
		P(G, "ThroneBack", Vector3.new(2.8, 5, 0.5), Vector3.new(x, 4.6, z - 1.3), GOLD, Enum.Material.Metal)
		D(G, "ThroneCushion", Vector3.new(2.2, 3.6, 0.2), facing(Vector3.new(x, 4.6, z - 1), Vector3.new(0, 0, 1)), Color3.fromRGB(180, 30, 50), Enum.Material.Fabric)
		ball(G, Vector3.new(x, 7.4, z - 1.3), 1, GOLD, Enum.Material.Metal)
		for _, sx in ipairs({ -1, 1 }) do
			D(G, "ThroneArm", Vector3.new(0.4, 1.2, 2.4), Vector3.new(x + sx * 1.4, 3, z), GOLD, Enum.Material.Metal)
		end
	end
	-- the banner with this week's winners (filled in by PageantServer)
	local banner = D(G, "ChampionBanner", Vector3.new(7.4, 2.6, 0.2), facing(Vector3.new(c.X, 8.6, c.Z + 3.6), Vector3.new(0, 0, 1)), MAROON, Enum.Material.Fabric)
	banner:SetAttribute("PageantScreen", "Champions")
	G.Parent = m
end

------------------------------------------------------------------ ballot booth
local function buildBooth(m)
	local B = Instance.new("Model")
	B.Name = "BallotBooth"
	local c = BOOTH
	P(B, "Floor", Vector3.new(6, 0.4, 6), c + Vector3.new(0, 0.2, 0), DARK_WOOD, Enum.Material.WoodPlanks)
	P(B, "BackWall", Vector3.new(6, 7.5, 0.4), c + Vector3.new(0, 4, -2.8), WOOD, Enum.Material.WoodPlanks)
	for _, sx in ipairs({ -1, 1 }) do
		P(B, "SideWall", Vector3.new(0.4, 7.5, 6), c + Vector3.new(sx * 2.8, 4, 0), WOOD, Enum.Material.WoodPlanks)
		-- half curtains at the front
		D(B, "Curtain", Vector3.new(1.6, 6, 0.15), c + Vector3.new(sx * 2.0, 4.4, 2.9), Color3.fromRGB(40, 70, 150), Enum.Material.Fabric)
	end
	P(B, "Roof", Vector3.new(7.4, 0.5, 7.4), c + Vector3.new(0, 8, 0), MAROON, Enum.Material.WoodPlanks)
	P(B, "Table", Vector3.new(3.6, 0.3, 2), c + Vector3.new(0, 3.2, -1.6), DARK_WOOD, Enum.Material.Wood)
	P(B, "TableLeg", Vector3.new(3.2, 2.9, 1.6), c + Vector3.new(0, 1.85, -1.6), DARK_WOOD, Enum.Material.Wood)
	local box = P(B, "BallotBox", Vector3.new(2, 1.8, 1.4), c + Vector3.new(0, 4.25, -1.6), WHITE, Enum.Material.SmoothPlastic)
	box:SetAttribute("PageantPrompt", "Vote")
	D(B, "Slot", Vector3.new(1.1, 0.05, 0.2), c + Vector3.new(0, 5.17, -1.6), Color3.fromRGB(20, 20, 20))
	D(B, "BoxBand", Vector3.new(2.05, 0.35, 1.45), c + Vector3.new(0, 4.6, -1.6), MAROON)
	sign(B, "BoothSign", Vector3.new(7, 1.6, 0.3), facing(c + Vector3.new(0, 9.1, 3.5), Vector3.new(0, 0, 1)), MAROON, "BALLOT BOOTH", GOLD)
	local status = D(B, "StatusBoard", Vector3.new(4.6, 1.4, 0.2), facing(c + Vector3.new(0, 6.4, -2.55), Vector3.new(0, 0, 1)), PLUM_DARK)
	status:SetAttribute("PageantScreen", "BoothStatus")
	B.Parent = m
end

------------------------------------------------------------------ walls
local function board(m, name, center, width, title, kind)
	local W = Instance.new("Model")
	W.Name = name
	for _, sx in ipairs({ -1, 1 }) do
		P(W, "Post", Vector3.new(0.6, 11, 0.6), center + Vector3.new(sx * (width / 2 + 0.3), 5.5, -0.2), DARK_WOOD, Enum.Material.Wood)
	end
	P(W, "Board", Vector3.new(width, 8, 0.5), center + Vector3.new(0, 6, -0.2), Color3.fromRGB(176, 130, 86), Enum.Material.Wood)
	local face = D(W, "Face", Vector3.new(width - 0.6, 7.4, 0.1), facing(center + Vector3.new(0, 6, 0.1), Vector3.new(0, 0, 1)), Color3.fromRGB(196, 150, 100), Enum.Material.Fabric)
	face:SetAttribute("PageantScreen", kind)
	sign(W, "Header", Vector3.new(width, 1.6, 0.3), facing(center + Vector3.new(0, 10.8, -0.2), Vector3.new(0, 0, 1)), MAROON, title, GOLD)
	D(W, "Roof", Vector3.new(width + 1.6, 0.4, 1.6), center + Vector3.new(0, 11.8, -0.2), PLUM, Enum.Material.WoodPlanks)
	W.Parent = m
	return face
end

local function buildArch(m)
	local A = Instance.new("Model")
	A.Name = "EntranceArch"
	for _, sx in ipairs({ -1, 1 }) do
		cylinderUp(A, "Pillar", 15, 1.2, Vector3.new(CX + sx * 8, 7.5, ARCH_Z), WHITE, Enum.Material.Marble, true)
		for h = 0, 5 do
			ball(A, Vector3.new(CX + sx * 8 + 0.6 * math.cos(h * 2), 2 + h * 2.2, ARCH_Z + 0.6 * math.sin(h * 2)), 0.9, (h % 2 == 0) and PINK or WHITE)
		end
	end
	sign(A, "ArchSign", Vector3.new(18, 3, 0.4), facing(Vector3.new(CX, 15.5, ARCH_Z), Vector3.new(0, 0, 1)), MAROON, "MUSE & ESCORT OF THE WEEK", GOLD)
	sign(A, "ArchSignBack", Vector3.new(18, 3, 0.4), facing(Vector3.new(CX, 15.5, ARCH_Z - 0.45), Vector3.new(0, 0, -1)), MAROON, "VOTE DAILY • CROWNED EVERY SATURDAY", GOLD)
	A.Parent = m
end

------------------------------------------------------------------ trees
local function trees()
	local g = workspace.School:FindFirstChild("Gardens")
	return g and g:FindFirstChild("CampusTrees")
end

local function movePalms()
	local t = trees()
	if not t then return end
	for _, tree in ipairs(t:GetChildren()) do
		if tree:IsA("Model") and tree:GetAttribute("PL_OldPivot") == nil then
			local p = tree:GetPivot().Position
			for _, move in ipairs(PALMS) do
				if (Vector3.new(p.X, 0, p.Z) - move.Near).Magnitude < 4 then
					tree:SetAttribute("PL_OldPivot", tree:GetPivot())
					tree:PivotTo(tree:GetPivot() + Vector3.new(move.To.X - p.X, 0, move.To.Z - p.Z))
					break
				end
			end
		end
	end
end

function M.run()
	M.undo()
	local m = Instance.new("Model")
	m.Name = NAME
	buildRunway(m)
	buildGazebo(m)
	buildBooth(m)
	board(m, "CandidateWall", CANDIDATE_WALL, 14, "CANDIDATES THIS WEEK", "Candidates")
	board(m, "HallOfFame", HALL_WALL, 14, "HALL OF FAME", "HallOfFame")
	buildArch(m)
	m.Parent = workspace.School
	movePalms()
	local n = 0
	for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
	return "Pageant lawn built (" .. n .. " parts)"
end

function M.undo()
	local old = workspace.School:FindFirstChild(NAME)
	if old then old:Destroy() end
	local t = trees()
	if t then
		for _, tree in ipairs(t:GetChildren()) do
			local cf = tree:GetAttribute("PL_OldPivot")
			if cf then
				tree:PivotTo(cf)
				tree:SetAttribute("PL_OldPivot", nil)
			end
		end
	end
	return "Pageant lawn removed"
end

return M
