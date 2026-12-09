--[[
  CleanersDutyServer  (Script in ServerScriptService)
  CLEANERS' DUTY: a team chore game in Room 103 of the back school building
  (the room pieces are built by ServerStorage > MapTools > CleanersRoom).

  HOW IT PLAYS
    1. Press E at the "Cleaners of the Day" board by the door to start.
       Everyone in the room gets a walis tingting.
    2. Before the timer runs out, the class cleans together:
         - SWEEP the paper, wrappers, leaves and dust on the floor
         - WIPE the dirty jalousie windows
         - FIX the messy and fallen arm chairs
    3. Ma'am Rosa, the class adviser, walks in to check the room.
         all clean       = 3 stars, "Ang linis!"
         80% or more     = 2 stars, she lets it pass
         less than that  = 1 star, "Ang dumi pa!" (try again)
    Passing gives everyone who helped "CleanDuties" (title Cleaner of the
    Year, and it counts as a daily task for Muse & Escort voting).

  Talks to screens through ReplicatedStorage > Cleaners
  (folder attributes for the timer and counts, CleanersEvent for messages).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")

local room = workspace:WaitForChild("School"):WaitForChild("Campus"):WaitForChild("BackBuilding")
	:WaitForChild("Interiors"):WaitForChild("Classrooms"):WaitForChild("Room 103", 30)
local duty = room and room:WaitForChild("CleanersDuty", 30)
if not duty then
	warn("[Cleaners] Room 103 > CleanersDuty not found: run MapTools.CleanersRoom first")
	return
end

local DURATION = 120        -- seconds to clean
local GET_READY = 4         -- seconds before the timer starts
local COOLDOWN = 10         -- seconds after Ma'am leaves before a new round
local DIRT_COUNT = 10
local CHAIR_COUNT = 8
local SMUDGES_PER_WINDOW = 5
local PASS = 0.8            -- part of the chores that must be done to pass
local FLOOR_Y = 1.8

------------------------------------------------------------------------ remotes and state
local folder = ReplicatedStorage:FindFirstChild("Cleaners") or Instance.new("Folder")
folder.Name = "Cleaners"
folder.Parent = ReplicatedStorage
local Event = folder:FindFirstChild("CleanersEvent") or Instance.new("RemoteEvent")
Event.Name = "CleanersEvent"
Event.Parent = folder

local function set(k, v) folder:SetAttribute(k, v) end
set("Phase", "Idle")
set("EndsAt", 0)
for _, k in ipairs({ "Swept", "SweepGoal", "Wiped", "WipeGoal", "Fixed", "FixGoal" }) do set(k, 0) end

local award = ServerStorage:WaitForChild("LegendsAward", 30)

local zone = duty:WaitForChild("CleanersZone")
local board = duty:WaitForChild("CleanersBoard")
local runtime = Instance.new("Folder")
runtime.Name = "Runtime"
runtime.Parent = duty

local helpers = {}   -- [player] = chores done this round
local chairs = {}    -- { model, home, seat }
local prompts = {}
local choreDone = {}  -- [prompt] = function(player) that does that chore
local choreWork = {}  -- [prompt] = function(player) that starts the cleaning move (for tests)

local function inZone(pos)
	local rel = zone.CFrame:PointToObjectSpace(pos)
	local h = zone.Size / 2
	return math.abs(rel.X) <= h.X and math.abs(rel.Y) <= h.Y and math.abs(rel.Z) <= h.Z
end

local function playersInRoom()
	local list = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		local hrp = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
		if hrp and inZone(hrp.Position) then table.insert(list, pl) end
	end
	return list
end

local function new(class, props, parent)
	local i = Instance.new(class)
	for k, v in pairs(props) do i[k] = v end
	if parent then i.Parent = parent end
	return i
end

local function P(parent, props)
	props.Anchored = props.Anchored ~= false
	props.CanCollide = props.CanCollide == true
	props.CanTouch = false
	props.CastShadow = false
	props.TopSurface = Enum.SurfaceType.Smooth
	props.BottomSurface = Enum.SurfaceType.Smooth
	if not props.Material then props.Material = Enum.Material.SmoothPlastic end
	return new("Part", props, parent)
end

local function tell(players, kind, ...)
	for _, pl in ipairs(players) do Event:FireClient(pl, kind, ...) end
end

------------------------------------------------------------------------ the walis tingting you hold
local GRIP = CFrame.new(0, -0.2, 0) * CFrame.Angles(math.rad(-70), 0, 0)
local swinging = {}

local function makeWalisTool()
	local tool = new("Tool", { Name = "Walis Tingting", CanBeDropped = false, RequiresHandle = true, Grip = GRIP,
		ToolTip = "Sweep the floor! Hold E on the dirt." })
	local handle = new("Part", { Name = "Handle", Size = Vector3.new(0.3, 0.6, 0.3), Transparency = 1, CanCollide = false,
		Massless = true }, tool)
	local stick = Color3.fromRGB(196, 170, 112)
	local n = 14
	for i = 1, n do
		local a = (i / n) * math.pi * 2
		local r = 0.12 + (i % 3) * 0.07
		local tipLocal = Vector3.new(math.cos(a) * r * 2.2, -3.1, math.sin(a) * r * 0.8)
		local topLocal = Vector3.new(math.cos(a) * 0.03, 1.0, math.sin(a) * 0.03)
		local len = (topLocal - tipLocal).Magnitude
		local cf = CFrame.lookAt((tipLocal + topLocal) / 2, topLocal) * CFrame.Angles(0, math.rad(90), 0)
		local p = new("Part", { Name = "Stick", Shape = Enum.PartType.Cylinder, Size = Vector3.new(len, 0.05, 0.05),
			Color = stick:Lerp(Color3.fromRGB(150, 120, 70), (i % 4) / 6), Material = Enum.Material.Wood,
			CanCollide = false, CanQuery = false, CanTouch = false, Massless = true, CastShadow = false,
			CFrame = handle.CFrame * cf }, tool)
		new("WeldConstraint", { Part0 = handle, Part1 = p }, p)
	end
	local tie = new("Part", { Name = "Tie", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 0.26, 0.26),
		Color = Color3.fromRGB(200, 40, 50), CanCollide = false, CanQuery = false, Massless = true,
		CFrame = handle.CFrame * CFrame.new(0, -0.2, 0) * CFrame.Angles(0, 0, math.rad(90)) }, tool)
	new("WeldConstraint", { Part0 = handle, Part1 = tie }, tie)
	return tool
end

local function walisOf(player)
	local char = player.Character
	return (char and char:FindFirstChild("Walis Tingting")) or player.Backpack:FindFirstChild("Walis Tingting")
end

local function giveWalis(player, equip)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local tool = walisOf(player)
	if not tool then
		tool = makeWalisTool()
		tool.Parent = player.Backpack
	end
	if equip and tool.Parent ~= char then hum:EquipTool(tool) end
	return tool
end

local function takeWalis(player)
	for _, place in ipairs({ player.Character, player:FindFirstChild("Backpack") }) do
		local t = place and place:FindFirstChild("Walis Tingting")
		if t then t:Destroy() end
	end
end

------------------------------------------------------------------------ cleaning moves
-- While a player holds E on a chore, their right arm does the work (IKControl,
-- Roblox's built-in arm reaching, made here so everyone sees it):
--   sweep = broom down, hand swishing left and right low in front
--   wipe  = a basahan (rag) in hand, wiping circles on the window
--   chair = the right hand pushing the chair back in place
-- The target the hand follows is an attachment on the player's root part.

local function makeRag(hand)
	local rag = new("Part", { Name = "Basahan", Size = Vector3.new(0.75, 0.1, 0.6), Color = Color3.fromRGB(235, 200, 80),
		Material = Enum.Material.Fabric, CanCollide = false, CanQuery = false, CanTouch = false, Massless = true, CastShadow = false,
		CFrame = hand.CFrame * CFrame.new(0, -hand.Size.Y / 2 - 0.05, 0) })
	-- the red checks of a classic Filipino basahan
	for i = -1, 1, 2 do
		local stripe = new("Part", { Name = "Stripe", Size = Vector3.new(0.77, 0.11, 0.1), Color = Color3.fromRGB(200, 50, 50),
			Material = Enum.Material.Fabric, CanCollide = false, CanQuery = false, CanTouch = false, Massless = true, CastShadow = false,
			CFrame = rag.CFrame * CFrame.new(0, 0, i * 0.15) }, rag)
		new("WeldConstraint", { Part0 = rag, Part1 = stripe }, stripe)
	end
	new("WeldConstraint", { Part0 = hand, Part1 = rag }, rag)
	rag.Parent = hand
	return rag
end

local function stopWork(player)
	local w = swinging[player]
	swinging[player] = nil
	if not w then return end
	if w.ik and w.ik.Parent then
		local ik = w.ik
		TweenService:Create(ik, TweenInfo.new(0.2), { Weight = 0 }):Play()
		task.delay(0.25, function() ik:Destroy() end)
	end
	if w.target then w.target:Destroy() end
	if w.rag then w.rag:Destroy() end
	if w.tool and w.tool.Parent then w.tool.Grip = GRIP end
end

local function startWork(player, kind, focus)
	stopWork(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and hrp) then return end
	local w = { kind = kind }
	swinging[player] = w

	-- turn to face the chore
	local look = Vector3.new(focus.X, hrp.Position.Y, focus.Z)
	if (look - hrp.Position).Magnitude > 0.5 then
		hrp.CFrame = CFrame.lookAt(hrp.Position, look)
	end

	if kind == "sweep" then
		w.tool = giveWalis(player, true)
	else
		hum:UnequipTools()
	end

	local upper = char:FindFirstChild("RightUpperArm") or char:FindFirstChild("Right Arm")
	local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	if not (upper and hand) then return end
	if kind == "wipe" then w.rag = makeRag(hand) end

	w.target = new("Attachment", { Name = "CleanTarget" }, hrp)
	w.ik = new("IKControl", { Name = "CleanIK", Type = Enum.IKControlType.Position, ChainRoot = upper, EndEffector = hand,
		Target = w.target, Weight = 0, SmoothTime = 0.06, Priority = 6 }, hum)
	TweenService:Create(w.ik, TweenInfo.new(0.2), { Weight = 1 }):Play()

	-- how far the arm can reach (scaled for small and big avatars)
	local reach = (upper.Size.Y + hand.Size.Y) * 1.9
	task.spawn(function()
		local t0 = os.clock()
		while swinging[player] == w and hrp.Parent do
			local t = os.clock() - t0
			local shoulder = hrp.CFrame:PointToObjectSpace(upper.Position)
			local p
			if kind == "sweep" then
				-- low and in front, swishing left and right
				p = Vector3.new(shoulder.X + math.sin(t * 8) * reach * 0.45, -reach * 0.55, -reach * 0.75)
				if w.tool and w.tool.Parent then
					w.tool.Grip = GRIP * CFrame.Angles(0, 0, math.rad(math.sin(t * 8) * 18))
				end
			elseif kind == "wipe" then
				-- reach toward the glass, then small circles
				local aim = hrp.CFrame:PointToObjectSpace(Vector3.new(focus.X, math.clamp(focus.Y, hrp.Position.Y - 1, hrp.Position.Y + reach), focus.Z))
				local dir = aim - shoulder
				local base = shoulder + dir.Unit * math.min(dir.Magnitude, reach * 0.95)
				p = base + Vector3.new(math.cos(t * 9) * reach * 0.22, math.sin(t * 9) * reach * 0.22, 0)
			else
				-- push the chair back: reach down to it, push, push
				local aim = hrp.CFrame:PointToObjectSpace(focus)
				local dir = aim - shoulder
				local base = shoulder + dir.Unit * math.min(dir.Magnitude, reach * 0.9)
				p = base + Vector3.new(0, 0, (math.sin(t * 12) * 0.5 + 0.5) * reach * 0.2)
			end
			w.target.Position = p
			task.wait(1 / 30)
		end
	end)
end


------------------------------------------------------------------------ prompts
-- kind = "sweep" / "wipe" / "chair"; focus() = the point the hand works on
local function addPrompt(part, action, object, hold, onDone, kind, focus)
	local pr = new("ProximityPrompt", { Name = "CleanPrompt", ActionText = action, ObjectText = object, HoldDuration = hold,
		MaxActivationDistance = 6, RequiresLineOfSight = false, Style = Enum.ProximityPromptStyle.Default }, part)
	pr.PromptButtonHoldBegan:Connect(function(pl)
		if folder:GetAttribute("Phase") == "Cleaning" then startWork(pl, kind, focus()) end
	end)
	pr.PromptButtonHoldEnded:Connect(function(pl) stopWork(pl) end)
	local function finish(pl)
		if folder:GetAttribute("Phase") ~= "Cleaning" then return false end
		if pr.Parent == nil or pr:GetAttribute("Done") then return false end
		pr:SetAttribute("Done", true)
		pr.Enabled = false
		helpers[pl] = (helpers[pl] or 0) + 1
		onDone(pl)
		return true
	end
	pr.Triggered:Connect(function(pl)
		stopWork(pl)
		finish(pl)
	end)
	table.insert(prompts, pr)
	choreDone[pr] = finish
	pr:SetAttribute("Kind", kind)
	choreWork[pr] = function(pl) startWork(pl, kind, focus()) end
	return pr
end

local function bump(stat, by)
	set(stat, (folder:GetAttribute(stat) or 0) + (by or 1))
end

local function puff(pos, color)
	local a = P(runtime, { Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(pos), Transparency = 1 })
	local e = new("ParticleEmitter", { Rate = 0, Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(2, 4),
		SpreadAngle = Vector2.new(70, 70), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1.2) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }),
		Color = ColorSequence.new(color or Color3.fromRGB(200, 190, 170)), Acceleration = Vector3.new(0, 2, 0) }, a)
	e:Emit(14)
	game:GetService("Debris"):AddItem(a, 2)
end

local function sparkleAt(pos)
	local a = P(runtime, { Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(pos), Transparency = 1 })
	local e = new("ParticleEmitter", { Rate = 0, Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(0.25), LightEmission = 1,
		Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(Color3.fromRGB(200, 240, 255)) }, a)
	e:Emit(12)
	game:GetService("Debris"):AddItem(a, 2)
end

------------------------------------------------------------------------ 1. dirt on the floor
local DIRT_KINDS = {
	function(m, at) -- crumpled papers
		for i = 1, 3 do
			P(m, { Name = "Paper", Shape = Enum.PartType.Ball, Size = Vector3.new(0.45, 0.4, 0.45), Color = Color3.fromRGB(245, 245, 235),
				Material = Enum.Material.Fabric, CFrame = at * CFrame.new(math.random(-6, 6) / 10, 0.2, math.random(-6, 6) / 10) })
		end
	end,
	function(m, at) -- candy and chichirya wrappers
		local colors = { Color3.fromRGB(230, 60, 60), Color3.fromRGB(250, 200, 40), Color3.fromRGB(60, 160, 230), Color3.fromRGB(240, 120, 30) }
		for i = 1, 4 do
			P(m, { Name = "Wrapper", Size = Vector3.new(0.5, 0.04, 0.3), Color = colors[i], Material = Enum.Material.Foil,
				CFrame = at * CFrame.new(math.random(-7, 7) / 10, 0.03, math.random(-7, 7) / 10) * CFrame.Angles(0, math.random() * 3, 0) })
		end
	end,
	function(m, at) -- dry leaves blown in through the windows
		for i = 1, 5 do
			P(m, { Name = "Leaf", Size = Vector3.new(0.5, 0.03, 0.28), Color = Color3.fromRGB(150 + math.random(0, 60), 100 + math.random(0, 40), 40),
				Material = Enum.Material.Fabric, CFrame = at * CFrame.new(math.random(-8, 8) / 10, 0.02 + i * 0.01, math.random(-8, 8) / 10) * CFrame.Angles(0, math.random() * 3, 0) })
		end
	end,
	function(m, at) -- dust and pencil shavings
		P(m, { Name = "Dust", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.04, 1.6, 1.6), Color = Color3.fromRGB(120, 105, 90),
			Transparency = 0.35, CFrame = at * CFrame.new(0, 0.02, 0) * CFrame.Angles(0, 0, math.rad(90)) })
		for i = 1, 4 do
			P(m, { Name = "Shaving", Size = Vector3.new(0.2, 0.04, 0.12), Color = Color3.fromRGB(220, 170, 110),
				CFrame = at * CFrame.new(math.random(-5, 5) / 10, 0.05, math.random(-5, 5) / 10) * CFrame.Angles(0, math.random() * 3, 0) })
		end
	end,
}

local AISLES_X = { 16, 19.5, 23.5, 27.1, 30.7, 34.3, 37.9 }

local function spawnDirt()
	local used = {}
	local made = 0
	local tries = 0
	while made < DIRT_COUNT and tries < 200 do
		tries += 1
		local pos = Vector3.new(AISLES_X[math.random(#AISLES_X)], FLOOR_Y, math.random(-2030, -1905) / 10)
		local ok = true
		for _, u in ipairs(used) do
			if (u - pos).Magnitude < 2.6 then ok = false break end
		end
		if ok then
			table.insert(used, pos)
			made += 1
			local m = new("Model", { Name = "Dirt" })
			local at = CFrame.new(pos) * CFrame.Angles(0, math.random() * 6, 0)
			DIRT_KINDS[(made % #DIRT_KINDS) + 1](m, at)
			local spot = P(m, { Name = "DirtSpot", Size = Vector3.new(1.6, 0.3, 1.6), CFrame = at * CFrame.new(0, 0.3, 0), Transparency = 1 })
			m.Parent = runtime
			addPrompt(spot, "Sweep", "Dirt", 1.5, function(pl)
				puff(spot.Position)
				local from = pl.Character and pl.Character:GetPivot().Position or spot.Position + Vector3.new(0, 0, 1)
				for _, p in ipairs(m:GetChildren()) do
					if p:IsA("BasePart") then
						TweenService:Create(p, TweenInfo.new(0.5), { Transparency = 1, Size = p.Size * 0.3,
							CFrame = p.CFrame + ((p.Position - from) * Vector3.new(1, 0, 1)).Unit * 1.5 }):Play()
					end
				end
				game:GetService("Debris"):AddItem(m, 0.6)
				bump("Swept")
			end, "sweep", function() return spot.Position end)
		end
	end
	set("SweepGoal", made)
end

------------------------------------------------------------------------ 2. dirty jalousie windows
local function smudgeWindows()
	local goal = 0
	for _, w in ipairs(duty.Windows:GetChildren()) do
		local slats = {}
		for _, s in ipairs(w:GetChildren()) do
			if s.Name == "Slat" then table.insert(slats, s) end
		end
		local spot = w:FindFirstChild("WipeSpot")
		if #slats > 0 and spot then
			goal += 1
			local inward = spot.Position - w.Rail.Position
			local dir = Vector3.new(0, 0, inward.Z > 0 and 1 or -1)
			local marks = {}
			for i = 1, SMUDGES_PER_WINDOW do
				-- a brown smudge lying on the room side of a random slat
				local s = slats[math.random(#slats)]
				local side = s.CFrame:VectorToObjectSpace(dir).Z > 0 and 1 or -1
				local mark = P(runtime, { Name = "Smudge", Size = Vector3.new(math.random(5, 11) / 10, 0.45, 0.02),
					Color = Color3.fromRGB(110, 95, 70), Transparency = 0.25,
					CFrame = s.CFrame * CFrame.new(math.random(-18, 18) / 10, 0, side * 0.05) })
				table.insert(marks, mark)
			end
			-- the middle of the glass (the wipe spot stands 1.2 studs into the room)
			local glass = spot.Position - dir * 1.2 + Vector3.new(0, 0.5, 0)
			addPrompt(spot, "Wipe window", "Jalousie", 2, function()
				for _, mk in ipairs(marks) do
					TweenService:Create(mk, TweenInfo.new(0.6), { Transparency = 1 }):Play()
					game:GetService("Debris"):AddItem(mk, 0.7)
				end
				sparkleAt(spot.Position + Vector3.new(0, 1, 0))
				bump("Wiped")
			end, "wipe", function() return glass end)
		end
	end
	set("WipeGoal", goal)
end

------------------------------------------------------------------------ 3. messy chairs
local function findChairs()
	chairs = {}
	for _, m in ipairs(room:GetDescendants()) do
		if m:IsA("Model") and m.Name == "ArmChair" then
			table.insert(chairs, { model = m, home = m:GetPivot(), seat = m:FindFirstChildWhichIsA("Seat", true) })
		end
	end
end
findChairs()

local function moveChair(c, target, seconds)
	if seconds and seconds > 0 then
		local v = new("CFrameValue", { Value = c.model:GetPivot() })
		v.Changed:Connect(function(cf) c.model:PivotTo(cf) end)
		local t = TweenService:Create(v, TweenInfo.new(seconds, Enum.EasingStyle.Quad), { Value = target })
		t.Completed:Connect(function() v:Destroy() end)
		t:Play()
	else
		c.model:PivotTo(target)
	end
end

local messy = {}
local function messUpChairs()
	messy = {}
	local pool = table.clone(chairs)
	for i = 1, math.min(CHAIR_COUNT, #pool) do
		local c = table.remove(pool, math.random(#pool))
		table.insert(messy, c)
		if c.seat then
			if c.seat.Occupant then c.seat.Occupant.Sit = false end
			c.seat.Disabled = true
		end
		local tipped = (i % 4 == 0)
		local off = CFrame.new(math.random(-8, 8) / 10, 0, math.random(-8, 8) / 10)
		if tipped then
			-- knocked over on its side
			moveChair(c, c.home * off * CFrame.new(0, -0.95, 0) * CFrame.Angles(0, math.rad(math.random(-30, 30)), math.rad(85)))
		else
			moveChair(c, c.home * off * CFrame.Angles(0, math.rad((math.random() < 0.5 and -1 or 1) * math.random(25, 70)), 0))
		end
		local target = c.seat or c.model:FindFirstChildWhichIsA("BasePart")
		addPrompt(target, "Fix chair", "Arm chair", 1, function()
			moveChair(c, c.home, 0.4)
			task.delay(0.45, function() if c.seat then c.seat.Disabled = false end end)
			bump("Fixed")
		end, "chair", function() return target.Position end)
	end
	set("FixGoal", #messy)
end

local function resetRoom()
	for _, pr in ipairs(prompts) do
		if pr.Parent then pr:Destroy() end
	end
	prompts = {}
	choreDone = {}
	choreWork = {}
	for _, c in ipairs(chairs) do
		moveChair(c, c.home)
		if c.seat then c.seat.Disabled = false end
	end
	messy = {}
	runtime:ClearAllChildren()
	for _, k in ipairs({ "Swept", "SweepGoal", "Wiped", "WipeGoal", "Fixed", "FixGoal" }) do set(k, 0) end
end

------------------------------------------------------------------------ Ma'am Rosa, the class adviser
local maam, maamRoot, bubble, walkTrack, idleTrack
local function weld(a, b) new("WeldConstraint", { Part0 = a, Part1 = b }, b) end
local function deco(model, name, size, cf, color, shape)
	local p = new("Part", { Name = name, Size = size, CFrame = cf, Color = color, Material = Enum.Material.SmoothPlastic,
		Anchored = false, CanCollide = false, CanQuery = false, CanTouch = false, Massless = true, CastShadow = false }, model)
	if shape then p.Shape = shape end
	return p
end

local function makeMaam()
	if maam then return maam end
	local desc = Instance.new("HumanoidDescription")
	local skin = Color3.fromRGB(205, 160, 120)
	desc.HeadColor, desc.LeftArmColor, desc.RightArmColor = skin, skin, skin
	desc.TorsoColor = Color3.fromRGB(150, 40, 60)          -- maroon blouse
	desc.LeftLegColor = Color3.fromRGB(40, 40, 50)
	desc.RightLegColor = Color3.fromRGB(40, 40, 50)
	local ok, model = pcall(function() return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15) end)
	if not ok or not model then
		warn("[Cleaners] could not make Ma'am Rosa: " .. tostring(model))
		return nil
	end
	model.Name = "Ma'am Rosa"
	local hum = model:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.BreakJointsOnDeath = false
	hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then d.CanCollide = false d.CanTouch = false end
	end
	maamRoot = model:FindFirstChild("HumanoidRootPart")
	maamRoot.Anchored = true
	CollectionService:AddTag(maamRoot, "DoorOpener")
	model:PivotTo(CFrame.new(0, -200, 0))
	model.Parent = workspace
	task.wait()

	local head = model:FindFirstChild("Head")
	if head then
		local hcf, hs = head.CFrame, head.Size
		local hair = Color3.fromRGB(30, 22, 18)
		weld(head, deco(model, "Hair", Vector3.new(hs.X * 1.14, hs.Y * 0.6, hs.Z * 1.14), hcf * CFrame.new(0, hs.Y * 0.4, hs.Z * 0.05), hair, Enum.PartType.Ball))
		weld(head, deco(model, "HairBack", Vector3.new(hs.X * 1.05, hs.Y * 1.1, hs.Z * 0.5), hcf * CFrame.new(0, -hs.Y * 0.1, hs.Z * 0.42), hair))
		for _, x in ipairs({ -1, 1 }) do
			local lens = deco(model, "Glasses", Vector3.new(hs.X * 0.3, hs.Y * 0.2, 0.05), hcf * CFrame.new(x * hs.X * 0.2, hs.Y * 0.08, -hs.Z / 2 - 0.03), Color3.fromRGB(120, 30, 40))
			lens.Transparency = 0.35
			weld(head, lens)
		end
	end
	local upper = model:FindFirstChild("UpperTorso")
	if upper then
		weld(upper, deco(model, "IDCard", Vector3.new(0.45, 0.6, 0.05), upper.CFrame * CFrame.new(0.25, -0.2, -upper.Size.Z / 2 - 0.05), Color3.new(1, 1, 1)))
	end
	local hand = model:FindFirstChild("LeftHand")
	if hand then
		weld(hand, deco(model, "ClassRecord", Vector3.new(0.12, 1.1, 0.85), hand.CFrame * CFrame.new(0.1, -0.2, -0.3), Color3.fromRGB(40, 90, 160)))
	end

	local bb = new("BillboardGui", { Name = "NPCTag", Size = UDim2.fromScale(8, 2.6), StudsOffset = Vector3.new(0, 2.8, 0), MaxDistance = 70 }, head)
	new("TextLabel", { Size = UDim2.fromScale(1, 0.3), Position = UDim2.fromScale(0, 0.7), BackgroundTransparency = 1, TextScaled = true,
		Font = Enum.Font.FredokaOne, TextColor3 = Color3.fromRGB(255, 190, 200), TextStrokeTransparency = 0.4, Text = "Ma'am Rosa (Class Adviser)" }, bb)
	bubble = new("TextLabel", { Name = "Bubble", Size = UDim2.fromScale(1, 0.62), BackgroundColor3 = Color3.new(1, 1, 1),
		TextColor3 = Color3.fromRGB(40, 40, 40), TextScaled = true, Font = Enum.Font.FredokaOne, Visible = false }, bb)
	new("UICorner", { CornerRadius = UDim.new(0.3, 0) }, bubble)
	new("UIPadding", { PaddingLeft = UDim.new(0.05, 0), PaddingRight = UDim.new(0.05, 0), PaddingTop = UDim.new(0.08, 0), PaddingBottom = UDim.new(0.08, 0) }, bubble)

	local animator = hum:FindFirstChildOfClass("Animator") or new("Animator", {}, hum)
	local function load(id)
		local a = new("Animation", { AnimationId = "rbxassetid://" .. id })
		local okA, t = pcall(function() return animator:LoadAnimation(a) end)
		return okA and t or nil
	end
	walkTrack = load(507777826)
	idleTrack = load(507766388)
	if idleTrack then idleTrack.Looped = true end
	if walkTrack then walkTrack.Looped = true end
	maam = model
	return model
end

local function say(line, seconds)
	if not bubble then return end
	bubble.Text = line
	bubble.Visible = true
	local token = (bubble:GetAttribute("Token") or 0) + 1
	bubble:SetAttribute("Token", token)
	task.delay(seconds or 4, function()
		if bubble and bubble:GetAttribute("Token") == token then bubble.Visible = false end
	end)
end

local function standAt(pos)
	local hum = maam:FindFirstChildOfClass("Humanoid")
	return Vector3.new(pos.X, pos.Y + hum.HipHeight + maamRoot.Size.Y / 2, pos.Z)
end

local function walkTo(pos)
	local target = standAt(pos)
	local from = maamRoot.Position
	local look = Vector3.new(target.X, from.Y, target.Z)
	if (look - from).Magnitude < 0.1 then return end
	local seconds = (target - from).Magnitude / 7
	if walkTrack then walkTrack:Play(0.2) end
	local tw = TweenService:Create(maamRoot, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { CFrame = CFrame.lookAt(target, target + (look - from).Unit) })
	maamRoot.CFrame = CFrame.lookAt(from, look)
	tw:Play()
	tw.Completed:Wait()
	if walkTrack then walkTrack:Stop(0.2) end
end

local function turnTo(dir, seconds)
	local p = maamRoot.Position
	TweenService:Create(maamRoot, TweenInfo.new(seconds or 0.5), { CFrame = CFrame.lookAt(p, p + dir) }):Play()
	task.wait(seconds or 0.5)
end

------------------------------------------------------------------------ the board by the door
local boardTitle, boardStatus, boardList
do
	local g = new("SurfaceGui", { Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 70,
		LightInfluence = 0.2 }, board)
	local pad = new("UIPadding", { PaddingLeft = UDim.new(0.06, 0), PaddingRight = UDim.new(0.06, 0), PaddingTop = UDim.new(0.04, 0) }, g)
	boardTitle = new("TextLabel", { Size = UDim2.fromScale(1, 0.18), BackgroundTransparency = 1, TextScaled = true, Font = Enum.Font.FredokaOne,
		TextColor3 = Color3.fromRGB(255, 230, 140), Text = "🧹 CLEANERS OF THE DAY" }, g)
	boardStatus = new("TextLabel", { Position = UDim2.fromScale(0, 0.2), Size = UDim2.fromScale(1, 0.2), BackgroundTransparency = 1, TextScaled = true,
		Font = Enum.Font.FredokaOne, TextColor3 = Color3.new(1, 1, 1), Text = "" }, g)
	boardList = new("TextLabel", { Position = UDim2.fromScale(0, 0.43), Size = UDim2.fromScale(1, 0.55), BackgroundTransparency = 1, TextScaled = true,
		Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(230, 240, 230), TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top, Text = "" }, g)
end

local startPrompt = new("ProximityPrompt", { Name = "StartPrompt", ActionText = "Start Cleaners' Duty", ObjectText = "Cleaners of the Day",
	HoldDuration = 0.3, MaxActivationDistance = 8, RequiresLineOfSight = false }, board)

local function chores()
	local done = folder:GetAttribute("Swept") + folder:GetAttribute("Wiped") + folder:GetAttribute("Fixed")
	local total = folder:GetAttribute("SweepGoal") + folder:GetAttribute("WipeGoal") + folder:GetAttribute("FixGoal")
	return done, total
end

local function drawBoard()
	local phase = folder:GetAttribute("Phase")
	local left = math.max(0, math.ceil(folder:GetAttribute("EndsAt") - workspace:GetServerTimeNow()))
	if phase == "Idle" then
		boardStatus.Text = "Press E to start! (2 minutes)"
		boardList.Text = "• Sweep the floor with the walis tingting\n• Wipe the jalousie windows\n• Fix the messy arm chairs\nThen Ma'am checks the room!"
		startPrompt.ActionText, startPrompt.Enabled = "Start Cleaners' Duty", true
	elseif phase == "Ready" then
		boardStatus.Text = "Get your walis! Starting..."
		startPrompt.ActionText, startPrompt.Enabled = "Get a walis", true
	elseif phase == "Cleaning" then
		boardStatus.Text = ("⏰ %d:%02d before Ma'am comes!"):format(left // 60, left % 60)
		local a = folder:GetAttribute("Swept") .. "/" .. folder:GetAttribute("SweepGoal")
		local b = folder:GetAttribute("Wiped") .. "/" .. folder:GetAttribute("WipeGoal")
		local c = folder:GetAttribute("Fixed") .. "/" .. folder:GetAttribute("FixGoal")
		boardList.Text = "🧹 Floor swept: " .. a .. "\n✨ Windows wiped: " .. b .. "\n🪑 Chairs fixed: " .. c
		startPrompt.ActionText, startPrompt.Enabled = "Get a walis", true
	elseif phase == "Check" then
		boardStatus.Text = "Shh! Ma'am is checking..."
		startPrompt.Enabled = false
	else
		boardStatus.Text = "Next duty in a few seconds..."
		startPrompt.Enabled = false
	end
end

------------------------------------------------------------------------ a round
local function startRound(starter)
	if folder:GetAttribute("Phase") ~= "Idle" then return end
	resetRoom()
	helpers = {}
	set("Phase", "Ready")
	spawnDirt()
	smudgeWindows()
	messUpChairs()
	for _, pr in ipairs(prompts) do pr.Enabled = false end
	local list = playersInRoom()
	if not table.find(list, starter) then table.insert(list, starter) end
	for _, pl in ipairs(list) do giveWalis(pl, true) end
	tell(Players:GetPlayers(), "Notice", starter.DisplayName .. " started Cleaners' Duty in Room 103! Help clean before Ma'am comes 🧹")
	drawBoard()
	task.wait(GET_READY)
	for _, pr in ipairs(prompts) do pr.Enabled = true end
	set("EndsAt", workspace:GetServerTimeNow() + DURATION)
	set("Phase", "Cleaning")
	tell(playersInRoom(), "Go")
end

local VERDICTS = {
	{ 1.0, 3, { "Ang linis! Very good, class! ⭐⭐⭐", "Wow, ang bango ng room! Perfect! ⭐⭐⭐" } },
	{ PASS, 2, { "Pwede na... pero next time, mas malinis ha! ⭐⭐", "Okay, pasado! May konting kalat pa. ⭐⭐" } },
	{ 0, 1, { "Ay! Ang dumi pa! Sino ang cleaners today?! ⭐", "Hala, ang kalat! Ulitin natin, class. ⭐" } },
}

local function check(early)
	set("Phase", "Check")
	for _, pr in ipairs(prompts) do pr.Enabled = false end
	for pl in pairs(swinging) do stopWork(pl) end
	local done, total = chores()
	local part = total > 0 and done / total or 0
	local v = VERDICTS[3]
	for _, row in ipairs(VERDICTS) do
		if part >= row[1] then v = row break end
	end
	local watchers = playersInRoom()
	for pl in pairs(helpers) do
		if pl.Parent and not table.find(watchers, pl) then table.insert(watchers, pl) end
	end
	tell(watchers, "Maam", early and "Tapos na! Ma'am Rosa is coming in to check..." or "Time's up! Ma'am Rosa is here!")

	if makeMaam() then
		local path = { duty.MaamPath1.Position, duty.MaamPath2.Position, duty.MaamPath3.Position }
		maamRoot.CFrame = CFrame.lookAt(standAt(path[1]), standAt(path[2]))
		if idleTrack then idleTrack:Play() end
		say(early and "Ay, tapos na kayo? Let me see!" or "Okay class, time's up! Let me check...", 3)
		walkTo(path[2])
		walkTo(path[3])
		turnTo(Vector3.new(1, 0, -0.4), 0.8)
		say("Hmm...", 2)
		turnTo(Vector3.new(1, 0, 0.6), 1.2)
		task.wait(0.6)
		turnTo(Vector3.new(1, 0, 0), 0.5)
	end
	local line = v[3][math.random(#v[3])]
	say(line, 6)
	local passed = v[2] >= 2
	for pl, n in pairs(helpers) do
		if pl.Parent and award then
			award:Fire(pl, "ChoresDone", n)
			if passed then award:Fire(pl, "CleanDuties", 1) end
		end
	end
	for _, pl in ipairs(watchers) do
		local mine = helpers[pl] or 0
		Event:FireClient(pl, "Verdict", v[2], line, done, total, mine, passed and mine > 0)
	end
	task.wait(6)
	if maam then
		walkTo(duty.MaamPath2.Position)
		walkTo(duty.MaamPath1.Position)
		maam:PivotTo(CFrame.new(0, -200, 0))
	end
	set("Phase", "Cooldown")
	for pl in pairs(helpers) do if pl.Parent then takeWalis(pl) end end
	resetRoom()
	task.wait(COOLDOWN)
	set("Phase", "Idle")
end

startPrompt.Triggered:Connect(function(player)
	local phase = folder:GetAttribute("Phase")
	if phase == "Idle" then
		task.spawn(startRound, player)
	elseif phase == "Ready" or phase == "Cleaning" then
		giveWalis(player, true)
		Event:FireClient(player, "Notice", "Here's your walis! Sweep, wipe and fix chairs before Ma'am comes.")
	end
end)

Players.PlayerRemoving:Connect(function(pl)
	helpers[pl] = nil
	swinging[pl] = nil
end)

-- dev / test hook (Dev panel and Studio tests):
--   ServerStorage.CleanersDev:Invoke("Start", player)     start a round
--   ServerStorage.CleanersDev:Invoke("Do", player, 5)     do 5 chores as that player
--   ServerStorage.CleanersDev:Invoke("TimeUp")            Ma'am comes now
local dev = ServerStorage:FindFirstChild("CleanersDev") or Instance.new("BindableFunction")
dev.Name = "CleanersDev"
dev.Parent = ServerStorage
dev.OnInvoke = function(action, pl, n)
	if action == "Start" and pl then
		task.spawn(startRound, pl)
		return true
	elseif action == "Do" and pl then
		local count = 0
		for _, pr in ipairs(table.clone(prompts)) do
			if count >= (n or 999) then break end
			if choreDone[pr] and choreDone[pr](pl) then count += 1 end
		end
		return count
	elseif action == "Work" and pl then
		-- stand by the first unfinished chore of that kind and do its move (n = "sweep"/"wipe"/"chair")
		for _, pr in ipairs(prompts) do
			if pr:GetAttribute("Kind") == n and not pr:GetAttribute("Done") and pr.Parent then
				local at = pr.Parent.Position
				local hrp = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
				if hrp then
					local away = (n == "wipe") and Vector3.new(0, 0, (at.Z > -196) and -2.2 or 2.2) or Vector3.new(0, 0, 2.6)
					pl.Character:PivotTo(CFrame.new(Vector3.new(at.X, 4.9, at.Z) + away))
				end
				task.wait(0.2)
				choreWork[pr](pl)
				return true
			end
		end
		return false
	elseif action == "StopWork" and pl then
		stopWork(pl)
		return true
	elseif action == "TimeUp" then
		set("EndsAt", 0)
		return true
	end
	return folder:GetAttribute("Phase")
end

-- main loop: the board, and Ma'am comes when time is up or everything is clean
while true do
	task.wait(0.5)
	drawBoard()
	if folder:GetAttribute("Phase") == "Cleaning" then
		local done, total = chores()
		if total > 0 and done >= total then
			check(true)
		elseif workspace:GetServerTimeNow() >= folder:GetAttribute("EndsAt") then
			check(false)
		end
	end
end
