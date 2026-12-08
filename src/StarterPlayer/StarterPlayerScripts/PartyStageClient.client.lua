--[[
  PartyStageClient  (LocalScript in StarterPlayerScripts)
  Makes the party corner come alive (built by ServerStorage.MapTools.PartyStage):
   - the dance floor tiles change colors in fun patterns
   - the stage lights change colors
   - a "Dance!" button shows up when you are on the dance floor or the stage.
     Press it to dance, press again for the next dance. Walking stops the dance.
  The dances are Roblox's own free dance animations.
  The party music is played by LobbyMusicClient (the "Party" zone), so the
  Music: On / Off button works here too.
]]

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

-- the party area: dance floor + stage (studs)
local AREA_MIN = Vector3.new(54, -5, -154)
local AREA_MAX = Vector3.new(80, 20, -111)

local COLORS = {
	Color3.fromRGB(230, 60, 70), Color3.fromRGB(255, 200, 40), Color3.fromRGB(60, 130, 230),
	Color3.fromRGB(70, 190, 100), Color3.fromRGB(240, 120, 200), Color3.fromRGB(255, 140, 40),
	Color3.fromRGB(150, 100, 240), Color3.fromRGB(40, 210, 220),
}

-- Roblox's built-in dance animations
local DANCES = {
	R15 = { 507771019, 507776043, 507777268 },
	R6 = { 182435998, 182491037, 182491065 },
}

------------------------------------------------------------------ floor + lights
local step = 0
local function floorColor(c, r, mode)
	if mode == 1 then          -- checkerboard that swaps
		return COLORS[((c + r + step) % 2 == 0) and (step % #COLORS + 1) or ((step + 3) % #COLORS + 1)]
	elseif mode == 2 then      -- rainbow wave rolling toward the stage
		return COLORS[((r + step) % #COLORS) + 1]
	elseif mode == 3 then      -- rings from the middle
		local d = math.floor(math.abs(c - 2) + math.abs(r - 2.5))
		return COLORS[((d - step) % #COLORS) + 1]
	else                       -- confetti
		return COLORS[math.random(#COLORS)]
	end
end

task.spawn(function()
	while true do
		step += 1
		local mode = math.floor(step / 16) % 4 + 1
		for _, t in ipairs(CollectionService:GetTagged("DanceTile")) do
			t.Color = floorColor(t:GetAttribute("Col") or 0, t:GetAttribute("Row") or 0, mode)
		end
		for _, lens in ipairs(CollectionService:GetTagged("PartyLightLens")) do
			local i = lens:GetAttribute("Index") or 1
			local col = COLORS[((i + step) % #COLORS) + 1]
			lens.Color = col
			for _, c in ipairs(CollectionService:GetTagged("PartyLight")) do
				if c:GetAttribute("Index") == i then
					local spot = c:FindFirstChildOfClass("SpotLight")
					if spot then spot.Color = col end
				end
			end
		end
		for _, ball in ipairs(CollectionService:GetTagged("PartyMirrorBall")) do
			ball.CFrame = ball.CFrame * CFrame.Angles(0, math.rad(25), 0)
			local light = ball:FindFirstChildOfClass("PointLight")
			if light then light.Color = COLORS[(step % #COLORS) + 1] end
		end
		task.wait(0.5)
	end
end)

------------------------------------------------------------------ dance button
local gui = Instance.new("ScreenGui")
gui.Name = "PartyGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local button = Instance.new("TextButton")
button.Name = "DanceButton"
button.AnchorPoint = Vector2.new(0.5, 1)
button.Position = UDim2.new(0.5, 0, 1, -24)
button.Size = UDim2.fromOffset(190, 52)
button.BackgroundColor3 = Color3.fromRGB(172, 36, 64)
button.Font = Enum.Font.GothamBlack
button.TextScaled = true
button.TextColor3 = Color3.new(1, 1, 1)
button.Text = "💃 Dance!"
button.Visible = false
button.Parent = gui
local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 14); corner.Parent = button
local stroke = Instance.new("UIStroke"); stroke.Color = Color3.fromRGB(222, 178, 70); stroke.Thickness = 3
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; stroke.Parent = button
local pad = Instance.new("UIPadding"); pad.PaddingTop = UDim.new(0, 10); pad.PaddingBottom = UDim.new(0, 10); pad.Parent = button

local track = nil
local danceIndex = 0
local cache = {}

local function stopDance()
	if track then
		track:Stop(0.3)
		track = nil
	end
	button.Text = "💃 Dance!"
end

local function playNextDance()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return end
	local list = DANCES[hum.RigType == Enum.HumanoidRigType.R6 and "R6" or "R15"]
	danceIndex = danceIndex % #list + 1
	if track then track:Stop(0.2) end
	local key = hum.RigType.Name .. danceIndex
	if not cache[key] or cache[key].animator ~= animator then
		local anim = Instance.new("Animation")
		anim.AnimationId = "rbxassetid://" .. list[danceIndex]
		cache[key] = { animator = animator, track = animator:LoadAnimation(anim) }
	end
	track = cache[key].track
	track.Priority = Enum.AnimationPriority.Action
	track.Looped = true
	track:Play(0.2)
	button.Text = "💃 Next Dance (" .. danceIndex .. "/" .. #list .. ")"
end

button.Activated:Connect(function()
	playNextDance()
	-- a little bounce on the button
	button.Size = UDim2.fromOffset(176, 48)
	TweenService:Create(button, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(190, 52) }):Play()
end)

player.CharacterAdded:Connect(function()
	track = nil
	cache = {}
	button.Text = "💃 Dance!"
end)

local function inArea(p)
	return p.X >= AREA_MIN.X and p.X <= AREA_MAX.X and p.Y >= AREA_MIN.Y and p.Y <= AREA_MAX.Y
		and p.Z >= AREA_MIN.Z and p.Z <= AREA_MAX.Z
end

while true do
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local here = root ~= nil and inArea(root.Position)
	button.Visible = here
	if track and (not here or (hum and hum.MoveDirection.Magnitude > 0.1)) then
		stopDance()
	end
	task.wait(0.15)
end
