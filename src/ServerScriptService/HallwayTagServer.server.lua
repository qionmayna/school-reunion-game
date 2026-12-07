--[[
  HallwayTagServer  (Script in ServerScriptService)
  ---------------------------------------------------------------
  Runs "Locker Hide & Seek" in the hallway. It is the referee:

  1. WAITING: players stand on the TAG WAITING AREA. When 5 are there
     (up to 10 can play), it counts down 5, 4, 3, 2, 1.
  2. HIDE (15 s): one random player becomes the GUARD. The Guard covers
     their eyes at the far end. Everyone else is a STUDENT and runs to a
     locker and presses "Hide".
  3. SEARCH (2:00): the Guard walks the hallway and presses "Open" on
     lockers. The Guard only gets one try per student (7 students = 7 tries).
     Opening takes a moment, and while the Guard is busy, hidden students
     can press "Sneak out" and run for the green EXIT at the Guard's end.
     A student caught out in the open (Guard gets close) is caught too.
     Every few seconds a locker with someone inside shakes a little.
  4. END: the Guard wins by catching every student. Students win by
     escaping through the EXIT, or by staying hidden until the time or the
     Guard's tries run out. Points go on the scoreboard and player list.

  Leaving the hallway during a round takes you out of that round.
  All numbers are in ReplicatedStorage > HallwayTag > TagConfig.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local folder = ReplicatedStorage:WaitForChild("HallwayTag")
local Config = require(folder:WaitForChild("TagConfig"))
local TagMessage = folder:WaitForChild("TagMessage")
local TagAction = folder:WaitForChild("TagAction")

local markers = workspace:WaitForChild("GameplayMarkers"):WaitForChild("HallwayTag")
local playArea = markers:WaitForChild("TagPlayArea")
local waitArea = markers:WaitForChild("TagWaitingArea")
local exitZone = markers:WaitForChild("TagExitZone")
local hallway = workspace:WaitForChild("School"):WaitForChild("Hallway")
local lane = hallway:WaitForChild("TagLane")
local exitPad = lane:WaitForChild("ExitPad")
local exitText = exitPad:FindFirstChild("ExitText", true)

local timerLabels = {}
for _, d in ipairs(lane:WaitForChild("TagTimerBoard"):GetDescendants()) do
	if d:IsA("TextLabel") then table.insert(timerLabels, d) end
end
local scoreLabel = lane:WaitForChild("TagScoreboard"):FindFirstChild("ScoreLabel", true)

local RED = Color3.fromRGB(220, 50, 60)
local GREEN = Color3.fromRGB(60, 200, 90)
local EXIT_LOCKED = Color3.fromRGB(200, 60, 60)

local GUARD_SPOT = CFrame.lookAt(Vector3.new(0, 3.6, -46), Vector3.new(0, 3.6, -60))
local START_Z = 47              -- students start near the waiting area end
local LOCKER_MIN_Z = -50        -- lockers right beside the EXIT are not used (too easy)

local points = {}         -- [player] = tag points this visit
local round = nil         -- the round being played, or nil
local lastGuard = nil     -- so the same player isn't the Guard twice in a row

------------------------------------------------------------------------
-- Small helpers
------------------------------------------------------------------------
local function setStatus(text, timeLeft)
	folder:SetAttribute("Status", text)
	folder:SetAttribute("TimeLeft", timeLeft or -1)
end

local function setTimer(seconds)
	local text = string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
	for _, l in ipairs(timerLabels) do l.Text = text end
end

-- is this position inside the box of this marker part?
local function inBox(part, pos)
	local p = part.CFrame:PointToObjectSpace(pos)
	local h = part.Size / 2
	return math.abs(p.X) <= h.X and math.abs(p.Y) <= h.Y + 4 and math.abs(p.Z) <= h.Z
end

local function tell(player, text, kind)
	if player then TagMessage:FireClient(player, text, kind) end
end
local function tellAll(text, kind)
	TagMessage:FireAllClients(text, kind)
end

local function addPoints(entry, n)
	if not entry.Player then return end
	points[entry.Player] = (points[entry.Player] or 0) + n
	local stats = entry.Player:FindFirstChild("leaderstats")
	local value = stats and stats:FindFirstChild("Tag Points")
	if value then value.Value = points[entry.Player] end
end

local function updateScoreboard()
	local list = {}
	for p, n in pairs(points) do
		if p.Parent then table.insert(list, { p.DisplayName, n }) end
	end
	table.sort(list, function(a, b) return a[2] > b[2] end)
	local lines = { "TAG SCOREBOARD" }
	for i = 1, math.min(5, #list) do table.insert(lines, i .. ". " .. list[i][1] .. "  " .. list[i][2]) end
	if #list == 0 then table.insert(lines, "No points yet") end
	if scoreLabel then scoreLabel.Text = table.concat(lines, "\n") end
end

local function setExitOpen(open)
	exitPad.Color = open and GREEN or EXIT_LOCKED
	if exitText then exitText.Text = open and "EXIT  - RUN!" or "EXIT  (locked)" end
end

------------------------------------------------------------------------
-- Lockers: each one gets a door that swings open, a "Hide" prompt for
-- students and an "Open" prompt for the Guard. Nothing in the map is
-- replaced; the door is a thin panel added on the front.
------------------------------------------------------------------------
local lockers = {}        -- list of locker records
local lockerOf = {}       -- [Model] = record

local function setupLocker(model)
	local body = model:FindFirstChild("LockerBody")
	local handle = model:FindFirstChild("Handle")
	local vent = model:FindFirstChild("Vent")
	if not body then return end
	local c = body.Position
	if c.Z < LOCKER_MIN_Z then return end

	local outward = (c.X < 0) and 1 or -1           -- the front faces the middle of the hallway
	local frontX = c.X + outward * body.Size.X / 2
	local door = Instance.new("Part")
	door.Name = "LockerDoor"
	door.Anchored = true
	door.CanCollide = false
	door.CanQuery = true
	door.Material = body.Material
	door.Color = body.Color
	door.Size = Vector3.new(0.06, body.Size.Y - 0.2, body.Size.Z - 0.12)
	door.CFrame = CFrame.new(frontX + outward * 0.03, c.Y, c.Z)
	door.Parent = model

	-- dark inside, only seen once the door swings open
	local inside = Instance.new("Part")
	inside.Name = "LockerInside"
	inside.Anchored = true
	inside.CanCollide = false
	inside.CanQuery = false
	inside.Material = Enum.Material.SmoothPlastic
	inside.Color = Color3.fromRGB(34, 22, 44)
	inside.Size = Vector3.new(0.02, door.Size.Y - 0.3, door.Size.Z - 0.3)
	inside.CFrame = CFrame.new(frontX + outward * 0.01, c.Y, c.Z)
	inside.Parent = model

	-- hinge on the side away from the handle
	local handleZ = handle and handle.Position.Z or c.Z + 1
	local hingeSign = (handleZ > c.Z) and -1 or 1
	local hinge = Vector3.new(frontX, c.Y, c.Z + hingeSign * door.Size.Z / 2)
	-- swing direction: the one that moves the handle side into the hallway
	local function swung(angle)
		return CFrame.new(hinge) * CFrame.Angles(0, math.rad(angle), 0) * CFrame.new(-hinge)
	end
	local test = swung(100) * Vector3.new(frontX, c.Y, handleZ)
	local angle = (math.abs(test.X) < math.abs(frontX)) and 100 or -100

	local rec = {
		Model = model, Body = body, Door = door, Center = c, Outward = outward,
		Front = Vector3.new(frontX + outward * 2.2, 3.6, c.Z),
		Closed = { [door] = door.CFrame }, Swing = swung, Angle = angle, Parts = { door },
	}
	for _, p in ipairs({ vent, handle }) do
		if p then
			rec.Closed[p] = p.CFrame
			table.insert(rec.Parts, p)
		end
	end

	local function prompt(action, kind, hold)
		local pr = Instance.new("ProximityPrompt")
		pr.Name = "Locker" .. kind .. "Prompt"
		pr.ActionText = action
		pr.ObjectText = "Locker"
		pr.HoldDuration = hold
		pr.MaxActivationDistance = 6
		pr.RequiresLineOfSight = false
		pr.Style = Enum.ProximityPromptStyle.Default
		pr:SetAttribute("LockerPrompt", kind)
		pr.Parent = door
		CollectionService:AddTag(pr, "TagLockerPrompt")
		return pr
	end
	rec.HidePrompt = prompt("Hide", "Hide", 0)
	rec.OpenPrompt = prompt("Open", "Open", 0.4)
	model:SetAttribute("Opened", false)
	lockerOf[model] = rec
	table.insert(lockers, rec)
	return rec
end

local function placeDoor(rec, angle)
	local s = rec.Swing(angle)
	for _, p in ipairs(rec.Parts) do p.CFrame = s * rec.Closed[p] end
end

local function swingDoor(rec, toAngle, seconds)
	local v = Instance.new("NumberValue")
	v.Value = rec.DoorAngle or 0
	v.Changed:Connect(function(a) placeDoor(rec, a) end)
	local tw = TweenService:Create(v, TweenInfo.new(seconds, Enum.EasingStyle.Quad), { Value = toAngle })
	tw:Play()
	tw.Completed:Connect(function() v:Destroy() end)
	rec.DoorAngle = toAngle
end

-- a little shake (used for the "someone is inside" clue and while the Guard opens it)
local function rattle(rec, times)
	task.spawn(function()
		for i = 1, times do
			if rec.Opened then return end
			placeDoor(rec, (i % 2 == 0) and 4 * math.sign(rec.Angle) or 0)
			task.wait(0.08)
		end
		if not rec.Opened then placeDoor(rec, 0) end
	end)
end

-- locker sounds: our own uploaded sounds once their ids are in TagConfig, Roblox built-in sounds until then
local FALLBACK_SOUNDS = {
	Open = { "rbxasset://sounds/volume_slider.ogg", 0.55 },
	Close = { "rbxasset://sounds/action_jump_land.mp3", 0.75 },
	Rattle = { "rbxasset://sounds/action_jump_land.mp3", 1.5 },
}
local function playSound(rec, kind)
	local id = Config["SOUND_" .. string.upper(kind)]
	local s = Instance.new("Sound")
	s.Name = "Locker" .. kind .. "Sound"
	if id and id ~= 0 then
		s.SoundId = "rbxassetid://" .. id
	else
		s.SoundId = FALLBACK_SOUNDS[kind][1]
		s.PlaybackSpeed = FALLBACK_SOUNDS[kind][2]
	end
	s.Volume = Config.SOUND_VOLUME or 0.8
	s.RollOffMinDistance = 8
	s.RollOffMaxDistance = 70
	s.Parent = rec.Door
	s:Play()
	Debris:AddItem(s, 4)
end

-- the door opens a little and shuts again (someone climbs in or out)
local function doorFlap(rec)
	task.spawn(function()
		playSound(rec, "Open")
		swingDoor(rec, rec.Angle * 0.75, 0.15)
		task.wait(0.35)
		if rec.Opened then return end
		swingDoor(rec, 0, 0.15)
		task.wait(0.15)
		playSound(rec, "Close")
	end)
end

local function resetLockers()
	for _, rec in ipairs(lockers) do
		rec.Opened = false
		rec.Occupant = nil
		rec.DoorAngle = 0
		rec.Model:SetAttribute("Opened", false)
		placeDoor(rec, 0)
	end
end

for _, m in ipairs(hallway:WaitForChild("Lockers"):GetChildren()) do
	if m:IsA("Model") then setupLocker(m) end
end

------------------------------------------------------------------------
-- Players in the round
------------------------------------------------------------------------
local function setRole(entry, role)
	entry.Role = role
	if entry.Player then entry.Player:SetAttribute("TagRole", role) end
end

local function clearLooks(entry)
	if not entry.Character then return end
	for _, name in ipairs({ "TagHighlight", "TagBadge" }) do
		local x = entry.Character:FindFirstChild(name, true)
		while x do
			x:Destroy()
			x = entry.Character:FindFirstChild(name, true)
		end
	end
end

local function guardLook(entry)
	clearLooks(entry)
	local hl = Instance.new("Highlight")
	hl.Name = "TagHighlight"
	hl.OutlineColor = RED
	hl.FillColor = RED
	hl.FillTransparency = 1
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = entry.Character
	local bb = Instance.new("BillboardGui")
	bb.Name = "TagBadge"
	bb.Size = UDim2.fromOffset(150, 30)
	bb.StudsOffset = Vector3.new(0, 3.4, 0)
	bb.MaxDistance = 120
	bb.Parent = entry.Root
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundColor3 = RED
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Font = Enum.Font.SourceSansBold
	t.TextScaled = true
	t.Text = "GUARD"
	t.Parent = bb
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = t
end

-- make a character invisible (hiding) or visible again
local function setInvisible(entry, invisible)
	if invisible then
		entry.Saved = {}
		for _, d in ipairs(entry.Character:GetDescendants()) do
			if (d:IsA("BasePart") or d:IsA("Decal")) and d.Transparency < 1 then
				entry.Saved[d] = d.Transparency
				d.Transparency = 1
			end
		end
		entry.Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	else
		for d, t in pairs(entry.Saved or {}) do
			if d.Parent then d.Transparency = t end
		end
		entry.Saved = nil
		entry.Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	end
end

local function setHidden(entry, rec)
	entry.Hidden = rec
	if entry.Player then entry.Player:SetAttribute("TagHidden", rec ~= nil) end
end

local function hide(entry, rec)
	rec.Occupant = entry
	setHidden(entry, rec)
	entry.Root.Anchored = true
	local inside = Vector3.new(rec.Center.X, 3.3, rec.Center.Z)
	entry.Character:PivotTo(CFrame.lookAt(inside, inside + Vector3.new(rec.Outward, 0, 0)))
	setInvisible(entry, true)
	doorFlap(rec)
end

local function unhide(entry, climbOut)
	local rec = entry.Hidden
	if not rec then return end
	rec.Occupant = nil
	setHidden(entry, nil)
	setInvisible(entry, false)
	if climbOut and not rec.Opened then doorFlap(rec) end
	if entry.Character.Parent then
		entry.Character:PivotTo(CFrame.lookAt(rec.Front, rec.Front + Vector3.new(rec.Outward, 0, 0)))
	end
	entry.Root.Anchored = false
end

local function sendToWaitingArea(entry)
	if entry.Bot or not entry.Character or entry.Character.Parent == nil then return end
	entry.Root.Anchored = false
	entry.Character:PivotTo(CFrame.new(math.random(-6, 6), 3.6, waitArea.Position.Z))
end

local function isActiveStudent(e)
	return not e.IsGuard and not e.Out and not e.Caught and not e.Escaped
end

-- the Guard found a student (in a locker or out in the open)
local function catch(r, e, how)
	if e.Hidden then unhide(e) end
	e.Caught = true
	setRole(e, "Caught")
	addPoints(r.Guard, Config.POINTS_CATCH)
	tellAll(r.Guard.Name .. " " .. how .. " " .. e.Name .. "!", "alert")
	tell(e.Player, "Caught! Watch from the waiting area.", "caught")
	task.delay(1.2, function()
		if e.Bot then
			if e.Character then e.Character:Destroy() end
		else
			sendToWaitingArea(e)
		end
	end)
end

local function escape(r, e)
	e.Escaped = true
	setRole(e, "Escaped")
	addPoints(e, Config.POINTS_ESCAPE)
	tellAll(e.Name .. " escaped through the EXIT!", "good")
	task.delay(0.6, function()
		if e.Bot then
			if e.Character then e.Character:Destroy() end
		else
			sendToWaitingArea(e)
		end
	end)
end

local function makeEntry(player)
	local c = player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if not (h and root and h.Health > 0) then return nil end
	return { Name = player.DisplayName, Player = player, Character = c, Humanoid = h, Root = root }
end

-- practice bots, only when testing alone in Studio
local BOT_SKINS = { Color3.fromRGB(224, 172, 128), Color3.fromRGB(198, 140, 100), Color3.fromRGB(240, 200, 160), Color3.fromRGB(160, 110, 80) }
local function makeBot(i)
	local desc = Instance.new("HumanoidDescription")
	local skin = BOT_SKINS[(i - 1) % #BOT_SKINS + 1]
	desc.HeadColor, desc.TorsoColor, desc.LeftArmColor, desc.RightArmColor, desc.LeftLegColor, desc.RightLegColor = skin, skin, skin, skin, skin, skin
	local ok, model = pcall(function() return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15) end)
	if not ok or not model then return nil end
	model.Name = "PracticeBot" .. i
	model:PivotTo(CFrame.new(math.random(-5, 5), 3.6, START_Z))
	model.Parent = workspace
	local root = model:FindFirstChild("HumanoidRootPart")
	pcall(function() root:SetNetworkOwner(nil) end)
	return { Name = model.Name, Bot = true, Character = model, Humanoid = model:FindFirstChildOfClass("Humanoid"), Root = root }
end

local function waitingPlayers()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local root = c and c:FindFirstChild("HumanoidRootPart")
		if h and root and h.Health > 0 and inBox(waitArea, root.Position) then table.insert(list, p) end
	end
	return list
end

local function playersNeeded(waitingCount)
	if RunService:IsStudio() and Config.STUDIO_TEST_BOTS > 0 and waitingCount >= 1 then return 1 end
	return Config.MIN_PLAYERS
end

local function findEntry(r, player)
	for _, e in ipairs(r.Entries) do
		if e.Player == player then return e end
	end
end

------------------------------------------------------------------------
-- Actions (every request is checked here on the server)
------------------------------------------------------------------------
local function tryHide(r, e, rec)
	if not (r.Phase == "Hide" or r.Phase == "Search") then return end
	if not isActiveStudent(e) or e.Hidden then return end
	if rec.Opened then tell(e.Player, "The Guard already checked this one.", "info") return end
	if rec.Occupant then tell(e.Player, "Someone's already hiding in there!", "info") return end
	if (e.Root.Position - rec.Front).Magnitude > 9 then return end
	hide(e, rec)
	tell(e.Player, "You're hiding! Wait for the Guard to get busy, then sneak out.", "good")
end

local function trySneakOut(r, e)
	if r.Phase ~= "Search" and r.Phase ~= "Hide" then return end
	if not e.Hidden or e.Caught then return end
	unhide(e, true)
	if r.Phase == "Search" then tell(e.Player, "Run to the green EXIT!", "good") end
end

local function tryOpen(r, guard, rec)
	if r.Phase ~= "Search" or not guard.IsGuard or guard.Busy then return end
	if rec.Opened or r.Tries <= 0 then return end
	if (guard.Root.Position - rec.Front).Magnitude > 9 then return end
	guard.Busy = true
	r.Tries -= 1
	folder:SetAttribute("TriesLeft", r.Tries)
	rec.Opened = true
	rec.Model:SetAttribute("Opened", true)
	guard.Humanoid.WalkSpeed = 0
	guard.Root.Anchored = true
	tellAll("The Guard is opening a locker... RUN!", "info")
	for i = 1, math.floor(Config.OPEN_TIME / 0.16) do
		if r.Phase ~= "Search" then break end
		if i % 4 == 1 then playSound(rec, "Rattle") end
		placeDoor(rec, (i % 2 == 0) and 5 * math.sign(rec.Angle) or 0)
		task.wait(0.16)
	end
	playSound(rec, "Open")
	swingDoor(rec, rec.Angle, 0.3)
	local who = rec.Occupant
	if r.Phase == "Search" then
		if who and not who.Caught then
			catch(r, who, "found")
		else
			tell(guard.Player, "Empty! " .. r.Tries .. (r.Tries == 1 and " try" or " tries") .. " left.", "info")
		end
	end
	if guard.Character.Parent then
		guard.Root.Anchored = false
		guard.Humanoid.WalkSpeed = Config.GUARD_SPEED
	end
	guard.Busy = false
end

local function onPrompt(prompt, player)
	local r = round
	if not r then return end
	local kind = prompt:GetAttribute("LockerPrompt")
	local rec = lockerOf[prompt.Parent and prompt.Parent.Parent]
	local e = findEntry(r, player)
	if not (kind and rec and e) then return end
	if kind == "Hide" then tryHide(r, e, rec)
	elseif kind == "Open" then tryOpen(r, e, rec) end
end
for _, rec in ipairs(lockers) do
	rec.HidePrompt.Triggered:Connect(function(p) onPrompt(rec.HidePrompt, p) end)
	rec.OpenPrompt.Triggered:Connect(function(p) task.spawn(onPrompt, rec.OpenPrompt, p) end)
end

TagAction.OnServerEvent:Connect(function(player, action)
	local r = round
	if not r or action ~= "SneakOut" then return end
	local e = findEntry(r, player)
	if e then trySneakOut(r, e) end
end)

------------------------------------------------------------------------
-- Simple practice-bot brains (Studio only)
------------------------------------------------------------------------
local function botStep(r)
	local now = os.clock()
	local guard = r.Guard
	for _, e in ipairs(r.Entries) do
		if e.Bot and not e.Out and not e.Caught and not e.Escaped and now >= (e.NextMove or 0) then
			e.NextMove = now + 0.4
			if e.IsGuard then
				if r.Phase == "Search" and not e.Busy then
					-- chase a student out in the open, or open the clue locker / the nearest locker
					local target, td
					for _, o in ipairs(r.Entries) do
						if isActiveStudent(o) and not o.Hidden then
							local d = (o.Root.Position - e.Root.Position).Magnitude
							if d < 30 and (not td or d < td) then target, td = o, d end
						end
					end
					if target then
						e.Humanoid:MoveTo(target.Root.Position)
					else
						local goal = (r.Clue and not r.Clue.Opened) and r.Clue or nil
						if not goal then
							local best, bd
							for _, rec in ipairs(lockers) do
								if not rec.Opened then
									local d = (rec.Front - e.Root.Position).Magnitude
									if not bd or d < bd then best, bd = rec, d end
								end
							end
							goal = best
						end
						if goal then
							if (goal.Front - e.Root.Position).Magnitude < 5 then
								task.spawn(tryOpen, r, e, goal)
							else
								e.Humanoid:MoveTo(goal.Front)
							end
						end
					end
				end
			elseif r.Phase == "Hide" and not e.Hidden then
				e.Goal = (e.Goal and not e.Goal.Occupant) and e.Goal or nil
				if not e.Goal then
					local list = {}
					for _, rec in ipairs(lockers) do
						if not rec.Occupant and rec.Center.Z > -40 then table.insert(list, rec) end
					end
					e.Goal = list[math.random(#list)]
				end
				if (e.Goal.Front - e.Root.Position).Magnitude < 4 then
					tryHide(r, e, e.Goal)
				else
					e.Humanoid:MoveTo(e.Goal.Front)
				end
			elseif r.Phase == "Search" then
				if e.Hidden then
					-- sneak out sometimes while the Guard is busy and far away (decides once per locker the Guard opens)
					if guard.Busy and e.Decided ~= r.Tries then
						e.Decided = r.Tries
						if (guard.Root.Position - e.Root.Position).Magnitude > 18 and math.random() < 0.3 then
							trySneakOut(r, e)
						end
					end
				else
					e.Humanoid:MoveTo(exitZone.Position)
				end
			end
		end
	end
end

------------------------------------------------------------------------
-- One round
------------------------------------------------------------------------
local function runRound(playerList)
	local r = { Entries = {}, Phase = "Starting", Tries = 0 }
	round = r
	-- at most MAX_PLAYERS, picked at random
	for i = #playerList, 2, -1 do
		local j = math.random(i)
		playerList[i], playerList[j] = playerList[j], playerList[i]
	end
	for i = 1, math.min(#playerList, Config.MAX_PLAYERS) do
		local e = makeEntry(playerList[i])
		if e then table.insert(r.Entries, e) end
	end
	if RunService:IsStudio() and #r.Entries < Config.MIN_PLAYERS then
		for i = 1, math.min(Config.STUDIO_TEST_BOTS, Config.MIN_PLAYERS - #r.Entries) do
			local b = makeBot(i)
			if b then table.insert(r.Entries, b) end
		end
	end
	if #r.Entries < 2 then
		round = nil
		return
	end
	resetLockers()

	-- choose the Guard at random (Studio testing can force "player" or "bot" with the TestForceGuard attribute)
	local forced = RunService:IsStudio() and folder:GetAttribute("TestForceGuard") or nil
	local pool = {}
	for _, e in ipairs(r.Entries) do
		if not forced or (forced == "bot") == (e.Bot == true) then table.insert(pool, e) end
	end
	if #pool == 0 then pool = r.Entries end
	local guard = pool[math.random(#pool)]
	for _ = 1, 5 do
		if #pool == 1 or guard.Player == nil or guard.Player ~= lastGuard then break end
		guard = pool[math.random(#pool)]
	end
	guard.IsGuard = true
	r.Guard = guard

	-- put everyone in place
	local students = 0
	for _, e in ipairs(r.Entries) do
		e.WalkSpeed, e.JumpHeight, e.JumpPower = e.Humanoid.WalkSpeed, e.Humanoid.JumpHeight, e.Humanoid.JumpPower
		if e.IsGuard then
			setRole(e, "Guard")
			e.Character:PivotTo(GUARD_SPOT)
			e.Root.Anchored = true
			guardLook(e)
		else
			students += 1
			setRole(e, "Student")
			e.Character:PivotTo(CFrame.lookAt(Vector3.new(math.random(-5, 5), 3.6, START_Z), Vector3.new(0, 3.6, 0)))
			e.Humanoid.WalkSpeed = Config.STUDENT_SPEED
		end
	end
	r.Tries = students * Config.TRIES_PER_STUDENT
	folder:SetAttribute("TriesLeft", r.Tries)
	setExitOpen(false)

	-- HIDE
	r.Phase = "Hide"
	folder:SetAttribute("Phase", "Hide")
	tellAll(guard.Name .. " is the Guard! Students, HIDE in a locker!", "alert")
	tell(guard.Player, "You're the Guard! Cover your eyes... then find them. You get " .. r.Tries .. " tries.", "monitor")
	local hideEnd = os.clock() + Config.HIDE_TIME
	while os.clock() < hideEnd do
		local left = math.ceil(hideEnd - os.clock())
		setStatus("HIDE! The Guard opens their eyes in " .. left .. "...", left)
		setTimer(left)
		-- nobody escapes before the search starts
		for _, e in ipairs(r.Entries) do
			if isActiveStudent(e) and not e.Hidden and e.Character.Parent and inBox(exitZone, e.Root.Position) then
				e.Character:PivotTo(CFrame.new(0, 3.6, -40))
				tell(e.Player, "The EXIT is locked until the Guard starts searching!", "info")
			end
		end
		botStep(r)
		task.wait(0.1)
	end

	-- SEARCH
	r.Phase = "Search"
	folder:SetAttribute("Phase", "Search")
	if guard.Character.Parent then
		guard.Root.Anchored = false
		guard.Humanoid.WalkSpeed = Config.GUARD_SPEED
	end
	setExitOpen(true)
	tellAll("Ready or not, here I come! The EXIT is open!", "alert")

	local endTime = os.clock() + Config.ROUND_TIME
	local nextRattle = os.clock() + Config.RATTLE_EVERY
	local result
	while true do
		local left = math.max(0, math.ceil(endTime - os.clock()))
		setTimer(left)

		for _, e in ipairs(r.Entries) do
			if not e.Out and not e.Caught and not e.Escaped then
				-- left the game, died, respawned or walked out of the hallway: out of this round
				local gone = e.Character.Parent == nil or e.Humanoid.Health <= 0
					or (e.Player and (e.Player.Parent == nil or e.Player.Character ~= e.Character))
				local pos = not gone and e.Root.Position
				if not gone and not e.IsGuard and not e.Hidden and inBox(exitZone, pos) then
					escape(r, e)
				elseif gone or (not e.Hidden and not inBox(playArea, pos)) then
					e.Out = true
					if e.Hidden then
						e.Hidden.Occupant = nil
						setHidden(e, nil)
					end
					if not gone then
						clearLooks(e)
						tell(e.Player, "You left the hallway, so you're out of this round.", "info")
					end
					if e.IsGuard then result = "GuardLeft" end
				end
			end
		end

		-- the Guard catches students out in the open (not while busy opening a locker)
		if not result and not guard.Out and not guard.Busy then
			for _, e in ipairs(r.Entries) do
				if isActiveStudent(e) and not e.Hidden and (e.Root.Position - guard.Root.Position).Magnitude <= Config.TAG_DISTANCE then
					catch(r, e, "caught")
				end
			end
		end

		local active, hidden, escaped, caught = 0, 0, 0, 0
		for _, e in ipairs(r.Entries) do
			if not e.IsGuard then
				if e.Escaped then escaped += 1
				elseif e.Caught then caught += 1
				elseif not e.Out then
					active += 1
					if e.Hidden then hidden += 1 end
				end
			end
		end
		if not result then
			if active == 0 then
				result = (escaped == 0 and caught > 0) and "Guard" or "Students"
			elseif r.Tries <= 0 and not guard.Busy then result = "NoTries"
			elseif left <= 0 then result = "Time" end
		end
		if result then break end

		-- clue: a locker with someone inside shakes
		if os.clock() >= nextRattle then
			nextRattle = os.clock() + Config.RATTLE_EVERY
			local inside = {}
			for _, rec in ipairs(lockers) do
				if rec.Occupant and not rec.Opened then table.insert(inside, rec) end
			end
			if #inside > 0 then
				r.Clue = inside[math.random(#inside)]
				rattle(r.Clue, 6)
				playSound(r.Clue, "Rattle")
			end
		end

		setStatus(("Guard: %s  |  Tries %d  |  Hiding %d  |  Escaped %d"):format(guard.Name, r.Tries, hidden, escaped), left)
		botStep(r)
		task.wait(0.1)
	end

	-- results
	r.Phase = "Ended"
	folder:SetAttribute("Phase", "Ended")
	local text
	if result == "Guard" then
		addPoints(guard, Config.POINTS_GUARD_WIN)
		text = "The Guard caught everyone! " .. guard.Name .. " wins!"
	elseif result == "GuardLeft" then
		text = "The Guard left the hallway. Round over!"
	else
		local names = {}
		for _, e in ipairs(r.Entries) do
			if not e.IsGuard and not e.Out and not e.Caught then
				if not e.Escaped then addPoints(e, Config.POINTS_STAY_HIDDEN) end
				table.insert(names, e.Name)
			end
		end
		local why = (result == "NoTries") and "The Guard ran out of tries!" or (result == "Time") and "Time's up!" or "The students got away!"
		text = (#names > 0) and (why .. " Students win: " .. table.concat(names, ", ")) or why
	end
	updateScoreboard()
	tellAll(text, "win")
	setStatus(text, 0)
	task.wait(4)

	-- tidy up and send everyone back to the waiting area
	for _, e in ipairs(r.Entries) do
		if e.Hidden then unhide(e) end
		if e.Bot then
			if e.Character then e.Character:Destroy() end
		elseif e.Character and e.Character.Parent and e.Humanoid.Health > 0 then
			clearLooks(e)
			e.Root.Anchored = false
			e.Humanoid.WalkSpeed = e.WalkSpeed or 16
			e.Humanoid.JumpHeight = e.JumpHeight or 7.2
			e.Humanoid.JumpPower = e.JumpPower or 50
			if not e.Out and not e.Caught and not e.Escaped then sendToWaitingArea(e) end
		end
		if e.Player then
			e.Player:SetAttribute("TagRole", nil)
			e.Player:SetAttribute("TagHidden", nil)
		end
	end
	resetLockers()
	setExitOpen(false)
	folder:SetAttribute("Phase", nil)
	folder:SetAttribute("TriesLeft", nil)
	lastGuard = guard.Player
	round = nil
end

------------------------------------------------------------------------
-- Main loop: wait -> countdown 5..1 -> round -> short break -> repeat
------------------------------------------------------------------------
local function gameLoop()
	while true do
		setTimer(Config.HIDE_TIME)
		local waiting = waitingPlayers()
		local need = playersNeeded(#waiting)
		if #waiting >= need then
			local cancelled = false
			for s = Config.COUNTDOWN, 1, -1 do
				waiting = waitingPlayers()
				if #waiting < playersNeeded(#waiting) then cancelled = true break end
				setStatus("Locker Hide & Seek starts in " .. s .. "...  Stay on the waiting area!", s)
				tellAll(tostring(s), "info")
				task.wait(1)
			end
			if not cancelled then
				local ok, err = pcall(runRound, waitingPlayers())
				if not ok then
					warn("[HallwayTag] Round error:", err)
					round = nil
					folder:SetAttribute("Phase", nil)
				end
				for s = Config.INTERMISSION, 1, -1 do
					setStatus("Next Hide & Seek round soon...", s)
					task.wait(1)
				end
			end
		else
			setStatus(("Locker Hide & Seek: stand on the waiting area to join (%d/%d)"):format(#waiting, need))
			task.wait(1)
		end
	end
end

local function addStats(player)
	local stats = player:FindFirstChild("leaderstats") or Instance.new("Folder")
	stats.Name = "leaderstats"
	stats.Parent = player
	if not stats:FindFirstChild("Tag Points") then
		local value = Instance.new("IntValue")
		value.Name = "Tag Points"
		value.Parent = stats
	end
end
Players.PlayerAdded:Connect(addStats)
for _, p in ipairs(Players:GetPlayers()) do addStats(p) end
Players.PlayerRemoving:Connect(function(player)
	points[player] = nil
	updateScoreboard()
end)

setExitOpen(false)
updateScoreboard()
task.spawn(gameLoop)
