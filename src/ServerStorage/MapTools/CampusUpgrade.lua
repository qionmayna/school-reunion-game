--[[
  CampusUpgrade  (ModuleScript in ServerStorage.MapTools)
  The realism pass for the rest of the school (the hallway has its own HallwayUpgrade):
   - calmer colors everywhere: plum trims instead of bright purple, muted roof colors,
     galvanized-metal court roof, real brick fence posts, wooden canteen benches
   - warm, softer ceiling lights indoors (they looked washed out with Realistic lighting)
   - classrooms: chalkboard writing + chalk tray, Philippine flag, Panatang Makabayan,
     wall clock, ceiling fans, teacher's chair and desk things, bulletin board,
     book cabinet, "Clean As You Go" sign and trash bins

  Run once from the command bar:
      require(game.ServerStorage.MapTools.CampusUpgrade).run()
  Undo everything:
      require(game.ServerStorage.MapTools.CampusUpgrade).undo()
]]

local CollectionService = game:GetService("CollectionService")

local M = {}

local PLUM = Color3.fromRGB(104, 70, 100)
local PLUM_DARK = Color3.fromRGB(78, 52, 76)
local WOOD_DARK = Color3.fromRGB(88, 60, 44)
local WOOD = Color3.fromRGB(122, 86, 60)
local WARM_LIGHT = Color3.fromRGB(255, 238, 214)

local SKIP = { Hallway = true, Gardens = true }

local function school() return workspace.School end

local function restyle(p, color, material)
	if p:GetAttribute("CU_Color") == nil then
		p:SetAttribute("CU_Color", p.Color)
		p:SetAttribute("CU_Material", p.Material.Name)
	end
	p.Color = color
	if material then p.Material = material end
end

local function part(parent, name, size, cf, color, material, shape)
	local p = Instance.new(shape == "Wedge" and "WedgePart" or "Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape and shape ~= "Wedge" then p.Shape = shape end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p:SetAttribute("CU_Added", true)
	p.Parent = parent
	return p
end

local function label(p, text, color, font, pos, size, align, face)
	face = face or Enum.NormalId.Front
	local gui = p:FindFirstChild("Gui_" .. face.Name)
	if not gui then
		gui = Instance.new("SurfaceGui")
		gui.Name = "Gui_" .. face.Name
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 50
		gui.LightInfluence = 1
		gui.Parent = p
	end
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = pos or UDim2.fromScale(0.05, 0.1)
	l.Size = size or UDim2.fromScale(0.9, 0.8)
	l.Text = text
	l.TextScaled = true
	l.Font = font or Enum.Font.GothamBold
	l.TextColor3 = color or Color3.new(0, 0, 0)
	l.TextXAlignment = align or Enum.TextXAlignment.Center
	l.Parent = gui
	return l
end

-- A wall "frame": surface point (at floor height) and the direction pointing into the room.
-- wall(u, y, depth) gives a CFrame for a flat thing on that wall, u = sideways offset.
local function wallFrame(surfacePoint, inward)
	local base = CFrame.lookAt(surfacePoint, surfacePoint + inward)
	return function(u, y, depth)
		return base * CFrame.new(u, y, -(depth or 0.1) / 2)
	end
end

------------------------------------------------------------------------
-- 1. Calmer colors
------------------------------------------------------------------------
local TRIM_NAMES = { Trim = true, Baseboard = true, PillarCap = true, PillarFoot = true, EdgeBeam = true, Base = true, GateArch = true, GateCap = true }
local ROOF_COLORS = {
	["Bright red"] = Color3.fromRGB(146, 68, 54),
	["Dark green"] = Color3.fromRGB(66, 96, 78),
	["Deep blue"] = Color3.fromRGB(58, 78, 108),
}

local function doPalette()
	for _, area in ipairs(school():GetChildren()) do
		if not SKIP[area.Name] then
			for _, p in ipairs(area:GetDescendants()) do
				if p:IsA("BasePart") and not p:GetAttribute("CU_Added") then
					local bc = p.BrickColor.Name
					if bc == "Bright violet" and TRIM_NAMES[p.Name] then
						restyle(p, PLUM_DARK)
					elseif bc == "Bright violet" and p.Name == "Post" then
						restyle(p, Color3.fromRGB(140, 82, 66), Enum.Material.Brick)
					elseif p.Name == "Bench" and p.Parent and p.Parent.Name == "Table" then
						restyle(p, WOOD, Enum.Material.Wood)
					elseif p.Name == "RoofSlope" and ROOF_COLORS[bc] then
						restyle(p, ROOF_COLORS[bc])
					elseif p.Name == "ArchRoof" then
						restyle(p, Color3.fromRGB(128, 140, 152), Enum.Material.Metal)
					elseif p.Name == "Railing" and bc == "Moss" then
						restyle(p, Color3.fromRGB(84, 104, 92))
					end
				end
			end
		end
	end
end

------------------------------------------------------------------------
-- 2. Warm, softer ceiling lights (not the lobby: its lights are already tuned)
------------------------------------------------------------------------
local function doLights()
	for _, area in ipairs(school():GetChildren()) do
		if not SKIP[area.Name] and area.Name ~= "Lobby" then
			for _, lamp in ipairs(area:GetDescendants()) do
				if lamp:IsA("BasePart") and lamp.Name == "CeilingLamp" then
					restyle(lamp, WARM_LIGHT, Enum.Material.Neon)
					for _, l in ipairs(lamp:GetChildren()) do
						if l:IsA("PointLight") then
							if l:GetAttribute("CU_B") == nil then
								l:SetAttribute("CU_B", l.Brightness)
								l:SetAttribute("CU_R", l.Range)
								l:SetAttribute("CU_C", l.Color)
							end
							l.Brightness = 0.7
							l.Range = 22
							l.Color = WARM_LIGHT
						end
					end
					if not lamp:FindFirstChild("PanelGlow") then
						local glow = Instance.new("SurfaceLight")
						glow.Name = "PanelGlow"
						glow.Face = Enum.NormalId.Bottom
						glow.Angle = 110
						glow.Range = 18
						glow.Brightness = 0.9
						glow.Color = WARM_LIGHT
						glow:SetAttribute("CU_Added", true)
						glow.Parent = lamp
					end
				end
			end
		end
	end
end

------------------------------------------------------------------------
-- 3. Classrooms
------------------------------------------------------------------------
local function clock(deco, wall, u, y)
	local rimCF = wall(u, y, 0.2)
	local rot = CFrame.Angles(0, math.rad(90), 0) -- cylinder axis points out of the wall
	part(deco, "ClockRim", Vector3.new(0.2, 1.9, 1.9), rimCF * rot, Color3.fromRGB(40, 40, 44), Enum.Material.Metal, Enum.PartType.Cylinder)
	local faceCF = wall(u, y, 0.32)
	part(deco, "ClockFace", Vector3.new(0.12, 1.65, 1.65), faceCF * rot, Color3.fromRGB(250, 248, 240), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	local front = wall(u, y, 0.42)
	for k = 0, 11 do
		local len = (k % 3 == 0) and 0.22 or 0.12
		part(deco, "ClockTick", Vector3.new(0.05, len, 0.03), front * CFrame.Angles(0, 0, math.rad(k * 30)) * CFrame.new(0, 0.68, 0), Color3.fromRGB(30, 30, 30))
	end
	part(deco, "HourHand", Vector3.new(0.07, 0.42, 0.03), wall(u, y, 0.46) * CFrame.Angles(0, 0, math.rad(-100)) * CFrame.new(0, 0.21, 0), Color3.fromRGB(25, 25, 25))
	part(deco, "MinuteHand", Vector3.new(0.05, 0.62, 0.03), wall(u, y, 0.5) * CFrame.Angles(0, 0, math.rad(40)) * CFrame.new(0, 0.31, 0), Color3.fromRGB(25, 25, 25))
end

local function flag(deco, wall, u, y, W, H)
	-- Philippine flag flat on a wall; the white triangle is on the viewer's left
	part(deco, "FlagBlue", Vector3.new(W, H / 2, 0.06), wall(u, y + H / 4, 0.06), Color3.fromRGB(0, 56, 168))
	part(deco, "FlagRed", Vector3.new(W, H / 2, 0.06), wall(u, y - H / 4, 0.06), Color3.fromRGB(206, 17, 38))
	local tw = H * 0.866
	-- the wall frame faces the viewer, so its +X is the viewer's LEFT: the hoist is at u + W/2
	local hoistU = u + W / 2
	-- WedgePart: right angle at its bottom-back. Turn it so "back" points to the hoist (+X).
	local turn = CFrame.Angles(0, math.rad(90), 0)
	part(deco, "FlagTriangle", Vector3.new(0.06, H / 2, tw), wall(hoistU - tw / 2, y + H / 4, 0.14) * turn, Color3.new(1, 1, 1), nil, "Wedge")
	part(deco, "FlagTriangle", Vector3.new(0.06, H / 2, tw), wall(hoistU - tw / 2, y - H / 4, 0.14) * turn * CFrame.Angles(0, 0, math.pi), Color3.new(1, 1, 1), nil, "Wedge")
	local gold = Color3.fromRGB(252, 209, 22)
	local sunU = hoistU - tw * 0.36
	part(deco, "FlagSun", Vector3.new(0.03, H * 0.19, H * 0.19), wall(sunU, y, 0.2) * CFrame.Angles(0, math.rad(90), 0), gold, nil, Enum.PartType.Cylinder)
	for _, s in ipairs({ { 0.2, H / 2 - 0.25 }, { 0.2, -(H / 2 - 0.25) }, { tw - 0.3, 0 } }) do
		part(deco, "FlagStar", Vector3.new(H * 0.06, H * 0.06, 0.03), wall(hoistU - s[1], y + s[2], 0.2) * CFrame.Angles(0, 0, math.rad(45)), gold)
	end
end

local function sign(deco, wall, u, y, w, h, bg, lines)
	local p = part(deco, "WallSign", Vector3.new(w, h, 0.08), wall(u, y, 0.08), bg)
	local n = #lines
	for i, ln in ipairs(lines) do
		label(p, ln[1], ln[2], ln[3] or Enum.Font.GothamBlack,
			UDim2.fromScale(0.06, (i - 1) / n + 0.03), UDim2.fromScale(0.88, 1 / n - 0.06), ln[4])
	end
	return p
end

local function board(deco, wall, u, y, title)
	part(deco, "BoardFrame", Vector3.new(5.4, 3.4, 0.1), wall(u, y, 0.1), WOOD_DARK, Enum.Material.Wood)
	part(deco, "Corkboard", Vector3.new(5.1, 3.1, 0.1), wall(u, y, 0.2), Color3.fromRGB(184, 140, 92), Enum.Material.Fabric)
	local header = part(deco, "BoardTitle", Vector3.new(3.6, 0.5, 0.04), wall(u, y + 1.15, 0.28), PLUM)
	label(header, title, Color3.fromRGB(255, 236, 190), Enum.Font.GothamBlack)
	local notes = {
		{ -1.7, 0.15, Color3.fromRGB(255, 250, 235), 5, "President:\nCarlo" },
		{ -0.55, 0.2, Color3.fromRGB(255, 236, 140), -4, "Vice Pres:\nBea" },
		{ 0.6, 0.15, Color3.fromRGB(255, 196, 214), 6, "Secretary:\nJoy" },
		{ 1.75, 0.2, Color3.fromRGB(190, 226, 255), -6, "Treasurer:\nMigs" },
		{ -1.1, -0.95, Color3.fromRGB(200, 240, 200), -3, "Cleaners:\nMon - Fri" },
		{ 1.1, -0.95, Color3.fromRGB(255, 220, 180), 4, "Quiz on\nFriday!" },
	}
	for _, n in ipairs(notes) do
		local cf = wall(u + n[1], y + n[2], 0.26) * CFrame.Angles(0, 0, math.rad(n[4]))
		local note = part(deco, "Note", Vector3.new(1.0, 0.8, 0.02), cf, n[3])
		label(note, n[5], Color3.fromRGB(40, 40, 60), Enum.Font.PatrickHand)
	end
end

local function fan(deco, pos)
	local model = Instance.new("Model")
	model.Name = "CeilingFan"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("CU_Added", true)
	model.Parent = deco
	part(model, "FanRod", Vector3.new(0.15, 1.0, 0.15), CFrame.new(pos + Vector3.new(0, 0.7, 0)), Color3.fromRGB(90, 90, 95), Enum.Material.Metal)
	local hub = part(model, "FanHub", Vector3.new(0.5, 0.9, 0.9), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(235, 232, 225), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	for k = 0, 2 do
		part(model, "FanBlade", Vector3.new(3.2, 0.08, 0.6), CFrame.new(pos - Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, math.rad(k * 120), 0) * CFrame.new(1.9, 0, 0), WOOD, Enum.Material.Wood)
	end
	model.PrimaryPart = hub
	CollectionService:AddTag(model, "SpinFan")
end

local function bin(deco, pos, color, text, faceDir)
	part(deco, "TrashBin", Vector3.new(1.8, 1.1, 1.1), CFrame.new(pos + Vector3.new(0, 1.35, 0)) * CFrame.Angles(0, 0, math.rad(90)), color, nil, Enum.PartType.Cylinder)
	part(deco, "BinLid", Vector3.new(0.12, 1.2, 1.2), CFrame.new(pos + Vector3.new(0, 2.3, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.new(color.R * 0.7, color.G * 0.7, color.B * 0.7), nil, Enum.PartType.Cylinder)
	local at = pos + Vector3.new(0, 1.5, 0) + faceDir * 0.56
	local tag = part(deco, "BinLabel", Vector3.new(0.9, 0.35, 0.03), CFrame.lookAt(at, at + faceDir), Color3.new(1, 1, 1))
	label(tag, text, color, Enum.Font.GothamBlack)
end

local function cabinet(deco, wall, u)
	-- open book cabinet: back, sides, top, bottom and two shelves, so the books show
	part(deco, "CabinetBack", Vector3.new(5, 4, 0.2), wall(u, 2.0, 0.2), WOOD, Enum.Material.Wood)
	for _, s in ipairs({ -2.4, 2.4 }) do
		part(deco, "CabinetSide", Vector3.new(0.2, 4, 1.4), wall(u + s, 2.0, 1.4), WOOD, Enum.Material.Wood)
	end
	part(deco, "CabinetTop", Vector3.new(5.2, 0.15, 1.5), wall(u, 4.05, 1.5), WOOD_DARK, Enum.Material.Wood)
	local colors = { Color3.fromRGB(150, 40, 40), Color3.fromRGB(40, 80, 140), Color3.fromRGB(50, 110, 60), Color3.fromRGB(200, 160, 50), Color3.fromRGB(110, 60, 120) }
	for i, shelfY in ipairs({ 0.1, 1.4, 2.7 }) do
		part(deco, "CabinetShelf", Vector3.new(4.7, 0.12, 1.35), wall(u, shelfY, 1.35), WOOD_DARK, Enum.Material.Wood)
		local x = -2.15
		for k = 1, 10 do
			local w = 0.25 + ((k * 7 + i) % 3) * 0.08
			if x + w > 2.2 then break end
			local h = 0.95 - (k % 2) * 0.12
			part(deco, "CabinetBook", Vector3.new(w, h, 0.9), wall(u - x - w / 2, shelfY + 0.06 + h / 2, 1.1), colors[(k + i) % #colors + 1])
			x += w + 0.05
		end
	end
end

local function classroom(room, deco, cz, roomName)
	local floorY = 0.45
	-- the chalkboard (east) wall; its board face is 0.35 out from the wall
	local east = wallFrame(Vector3.new(49.5, floorY, cz), Vector3.new(-1, 0, 0))
	local writing = part(deco, "ChalkWriting", Vector3.new(15, 5.4, 0.02), east(0, 6.55, 0.75), Color3.fromRGB(46, 84, 60))
	writing.Transparency = 1
	label(writing, "Welcome back, Batch!", Color3.fromRGB(245, 245, 235), Enum.Font.PermanentMarker, UDim2.fromScale(0.08, 0.08), UDim2.fromScale(0.84, 0.22))
	label(writing, "Kumusta na kayo?  :)", Color3.fromRGB(255, 240, 160), Enum.Font.PatrickHand, UDim2.fromScale(0.2, 0.36), UDim2.fromScale(0.6, 0.16))
	label(writing, "Date: Dec. 7        Attendance: ____", Color3.fromRGB(230, 230, 225), Enum.Font.PatrickHand, UDim2.fromScale(0.1, 0.7), UDim2.fromScale(0.8, 0.12))
	-- chalk tray along the bottom of the board, with chalk and an eraser
	part(deco, "ChalkTray", Vector3.new(15, 0.15, 0.5), east(0, 3.45, 1.1), WOOD_DARK, Enum.Material.Wood)
	part(deco, "Eraser", Vector3.new(0.9, 0.25, 0.35), east(-4, 3.65, 1.05), Color3.fromRGB(60, 60, 70))
	for k, c in ipairs({ Color3.new(1, 1, 1), Color3.fromRGB(255, 240, 150), Color3.fromRGB(255, 190, 210) }) do
		part(deco, "Chalk", Vector3.new(0.5, 0.1, 0.1), east(2 + k * 0.7, 3.58, 1.05), c)
	end
	-- above the board: flag (viewer's left), clock, Panatang Makabayan (viewer's right)
	clock(deco, east, 0, 11.9)
	flag(deco, east, 5.2, 11.9, 3.6, 1.9)
	sign(deco, east, -5.2, 11.9, 3.6, 2.1, Color3.fromRGB(252, 248, 236), {
		{ "PANATANG MAKABAYAN", Color3.fromRGB(0, 56, 168) },
		{ "Iniibig ko ang Pilipinas,", Color3.fromRGB(60, 60, 60), Enum.Font.Gotham },
		{ "aking lupang sinilangan,", Color3.fromRGB(60, 60, 60), Enum.Font.Gotham },
		{ "tahanan ng aking lahi...", Color3.fromRGB(60, 60, 60), Enum.Font.Gotham },
	})

	-- teacher's chair and desk things
	local desk = room:FindFirstChild("TeacherDesk")
	if desk then
		local d = desk.Position
		part(deco, "ChairSeat", Vector3.new(1.6, 0.25, 1.6), CFrame.new(d.X + 2.6, 2.0, d.Z), Color3.fromRGB(60, 60, 66), Enum.Material.Fabric)
		part(deco, "ChairBack", Vector3.new(0.25, 1.8, 1.6), CFrame.new(d.X + 3.35, 3.0, d.Z), Color3.fromRGB(60, 60, 66), Enum.Material.Fabric)
		part(deco, "ChairPost", Vector3.new(0.2, 1.4, 0.2), CFrame.new(d.X + 2.6, 1.2, d.Z), Color3.fromRGB(40, 40, 44), Enum.Material.Metal)
		local topY = d.Y + desk.Size.Y / 2
		local stackColors = { Color3.fromRGB(150, 40, 40), Color3.fromRGB(40, 80, 140), Color3.fromRGB(200, 160, 50) }
		for i, c in ipairs(stackColors) do
			part(deco, "DeskBook", Vector3.new(1.2, 0.22, 0.9), CFrame.new(d.X - 0.2, topY + 0.11 + (i - 1) * 0.22, d.Z - 2) * CFrame.Angles(0, math.rad(i * 9), 0), c)
		end
		part(deco, "Mug", Vector3.new(0.45, 0.4, 0.4), CFrame.new(d.X + 0.6, topY + 0.2, d.Z + 2.1) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(230, 230, 230), nil, Enum.PartType.Cylinder)
		part(deco, "Apple", Vector3.new(0.45, 0.45, 0.45), CFrame.new(d.X - 0.6, topY + 0.22, d.Z + 1.4), Color3.fromRGB(196, 30, 36), nil, Enum.PartType.Ball)
		part(deco, "Papers", Vector3.new(1.0, 0.05, 1.3), CFrame.new(d.X + 0.3, topY + 0.03, d.Z) * CFrame.Angles(0, math.rad(8), 0), Color3.fromRGB(250, 250, 245))
		local plate = part(deco, "NamePlate", Vector3.new(1.8, 0.45, 0.12), CFrame.lookAt(Vector3.new(d.X - 1.1, topY + 0.23, d.Z), Vector3.new(d.X - 5, topY + 0.23, d.Z)), WOOD_DARK, Enum.Material.Wood)
		label(plate, roomName == "Classroom A" and "Ma'am Santos" or "Sir Reyes", Color3.fromRGB(255, 226, 150), Enum.Font.GothamBold)
	end

	-- side walls. North wall frame: +u goes toward the door side (west) for the south wall,
	-- toward the board (east) for the north wall.
	local south = wallFrame(Vector3.new(30, floorY, cz - 14.5), Vector3.new(0, 0, 1))
	local north = wallFrame(Vector3.new(30, floorY, cz + 14.5), Vector3.new(0, 0, -1))
	local southHasWindows = cz < -40 -- Classroom B's south wall is the outside wall with windows
	if southHasWindows then
		-- notices on the north wall, cabinet under the window gap on the south wall
		board(deco, north, -6, 7.5, "CLASS OFFICERS")
		cabinet(deco, south, -6.65)
		sign(deco, north, 7, 7.6, 4.2, 1.6, Color3.fromRGB(70, 130, 80), {
			{ "CLEAN AS YOU GO", Color3.new(1, 1, 1) },
			{ "Bawal magkalat!", Color3.fromRGB(230, 255, 230), Enum.Font.GothamBold },
		})
		sign(deco, north, 7, 10.3, 3.0, 2.0, Color3.fromRGB(252, 248, 236), {
			{ "VOWELS", Color3.fromRGB(196, 30, 36) },
			{ "A  E  I  O  U", Color3.fromRGB(40, 80, 140) },
		})
	else
		board(deco, south, 0, 7.5, "CLASS OFFICERS")
		cabinet(deco, north, 4)
		sign(deco, north, 4, 7.6, 4.2, 1.6, Color3.fromRGB(70, 130, 80), {
			{ "CLEAN AS YOU GO", Color3.new(1, 1, 1) },
			{ "Bawal magkalat!", Color3.fromRGB(230, 255, 230), Enum.Font.GothamBold },
		})
		sign(deco, north, -8, 8.6, 3.0, 2.0, Color3.fromRGB(252, 248, 236), {
			{ "VOWELS", Color3.fromRGB(196, 30, 36) },
			{ "A  E  I  O  U", Color3.fromRGB(40, 80, 140) },
		})
	end

	-- ceiling fans and trash bins
	fan(deco, Vector3.new(32, 13.2, cz - 7))
	fan(deco, Vector3.new(32, 13.2, cz + 7))
	bin(deco, Vector3.new(12, floorY - 0.45, cz + 9), Color3.fromRGB(46, 140, 70), "NABUBULOK", Vector3.new(1, 0, 0))
	bin(deco, Vector3.new(12, floorY - 0.45, cz + 10.4), Color3.fromRGB(40, 100, 190), "DI-NABUBULOK", Vector3.new(1, 0, 0))
end

local FLOOR_COLORS = {
	["Classroom A"] = Color3.fromRGB(190, 204, 214), -- soft blue-grey tiles
	["Classroom B"] = Color3.fromRGB(224, 216, 200), -- warm cream tiles
}

local function doClassrooms()
	local cr = school():FindFirstChild("Classrooms")
	if not cr then return end
	for _, room in ipairs(cr:GetChildren()) do
		local floor = room:FindFirstChild("RoomFloor")
		if floor then
			local deco = Instance.new("Folder")
			deco.Name = "Upgrade"
			deco:SetAttribute("CU_Added", true)
			deco.Parent = room
			classroom(room, deco, floor.Position.Z, room.Name)
			restyle(floor, FLOOR_COLORS[room.Name] or floor.Color, Enum.Material.CeramicTiles)
		end
	end
end

------------------------------------------------------------------------
-- 4. Outdoors: park benches (you can sit on them) and bins under the mango trees
------------------------------------------------------------------------
-- { bench position, direction the bench faces }
local BENCHES = {
	{ Vector3.new(-56, 0, 127), Vector3.new(0, 0, -1) },
	{ Vector3.new(-36, 0, 127), Vector3.new(0, 0, -1) },
	{ Vector3.new(36, 0, 127), Vector3.new(0, 0, -1) },
	{ Vector3.new(56, 0, 127), Vector3.new(0, 0, -1) },
	{ Vector3.new(43, 0, 68), Vector3.new(-1, 0, 0) },
	{ Vector3.new(-50, 0, 50), Vector3.new(1, 0, 0) },
}

local function parkBench(folder, pos, facing, n)
	local model = Instance.new("Model")
	model.Name = "ParkBench"
	model:SetAttribute("CU_Added", true)
	model.Parent = folder
	local base = CFrame.lookAt(pos, pos + facing)
	local iron = Color3.fromRGB(46, 48, 52)
	local seat = Instance.new("Seat")
	seat.Name = "BenchSeat"
	seat.Anchored = true
	seat.Size = Vector3.new(5, 0.3, 1.6)
	seat.CFrame = base * CFrame.new(0, 1.65, 0)
	seat.Color = WOOD
	seat.Material = Enum.Material.Wood
	seat.TopSurface = Enum.SurfaceType.Smooth
	seat:SetAttribute("CU_Added", true)
	seat.Parent = model
	local back = part(model, "BenchBack", Vector3.new(5, 1.3, 0.2), base * CFrame.new(0, 2.6, 0.85) * CFrame.Angles(math.rad(-10), 0, 0), WOOD, Enum.Material.Wood)
	back.CanCollide = true
	for _, x in ipairs({ -2.2, 2.2 }) do
		part(model, "BenchLeg", Vector3.new(0.25, 1.5, 1.5), base * CFrame.new(x, 0.75, 0), iron, Enum.Material.Metal)
		part(model, "BenchArm", Vector3.new(0.25, 0.2, 1.4), base * CFrame.new(x, 2.3, 0.05), iron, Enum.Material.Metal)
		part(model, "BenchArmPost", Vector3.new(0.2, 0.6, 0.2), base * CFrame.new(x, 2.0, -0.55), iron, Enum.Material.Metal)
	end
	model.PrimaryPart = seat
	-- a bin at the end of every other bench
	if n % 2 == 1 then
		local binPos = (base * CFrame.new(3.6, 0, 0)).Position
		part(model, "OutdoorBin", Vector3.new(2.0, 1.2, 1.2), CFrame.new(binPos + Vector3.new(0, 1.0, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(46, 110, 70), Enum.Material.Metal, Enum.PartType.Cylinder).CanCollide = true
		part(model, "OutdoorBinLid", Vector3.new(0.3, 1.35, 1.35), CFrame.new(binPos + Vector3.new(0, 2.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(34, 80, 52), Enum.Material.Metal, Enum.PartType.Cylinder)
	end
end

local function doOutdoors()
	local folder = Instance.new("Folder")
	folder.Name = "OutdoorUpgrade"
	folder:SetAttribute("CU_Added", true)
	folder.Parent = school().FrontYard
	for n, b in ipairs(BENCHES) do
		parkBench(folder, b[1], b[2], n)
	end
	-- warmer street lamps
	for _, l in ipairs(school():GetDescendants()) do
		if l:IsA("PointLight") and l.Parent and l.Parent.Parent and l.Parent.Parent.Name == "LampPost" then
			if l:GetAttribute("CU_B") == nil then
				l:SetAttribute("CU_B", l.Brightness)
				l:SetAttribute("CU_R", l.Range)
				l:SetAttribute("CU_C", l.Color)
			end
			l.Color = Color3.fromRGB(255, 214, 160)
			l.Range = 24
		end
	end
end

------------------------------------------------------------------------
function M.run()
	if school():GetAttribute("CampusUpgraded") then
		warn("[CampusUpgrade] already run; call undo() first to redo")
		return
	end
	doPalette()
	doLights()
	doClassrooms()
	doOutdoors()
	school():SetAttribute("CampusUpgraded", true)
	print("[CampusUpgrade] done")
end

function M.undo()
	for _, d in ipairs(school():GetDescendants()) do
		if d.Parent and d:GetAttribute("CU_Added") then
			d:Destroy()
		end
	end
	for _, d in ipairs(school():GetDescendants()) do
		if d:IsA("BasePart") and d:GetAttribute("CU_Color") ~= nil then
			d.Color = d:GetAttribute("CU_Color")
			d.Material = Enum.Material[d:GetAttribute("CU_Material")]
			d:SetAttribute("CU_Color", nil)
			d:SetAttribute("CU_Material", nil)
		elseif d:IsA("Light") and d:GetAttribute("CU_B") ~= nil then
			d.Brightness = d:GetAttribute("CU_B")
			d.Range = d:GetAttribute("CU_R")
			d.Color = d:GetAttribute("CU_C")
			d:SetAttribute("CU_B", nil)
			d:SetAttribute("CU_R", nil)
			d:SetAttribute("CU_C", nil)
		end
	end
	school():SetAttribute("CampusUpgraded", nil)
	print("[CampusUpgrade] undone")
end

return M
