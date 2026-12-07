--[[
  HallwayTagClient  (LocalScript in StarterPlayer > StarterPlayerScripts)
  ---------------------------------------------------------------
  What each player SEES for "Locker Hide & Seek":
  - a bar at the top with the round status and the time left
  - a badge saying your job this round (Guard, Student, Caught, Escaped)
  - big short messages like "5", "Caught!" or "The Guard is opening a locker... RUN!"
  - a blindfold for the Guard while the students hide
  - a "Sneak out" button while you hide in a locker (you see through the vents)
  It also shows only the locker prompts you can use: "Hide" for students,
  "Open" for the Guard. The server still checks everything.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local folder = ReplicatedStorage:WaitForChild("HallwayTag")
local TagMessage = folder:WaitForChild("TagMessage")
local TagAction = folder:WaitForChild("TagAction")

local PLUM = Color3.fromRGB(92, 38, 76)
local GOLD = Color3.fromRGB(236, 204, 130)
local KIND_COLORS = {
	alert = Color3.fromRGB(220, 60, 70), caught = Color3.fromRGB(70, 140, 230), monitor = Color3.fromRGB(220, 60, 70),
	good = Color3.fromRGB(60, 170, 90), win = Color3.fromRGB(214, 160, 40), info = Color3.fromRGB(90, 90, 100),
}
local ROLES = {
	Guard = { "GUARD: open lockers and find every student!", Color3.fromRGB(220, 50, 60) },
	Student = { "STUDENT: hide in a locker, then sneak to the EXIT!", Color3.fromRGB(60, 170, 90) },
	Caught = { "CAUGHT! Watch and cheer from the waiting area.", Color3.fromRGB(70, 140, 230) },
	Escaped = { "ESCAPED! You made it out!", Color3.fromRGB(214, 160, 40) },
}

local gui = Instance.new("ScreenGui")
gui.Name = "HallwayTagUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local function rounded(obj, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(r or 0.3, 0)
	c.Parent = obj
end

-- blindfold for the Guard while students hide (drawn first, so it sits behind the bar)
local blindfold = Instance.new("Frame")
blindfold.Name = "Blindfold"
blindfold.Size = UDim2.fromScale(1, 1)
blindfold.BackgroundColor3 = Color3.fromRGB(12, 8, 14)
blindfold.Visible = false
blindfold.Parent = gui
local blindText = Instance.new("TextLabel")
blindText.AnchorPoint = Vector2.new(0.5, 0.5)
blindText.Position = UDim2.fromScale(0.5, 0.5)
blindText.Size = UDim2.fromScale(0.7, 0.12)
blindText.BackgroundTransparency = 1
blindText.Font = Enum.Font.SourceSansBold
blindText.TextScaled = true
blindText.TextColor3 = GOLD
blindText.Parent = blindfold

-- the inside of the locker while you hide: dark metal all around, and a small
-- vent with slats in the middle that you peek through
local ventView = Instance.new("Frame")
ventView.Name = "LockerVentView"
ventView.Size = UDim2.fromScale(1, 1)
ventView.BackgroundTransparency = 1
ventView.Visible = false
ventView.Parent = gui
local METAL = Color3.fromRGB(56, 42, 84)
local function metalPanel(name, pos, size)
	local f = Instance.new("Frame")
	f.Name = name
	f.Position = pos
	f.Size = size
	f.BorderSizePixel = 0
	f.BackgroundColor3 = METAL
	f.Parent = ventView
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Color3.fromRGB(150, 150, 150), Color3.new(1, 1, 1))
	g.Rotation = 90
	g.Parent = f
	return f
end
local WIN_X, WIN_Y, WIN_W, WIN_H = 0.22, 0.3, 0.56, 0.22
metalPanel("Top", UDim2.fromScale(0, 0), UDim2.fromScale(1, WIN_Y))
metalPanel("Bottom", UDim2.fromScale(0, WIN_Y + WIN_H), UDim2.fromScale(1, 1 - WIN_Y - WIN_H))
metalPanel("Left", UDim2.fromScale(0, WIN_Y), UDim2.fromScale(WIN_X, WIN_H))
metalPanel("Right", UDim2.fromScale(WIN_X + WIN_W, WIN_Y), UDim2.fromScale(1 - WIN_X - WIN_W, WIN_H))
local ventEdge = Instance.new("Frame")
ventEdge.Name = "VentEdge"
ventEdge.Position = UDim2.fromScale(WIN_X, WIN_Y)
ventEdge.Size = UDim2.fromScale(WIN_W, WIN_H)
ventEdge.BackgroundTransparency = 1
ventEdge.Parent = ventView
local edgeStroke = Instance.new("UIStroke"); edgeStroke.Color = Color3.fromRGB(24, 16, 36); edgeStroke.Thickness = 4; edgeStroke.Parent = ventEdge
for i = 1, 3 do
	local slat = metalPanel("Slat" .. i, UDim2.fromScale(WIN_X, WIN_Y + WIN_H * i / 4 - 0.014), UDim2.fromScale(WIN_W, 0.028))
	slat.BackgroundColor3 = Color3.fromRGB(70, 54, 104)
	slat:FindFirstChildOfClass("UIGradient").Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(90, 90, 90))
end
local ventHint = Instance.new("TextLabel")
ventHint.Name = "Hint"
ventHint.AnchorPoint = Vector2.new(0.5, 0)
ventHint.Position = UDim2.fromScale(0.5, WIN_Y + WIN_H + 0.04)
ventHint.Size = UDim2.fromScale(0.6, 0.045)
ventHint.BackgroundTransparency = 1
ventHint.Font = Enum.Font.SourceSansSemibold
ventHint.TextScaled = true
ventHint.TextColor3 = Color3.fromRGB(220, 205, 240)
ventHint.Text = "Shh... you're in a locker. Wait for the Guard to get busy, then press SPACE or E (or tap Sneak out)."
ventHint.Parent = ventView

-- top bar: status and time
local bar = Instance.new("Frame")
bar.Name = "StatusBar"
bar.AnchorPoint = Vector2.new(0.5, 0)
bar.Position = UDim2.new(0.5, 0, 0, 42)
bar.Size = UDim2.new(0.5, 0, 0, 38)
bar.BackgroundColor3 = PLUM
bar.Visible = false
bar.Parent = gui
rounded(bar, 0.35)
local barMax = Instance.new("UISizeConstraint"); barMax.MaxSize = Vector2.new(620, 38); barMax.Parent = bar
local stroke = Instance.new("UIStroke"); stroke.Color = GOLD; stroke.Thickness = 2; stroke.Parent = bar

local timeLabel = Instance.new("TextLabel")
timeLabel.Name = "Time"
timeLabel.BackgroundTransparency = 1
timeLabel.Position = UDim2.fromScale(0.02, 0.1)
timeLabel.Size = UDim2.fromScale(0.16, 0.8)
timeLabel.Font = Enum.Font.SourceSansBold
timeLabel.TextScaled = true
timeLabel.TextColor3 = GOLD
timeLabel.Parent = bar

local statusLabel = Instance.new("TextLabel")
statusLabel.Name = "Status"
statusLabel.BackgroundTransparency = 1
statusLabel.Position = UDim2.fromScale(0.2, 0.15)
statusLabel.Size = UDim2.fromScale(0.78, 0.7)
statusLabel.Font = Enum.Font.SourceSansSemibold
statusLabel.TextScaled = true
statusLabel.TextColor3 = Color3.new(1, 1, 1)
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.Parent = bar

-- your role this round
local roleLabel = Instance.new("TextLabel")
roleLabel.Name = "Role"
roleLabel.AnchorPoint = Vector2.new(0.5, 0)
roleLabel.Position = UDim2.new(0.5, 0, 0, 86)
roleLabel.Size = UDim2.new(0.4, 0, 0, 28)
roleLabel.Font = Enum.Font.SourceSansBold
roleLabel.TextScaled = true
roleLabel.TextColor3 = Color3.new(1, 1, 1)
roleLabel.Visible = false
roleLabel.Parent = gui
rounded(roleLabel, 0.5)
local roleMax = Instance.new("UISizeConstraint"); roleMax.MaxSize = Vector2.new(480, 28); roleMax.Parent = roleLabel

-- "Sneak out" button while hiding
local sneak = Instance.new("TextButton")
sneak.Name = "SneakOutButton"
sneak.AnchorPoint = Vector2.new(0.5, 1)
sneak.Position = UDim2.new(0.5, 0, 1, -40)
sneak.Size = UDim2.new(0.28, 0, 0, 56)
sneak.BackgroundColor3 = Color3.fromRGB(60, 170, 90)
sneak.Font = Enum.Font.SourceSansBold
sneak.TextScaled = true
sneak.TextColor3 = Color3.new(1, 1, 1)
sneak.Text = "Sneak out"
sneak.Visible = false
sneak.Parent = gui
rounded(sneak, 0.3)
local sneakMax = Instance.new("UISizeConstraint"); sneakMax.MaxSize = Vector2.new(320, 56); sneakMax.MinSize = Vector2.new(170, 48); sneakMax.Parent = sneak
local sneakStroke = Instance.new("UIStroke"); sneakStroke.Color = Color3.new(1, 1, 1); sneakStroke.Thickness = 2; sneakStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; sneakStroke.Parent = sneak
local function sneakOut()
	if player:GetAttribute("TagHidden") == true then TagAction:FireServer("SneakOut") end
end
sneak.Activated:Connect(sneakOut)
-- keyboard and controller: Space, E or the A button also sneak out
local SNEAK_KEYS = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.E] = true, [Enum.KeyCode.ButtonA] = true }
UserInputService.InputBegan:Connect(function(input)
	if SNEAK_KEYS[input.KeyCode] then sneakOut() end
end)

-- big message in the middle of the screen
local flash = Instance.new("TextLabel")
flash.Name = "Flash"
flash.AnchorPoint = Vector2.new(0.5, 0.5)
flash.Position = UDim2.fromScale(0.5, 0.3)
flash.Size = UDim2.fromScale(0.7, 0.07)
flash.BackgroundTransparency = 1
flash.Font = Enum.Font.SourceSansBold
flash.TextScaled = true
flash.TextColor3 = Color3.new(1, 1, 1)
flash.TextStrokeTransparency = 0.2
flash.Visible = false
flash.Parent = gui

------------------------------------------------------------------------
local function myRole()
	return player:GetAttribute("TagRole")
end

-- show the tag screens only in the hallway, or while you're in a round
local function inHallway()
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local p = root.Position
	return math.abs(p.X) <= 10 and p.Z >= -60 and p.Z <= 61
end

local function relevant()
	return myRole() ~= nil or inHallway()
end

local flashToken = 0
TagMessage.OnClientEvent:Connect(function(text, kind)
	if not relevant() then return end
	flashToken += 1
	local my = flashToken
	flash.Text = text
	flash.TextStrokeColor3 = KIND_COLORS[kind] or Color3.new(0, 0, 0)
	flash.TextTransparency = 0
	flash.TextStrokeTransparency = 0.2
	flash.Visible = true
	task.delay(2.6, function()
		if flashToken ~= my then return end
		local info = TweenInfo.new(0.5)
		TweenService:Create(flash, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.delay(0.5, function() if flashToken == my then flash.Visible = false end end)
	end)
end)

-- show only the locker prompts this player can use right now
local function updatePrompts()
	local role, phase = myRole(), folder:GetAttribute("Phase")
	local hidden = player:GetAttribute("TagHidden") == true
	local canHide = role == "Student" and not hidden and (phase == "Hide" or phase == "Search")
	local canOpen = role == "Guard" and phase == "Search"
	for _, pr in ipairs(CollectionService:GetTagged("TagLockerPrompt")) do
		local locker = pr.Parent and pr.Parent.Parent
		local opened = locker and locker:GetAttribute("Opened") == true
		local kind = pr:GetAttribute("LockerPrompt")
		local want = (kind == "Hide" and canHide or kind == "Open" and canOpen) and not opened
		if pr.Enabled ~= want then pr.Enabled = want end
	end
end

-- while hiding, look out through the vent (first person). Only YOUR screen
-- hides your own locker and shows the vent view; everyone else sees a closed locker.
local savedZoom
local peekParts = {}
local function myLocker()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local lockers = workspace:FindFirstChild("School") and workspace.School.Hallway:FindFirstChild("Lockers")
	if not (root and lockers) then return nil end
	local best, bestD
	for _, m in ipairs(lockers:GetChildren()) do
		local body = m:FindFirstChild("LockerBody")
		if body then
			local d = (body.Position - root.Position).Magnitude
			if not bestD or d < bestD then best, bestD = m, d end
		end
	end
	return best
end
local function updateHiding()
	local hidden = player:GetAttribute("TagHidden") == true
	sneak.Visible = hidden
	ventView.Visible = hidden
	-- big messages go under the vent while hiding, so they don't block your view
	flash.Position = hidden and UDim2.fromScale(0.5, 0.66) or UDim2.fromScale(0.5, 0.3)
	for _, p in ipairs(peekParts) do p.LocalTransparencyModifier = 0 end
	peekParts = {}
	if hidden then
		local locker = myLocker()
		if locker then
			for _, p in ipairs(locker:GetDescendants()) do
				if p:IsA("BasePart") then
					p.LocalTransparencyModifier = 1
					table.insert(peekParts, p)
				end
			end
			-- face out into the hallway
			local body = locker:FindFirstChild("LockerBody")
			local cam = workspace.CurrentCamera
			if body and cam then
				local eye = Vector3.new(body.Position.X, 4.8, body.Position.Z)
				cam.CFrame = CFrame.lookAt(eye, Vector3.new(0, 4.5, body.Position.Z))
			end
		end
	end
	if hidden and not savedZoom then
		savedZoom = { player.CameraMinZoomDistance, player.CameraMaxZoomDistance }
		player.CameraMaxZoomDistance = 0.5
		player.CameraMinZoomDistance = 0.5
	elseif not hidden and savedZoom then
		player.CameraMinZoomDistance = savedZoom[1]
		player.CameraMaxZoomDistance = savedZoom[2]
		savedZoom = nil
	end
end
player:GetAttributeChangedSignal("TagHidden"):Connect(function()
	updatePrompts()
	task.delay(0.2, updateHiding)   -- give the move into the locker a moment to arrive
end)

local function refreshRole()
	local role = myRole()
	local info = role and ROLES[role]
	if info then
		roleLabel.Text = info[1]
		roleLabel.BackgroundColor3 = info[2]
		roleLabel.Visible = true
	else
		roleLabel.Visible = false
	end
	updatePrompts()
end
player:GetAttributeChangedSignal("TagRole"):Connect(refreshRole)
folder:GetAttributeChangedSignal("Phase"):Connect(updatePrompts)
refreshRole()
updateHiding()

-- keep the screens up to date
while true do
	local show = relevant()
	bar.Visible = show
	local t = folder:GetAttribute("TimeLeft") or -1
	if show then
		statusLabel.Text = folder:GetAttribute("Status") or ""
		timeLabel.Text = (t >= 0) and string.format("%d:%02d", math.floor(t / 60), t % 60) or "TAG"
	end
	if not show then roleLabel.Visible = false elseif myRole() then roleLabel.Visible = true end

	local blind = myRole() == "Guard" and folder:GetAttribute("Phase") == "Hide"
	blindfold.Visible = blind
	if blind then blindText.Text = "Eyes closed! Counting... " .. math.max(t, 0) end

	updatePrompts()
	task.wait(0.25)
end
