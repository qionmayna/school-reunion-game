--[[
  PatinteroServer  (Script in ServerScriptService)
  ---------------------------------------------------------------
  Runs "Patintero Dash", the Filipino line-tag game, on the covered court.
  It is the referee:

  1. WAITING: players stand on the PATINTERO pad. When 4 are there (up to
     10 can play), it counts down 5, 4, 3, 2, 1.
  2. TEAMS: players are split into BLUE and GOLD.
  3. A match has two halves. In each half one team RUNS and the other GUARDS.
     - Guards each get a painted line (it glows purple) and can only move
       along it. The guard on the long middle line can run the whole length.
     - Runners start at HOME, must get past every line to the FAR END, then
       come back HOME without being tagged. Each trip home = 1 point for the
       team. Runners can keep making trips until the half ends.
     - A guard who gets close to a runner tags them out. Stepping over a
       side line is out too. Behind HOME and past the FAR line are safe.
  4. After both halves the team with more trips wins. Points go on the
     scoreboard and in the player list ("Dash Points").

  All numbers are in ReplicatedStorage > Patintero > PatinteroConfig.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = ReplicatedStorage:WaitForChild("Patintero")
local Config = require(folder:WaitForChild("PatinteroConfig"))
local PatMessage = folder:WaitForChild("PatMessage")
local F = Config.FIELD

local joinArea = workspace:WaitForChild("GameplayMarkers"):WaitForChild("Patintero"):WaitForChild("PatinteroJoinArea")
local field = workspace:WaitForChild("School"):WaitForChild("Court"):WaitForChild("PatinteroField")
local lineParts = field:WaitForChild("Lines")
local scoreGui = field:WaitForChild("PatinteroScoreboard"):WaitForChild("Board"):WaitForChild("ScoreGui")
local scoreLabel = scoreGui:WaitForChild("ScoreLabel")
local timerLabel = scoreGui:WaitForChild("TimerLabel")
local statusLabel = scoreGui:WaitForChild("StatusLabel")

local LINE_WHITE = Color3.fromRGB(245, 245, 240)
local LINE_ON = Color3.fromRGB(170, 70, 230)
local Y = F.FLOOR_Y + 3          -- standing height for teleports
local TEAM_NAMES = { "Blue", "Gold" }

local points = {}   -- [player] = dash points this visit
local match = nil   -- the match being played, or nil

------------------------------------------------------------------------
-- Small helpers
------------------------------------------------------------------------
local function setStatus(text, timeLeft)
	folder:SetAttribute("Status", text)
	folder:SetAttribute("TimeLeft", timeLeft or -1)
	statusLabel.Text = text
	timerLabel.Text = (timeLeft and timeLeft >= 0) and string.format("%d:%02d", math.floor(timeLeft / 60), timeLeft % 60) or "--:--"
end

local function setScore(blue, gold)
	folder:SetAttribute("ScoreBlue", blue)
	folder:SetAttribute("ScoreGold", gold)
	scoreLabel.Text = ("BLUE %d  -  %d GOLD"):format(blue, gold)
end

local function tell(player, text, kind)
	if player then PatMessage:FireClient(player, text, kind) end
end
local function tellAll(text, kind)
	PatMessage:FireAllClients(text, kind)
end

local function addPoints(e, n)
	if not e.Player then return end
	points[e.Player] = (points[e.Player] or 0) + n
	local stats = e.Player:FindFirstChild("leaderstats")
	local value = stats and stats:FindFirstChild("Dash Points")
	if value then value.Value = points[e.Player] end
end

-- tells LegendsServer about progress toward Legend Titles (if it's in the game)
local function legend(e, stat)
	local award = game:GetService("ServerStorage"):FindFirstChild("LegendsAward")
	if award and e and e.Player then award:Fire(e.Player, stat, 1) end
end

local function inBox(part, pos)
	local p = part.CFrame:PointToObjectSpace(pos)
	local h = part.Size / 2
	return math.abs(p.X) <= h.X and math.abs(p.Y) <= h.Y + 4 and math.abs(p.Z) <= h.Z
end

-- the closest point on a guard's line
local function clampToLine(info, pos)
	if info.Axis == "X" then
		return Vector3.new(info.Value, pos.Y, math.clamp(pos.Z, F.CENTER_Z - F.HALF_WIDTH, F.CENTER_Z + F.HALF_WIDTH))
	end
	return Vector3.new(math.clamp(pos.X, info.Min or F.FAR_X, info.Max or F.HOME_X), pos.Y, info.Value)
end

local function flatDistance(a, b)
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

local function alive(e)
	return e.Character and e.Character.Parent ~= nil and e.Root and e.Root.Parent ~= nil
		and e.Humanoid and e.Humanoid.Health > 0
end

local function setRole(e, role)
	e.Role = role
	if e.Player then
		e.Player:SetAttribute("PatRole", role)
		e.Player:SetAttribute("PatTeam", role and e.Team or nil)
		e.Player:SetAttribute("PatLine", (role == "Guard" and e.Line) and e.Line.Name or nil)
		e.Player:SetAttribute("PatGoal", role == "Runner" and (e.State == "Returning" and "Home" or "Far") or nil)
	end
end

local function lightLines(active)
	for _, p in ipairs(lineParts:GetChildren()) do
		local on = active and active[p.Name] or false
		p.Color = on and LINE_ON or LINE_WHITE
		p.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
	end
end

local function makeEntry(player)
	local c = player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if not (h and root and h.Health > 0) then return nil end
	return { Name = player.DisplayName, Player = player, Character = c, Humanoid = h, Root = root }
end

-- bot batchmates: they fill the teams so 1 to 5 players can always play.
-- They wear the PE uniform (from the Uniform Gallery) and have a name tag.
local BOT_SKINS = { Color3.fromRGB(224, 172, 128), Color3.fromRGB(198, 140, 100), Color3.fromRGB(240, 200, 160), Color3.fromRGB(160, 110, 80) }
local PE_LOOKS = { "PERaglan", "PEStripe" }
local catalogOk, Catalog = pcall(function()
	return require(ReplicatedStorage:WaitForChild("UniformGallery", 10):WaitForChild("OutfitCatalog", 10))
end)
local function lookTemplates(id)
	if not catalogOk or type(Catalog) ~= "table" then return nil end
	for _, list in pairs(Catalog) do
		if type(list) == "table" then
			local o = list[id]
			if type(o) == "table" and o.ShirtTemplate then return o end
			for _, v in pairs(list) do
				if type(v) == "table" and v.Id == id and v.ShirtTemplate then return v end
			end
		end
	end
	return nil
end
local botNamesUsed = 0
local function makeBot(i)
	local desc = Instance.new("HumanoidDescription")
	local skin = BOT_SKINS[(i - 1) % #BOT_SKINS + 1]
	desc.HeadColor, desc.TorsoColor, desc.LeftArmColor, desc.RightArmColor, desc.LeftLegColor, desc.RightLegColor = skin, skin, skin, skin, skin, skin
	local ok, model = pcall(function() return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15) end)
	if not ok or not model then return nil end
	botNamesUsed += 1
	local name = "Batchmate " .. Config.BOT_NAMES[(botNamesUsed - 1) % #Config.BOT_NAMES + 1]
	model.Name = name
	local look = lookTemplates(PE_LOOKS[(i - 1) % #PE_LOOKS + 1])
	if look then
		local shirt = Instance.new("Shirt")
		shirt.ShirtTemplate = "rbxassetid://" .. tostring(look.ShirtTemplate)
		shirt.Parent = model
		local pants = Instance.new("Pants")
		pants.PantsTemplate = "rbxassetid://" .. tostring(look.PantsTemplate)
		pants.Parent = model
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayName = name
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	end
	model:PivotTo(CFrame.new(-15 - i * 2, Y, -100))
	model.Parent = workspace
	local root = model:FindFirstChild("HumanoidRootPart")
	pcall(function() root:SetNetworkOwner(nil) end)
	return { Name = name, Bot = true, Character = model, Humanoid = hum, Root = root }
end

local function waitingPlayers()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local root = c and c:FindFirstChild("HumanoidRootPart")
		-- someone playing Locker Hide & Seek can't join at the same time
		if h and root and h.Health > 0 and p:GetAttribute("TagRole") == nil and inBox(joinArea, root.Position) then
			table.insert(list, p)
		end
	end
	return list
end

local function playersNeeded()
	if (Config.BOT_FILL_TO or 0) > 0 then return math.max(1, Config.MIN_PLAYERS) end
	return math.max(4, Config.MIN_PLAYERS)
end

-- send someone off the field to the side of the join pad
local function toSideline(e)
	if not e.Character or e.Character.Parent == nil then return end
	e.Root.Anchored = false
	local x = (math.random() < 0.5 and -1 or 1) * math.random(10, 20)
	local spot = Vector3.new(x, Y, -100 + math.random(-3, 3))
	e.Character:PivotTo(CFrame.lookAt(spot, Vector3.new(0, Y, F.CENTER_Z)))
	if e.Bot then e.Humanoid:MoveTo(spot) end   -- bots wait there for the next half
end

local function markOut(m, e, text, tagger)
	if e.Out then return end
	e.Out = true
	setRole(e, "Out")
	if tagger then
		addPoints(tagger, Config.POINTS_TAG)
		legend(tagger, "DashTags")
		tellAll(tagger.Name .. " tagged " .. e.Name .. "!", "alert")
	else
		tellAll(e.Name .. " " .. text, "info")
	end
	tell(e.Player, tagger and "TAGGED! You're out this half." or ("OUT: " .. text), "out")
	task.delay(1, function()
		if m.Active then toSideline(e) end
	end)
end

------------------------------------------------------------------------
-- Practice bots: guards slide along their line toward the nearest runner;
-- runners wait for a gap, then dash past each line.
------------------------------------------------------------------------
local function botGuard(m, e)
	-- bots react a little slowly, like a real player looking around
	if os.clock() < (e.NextThink or 0) then return end
	e.NextThink = os.clock() + 0.35 + math.random() * 0.45
	local best, bestD
	for _, r in ipairs(m.Runners) do
		if not r.Out and alive(r) then
			local d = flatDistance(r.Root.Position, e.Root.Position)
			if d < 14 and (not bestD or d < bestD) then best, bestD = r, d end   -- only chase runners nearby
		end
	end
	local aim = best and best.Root.Position or Vector3.new(0, Y, F.CENTER_Z)
	e.Humanoid:MoveTo(clampToLine(e.Line, aim))
end

local function botRunner(m, e)
	local pos = e.Root.Position
	local dir = (e.State == "Going") and -1 or 1          -- -1 = toward the FAR end
	local goalX = (e.State == "Going") and (F.FAR_X - 3) or (F.HOME_X + 3)
	local nextGuard, ahead = nil, math.huge
	for _, g in ipairs(m.Guards) do
		if g.Line.Axis == "X" and alive(g) then
			local a = (g.Line.Value - pos.X) * dir
			if a > 0 and a < ahead then nextGuard, ahead = g, a end
		end
	end
	-- run along one side of the field, away from the middle guard
	e.LaneZ = e.LaneZ or F.CENTER_Z + (math.random() < 0.5 and -1 or 1) * (F.HALF_WIDTH - 3)
	local safe = pos.X > F.HOME_X or pos.X < F.FAR_X
	if safe and math.abs(pos.Z - e.LaneZ) > 1.5 then
		-- line up in the side lane while still safe, before running in
		e.Humanoid:MoveTo(Vector3.new(pos.X, pos.Y, e.LaneZ))
		return
	end
	if nextGuard and ahead < 5 then
		local gz = nextGuard.Root.Position.Z
		if math.abs(gz - pos.Z) < 5 then
			-- too close: wait before the line and switch to the other side
			local side = (gz > F.CENTER_Z) and -1 or 1
			e.LaneZ = F.CENTER_Z + side * (F.HALF_WIDTH - 3)
			e.Humanoid:MoveTo(Vector3.new(pos.X - dir * 1.5, pos.Y, e.LaneZ))
			return
		end
	end
	e.Humanoid:MoveTo(Vector3.new(goalX, pos.Y, e.LaneZ))
end

------------------------------------------------------------------------
-- One half: one team runs, the other guards
------------------------------------------------------------------------
local function runHalf(m, half, runTeam, guardTeam)
	m.Runners, m.Guards = m.Teams[runTeam], m.Teams[guardTeam]
	folder:SetAttribute("Phase", "Ready")
	folder:SetAttribute("RunningTeam", runTeam)

	-- guards get lines, runners go HOME
	local active = {}
	for i, e in ipairs(m.Guards) do
		e.Out = false
		e.Line = Config.LINES[i]
		active[e.Line.Name] = true
	end
	lightLines(active)
	for i, e in ipairs(m.Guards) do
		if alive(e) then
			local spot = (e.Line.Axis == "X") and Vector3.new(e.Line.Value, Y, F.CENTER_Z) or Vector3.new(0, Y, e.Line.Value)
			e.Character:PivotTo(CFrame.lookAt(spot, spot + Vector3.new(1, 0, 0)))
			e.Root.Anchored = true
			e.Humanoid.WalkSpeed = e.Bot and (Config.GUARD_SPEED - 4) or Config.GUARD_SPEED   -- practice bots are a bit slower
			setRole(e, "Guard")
		end
	end
	local n = #m.Runners
	for i, e in ipairs(m.Runners) do
		e.Out, e.Line, e.State, e.LaneZ = false, nil, "Going", nil
		if alive(e) then
			local spot = Vector3.new(F.HOME_X + 3, Y, F.CENTER_Z + (i - (n + 1) / 2) * 4)
			e.Character:PivotTo(CFrame.lookAt(spot, spot - Vector3.new(1, 0, 0)))
			e.Root.Anchored = true
			e.Humanoid.WalkSpeed = Config.RUNNER_SPEED
			setRole(e, "Runner")
		end
	end
	tellAll(("Half %d: %s RUNS, %s GUARDS!"):format(half, runTeam:upper(), guardTeam:upper()), "info")
	for s = Config.READY_TIME, 1, -1 do
		setStatus(("Half %d: %s runs. Get ready... %d"):format(half, runTeam, s), Config.HALF_TIME)
		tellAll(tostring(s), "info")
		task.wait(1)
	end
	for _, e in ipairs(m.Entries) do
		if alive(e) and e.Role ~= "Out" then e.Root.Anchored = false end
	end
	folder:SetAttribute("Phase", "Play")
	tellAll("GO!", "good")

	local endsAt = os.clock() + Config.HALF_TIME
	local nextBot = 0
	while os.clock() < endsAt do
		local now = os.clock()
		local left = math.max(0, math.ceil(endsAt - now))
		setStatus(("Half %d: %s runs. Get past the lines and back HOME!"):format(half, runTeam), left)

		-- guards stay on their line
		local guardsLeft = 0
		for _, g in ipairs(m.Guards) do
			if alive(g) then
				guardsLeft += 1
				local pos = g.Root.Position
				local on = clampToLine(g.Line, pos)
				local off = flatDistance(pos, on)
				if (g.Bot and off > 0.3) or off > 4 then
					g.Character:PivotTo(CFrame.new(on.X, pos.Y, on.Z) * g.Root.CFrame.Rotation)
				end
				g.OnLine = flatDistance(g.Root.Position, on) <= Config.LINE_TOLERANCE
			end
		end

		-- runners: out of bounds, tags, reaching the far end, getting home
		local runnersLeft = 0
		for _, r in ipairs(m.Runners) do
			if not r.Out then
				if not alive(r) then
					markOut(m, r, "left the match")
				else
					local p = r.Root.Position
					local inField = p.X <= F.HOME_X and p.X >= F.FAR_X
					local dz = math.abs(p.Z - F.CENTER_Z)
					if (inField and dz > F.HALF_WIDTH + 0.5) or dz > F.HALF_WIDTH + 8 or p.X > F.HOME_X + 12 or p.X < F.FAR_X - 12 then
						markOut(m, r, "stepped outside the lines")
					elseif inField then
						for _, g in ipairs(m.Guards) do
							if g.OnLine and alive(g) and flatDistance(p, g.Root.Position) < Config.TAG_DISTANCE then
								markOut(m, r, nil, g)
								break
							end
						end
					end
					if not r.Out then
						runnersLeft += 1
						if r.State == "Going" and p.X < F.FAR_X then
							r.State = "Returning"
							setRole(r, "Runner")
							tell(r.Player, "You made it! Now run back HOME!", "good")
						elseif r.State == "Returning" and p.X > F.HOME_X then
							r.State = "Going"
							setRole(r, "Runner")
							m.Score[runTeam] += 1
							setScore(m.Score.Blue, m.Score.Gold)
							addPoints(r, Config.POINTS_TRIP)
							legend(r, "DashTrips")
							tellAll(r.Name .. " made it HOME! +1 for " .. runTeam:upper(), "win")
						end
					end
				end
			end
		end
		if runnersLeft == 0 then
			tellAll("Every " .. runTeam .. " runner is out!", "alert")
			break
		end
		if guardsLeft == 0 then
			tellAll("No guards left!", "info")
			break
		end

		if now >= nextBot then
			nextBot = now + 0.3
			for _, e in ipairs(m.Entries) do
				if e.Bot and alive(e) and not e.Out then
					if e.Role == "Guard" then botGuard(m, e) elseif e.Role == "Runner" then botRunner(m, e) end
				end
			end
		end
		task.wait(0.1)
	end
	folder:SetAttribute("Phase", "Break")
	lightLines(nil)
	for _, e in ipairs(m.Entries) do
		if alive(e) and e.Bot then e.Humanoid:MoveTo(e.Root.Position) end
	end
end

------------------------------------------------------------------------
-- A whole match: two halves, then the result
------------------------------------------------------------------------
local function runMatch(playerList)
	local m = { Entries = {}, Teams = { Blue = {}, Gold = {} }, Score = { Blue = 0, Gold = 0 }, Active = true }
	match = m
	for _, p in ipairs(playerList) do
		if #m.Entries >= Config.MAX_PLAYERS then break end
		local e = makeEntry(p)
		if e then table.insert(m.Entries, e) end
	end
	do
		-- bot batchmates fill the empty spots (and keep the teams even)
		local fillTo = math.min(Config.BOT_FILL_TO or 0, Config.MAX_PLAYERS)
		if #m.Entries > fillTo and #m.Entries % 2 == 1 and #m.Entries < Config.MAX_PLAYERS and fillTo > 0 then
			fillTo = #m.Entries + 1
		end
		local i = 0
		while #m.Entries < fillTo do
			i += 1
			local b = makeBot(i)
			if not b then break end
			table.insert(m.Entries, b)
		end
	end
	if #m.Entries < 2 then
		match = nil
		return
	end

	-- mix everyone up, then deal them into two teams
	for i = #m.Entries, 2, -1 do
		local j = math.random(i)
		m.Entries[i], m.Entries[j] = m.Entries[j], m.Entries[i]
	end
	for i, e in ipairs(m.Entries) do
		e.Team = TEAM_NAMES[(i - 1) % 2 + 1]
		table.insert(m.Teams[e.Team], e)
	end
	local first = TEAM_NAMES[math.random(2)]
	-- Studio test: folder attribute TestForceRole = "Runner" or "Guard" picks your role in half 1
	local forced = RunService:IsStudio() and folder:GetAttribute("TestForceRole") or nil
	if forced then
		for _, e in ipairs(m.Entries) do
			if e.Player then
				first = (forced == "Runner") and e.Team or (e.Team == "Blue" and "Gold" or "Blue")
				break
			end
		end
	end
	local second = (first == "Blue") and "Gold" or "Blue"
	setScore(0, 0)
	for _, e in ipairs(m.Entries) do
		if e.Player then tell(e.Player, "You are on team " .. e.Team:upper() .. "!", e.Team == "Blue" and "blue" or "gold") end
	end
	task.wait(1.5)

	runHalf(m, 1, first, second)
	setStatus(("Half time! BLUE %d - %d GOLD. Teams switch..."):format(m.Score.Blue, m.Score.Gold), -1)
	task.wait(3)
	runHalf(m, 2, second, first)

	-- result
	local winner = (m.Score.Blue > m.Score.Gold) and "Blue" or (m.Score.Gold > m.Score.Blue) and "Gold" or nil
	if winner then
		tellAll(("%s WINS %d - %d!"):format(winner:upper(), m.Score[winner], m.Score[winner == "Blue" and "Gold" or "Blue"]), "win")
		for _, e in ipairs(m.Teams[winner]) do addPoints(e, Config.POINTS_WIN) legend(e, "DashWins") end
	else
		tellAll(("It's a tie, %d - %d!"):format(m.Score.Blue, m.Score.Gold), "win")
	end
	for _, e in ipairs(m.Entries) do legend(e, "DashRounds") end   -- played a whole round (a pageant daily task)
	setStatus(winner and (winner .. " wins! Next match soon...") or "Tie game! Next match soon...", -1)
	task.wait(3)

	m.Active = false
	folder:SetAttribute("Phase", nil)
	folder:SetAttribute("RunningTeam", nil)
	for _, e in ipairs(m.Entries) do
		if e.Bot then
			if e.Character then e.Character:Destroy() end
		else
			if e.Humanoid then e.Humanoid.WalkSpeed = 16 end
			e.Line, e.State = nil, nil
			setRole(e, nil)
			if alive(e) then toSideline(e) end
		end
	end
	match = nil
end

------------------------------------------------------------------------
-- Main loop: wait -> countdown 5..1 -> match -> short break -> repeat
------------------------------------------------------------------------
local function gameLoop()
	while true do
		local waiting = waitingPlayers()
		local need = playersNeeded()
		if #waiting >= need then
			local cancelled = false
			-- give friends a moment to join before bot batchmates fill the teams
			if #waiting < (Config.BOT_FILL_TO or 0) and (Config.SOLO_WAIT or 0) > 0 then
				for s = Config.SOLO_WAIT, 1, -1 do
					waiting = waitingPlayers()
					if #waiting < playersNeeded() then cancelled = true break end
					if #waiting >= (Config.BOT_FILL_TO or 0) then break end
					setStatus(("Waiting for batchmates (%d)... bots fill the teams in %d"):format(#waiting, s), s)
					task.wait(1)
				end
			end
			for s = Config.COUNTDOWN, 1, -1 do
				if cancelled then break end
				waiting = waitingPlayers()
				if #waiting < playersNeeded() then cancelled = true break end
				setStatus("Patintero Dash starts in " .. s .. "...  Stay on the pad!", s)
				for _, p in ipairs(waiting) do tell(p, tostring(s), "info") end
				task.wait(1)
			end
			if not cancelled then
				local ok, err = pcall(runMatch, waitingPlayers())
				if not ok then
					warn("[Patintero] Match error:", err)
					if match then
						match.Active = false
						for _, e in ipairs(match.Entries) do
							if e.Bot and e.Character then e.Character:Destroy() end
							if e.Player then
								if e.Humanoid then e.Humanoid.WalkSpeed = 16 end
								if e.Root then e.Root.Anchored = false end
								setRole(e, nil)
							end
						end
					end
					match = nil
					lightLines(nil)
					folder:SetAttribute("Phase", nil)
				end
				for s = Config.INTERMISSION, 1, -1 do
					setStatus("Next Patintero match soon...", s)
					task.wait(1)
				end
			end
		else
			setStatus(("Patintero Dash: stand on the pad to join (%d/%d)"):format(#waiting, need))
			task.wait(1)
		end
	end
end

local function addStats(player)
	local stats = player:FindFirstChild("leaderstats") or Instance.new("Folder")
	stats.Name = "leaderstats"
	stats.Parent = player
	if not stats:FindFirstChild("Dash Points") then
		local value = Instance.new("IntValue")
		value.Name = "Dash Points"
		value.Parent = stats
	end
end
Players.PlayerAdded:Connect(addStats)
for _, p in ipairs(Players:GetPlayers()) do addStats(p) end
Players.PlayerRemoving:Connect(function(player)
	points[player] = nil
end)

lightLines(nil)
setScore(0, 0)
task.spawn(gameLoop)
