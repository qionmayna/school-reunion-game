--[[
  BasketballServer  (Script in ServerScriptService)
  Shoot hoops at the covered court!
   - The balls on the ball rack get a real basketball look: pebbled leather
     skin with black seam lines (2 straight seams + 2 curved side seams).
   - Walk up to the rack and press E ("Grab a Ball"). The ball goes in your hand.
   - Face a hoop and click (or tap) to SHOOT. The closer you are, the better
     your chance. Shots from behind the 3-point line are worth 3.
     A miss clangs off the rim or the backboard.
   - Not facing a hoop? Then you just throw the ball forward.
   - After each shot a new ball is back in your hand in a moment.
  Messages use the same small toast as the canteen.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local Debris = game:GetService("Debris")

local court = workspace:WaitForChild("School"):WaitForChild("Court"):WaitForChild("Redesign")
local rack = court:WaitForChild("Sideline"):WaitForChild("BallRack")

-- Settings ------------------------------------------------------------------
local BALL_SIZE = 1.2
local BALL_COLOR = Color3.fromRGB(206, 92, 34)
local SEAM_COLOR = Color3.fromRGB(28, 22, 20)
local RIM_Y = 10.5
local HOOPS = {
	{ Name = "HoopWest", Center = Vector3.new(-34.6, RIM_Y, -120) },
	{ Name = "HoopEast", Center = Vector3.new(34.6, RIM_Y, -120) },
}
local RIM_RADIUS = 0.9
local THREE_POINT = 19.7      -- distance from the rim for a 3-pointer
local MAX_SHOT = 46           -- farther than this you just throw the ball
local COOLDOWN = 1.6          -- seconds until the next ball is in your hand
local BALL_LIFE = 6           -- seconds a shot ball stays around

-- collision groups: an invisible rim ring that only basketballs bump into
local BALL_GROUP, RIM_GROUP = "Basketballs", "RimCollider"
pcall(function() PhysicsService:RegisterCollisionGroup(BALL_GROUP) end)
pcall(function() PhysicsService:RegisterCollisionGroup(RIM_GROUP) end)
PhysicsService:CollisionGroupSetCollidable(RIM_GROUP, "Default", false)
PhysicsService:CollisionGroupSetCollidable(RIM_GROUP, RIM_GROUP, false)
PhysicsService:CollisionGroupSetCollidable(RIM_GROUP, BALL_GROUP, true)

-- toasts (the canteen's message strip)
local canteen = ReplicatedStorage:WaitForChild("Canteen", 30)
local toastEvent = canteen and canteen:WaitForChild("Toast", 10)
local function toast(player, msg)
	if toastEvent then toastEvent:FireClient(player, msg) end
end

------------------------------------------------------------------------------
-- The basketball look
------------------------------------------------------------------------------
-- a seam is a ring of thin black strips lying on the ball's skin.
-- axis = the ring's axis (in the ball's own space), d = how far the ring is
-- from the middle (0 = a big ring around the whole ball).
local function seamRing(ball, axis, d, count)
	local R = BALL_SIZE / 2
	local r = math.sqrt(math.max(R * R - d * d, 0.01))
	local u = axis:Cross(math.abs(axis.Y) < 0.9 and Vector3.yAxis or Vector3.xAxis).Unit
	local v = axis:Cross(u).Unit
	local len = 2 * math.pi * r / count * 1.08
	for i = 0, count - 1 do
		local a = (i + 0.5) / count * math.pi * 2
		local onRing = axis * d + (u * math.cos(a) + v * math.sin(a)) * r
		local normal = onRing.Unit
		local tangent = (-u * math.sin(a) + v * math.cos(a)).Unit
		local local_cf = CFrame.fromMatrix(normal * (R + 0.012), tangent, normal)
		local s = Instance.new("Part")
		s.Name = "Seam"
		s.Size = Vector3.new(len, 0.03, 0.06)
		s.Color = SEAM_COLOR
		s.Material = Enum.Material.SmoothPlastic
		s.CanCollide = false
		s.CanQuery = false
		s.CanTouch = false
		s.CastShadow = false
		s.Massless = true
		s.Anchored = false
		s.CFrame = ball.CFrame * local_cf
		local w = Instance.new("WeldConstraint")
		w.Part0 = ball
		w.Part1 = s
		w.Parent = s
		s.Parent = ball
	end
end

-- a ball part with seams (welded, so it can be held or thrown)
local function makeBall(name)
	local ball = Instance.new("Part")
	ball.Name = name or "Basketball"
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.new(BALL_SIZE, BALL_SIZE, BALL_SIZE)
	ball.Color = BALL_COLOR
	ball.Material = Enum.Material.Leather    -- pebbled skin
	ball.TopSurface = Enum.SurfaceType.Smooth
	ball.BottomSurface = Enum.SurfaceType.Smooth
	ball.CFrame = CFrame.new(0, 1000, 0)
	ball.Anchored = true
	seamRing(ball, Vector3.yAxis, 0, 22)                       -- around the middle
	seamRing(ball, Vector3.xAxis, 0, 22)                       -- over the top
	seamRing(ball, Vector3.xAxis, BALL_SIZE / 2 * 0.62, 16)    -- curved side seam
	seamRing(ball, Vector3.xAxis, -BALL_SIZE / 2 * 0.62, 16)   -- curved side seam
	return ball
end

local template = makeBall()

-- restyle the balls on the rack
local rackBalls = {}
for _, b in ipairs(rack:GetChildren()) do
	if b:IsA("BasePart") and b.Name == "Basketball" then table.insert(rackBalls, b) end
end
for i, old in ipairs(rackBalls) do
	local b = template:Clone()
	b.Anchored = true
	b.CanCollide = false
	b.CFrame = old.CFrame * CFrame.Angles(0, math.rad(i * 37), math.rad(i * 23))
	b.Name = "Basketball"
	b.Parent = rack
	old:Destroy()
end

------------------------------------------------------------------------------
-- Invisible rim ring (so missed shots clang off the rim)
------------------------------------------------------------------------------
local colliders = Instance.new("Folder")
colliders.Name = "BasketballRims"
for _, h in ipairs(HOOPS) do
	local N = 16
	for i = 0, N - 1 do
		local a = (i + 0.5) / N * math.pi * 2
		local p = h.Center + Vector3.new(math.cos(a) * RIM_RADIUS, 0, math.sin(a) * RIM_RADIUS)
		local c = Instance.new("Part")
		c.Name = "RimCollider"
		c.Size = Vector3.new(0.14, 0.14, 0.4)
		c.CFrame = CFrame.lookAt(p, p + Vector3.new(-math.sin(a), 0, math.cos(a)))
		c.Anchored = true
		c.Transparency = 1
		c.CanQuery = false
		c.CanTouch = false
		c.CollisionGroup = RIM_GROUP
		c.Parent = colliders
	end
end
colliders.Parent = court

------------------------------------------------------------------------------
-- Score pop-up above the hoop (everyone sees it)
------------------------------------------------------------------------------
local function celebrate(hoop, player, points)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Position = hoop.Center + Vector3.new(0, 4, 0)
	anchor.Parent = workspace
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(260, 80)
	g.AlwaysOnTop = true
	g.MaxDistance = 120
	g.Parent = anchor
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = points == 3 and Color3.fromRGB(255, 210, 60) or Color3.fromRGB(255, 255, 255)
	t.TextStrokeTransparency = 0.2
	t.Text = (points == 3 and "THREE! +3" or "SWISH! +2") .. "\n" .. player.DisplayName
	t.Parent = g
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(245, 190, 60)), ColorSequenceKeypoint.new(1, Color3.fromRGB(128, 28, 40)) })
	e.Size = NumberSequence.new(0.25)
	e.Lifetime = NumberRange.new(0.8, 1.4)
	e.Speed = NumberRange.new(8, 14)
	e.SpreadAngle = Vector2.new(70, 70)
	e.Acceleration = Vector3.new(0, -20, 0)
	e.Rotation = NumberRange.new(0, 360)
	e.Enabled = false
	e.Parent = anchor
	e:Emit(40)
	Debris:AddItem(anchor, 2.2)
end

------------------------------------------------------------------------------
-- Shooting
------------------------------------------------------------------------------
local buckets = {}       -- player -> baskets made this visit
local busy = {}

local function bestHoop(root)
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
	local best, bestDist
	for _, h in ipairs(HOOPS) do
		local to = Vector3.new(h.Center.X - root.Position.X, 0, h.Center.Z - root.Position.Z)
		local dist = to.Magnitude
		if dist <= MAX_SHOT and (dist < 3 or to.Unit:Dot(look) > 0.35) then
			if not bestDist or dist < bestDist then best, bestDist = h, dist end
		end
	end
	return best, bestDist
end

-- the chance to score: close shots go in most of the time
local function makeChance(dist)
	if dist <= 6 then return 0.9 end
	return math.clamp(0.9 - (dist - 6) * 0.022, 0.25, 0.9)
end

local function launch(player, tool)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local head = char and char:FindFirstChild("Head")
	local handle = tool:FindFirstChild("Handle")
	if not (root and head and handle) then return end

	local hoop, dist = bestHoop(root)
	local start = head.Position + root.CFrame.LookVector * 1.4 + Vector3.new(0, 1.2, 0)
	local g = Vector3.new(0, -workspace.Gravity, 0)
	local velocity, made
	if hoop then
		made = math.random() < makeChance(dist)
		local target = hoop.Center + Vector3.new(0, 0.05, 0)
		if not made then
			-- aim at the edge of the rim (or a little long) so it bounces off
			local a = math.random() * math.pi * 2
			target = hoop.Center + Vector3.new(math.cos(a), 0, math.sin(a)) * (RIM_RADIUS + math.random() * 0.35) + Vector3.new(0, 0.12, 0)
		end
		local T = 0.6 + dist * 0.016           -- longer shots fly longer
		velocity = (target - start - 0.5 * g * T * T) / T
	else
		velocity = root.CFrame.LookVector * 34 + Vector3.new(0, 22, 0)
	end

	-- the ball leaves your hand
	local ball = template:Clone()
	ball.Name = "ShotBall"
	ball.Anchored = false
	ball.CanCollide = true
	ball.CanQuery = false
	ball.CollisionGroup = BALL_GROUP
	ball.CustomPhysicalProperties = PhysicalProperties.new(0.35, 0.5, 0.72, 1, 1)
	ball.CFrame = CFrame.new(start)
	ball.Parent = workspace
	ball:SetNetworkOwner(nil)
	ball.AssemblyLinearVelocity = velocity
	ball.AssemblyAngularVelocity = root.CFrame.RightVector * -12   -- backspin
	Debris:AddItem(ball, BALL_LIFE)

	-- hide the ball in your hand until the next one is ready
	for _, p in ipairs(tool:GetDescendants()) do
		if p:IsA("BasePart") then p.LocalTransparencyModifier = 0; p.Transparency = 1 end
	end
	tool.Enabled = false
	task.delay(COOLDOWN, function()
		if tool.Parent then
			for _, p in ipairs(tool:GetDescendants()) do
				if p:IsA("BasePart") then p.Transparency = 0 end
			end
			tool.Enabled = true
		end
	end)

	if not hoop then return end
	-- watch the ball: it scores when it drops down through the rim
	local prev = ball.Position
	local scored = false
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not ball.Parent then conn:Disconnect(); return end
		local cur = ball.Position
		if not scored and prev.Y > RIM_Y and cur.Y <= RIM_Y then
			local t = (prev.Y - RIM_Y) / math.max(prev.Y - cur.Y, 1e-3)
			local at = prev:Lerp(cur, t)
			if Vector3.new(at.X - hoop.Center.X, 0, at.Z - hoop.Center.Z).Magnitude < RIM_RADIUS - 0.15 then
				scored = true
				local points = dist > THREE_POINT and 3 or 2
				buckets[player] = (buckets[player] or 0) + points
				celebrate(hoop, player, points)
				-- Legend Title "Hoop Legend" + Batch Points (a 3-pointer counts as 2 baskets)
				local award = game:GetService("ServerStorage"):FindFirstChild("LegendsAward")
				if award then award:Fire(player, "Buckets", points == 3 and 2 or 1) end
				toast(player, ("🏀 %s! +%d  (Your points: %d)"):format(points == 3 and "Three-pointer" or "Score", points, buckets[player]))
			end
		end
		prev = cur
	end)
	task.delay(3, function()
		if not scored and player.Parent then
			toast(player, made and "🏀 So close! Try again." or "🏀 Clang! Missed. Get closer for an easier shot.")
		end
	end)
end

local function makeTool(player)
	local tool = Instance.new("Tool")
	tool.Name = "Basketball"
	tool.ToolTip = "Face a hoop and click to shoot!"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("Basketball", true)
	local handle = template:Clone()
	handle.Name = "Handle"
	handle.Anchored = false
	handle.CanCollide = false
	handle.CanQuery = false
	handle.Massless = true
	handle.Parent = tool
	-- hold the ball in front of the hand
	tool.Grip = CFrame.new(0, -0.1, 0.55)
	tool.Activated:Connect(function()
		if busy[player] or not tool.Enabled then return end
		busy[player] = true
		launch(player, tool)
		task.delay(0.3, function() busy[player] = nil end)
	end)
	return tool
end

local function hasBall(player)
	for _, holder in ipairs({ player.Character, player:FindFirstChildOfClass("Backpack") }) do
		if holder then
			for _, t in ipairs(holder:GetChildren()) do
				if t:IsA("Tool") and t:GetAttribute("Basketball") then return t end
			end
		end
	end
	return nil
end

-- "Grab a Ball" at the rack
do
	local frame = rack:FindFirstChild("Frame")
	local spot = Instance.new("Part")
	spot.Name = "RackPromptSpot"
	spot.Anchored = true
	spot.CanCollide = false
	spot.CanQuery = false
	spot.CanTouch = false
	spot.Transparency = 1
	spot.Size = Vector3.new(0.2, 0.2, 0.2)
	spot.Position = frame and (frame.Position + Vector3.new(0, 1.5, 0)) or Vector3.new(-36, 3, -91.4)
	spot.Parent = rack
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "GrabBall"
	prompt.ActionText = "Grab a Ball"
	prompt.ObjectText = "Basketball"
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = spot
	prompt.Triggered:Connect(function(player)
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum then return end
		local tool = hasBall(player)
		if not tool then
			tool = makeTool(player)
			tool.Parent = player:FindFirstChildOfClass("Backpack")
		end
		hum:EquipTool(tool)
		toast(player, "🏀 Got a ball! Face a hoop and click (or tap) to shoot.")
	end)
end

Players.PlayerRemoving:Connect(function(player)
	buckets[player] = nil
	busy[player] = nil
end)
