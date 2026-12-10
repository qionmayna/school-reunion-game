--[[
  SprintSlideClient  (LocalScript in StarterPlayerScripts)
  Run and slide around the campus.

   - RUN:   hold Shift (computer), tap the Run button (phone), or click the left stick (controller).
            Running uses stamina (the yellow bar at the bottom). When it runs out you
            walk until it fills up a little again.
   - SLIDE: while running, press C or Ctrl (computer), the Slide button (phone) or
            click the right stick (controller). You drop low and slide forward.

  Running and sliding are turned off where they would be unfair:
   - during a Quiet Please! round in the library (running makes noise; tiptoe there)
   - during a Patintero Dash match (everyone has the same speed)
   - while sitting, flying with the Dev panel, or after the Dev panel changed your speed
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

-- settings
local WALK_SPEED = 16
local RUN_SPEED = 26
local STAMINA_MAX = 100
local STAMINA_DRAIN = 18        -- per second while running (about 5.5 seconds of running)
local STAMINA_REFILL = 25       -- per second while not running
local REFILL_DELAY = 0.8        -- seconds after you stop running before it refills
local STAMINA_TO_START = 20     -- needed to start running again after running out
local SLIDE_COST = 15
local SLIDE_SPEED = 44          -- starting slide speed (it slows down to walking speed)
local SLIDE_TIME = 0.7          -- seconds
local SLIDE_COOLDOWN = 1.2
local RUN_FOV = 78              -- the camera widens a little while running
local SIT_ANIM_R15 = "rbxassetid://2506281703"   -- Roblox's own sit animation (used for the slide pose)
local SIT_ANIM_R6 = "rbxassetid://178130996"

local stamina = STAMINA_MAX
local wantRun = false           -- holding Shift
local runToggle = false         -- phone / controller toggle
local running = false
local tired = false             -- ran out: wait for STAMINA_TO_START
local lastRunAt = 0
local sliding = false
local lastSlideAt = 0
local normalFov = nil

------------------------------------------------------------------ is running allowed here?
local function getHum()
	local char = player.Character
	return char and char:FindFirstChildOfClass("Humanoid"), char and char:FindFirstChild("HumanoidRootPart")
end

local function blocked(hum)
	if player:GetAttribute("QP_InGame") == true then return true end   -- Quiet Please! round
	if player:GetAttribute("PatRole") ~= nil then return true end       -- Patintero Dash match
	if hum.Sit or hum.PlatformStand then return true end                -- sitting or Dev panel fly
	if hum.Health <= 0 then return true end
	-- someone else changed the speed (Dev panel, a game): leave it alone
	if hum.WalkSpeed ~= WALK_SPEED and hum.WalkSpeed ~= RUN_SPEED then return true end
	return false
end

------------------------------------------------------------------ screen: stamina bar + phone buttons
local gui = Instance.new("ScreenGui")
gui.Name = "SprintGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local barBack = Instance.new("Frame")
barBack.Name = "Stamina"
barBack.AnchorPoint = Vector2.new(0.5, 1)
barBack.Position = UDim2.new(0.5, 0, 1, -88)
barBack.Size = UDim2.fromOffset(190, 12)
barBack.BackgroundColor3 = Color3.fromRGB(40, 30, 45)
barBack.BackgroundTransparency = 0.25
barBack.Visible = false
barBack.Parent = gui
Instance.new("UICorner", barBack).CornerRadius = UDim.new(1, 0)
local barStroke = Instance.new("UIStroke", barBack)
barStroke.Color = Color3.fromRGB(255, 255, 255)
barStroke.Transparency = 0.5
barStroke.Thickness = 1.5
local barFill = Instance.new("Frame")
barFill.Name = "Fill"
barFill.Size = UDim2.fromScale(1, 1)
barFill.BackgroundColor3 = Color3.fromRGB(255, 205, 60)
barFill.Parent = barBack
Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)
local barIcon = Instance.new("TextLabel")
barIcon.BackgroundTransparency = 1
barIcon.AnchorPoint = Vector2.new(1, 0.5)
barIcon.Position = UDim2.new(0, -6, 0.5, 0)
barIcon.Size = UDim2.fromOffset(22, 22)
barIcon.Text = "🏃"
barIcon.TextScaled = true
barIcon.Parent = barBack

-- phone buttons (only on touch screens): small round icon buttons that hug
-- the Roblox jump button, like the usual Roblox mobile action buttons.
-- The icons are little figures drawn with lines (a runner and a slider).
local RUN_POSE = {
	head = { 0.60, 0.17, 0.095 },
	lines = {
		{ 0.56, 0.29, 0.46, 0.57 },                                   -- body
		{ 0.54, 0.34, 0.38, 0.43 }, { 0.38, 0.43, 0.29, 0.33 },       -- back arm
		{ 0.54, 0.34, 0.66, 0.48 }, { 0.66, 0.48, 0.79, 0.41 },       -- front arm
		{ 0.46, 0.57, 0.63, 0.69 }, { 0.63, 0.69, 0.59, 0.88 },       -- front leg
		{ 0.46, 0.57, 0.35, 0.74 }, { 0.35, 0.74, 0.18, 0.77 },       -- back leg
	},
}
local SLIDE_POSE = {
	head = { 0.22, 0.36, 0.09 },
	lines = {
		{ 0.29, 0.45, 0.47, 0.64 },                                   -- body leaning back
		{ 0.31, 0.49, 0.18, 0.70 },                                   -- hand on the floor
		{ 0.31, 0.49, 0.43, 0.36 }, { 0.43, 0.36, 0.36, 0.24 },       -- arm up for balance
		{ 0.47, 0.64, 0.66, 0.62 }, { 0.66, 0.62, 0.86, 0.68 },       -- front leg, feet first
		{ 0.47, 0.64, 0.60, 0.74 }, { 0.60, 0.74, 0.80, 0.77 },       -- back leg
		{ 0.10, 0.84, 0.90, 0.84, 0.045 },                            -- the floor
		{ 0.06, 0.60, 0.14, 0.60, 0.04 }, { 0.04, 0.70, 0.12, 0.70, 0.04 }, -- speed lines
	},
}

local function drawFigure(parent, pose)
	local box = Instance.new("Frame")
	box.Name = "Icon"
	box.BackgroundTransparency = 1
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Size = UDim2.fromScale(0.66, 0.66)
	box.Parent = parent
	local WHITE = Color3.new(1, 1, 1)
	for _, l in ipairs(pose.lines) do
		local x1, y1, x2, y2, t = l[1], l[2], l[3], l[4], l[5] or 0.085
		local dx, dy = x2 - x1, y2 - y1
		local seg = Instance.new("Frame")
		seg.BorderSizePixel = 0
		seg.BackgroundColor3 = WHITE
		seg.AnchorPoint = Vector2.new(0.5, 0.5)
		seg.Position = UDim2.fromScale((x1 + x2) / 2, (y1 + y2) / 2)
		seg.Size = UDim2.fromScale(math.sqrt(dx * dx + dy * dy) + t, t)
		seg.Rotation = math.deg(math.atan2(dy, dx))
		seg.Parent = box
		Instance.new("UICorner", seg).CornerRadius = UDim.new(1, 0)
	end
	local h = pose.head
	local head = Instance.new("Frame")
	head.BorderSizePixel = 0
	head.BackgroundColor3 = WHITE
	head.AnchorPoint = Vector2.new(0.5, 0.5)
	head.Position = UDim2.fromScale(h[1], h[2])
	head.Size = UDim2.fromScale(h[3] * 2, h[3] * 2)
	head.Parent = box
	Instance.new("UICorner", head).CornerRadius = UDim.new(1, 0)
	return box
end

local function phoneButton(name, pose)
	local b = Instance.new("TextButton")
	b.Name = name
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.new(1, -150, 1, -60)
	b.Size = UDim2.fromOffset(52, 52)
	b.BackgroundColor3 = Color3.fromRGB(40, 30, 45)
	b.BackgroundTransparency = 0.4
	b.Text = ""
	b.AutoButtonColor = true
	b.Visible = false
	b.Parent = gui
	Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
	local s = Instance.new("UIStroke", b)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = Color3.fromRGB(255, 255, 255)
	s.Transparency = 0.45
	s.Thickness = 1.5
	drawFigure(b, pose)
	return b
end
local runButton = phoneButton("RunButton", RUN_POSE)
local slideButton = phoneButton("SlideButton", SLIDE_POSE)

-- keep both buttons snug around the jump button (it moves with screen size)
local RUN_DIR = Vector2.new(-1, 0.12).Unit      -- just left of jump
local SLIDE_DIR = Vector2.new(-0.5, -0.87).Unit  -- above-left of jump
local function placePhoneButtons()
	local touchGui = player.PlayerGui:FindFirstChild("TouchGui")
	local frame = touchGui and touchGui:FindFirstChild("TouchControlFrame")
	local jump = frame and frame:FindFirstChild("JumpButton")
	if jump and jump.AbsoluteSize.X > 0 then
		local jr = jump.AbsoluteSize.X / 2
		local size = math.floor(math.clamp(jr * 1.25, 40, 64))
		local center = jump.AbsolutePosition + jump.AbsoluteSize / 2
		local dist = jr + size / 2 + 6
		-- the jump button's screen and ours may differ by the top bar inset
		local shift = (touchGui.IgnoreGuiInset and 0 or 1) - (gui.IgnoreGuiInset and 0 or 1)
		local inset = game:GetService("GuiService"):GetGuiInset()
		local offset = Vector2.new(0, inset.Y * shift)
		for b, dir in pairs({ [runButton] = RUN_DIR, [slideButton] = SLIDE_DIR }) do
			local p = center + dir * dist + offset
			b.Size = UDim2.fromOffset(size, size)
			b.Position = UDim2.fromOffset(p.X, p.Y)
		end
	else
		runButton.Size = UDim2.fromOffset(52, 52)
		slideButton.Size = UDim2.fromOffset(52, 52)
		runButton.Position = UDim2.new(1, -150, 1, -50)
		slideButton.Position = UDim2.new(1, -120, 1, -120)
	end
end

local function refreshPhoneButtons()
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	runButton.Visible = touch
	slideButton.Visible = touch
	if touch then placePhoneButtons() end
end
refreshPhoneButtons()
UserInputService.LastInputTypeChanged:Connect(refreshPhoneButtons)
task.spawn(function()
	-- the jump button can appear late or move when the screen turns
	while true do
		task.wait(1)
		if runButton.Visible then placePhoneButtons() end
	end
end)

------------------------------------------------------------------ the slide
local slideTrack, slideTrackHum = nil, nil

local function slidePose(hum)
	if slideTrackHum ~= hum then
		slideTrack, slideTrackHum = nil, hum
		local animator = hum:FindFirstChildOfClass("Animator")
		if animator then
			local anim = Instance.new("Animation")
			anim.AnimationId = hum.RigType == Enum.HumanoidRigType.R6 and SIT_ANIM_R6 or SIT_ANIM_R15
			local ok, t = pcall(function() return animator:LoadAnimation(anim) end)
			if ok then
				slideTrack = t
				slideTrack.Priority = Enum.AnimationPriority.Action2
				slideTrack.Looped = true
			end
		end
	end
	return slideTrack
end

local function slide()
	local hum, root = getHum()
	if not (hum and root) or sliding then return end
	if not running or blocked(hum) then return end
	if os.clock() - lastSlideAt < SLIDE_COOLDOWN or stamina < SLIDE_COST then return end
	if hum.FloorMaterial == Enum.Material.Air or hum.MoveDirection.Magnitude < 0.1 then return end
	sliding = true
	lastSlideAt = os.clock()
	stamina -= SLIDE_COST
	lastRunAt = os.clock()

	local dir = hum.MoveDirection.Unit
	local track = slidePose(hum)
	if track then track:Play(0.08, 1, 1.4) end
	local oldHip = hum.HipHeight
	-- drop low so the sit pose touches the ground
	hum.HipHeight = math.max(oldHip * 0.35, 0.3)
	hum.AutoRotate = false
	root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)

	local att = Instance.new("Attachment")
	att.Name = "SlideAttachment"
	att.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Name = "SlideVelocity"
	lv.Attachment0 = att
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	lv.PrimaryTangentAxis = Vector3.xAxis
	lv.SecondaryTangentAxis = Vector3.zAxis
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.MaxForce = 60000
	lv.PlaneVelocity = Vector2.new(dir.X, dir.Z) * SLIDE_SPEED
	lv.Parent = root

	local t0 = os.clock()
	local conn
	local function finish()
		if not sliding then return end
		sliding = false
		if conn then conn:Disconnect() end
		lv:Destroy()
		att:Destroy()
		if track then track:Stop(0.15) end
		if hum.Parent then
			hum.HipHeight = oldHip
			hum.AutoRotate = true
		end
	end
	conn = RunService.Heartbeat:Connect(function()
		local a = (os.clock() - t0) / SLIDE_TIME
		if a >= 1 or not hum.Parent or hum.Health <= 0 or blocked(hum) or hum.Jump then
			finish()
			return
		end
		-- slow down smoothly to walking speed
		local speed = SLIDE_SPEED + (WALK_SPEED - SLIDE_SPEED) * (a * a)
		lv.PlaneVelocity = Vector2.new(dir.X, dir.Z) * speed
	end)
end

------------------------------------------------------------------ input
local RUN_KEYS = { [Enum.KeyCode.LeftShift] = true, [Enum.KeyCode.RightShift] = true }
local SLIDE_KEYS = { [Enum.KeyCode.C] = true, [Enum.KeyCode.LeftControl] = true, [Enum.KeyCode.ButtonR3] = true }

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if RUN_KEYS[input.KeyCode] then
		wantRun = true
	elseif input.KeyCode == Enum.KeyCode.ButtonL3 then
		runToggle = not runToggle
	elseif SLIDE_KEYS[input.KeyCode] then
		slide()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if RUN_KEYS[input.KeyCode] then wantRun = false end
end)
runButton.Activated:Connect(function() runToggle = not runToggle end)
slideButton.Activated:Connect(function()
	if not running then runToggle = true end
	slide()
end)

player.CharacterAdded:Connect(function()
	sliding = false
	running = false
	runToggle = false
	stamina = STAMINA_MAX
	tired = false
end)

------------------------------------------------------------------ every frame
RunService.RenderStepped:Connect(function(dt)
	local hum = getHum()
	local cam = workspace.CurrentCamera
	if not hum then return end

	local isBlocked = blocked(hum)
	local moving = hum.MoveDirection.Magnitude > 0.1
	if tired and stamina >= STAMINA_TO_START then tired = false end
	local should = (wantRun or runToggle) and not isBlocked and not tired and stamina > 0

	if should ~= running then
		running = should
		if running then
			hum.WalkSpeed = RUN_SPEED
		elseif hum.WalkSpeed == RUN_SPEED then
			hum.WalkSpeed = WALK_SPEED
		end
	elseif running and hum.WalkSpeed ~= RUN_SPEED and not isBlocked then
		hum.WalkSpeed = RUN_SPEED
	end

	-- stamina
	if running and moving then
		stamina = math.max(0, stamina - STAMINA_DRAIN * dt)
		lastRunAt = os.clock()
		if stamina <= 0 then
			tired = true
			runToggle = false
		end
	elseif os.clock() - lastRunAt > REFILL_DELAY then
		stamina = math.min(STAMINA_MAX, stamina + STAMINA_REFILL * dt)
	end

	-- the bar shows only while running or refilling
	barBack.Visible = stamina < STAMINA_MAX or running
	barFill.Size = UDim2.fromScale(stamina / STAMINA_MAX, 1)
	barFill.BackgroundColor3 = tired and Color3.fromRGB(230, 80, 70) or Color3.fromRGB(255, 205, 60)
	runButton.BackgroundColor3 = (runToggle and not tired) and Color3.fromRGB(60, 160, 90) or Color3.fromRGB(40, 30, 45)

	-- the camera widens a little while running
	if cam then
		normalFov = normalFov or cam.FieldOfView
		local goal = (running and moving) and RUN_FOV or normalFov
		cam.FieldOfView += (goal - cam.FieldOfView) * math.min(1, dt * 8)
	end
end)
