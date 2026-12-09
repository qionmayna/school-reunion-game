--[[
  CleanersRoom  (ModuleScript in ServerStorage.MapTools)
  Gets Room 103 of the back school building ready for CLEANERS' DUTY
  (the game itself is ServerScriptService.CleanersDutyServer).

  run()  builds, in Room 103 > CleanersDuty:
    - 5 jalousie windows (slanted glass slats) in place of the plain windows
      (the old glass is hidden, not deleted: attribute CR_OrigT)
    - a cleaning corner: 2 walis tingting, dustpan, mop and bucket,
      and the green / blue "Nabubulok / Di-Nabubulok" trash bins
    - the "CLEANERS OF THE DAY" board inside (press E here to start)
    - a sign outside the door, and an invisible CleanersZone box
  undo() removes all of it and shows the old windows again.

  Run it once from the command bar:
    require(game.ServerStorage.MapTools.CleanersRoom).run()
]]

local M = {}

local ROOM_PATH = { "School", "Campus", "BackBuilding", "Interiors", "Classrooms", "Room 103" }
local FLOOR_Y = 1.8
local WINDOWS = {   -- window centers (x, z), y = 6.5; +1 = the inside is +Z, -1 = the inside is -Z
	{ 18, -205, 1 }, { 27, -205, 1 }, { 36, -205, 1 },
	{ 18, -188, -1 }, { 36, -188, -1 },
}

local function room()
	local r = workspace
	for _, n in ipairs(ROOM_PATH) do
		r = r and r:FindFirstChild(n)
	end
	return r
end

local function P(parent, props)
	local p = Instance.new(props.ClassName or "Part")
	props.ClassName = nil
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in pairs(props) do p[k] = v end
	p.Parent = parent
	return p
end

local function cyl(parent, name, a, b, d, color, material)
	-- a cylinder from point a to point b
	local len = (b - a).Magnitude
	return P(parent, { Name = name, Shape = Enum.PartType.Cylinder, Size = Vector3.new(len, d, d),
		CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), Color = color,
		Material = material or Enum.Material.Wood, CanCollide = false, CastShadow = false })
end

local function textGui(part, face, text, props)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 60
	g.LightInfluence = 0.3
	g.Parent = part
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.Text = text
	t.TextColor3 = Color3.new(1, 1, 1)
	for k, v in pairs(props or {}) do t[k] = v end
	t.Parent = g
	return g, t
end

-- a walis tingting (stick broom): a fan of thin midrib sticks tied near the top.
-- base = where the tips touch the floor, lean = the tilt (a CFrame rotation)
function M.walis(parent, base, lean, scale)
	scale = scale or 1
	local m = Instance.new("Model")
	m.Name = "WalisTingting"
	local top = base * lean * CFrame.new(0, 4.4 * scale, 0)
	local tie = base * lean * CFrame.new(0, 3.1 * scale, 0)
	local stick = Color3.fromRGB(196, 170, 112)
	local n = 16
	for i = 1, n do
		local a = (i / n) * math.pi * 2
		local r = (0.18 + (i % 3) * 0.12) * scale
		local tip = (base * lean * CFrame.new(math.cos(a) * r * 2.2, 0.05, math.sin(a) * r * 0.9)).Position
		local mid = (tie * CFrame.new(math.cos(a) * 0.06 * scale, 0, math.sin(a) * 0.06 * scale)).Position
		local up = (top * CFrame.new(math.cos(a) * 0.04 * scale, -0.05 * (i % 4), math.sin(a) * 0.04 * scale)).Position
		cyl(m, "Stick", tip, mid, 0.06 * scale, stick:Lerp(Color3.fromRGB(150, 120, 70), (i % 4) / 6))
		cyl(m, "Stick", mid, up, 0.06 * scale, stick)
	end
	-- the plastic tie (often red or blue) that holds the bundle
	P(m, { Name = "Tie", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.35 * scale, 0.34 * scale, 0.34 * scale),
		CFrame = tie * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(200, 40, 50), CanCollide = false })
	P(m, { Name = "Tie", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2 * scale, 0.26 * scale, 0.26 * scale),
		CFrame = (tie * CFrame.new(0, 0.7 * scale, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(40, 90, 200), CanCollide = false })
	m.Parent = parent
	return m
end

local function jalousie(parent, x, z, inward, index)
	local m = Instance.new("Model")
	m.Name = "JalousieWindow"
	m:SetAttribute("WindowIndex", index)
	local center = CFrame.new(x, 6.5, z)
	local metal = Color3.fromRGB(170, 172, 178)
	-- side rails and the crank
	for _, sx in ipairs({ -2.38, 2.38 }) do
		P(m, { Name = "Rail", Size = Vector3.new(0.18, 5, 0.3), CFrame = center * CFrame.new(sx, 0, 0), Color = metal,
			Material = Enum.Material.Metal, CanCollide = false })
	end
	P(m, { Name = "Crank", Size = Vector3.new(0.12, 0.12, 0.5), CFrame = center * CFrame.new(2.1, -2.2, inward * 0.35), Color = metal,
		Material = Enum.Material.Metal, CanCollide = false })
	P(m, { Name = "CrankKnob", Shape = Enum.PartType.Ball, Size = Vector3.new(0.22, 0.22, 0.22), CFrame = center * CFrame.new(2.1, -2.2, inward * 0.62),
		Color = Color3.fromRGB(60, 60, 60), CanCollide = false })
	-- 8 slanted glass slats (half open, like a real Filipino classroom window)
	for i = 0, 7 do
		local y = -2.2 + i * 0.63
		P(m, { Name = "Slat", Size = Vector3.new(4.6, 0.7, 0.06), Color = Color3.fromRGB(200, 222, 230), Material = Enum.Material.Glass,
			Transparency = 0.45, Reflectance = 0.1, CanCollide = false, CastShadow = false,
			CFrame = center * CFrame.new(0, y, 0) * CFrame.Angles(math.rad(-35 * inward), 0, 0) })
	end
	-- where you stand to wipe it (the game adds the Wipe prompt here)
	P(m, { Name = "WipeSpot", Size = Vector3.new(4, 4, 0.2), CFrame = center * CFrame.new(0, -0.5, inward * 1.2), Transparency = 1,
		CanCollide = false, CanQuery = false, CanTouch = false })
	m.Parent = parent
	return m
end

function M.run()
	local r = room()
	assert(r, "Room 103 not found (run BackBuildingInteriors first)")
	M.undo()
	local root = Instance.new("Model")
	root.Name = "CleanersDuty"

	-- 1. jalousie windows: hide the plain glass (keep it solid), add slats
	local wins = Instance.new("Folder")
	wins.Name = "Windows"
	wins.Parent = root
	local bb = workspace.School.Campus.BackBuilding
	for i, w in ipairs(WINDOWS) do
		for _, d in ipairs(bb:GetDescendants()) do
			if d:IsA("BasePart") and (d.Name == "WindowGlass" or d.Name == "WindowBar")
				and math.abs(d.Position.X - w[1]) < 0.5 and math.abs(d.Position.Z - w[2]) < 0.5 and math.abs(d.Position.Y - 6.5) < 0.5 then
				d:SetAttribute("CR_OrigT", d.Transparency)
				d.Transparency = 1
			end
		end
		jalousie(wins, w[1], w[2], w[3], i)
	end

	-- 2. cleaning corner (back right, by the bulletin board)
	local corner = Instance.new("Model")
	corner.Name = "CleaningCorner"
	corner.Parent = root
	local cx, cz = 38.6, -203.2
	-- two walis tingting leaning on the wall
	M.walis(corner, CFrame.new(cx - 0.3, FLOOR_Y, cz + 0.9), CFrame.Angles(math.rad(-12), 0, math.rad(4)))
	M.walis(corner, CFrame.new(cx + 0.4, FLOOR_Y, cz + 0.7), CFrame.Angles(math.rad(-10), math.rad(30), math.rad(-6)))
	-- dustpan (pandakot) with a long handle
	local pan = CFrame.new(cx - 1.8, FLOOR_Y + 0.08, cz + 0.6)
	P(corner, { Name = "Dustpan", Size = Vector3.new(1.3, 0.08, 1), CFrame = pan, Color = Color3.fromRGB(60, 140, 70) })
	P(corner, { Name = "Dustpan", Size = Vector3.new(1.3, 0.4, 0.08), CFrame = pan * CFrame.new(0, 0.2, -0.5), Color = Color3.fromRGB(60, 140, 70) })
	cyl(corner, "DustpanHandle", (pan * CFrame.new(0, 0.3, -0.5)).Position, (pan * CFrame.new(0, 3, -0.8)).Position, 0.12, Color3.fromRGB(40, 100, 50), Enum.Material.Plastic)
	-- mop in a bucket
	local bucket = CFrame.new(cx - 3.4, FLOOR_Y + 0.6, cz + 0.6)
	P(corner, { Name = "Bucket", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 1.3, 1.3), CFrame = bucket * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(230, 170, 40), Material = Enum.Material.Plastic })
	P(corner, { Name = "Water", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, 1.15, 1.15), CFrame = (bucket * CFrame.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(120, 160, 170), Material = Enum.Material.Glass, Transparency = 0.3, CanCollide = false })
	cyl(corner, "MopHandle", (bucket * CFrame.new(0, 0.2, 0)).Position, (bucket * CFrame.new(0.3, 4.6, -0.7)).Position, 0.12, Color3.fromRGB(150, 110, 70))
	-- trash bins: segregation, just like in school
	for i, b in ipairs({ { "NABUBULOK", Color3.fromRGB(60, 150, 70) }, { "DI-NABUBULOK", Color3.fromRGB(50, 100, 190) } }) do
		local pos = CFrame.new(39 - 0, FLOOR_Y + 1, -198 + i * 1.7)
		local bin = P(corner, { Name = "TrashBin", Size = Vector3.new(1.3, 2, 1.3), CFrame = pos, Color = b[2], Material = Enum.Material.Plastic })
		P(corner, { Name = "BinRim", Size = Vector3.new(1.45, 0.15, 1.45), CFrame = pos * CFrame.new(0, 1, 0), Color = b[2]:Lerp(Color3.new(0, 0, 0), 0.25), Material = Enum.Material.Plastic })
		textGui(bin, Enum.NormalId.Left, b[1], { TextColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(1, 0.3), Position = UDim2.fromScale(0, 0.35) })
	end

	-- 3. the CLEANERS OF THE DAY board, inside, next to the door
	local board = P(root, { Name = "CleanersBoard", Size = Vector3.new(3.2, 3.6, 0.15), CFrame = CFrame.new(31.3, 6.4, -188.75),
		Color = Color3.fromRGB(40, 70, 50), Material = Enum.Material.Wood })
	P(root, { Name = "BoardFrame", Size = Vector3.new(3.5, 3.9, 0.1), CFrame = CFrame.new(31.3, 6.4, -188.67), Color = Color3.fromRGB(120, 80, 45), Material = Enum.Material.Wood })
	-- (the game draws the live status on the board's Front face, which faces into the room)

	-- 4. a sign outside by the door
	local sign = P(root, { Name = "DoorSign", Size = Vector3.new(3, 1.6, 0.15), CFrame = CFrame.new(31.3, 7.6, -187.2),
		Color = Color3.fromRGB(250, 245, 230) })
	textGui(sign, Enum.NormalId.Back, "ROOM 103\nCLEANERS' DUTY 🧹", { TextColor3 = Color3.fromRGB(110, 40, 40) })

	-- 5. the room box (who is inside) and where Ma'am walks
	P(root, { Name = "CleanersZone", Size = Vector3.new(26, 11, 15.2), CFrame = CFrame.new(26.85, FLOOR_Y + 5.5, -196.5),
		Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	for i, pt in ipairs({ Vector3.new(27, FLOOR_Y, -183), Vector3.new(27, FLOOR_Y, -190.5), Vector3.new(19, FLOOR_Y, -192.5) }) do
		P(root, { Name = "MaamPath" .. i, Size = Vector3.new(1, 0.2, 1), CFrame = CFrame.new(pt + Vector3.new(0, 0.1, 0)), Transparency = 1,
			CanCollide = false, CanQuery = false, CanTouch = false })
	end

	root.Parent = r
	return root
end

function M.undo()
	local r = room()
	if not r then return end
	local old = r:FindFirstChild("CleanersDuty")
	if old then old:Destroy() end
	for _, d in ipairs(workspace.School.Campus.BackBuilding:GetDescendants()) do
		local t = d:GetAttribute("CR_OrigT")
		if t ~= nil then
			d.Transparency = t
			d:SetAttribute("CR_OrigT", nil)
		end
	end
end

return M
