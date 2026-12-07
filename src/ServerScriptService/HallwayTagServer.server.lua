--[[
  HallwayTagServer  (Script in ServerScriptService)
  ---------------------------------------------------------------
  Runs the "Hall Monitor" tag game in the hallway. It is the referee:

  1. WAITING: players stand on the TAG WAITING AREA. When enough are there,
     a countdown starts.
  2. START: one player becomes the HALL MONITOR (red outline). Everyone else
     is a STUDENT. Students spread out; the Monitor waits a few seconds.
  3. PLAY (3:00): when the Monitor gets close to a student, that student is
     caught and FREEZES with a detention slip. A free student can walk up
     and press the "High-five!" prompt to free them. When 1:00 is left the
     school bell rings and the Monitor gets faster.
  4. END: the Monitor wins by catching everyone at once. Students who are
     still free when time runs out win. Points go on the scoreboard and in
     the player list, then everyone goes back to the waiting area.

  Leaving the hallway during a round takes you out of that round.
  All numbers are in ReplicatedStorage > HallwayTag > TagConfig.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = ReplicatedStorage:WaitForChild("HallwayTag")
local Config = require(folder:WaitForChild("TagConfig"))
local TagMessage = folder:WaitForChild("TagMessage")

local markers = workspace:WaitForChild("GameplayMarkers"):WaitForChild("HallwayTag")
local playArea = markers:WaitForChild("TagPlayArea")
local waitArea = markers:WaitForChild("TagWaitingArea")
local lane = workspace:WaitForChild("School"):WaitForChild("Hallway"):WaitForChild("TagLane")

local timerLabels = {}
for _, d in ipairs(lane:WaitForChild("TagTimerBoard"):GetDescendants()) do
	if d:IsA("TextLabel") then table.insert(timerLabels, d) end
end
local scoreLabel = lane:WaitForChild("TagScoreboard"):FindFirstChild("ScoreLabel", true)

local RED = Color3.fromRGB(220, 50, 60)
local BLUE = Color3.fromRGB(90, 170, 255)
local GREEN = Color3.fromRGB(60, 170, 90)

local points = {}         -- [player] = tag points this visit
local round = nil         -- the round being played, or nil
local lastMonitor = nil   -- so the same player isn't the Monitor twice in a row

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

------------------------------------------------------------------------
-- Looks: red outline for the Monitor, blue + slip for caught students
------------------------------------------------------------------------
local function clearLooks(entry)
	if not entry.Character then return end
	for _, name in ipairs({ "TagHighlight", "TagBadge", "TagRescuePrompt", "TagSafe" }) do
		local x = entry.Character:FindFirstChild(name, true)
		while x do
			x:Destroy()
			x = entry.Character:FindFirstChild(name, true)
		end
	end
end

local function setLook(entry, color, fill, badgeText)
	clearLooks(entry)
	local hl = Instance.new("Highlight")
	hl.Name = "TagHighlight"
	hl.OutlineColor = color
	hl.FillColor = color
	hl.FillTransparency = fill
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = entry.Character

	local bb = Instance.new("BillboardGui")
	bb.Name = "TagBadge"
	bb.Size = UDim2.fromOffset(190, 32)
	bb.StudsOffset = Vector3.new(0, 3.4, 0)
	bb.MaxDistance = 90
	bb.Parent = entry.Root
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundColor3 = color
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Font = Enum.Font.SourceSansBold
	t.TextScaled = true
	t.Text = badgeText
	t.Parent = bb
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = t
end

local function setRole(entry, role)
	entry.Role = role
	if entry.Player then entry.Player:SetAttribute("TagRole", role) end
end

------------------------------------------------------------------------
-- Catching and freeing
------------------------------------------------------------------------
local rescue   -- defined below

local function freeze(entry)
	entry.Frozen = true
	setRole(entry, "Detention")
	entry.Root.Anchored = true
	entry.Humanoid.WalkSpeed = 0
	entry.Humanoid.JumpHeight = 0
	entry.Humanoid.JumpPower = 0
	setLook(entry, BLUE, 0.55, "DETENTION SLIP")
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "TagRescuePrompt"
	pr.ActionText = "High-five!"
	pr.ObjectText = "Free " .. entry.Name
	pr.HoldDuration = 0.3
	pr.MaxActivationDistance = 8
	pr.RequiresLineOfSight = false
	pr:SetAttribute("TagRescue", true)
	pr.Parent = entry.Root
	pr.Triggered:Connect(function(who)
		local r = round
		if not r then return end
		for _, e in ipairs(r.Entries) do
			if e.Player == who then rescue(e, entry) return end
		end
	end)
end

local function unfreeze(entry)
	entry.Frozen = false
	clearLooks(entry)
	if entry.Root then entry.Root.Anchored = false end
	setRole(entry, "Runner")
	entry.Humanoid.WalkSpeed = Config.RUNNER_SPEED
	entry.Humanoid.JumpHeight = entry.JumpHeight
	entry.Humanoid.JumpPower = entry.JumpPower
	entry.SafeUntil = os.clock() + Config.SAFE_TIME
	local ff = Instance.new("ForceField")
	ff.Name = "TagSafe"
	ff.Parent = entry.Character
	task.delay(Config.SAFE_TIME, function() if ff.Parent then ff:Destroy() end end)
end

-- a free student high-fives a caught one (checked here on the server)
rescue = function(rescuer, target)
	local r = round
	if not r or r.Phase ~= "Playing" then return end
	if rescuer.IsMonitor or rescuer.Frozen or rescuer.Out or not target.Frozen or target.Out then return end
	if (rescuer.Root.Position - target.Root.Position).Magnitude > 10 then return end
	unfreeze(target)
	addPoints(rescuer, Config.POINTS_RESCUE)
	tellAll(rescuer.Name .. " high-fived " .. target.Name .. " out of detention!", "good")
end

------------------------------------------------------------------------
-- Players in the round
------------------------------------------------------------------------
local function makeEntry(player)
	local c = player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if not (h and root and h.Health > 0) then return nil end
	return { Name = player.DisplayName, Player = player, Character = c, Humanoid = h, Root = root, SafeUntil = 0 }
end

-- practice bots, only when testing alone in Studio
local function makeBot(i)
	local desc = Instance.new("HumanoidDescription")
	local skin = Color3.fromRGB(224, 172, 128)
	desc.HeadColor, desc.TorsoColor, desc.LeftArmColor, desc.RightArmColor, desc.LeftLegColor, desc.RightLegColor = skin, skin, skin, skin, skin, skin
	local ok, model = pcall(function() return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15) end)
	if not ok or not model then return nil end
	model.Name = "PracticeBot" .. i
	model.Parent = workspace
	local root = model:FindFirstChild("HumanoidRootPart")
	pcall(function() root:SetNetworkOwner(nil) end)
	return { Name = model.Name, Bot = true, Character = model, Humanoid = model:FindFirstChildOfClass("Humanoid"), Root = root, SafeUntil = 0 }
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

local function sendToWaitingArea(entry)
	if entry.Bot or not entry.Character or entry.Character.Parent == nil then return end
	if entry.Root then entry.Root.Anchored = false end
	entry.Character:PivotTo(CFrame.new(math.random(-6, 6), 3.6, waitArea.Position.Z))
end

-- simple practice-bot brains
local function botStep(r, monitor)
	local now = os.clock()
	for _, e in ipairs(r.Entries) do
		if e.Bot and not e.Out and not e.Frozen and now >= (e.NextMove or 0) then
			e.NextMove = now + 0.4
			if e.IsMonitor then
				local best, bestDist
				for _, o in ipairs(r.Entries) do
					if not o.IsMonitor and not o.Out and not o.Frozen then
						local d = (o.Root.Position - e.Root.Position).Magnitude
						if not bestDist or d < bestDist then best, bestDist = o, d end
					end
				end
				if best then e.Humanoid:MoveTo(best.Root.Position) end
			else
				local friend
				for _, o in ipairs(r.Entries) do
					if o.Frozen and not o.Out then friend = o break end
				end
				local mpos = monitor.Root.Position
				if friend and (friend.Root.Position - e.Root.Position).Magnitude < 5 then
					rescue(e, friend)
				elseif friend and (mpos - friend.Root.Position).Magnitude > 14 then
					e.Humanoid:MoveTo(friend.Root.Position)
				else
					local pos = e.Root.Position
					local dir = (pos.Z >= mpos.Z) and 1 or -1
					local target = Vector3.new(math.clamp(pos.X + math.random(-4, 4), -5, 5), pos.Y, math.clamp(pos.Z + dir * 12, -48, 48))
					e.Humanoid:MoveTo(target)
				end
			end
		end
	end
end

------------------------------------------------------------------------
-- One round
------------------------------------------------------------------------
local function runRound(playerList)
	local r = { Entries = {}, Phase = "Starting" }
	round = r
	for _, p in ipairs(playerList) do
		local e = makeEntry(p)
		if e then table.insert(r.Entries, e) end
	end
	if RunService:IsStudio() and #r.Entries < Config.MIN_PLAYERS then
		for i = 1, Config.STUDIO_TEST_BOTS do
			local b = makeBot(i)
			if b then table.insert(r.Entries, b) end
		end
	end
	if #r.Entries < 2 then
		round = nil
		return
	end

	-- choose the Hall Monitor (Studio testing can force "player" or "bot" with the TestForceMonitor attribute)
	local forced = RunService:IsStudio() and folder:GetAttribute("TestForceMonitor") or nil
	local pool = {}
	for _, e in ipairs(r.Entries) do
		if not forced or (forced == "bot") == (e.Bot == true) then table.insert(pool, e) end
	end
	if #pool == 0 then pool = r.Entries end
	local monitor = pool[math.random(#pool)]
	for _ = 1, 5 do
		if #pool == 1 or monitor.Player == nil or monitor.Player ~= lastMonitor then break end
		monitor = pool[math.random(#pool)]
	end
	monitor.IsMonitor = true

	-- put everyone in place
	local n = 0
	for _, e in ipairs(r.Entries) do
		e.WalkSpeed, e.JumpHeight, e.JumpPower = e.Humanoid.WalkSpeed, e.Humanoid.JumpHeight, e.Humanoid.JumpPower
		if e.IsMonitor then
			setRole(e, "Monitor")
			e.Character:PivotTo(CFrame.new(0, 3.6, 0) * CFrame.Angles(0, math.rad(90), 0))
			e.Root.Anchored = true
			setLook(e, RED, 1, "HALL MONITOR")
		else
			n += 1
			setRole(e, "Runner")
			local z = (n % 2 == 1) and 40 or -40
			e.Character:PivotTo(CFrame.new(math.random(-4, 4), 3.6, z + math.random(-4, 4)))
			e.Humanoid.WalkSpeed = Config.RUNNER_SPEED
		end
	end
	tellAll(monitor.Name .. " is the Hall Monitor! Students, run!", "alert")
	tell(monitor.Player, "You're the Hall Monitor! Tag every student. Go in " .. Config.HEAD_START .. "...", "monitor")
	for s = Config.HEAD_START, 1, -1 do
		setStatus("Hall Monitor starts chasing in " .. s .. "...", Config.ROUND_TIME)
		setTimer(Config.ROUND_TIME)
		task.wait(1)
	end
	monitor.Root.Anchored = false
	monitor.Humanoid.WalkSpeed = Config.MONITOR_SPEED

	-- play!
	r.Phase = "Playing"
	local endTime = os.clock() + Config.ROUND_TIME
	local rushed = false
	local result
	while true do
		local left = math.max(0, math.ceil(endTime - os.clock()))
		setTimer(left)

		-- anyone who left, died, respawned or ran out of the hallway is out of this round
		for _, e in ipairs(r.Entries) do
			if not e.Out then
				local gone = e.Character.Parent == nil or e.Humanoid.Health <= 0
					or (e.Player and (e.Player.Parent == nil or e.Player.Character ~= e.Character))
				local outside = not gone and not inBox(playArea, e.Root.Position)
				if gone or outside then
					e.Out = true
					if outside then
						clearLooks(e)
						tell(e.Player, "You left the hallway, so you're out of this round.", "info")
					end
					if e.IsMonitor then result = "MonitorLeft" end
				end
			end
		end

		-- the Monitor tags students who are close enough
		if not result and not monitor.Out then
			for _, e in ipairs(r.Entries) do
				if not e.IsMonitor and not e.Out and not e.Frozen and os.clock() > e.SafeUntil then
					if (e.Root.Position - monitor.Root.Position).Magnitude <= Config.TAG_DISTANCE then
						freeze(e)
						addPoints(monitor, Config.POINTS_TAG)
						tellAll(monitor.Name .. " caught " .. e.Name .. "!", "alert")
						tell(e.Player, "Caught! Wait for a friend to high-five you free.", "caught")
					end
				end
			end
		end

		local runners, free = 0, 0
		for _, e in ipairs(r.Entries) do
			if not e.IsMonitor and not e.Out then
				runners += 1
				if not e.Frozen then free += 1 end
			end
		end
		if not result then
			if runners == 0 then result = "NoRunners"
			elseif free == 0 then result = "Monitor"
			elseif left <= 0 then result = "Runners" end
		end
		if result then break end

		if not rushed and left <= Config.RUSH_AT then
			rushed = true
			monitor.Humanoid.WalkSpeed = Config.MONITOR_RUSH_SPEED
			tellAll("The school bell rang! The Hall Monitor is faster now!", "alert")
		end
		local freeLabel = free == 1 and " student free" or " students free"
		setStatus("Hall Monitor: " .. monitor.Name .. "  |  " .. free .. freeLabel, left)
		botStep(r, monitor)
		task.wait(0.1)
	end

	-- results
	r.Phase = "Ended"
	local text
	if result == "Monitor" then
		addPoints(monitor, Config.POINTS_MONITOR_WIN)
		text = "The Hall Monitor caught everyone! " .. monitor.Name .. " wins!"
	elseif result == "Runners" then
		local names = {}
		for _, e in ipairs(r.Entries) do
			if not e.IsMonitor and not e.Out and not e.Frozen then
				addPoints(e, Config.POINTS_ESCAPE)
				table.insert(names, e.Name)
			end
		end
		text = "Time's up! The students escaped! Winners: " .. table.concat(names, ", ")
	elseif result == "MonitorLeft" then
		text = "The Hall Monitor left the hallway. Round over!"
	else
		text = "Everyone left the hallway. Round over!"
	end
	updateScoreboard()
	tellAll(text, "win")
	setStatus(text, 0)
	task.wait(4)

	-- tidy up and send everyone back to the waiting area
	for _, e in ipairs(r.Entries) do
		if e.Bot then
			if e.Character then e.Character:Destroy() end
		elseif e.Character and e.Character.Parent and e.Humanoid.Health > 0 then
			clearLooks(e)
			e.Root.Anchored = false
			e.Humanoid.WalkSpeed = e.WalkSpeed or 16
			e.Humanoid.JumpHeight = e.JumpHeight or 7.2
			e.Humanoid.JumpPower = e.JumpPower or 50
			if not e.Out then sendToWaitingArea(e) end
		end
		if e.Player then e.Player:SetAttribute("TagRole", nil) end
	end
	lastMonitor = monitor.Player
	round = nil
end

------------------------------------------------------------------------
-- Main loop: wait -> countdown -> round -> short break -> repeat
------------------------------------------------------------------------
local function gameLoop()
	while true do
		setTimer(Config.ROUND_TIME)
		local waiting = waitingPlayers()
		local need = playersNeeded(#waiting)
		if #waiting >= need then
			local cancelled = false
			for s = Config.COUNTDOWN, 1, -1 do
				waiting = waitingPlayers()
				if #waiting < playersNeeded(#waiting) then cancelled = true break end
				setStatus("Hallway Tag starts in " .. s .. "...  Stay on the waiting area!", s)
				task.wait(1)
			end
			if not cancelled then
				local ok, err = pcall(runRound, waitingPlayers())
				if not ok then
					warn("[HallwayTag] Round error:", err)
					round = nil
				end
				for s = Config.INTERMISSION, 1, -1 do
					setStatus("Next Hallway Tag round soon...", s)
					task.wait(1)
				end
			end
		else
			setStatus(("Hallway Tag: stand on the waiting area to join (%d/%d)"):format(#waiting, need))
			task.wait(1)
		end
	end
end

Players.PlayerAdded:Connect(function(player)
	local stats = player:FindFirstChild("leaderstats") or Instance.new("Folder")
	stats.Name = "leaderstats"
	stats.Parent = player
	local value = Instance.new("IntValue")
	value.Name = "Tag Points"
	value.Value = 0
	value.Parent = stats
end)
for _, p in ipairs(Players:GetPlayers()) do
	if not (p:FindFirstChild("leaderstats") and p.leaderstats:FindFirstChild("Tag Points")) then
		local stats = p:FindFirstChild("leaderstats") or Instance.new("Folder")
		stats.Name = "leaderstats"
		stats.Parent = p
		local value = Instance.new("IntValue")
		value.Name = "Tag Points"
		value.Parent = stats
	end
end
Players.PlayerRemoving:Connect(function(player)
	points[player] = nil
	updateScoreboard()
end)

updateScoreboard()
task.spawn(gameLoop)
