--[[
  Step1Polish  (a ModuleScript in ServerStorage > MapTools)
  ---------------------------------------------------------------
  A one-time "upgrade" for the Step 1 map. It does NOT run by itself
  and it does NOT run when people play. We ran it once from Studio.
  It is kept here so you can read how each upgrade was made.

  What it adds to the existing school (it never deletes your rooms):
   1. Wider doorways between the lobby and the hallway
   2. A campus directory sign near the spawn
   3. Filipino school uniforms on the 3 mannequins, with name plates
   4. The Guardian NPC (a statue for now) at the lobby / hallway junction
   5. Real seats: cafeteria benches and library "reading seats"
   6. A tag waiting area + scoreboard at the hallway entrance
   7. Workspace.GameplayMarkers: invisible boxes that mark where future
      systems (tag, rewards, unlocks...) will happen
   8. A small performance pass for phones (fewer tiny shadows)

  Words you will meet:
  * Seat          = a part you can sit on. Roblox makes it work, no script needed.
  * ProximityPrompt = the "Press E" bubble. We add them switched OFF
                    (Enabled = false) until Step 2 gives them a job.
  * Attribute     = a little label with a value stuck on an object,
                    e.g. UnlockCost = 100. Scripts can read it later.
  * CollectionService tag = a name tag on many objects, so one script can
                    find all of them at once (e.g. every "ReadingSeat").
]]

local CollectionService = game:GetService("CollectionService")

return function()
	local B = require(game.ServerStorage.MapBuilder:Clone())
	local C = B.Colors
	local School = workspace.School
	local Lobby = School.Lobby
	local report = {}

	----------------------------------------------------------------
	-- helper: an invisible marker box for future gameplay
	----------------------------------------------------------------
	local old = workspace:FindFirstChild("GameplayMarkers")
	if old then old:Destroy() end
	local Markers = B.folder("GameplayMarkers", workspace)

	local function marker(name, size, position, parent, attributes)
		local p = B.part{ Name = name, Size = size, Position = position,
			Color = Color3.fromRGB(255, 0, 200), Transparency = 1, CanCollide = false,
			Parent = parent or Markers }
		p.CanQuery = false     -- clicks and raycasts pass through it
		p.CanTouch = false     -- walking through it does nothing (yet)
		p.CastShadow = false
		for key, value in pairs(attributes or {}) do
			p:SetAttribute(key, value)
		end
		return p
	end

	-- helper: a "Press E" prompt that is switched off until a later step
	local function sleepingPrompt(parent, action, object)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = action
		prompt.ObjectText = object
		prompt.MaxActivationDistance = 8
		prompt.Enabled = false
		prompt.Parent = parent
		return prompt
	end

	-- helper: swap a plain part for a Seat with the same size, place and color
	local function makeSeat(part, tag)
		local seat = Instance.new("Seat")
		seat.Name = part.Name
		seat.Anchored = true
		seat.Size = part.Size
		seat.CFrame = part.CFrame
		seat.Color = part.Color
		seat.Material = part.Material
		seat.TopSurface = Enum.SurfaceType.Smooth
		seat.BottomSurface = Enum.SurfaceType.Smooth
		seat.Parent = part.Parent
		part:Destroy()
		if tag then CollectionService:AddTag(seat, tag) end
		return seat
	end

	----------------------------------------------------------------
	-- 1. WIDER LOBBY -> HALLWAY DOORWAYS (6.4 studs each)
	----------------------------------------------------------------
	local wallNames = { Wall = true, Baseboard = true, AboveDoor = true, DoorFrame = true, Trim = true }
	for _, p in ipairs(Lobby:GetChildren()) do
		if p:IsA("BasePart") and wallNames[p.Name] and math.abs(p.Position.Z - 60) < 0.8 then
			p:Destroy()
		end
		if p.Name == "Sign" and p:FindFirstChild("Label", true) and p:FindFirstChild("Label", true).Text == "HALLWAY" then
			p:Destroy()
		end
	end
	B.wall(Lobby, "X", 60, -30, 30, { { -10, -3.6 }, { 3.6, 10 } })
	B.sign(Lobby, "HALLWAY TAG", Vector3.new(-6.8, 11.2, 61.2), Vector3.new(0, 0, 1), Vector2.new(6, 1.6), C.Purple)
	B.sign(Lobby, "HALLWAY TAG", Vector3.new(6.8, 11.2, 61.2), Vector3.new(0, 0, 1), Vector2.new(6, 1.6), C.Purple)
	local crestPanel = Lobby.FrontDesk:FindFirstChild("CrestPanel")
	if crestPanel then crestPanel.Size = Vector3.new(5.6, 9, 0.4) end
	table.insert(report, "doorways widened")

	----------------------------------------------------------------
	-- 2. CAMPUS DIRECTORY near the spawn
	----------------------------------------------------------------
	local old2 = Lobby:FindFirstChild("CampusDirectory")
	if old2 then old2:Destroy() end
	local directory = B.model("CampusDirectory", Lobby)
	B.part{ Name = "Post", Size = Vector3.new(0.6, 4, 0.6), Position = Vector3.new(-12, 2.5, 90), Color = C.Purple, Parent = directory }
	B.part{ Name = "Board", Size = Vector3.new(7.4, 5.4, 0.4), Position = Vector3.new(-12, 6.6, 90), Color = C.DarkPurple, Parent = directory }
	B.sign(directory, "CAMPUS MAP\nStraight: Hallway Tag, Court\nLeft: Uniforms, Cafeteria\nRight: Library, Classrooms\nYearbook + Daily Reward: right wall",
		Vector3.new(-12, 6.6, 90.25), Vector3.new(0, 0, 1), Vector2.new(7.2, 5.2), C.Purple)

	----------------------------------------------------------------
	-- 3. FILIPINO SCHOOL UNIFORMS on the mannequins
	----------------------------------------------------------------
	local uniforms = {
		{ id = "ClassicPolo",   label = "Classic Polo",     top = C.White, bottom = Color3.fromRGB(30, 40, 80), tie = Color3.fromRGB(30, 40, 80) },
		{ id = "BlouseSkirt",   label = "Blouse + Skirt",   top = C.White, bottom = Color3.fromRGB(120, 60, 150), tie = C.Purple },
		{ id = "AlumniBarong",  label = "Alumni Barong",    top = Color3.fromRGB(245, 238, 215), bottom = Color3.fromRGB(25, 25, 30), tie = Color3.fromRGB(230, 215, 170) },
	}
	local picker = Lobby.UniformPicker
	local stations = B.folder("UniformStations", Markers)
	for i, u in ipairs(uniforms) do
		local m = picker:FindFirstChild("Mannequin" .. i)
		if m then
			m:SetAttribute("OutfitId", u.id)
			for _, p in ipairs(m:GetChildren()) do
				if p.Name == "Shirt" or p.Name == "Arm" then p.Color = u.top end
				if p.Name == "Bottom" or p.Name == "Leg" then p.Color = u.bottom end
				if p.Name == "Tie" then p.Color = u.tie end
				if p.Name == "NamePlate" then p:Destroy() end
			end
			if u.id == "AlumniBarong" then
				for _, p in ipairs(m:GetChildren()) do
					if p.Name == "Shirt" or p.Name == "Arm" then p.Material = Enum.Material.Fabric end
				end
			end
			local z = m:GetPivot().Position.Z
			local plate = B.sign(m, u.label, Vector3.new(-21.6, 1.4, z), Vector3.new(1, 0, 0), Vector2.new(4, 0.9), C.Purple)
			plate.Name = "NamePlate"
			-- where a player stands to pick this uniform (prompt is OFF until Step 2)
			local spot = marker("UniformStation_" .. u.id, Vector3.new(3, 5, 3), Vector3.new(-20.5, 3, z), stations, { OutfitId = u.id })
			sleepingPrompt(spot, "Wear uniform", u.label)
		end
	end
	table.insert(report, "uniforms ready")

	----------------------------------------------------------------
	-- 4. GUARDIAN NPC at the lobby / hallway junction (placeholder statue)
	----------------------------------------------------------------
	local oldG = Lobby:FindFirstChild("GuardianPost")
	if oldG then oldG:Destroy() end
	local post = B.folder("GuardianPost", Lobby)
	local gx, gz = 17, 64
	B.part{ Name = "GuardianPad", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 5, 5),
		CFrame = CFrame.new(gx, 0.6, gz) * CFrame.Angles(0, 0, math.rad(90)), Color = C.Blue, Material = Enum.Material.Neon, Parent = post }
	local npc = B.model("Guardian", post)
	local uniformBlue = Color3.fromRGB(70, 120, 200)
	local navy = Color3.fromRGB(25, 35, 70)
	local skin = Color3.fromRGB(205, 150, 110)
	for _, dx in ipairs({ -0.5, 0.5 }) do
		B.part{ Name = "Leg", Size = Vector3.new(1, 2, 1), Position = Vector3.new(gx + dx, 1.75, gz), Color = navy, Parent = npc }
	end
	local torso = B.part{ Name = "Torso", Size = Vector3.new(2, 2, 1), Position = Vector3.new(gx, 3.75, gz), Color = uniformBlue, Parent = npc }
	B.part{ Name = "Belt", Size = Vector3.new(2.05, 0.3, 1.05), Position = Vector3.new(gx, 2.9, gz), Color = C.Iron, Parent = npc }
	B.part{ Name = "Badge", Size = Vector3.new(0.4, 0.5, 0.1), Position = Vector3.new(gx - 0.5, 4.2, gz + 0.52), Color = C.Yellow, Material = Enum.Material.Metal, Parent = npc }
	B.part{ Name = "Arm", Size = Vector3.new(1, 2, 1), Position = Vector3.new(gx - 1.5, 3.75, gz), Color = uniformBlue, Parent = npc }
	-- right arm raised in a friendly wave
	B.part{ Name = "Arm", Size = Vector3.new(1, 2, 1), CFrame = CFrame.new(gx + 1.7, 4.9, gz) * CFrame.Angles(0, 0, math.rad(-150)) * CFrame.new(0, 0.6, 0), Color = uniformBlue, Parent = npc }
	local head = B.part{ Name = "Head", Size = Vector3.new(1.2, 1.2, 1.2), Position = Vector3.new(gx, 5.35, gz), Color = skin, Parent = npc }
	B.part{ Name = "Cap", Size = Vector3.new(1.3, 0.4, 1.3), Position = Vector3.new(gx, 6.1, gz), Color = navy, Parent = npc }
	B.part{ Name = "CapBrim", Size = Vector3.new(1.3, 0.15, 0.6), Position = Vector3.new(gx, 5.95, gz + 0.9), Color = navy, Parent = npc }
	npc.PrimaryPart = torso
	local humanoid = Instance.new("Humanoid")   -- only used to show a name above the head
	humanoid.DisplayName = "School Guardian"
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.Parent = npc
	npc:SetAttribute("Role", "Guardian")
	npc:SetAttribute("IsPlaceholder", true)    -- no behavior yet: Step 2
	marker("GuardianZone", Vector3.new(34, 12, 22), Vector3.new(0, 6.5, 62), Markers, { Purpose = "Guardian watches this junction" })
	table.insert(report, "guardian placed")

	----------------------------------------------------------------
	-- 5. REAL SEATS
	----------------------------------------------------------------
	-- cafeteria: 3 invisible seats on top of every bench
	local cafeSeats = 0
	for _, tbl in ipairs(School.Cafeteria.Tables:GetChildren()) do
		for _, p in ipairs(tbl:GetChildren()) do
			if p.Name == "CafeSeat" then p:Destroy() end
		end
		for _, bench in ipairs(tbl:GetChildren()) do
			if bench.Name == "Bench" then
				for _, dx in ipairs({ -3.2, 0, 3.2 }) do
					local seat = Instance.new("Seat")
					seat.Name = "CafeSeat"
					seat.Anchored = true
					seat.Size = Vector3.new(2, 0.2, 1.4)
					seat.CFrame = bench.CFrame * CFrame.new(dx, 0.35, 0)
					seat.Transparency = 1
					seat.CastShadow = false
					seat.Parent = tbl
					CollectionService:AddTag(seat, "CafeteriaSeat")
					cafeSeats += 1
				end
			end
		end
	end
	-- library: reading chairs become Seats, plus a seat in every bean bag
	local readSeats = 0
	for _, tbl in ipairs(School.Library.ReadingTables:GetChildren()) do
		for _, p in ipairs(tbl:GetChildren()) do
			if p.Name == "Chair" and not p:IsA("Seat") then
				local seat = makeSeat(p, "ReadingSeat")
				seat:SetAttribute("ReadingSeat", true)
				readSeats += 1
			end
		end
	end
	for _, bag in ipairs(School.Library.CozyCorner:GetChildren()) do
		if bag.Name == "BeanBag" then
			local existing = School.Library.CozyCorner:FindFirstChild("BeanBagSeat")
			local seat = Instance.new("Seat")
			seat.Name = "BeanBagSeat"
			seat.Anchored = true
			seat.Size = Vector3.new(2.4, 0.3, 2.4)
			seat.CFrame = CFrame.new(bag.Position + Vector3.new(0, 1.2, 0))
			seat.Transparency = 1
			seat.CastShadow = false
			seat:SetAttribute("ReadingSeat", true)
			seat.Parent = School.Library.CozyCorner
			CollectionService:AddTag(seat, "ReadingSeat")
			readSeats += 1
		end
	end
	table.insert(report, cafeSeats .. " cafeteria seats, " .. readSeats .. " reading seats")

	----------------------------------------------------------------
	-- 6. TAG WAITING AREA + SCOREBOARD (hallway entrance, away from spawn)
	----------------------------------------------------------------
	local lane = School.Hallway.TagLane
	for _, n in ipairs({ "WaitingArea", "WaitingText", "TagScoreboard" }) do
		local o = lane:FindFirstChild(n)
		if o then o:Destroy() end
	end
	B.part{ Name = "WaitingArea", Size = Vector3.new(18, 0.08, 5.6), Position = Vector3.new(0, 0.54, 56.6), Color = Color3.fromRGB(210, 195, 235), Parent = lane }
	local waitText = B.part{ Name = "WaitingText", Size = Vector3.new(10, 0.05, 3), Position = Vector3.new(0, 0.6, 56.6), Transparency = 1, CanCollide = false, Parent = lane }
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.LightInfluence = 0
	gui.Parent = waitText
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = "TAG WAITING AREA"
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = C.DarkPurple
	t.Rotation = 180
	t.Parent = gui
	local board, label = B.sign(lane, "TAG SCOREBOARD\nWaiting for players...", Vector3.new(-9.3, 6.5, 56.5), Vector3.new(1, 0, 0), Vector2.new(5, 3.6), Color3.fromRGB(30, 30, 40), C.Yellow)
	board.Name = "TagScoreboard"
	label.Name = "ScoreLabel"
	local tagFolder = B.folder("HallwayTag", Markers)
	marker("TagPlayArea", Vector3.new(20, 12, 106), Vector3.new(0, 6.5, 0), tagFolder, { Purpose = "Active tag area" })
	marker("TagWaitingArea", Vector3.new(18, 8, 5.6), Vector3.new(0, 4.5, 56.6), tagFolder, { Purpose = "Players wait here between rounds" })
	table.insert(report, "tag waiting area + scoreboard")

	----------------------------------------------------------------
	-- 7. MORE GAMEPLAY MARKERS (all invisible, no behavior yet)
	----------------------------------------------------------------
	marker("SpawnArea", Vector3.new(12, 6, 12), Vector3.new(0, 3.5, 96), Markers)
	marker("LobbyGatherArea", Vector3.new(40, 8, 30), Vector3.new(0, 4.5, 90), Markers, { Purpose = "Room for players to meet" })
	local yb = marker("YearbookStation", Vector3.new(3, 5, 6), Vector3.new(25.5, 3, 72), Markers, { Purpose = "Yearbook pages (Step 3)" })
	sleepingPrompt(yb, "View yearbook", "Yearbook")
	local dr = marker("DailyRewardStation", Vector3.new(3, 5, 4), Vector3.new(24, 3, 92), Markers, { Purpose = "Daily reward (Step 3)" })
	sleepingPrompt(dr, "Claim reward", "Daily Reward")
	local doors = B.folder("ClassroomDoors", Markers)
	for _, roomName in ipairs({ "Classroom A", "Classroom B" }) do
		local door = School.Classrooms[roomName]:FindFirstChild("LockedDoor")
		if door then
			CollectionService:AddTag(door, "LockedClassroomDoor")
			local spot = marker(roomName:gsub(" ", "") .. "_DoorSpot", Vector3.new(4, 6, 6), door:GetPivot().Position + Vector3.new(-3, 0, 0), doors,
				{ Room = roomName, UnlockCost = door:GetAttribute("UnlockCost") })
			sleepingPrompt(spot, "Unlock", roomName)
		end
	end
	marker("CourtEventSpace", Vector3.new(80, 16, 52), Vector3.new(0, 8.5, -120), Markers, { Purpose = "Events and gatherings" })
	CollectionService:AddTag(School.Library.CozyCorner, "ReadingCorner")
	table.insert(report, "markers added")

	----------------------------------------------------------------
	-- 8. PERFORMANCE + SPAWN SETTINGS
	----------------------------------------------------------------
	-- small decorations don't need shadows: phones draw the map faster
	local noShadow = 0
	for _, d in ipairs(School:GetDescendants()) do
		if d:IsA("BasePart") and d.CastShadow and d.Size.X * d.Size.Y * d.Size.Z < 6 then
			d.CastShadow = false
			noShadow += 1
		end
	end
	local spawn = Lobby:FindFirstChildOfClass("SpawnLocation")
	if spawn then
		spawn.Duration = 0       -- no bubble shield after spawning (everyone is friendly)
		spawn.Neutral = true
		spawn.CanCollide = true
	end
	table.insert(report, noShadow .. " small parts without shadows")

	return table.concat(report, "; ")
end
