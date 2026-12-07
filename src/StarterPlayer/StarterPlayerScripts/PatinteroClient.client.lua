--[[
  PatinteroClient  (LocalScript in StarterPlayer > StarterPlayerScripts)
  ---------------------------------------------------------------
  What each player SEES and FEELS in "Patintero Dash":
  - a bar at the top with the match status, the time and the score
  - a badge with your team and job (Runner, Guard, Out)
  - big short messages like "GO!", "TAGGED!" or "Now run back HOME!"
  - as a GUARD, your character stays on your glowing line: you can only
    slide along it. (The server checks this too.)
  The bar only shows near the court or while you're in a match.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local folder = ReplicatedStorage:WaitForChild("Patintero")
local Config = require(folder:WaitForChild("PatinteroConfig"))
local PatMessage = folder:WaitForChild("PatMessage")
local F = Config.FIELD

local TEAL = Color3.fromRGB(24, 96, 92)
local GOLD = Color3.fromRGB(236, 204, 130)
local TEAM_COLORS = { Blue = Color3.fromRGB(60, 120, 230), Gold = Color3.fromRGB(214, 160, 40) }
local KIND_COLORS = {
	alert = Color3.fromRGB(220, 60, 70), out = Color3.fromRGB(220, 60, 70), good = Color3.fromRGB(60, 170, 90),
	win = Color3.fromRGB(214, 160, 40), info = Color3.fromRGB(90, 90, 100),
	blue = Color3.fromRGB(60, 120, 230), gold = Color3.fromRGB(214, 160, 40),
}
local LINE_NAMES = {}
for _, info in ipairs(Config.LINES) do LINE_NAMES[info.Name] = info end

local gui = Instance.new("ScreenGui")
gui.Name = "PatinteroUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local function rounded(obj, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(r or 0.3, 0)
	c.Parent = obj
end

-- top bar: time, status and score
local bar = Instance.new("Frame")
bar.Name = "StatusBar"
bar.AnchorPoint = Vector2.new(0.5, 0)
bar.Position = UDim2.new(0.5, 0, 0, 42)
bar.Size = UDim2.new(0.56, 0, 0, 38)
bar.BackgroundColor3 = TEAL
bar.Visible = false
bar.Parent = gui
rounded(bar, 0.35)
local barMax = Instance.new("UISizeConstraint"); barMax.MaxSize = Vector2.new(700, 38); barMax.Parent = bar
local stroke = Instance.new("UIStroke"); stroke.Color = GOLD; stroke.Thickness = 2; stroke.Parent = bar

local function textLabel(name, x, w, color, font, align)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromScale(x, 0.12)
	l.Size = UDim2.fromScale(w, 0.76)
	l.Font = font
	l.TextScaled = true
	l.TextColor3 = color
	l.TextXAlignment = align or Enum.TextXAlignment.Center
	l.Parent = bar
	return l
end
local timeLabel = textLabel("Time", 0.02, 0.12, GOLD, Enum.Font.SourceSansBold)
local statusLabel = textLabel("Status", 0.16, 0.6, Color3.new(1, 1, 1), Enum.Font.SourceSansSemibold, Enum.TextXAlignment.Left)
local scoreLabel = textLabel("Score", 0.77, 0.21, GOLD, Enum.Font.SourceSansBold)

-- your team and job
local roleLabel = Instance.new("TextLabel")
roleLabel.Name = "Role"
roleLabel.AnchorPoint = Vector2.new(0.5, 0)
roleLabel.Position = UDim2.new(0.5, 0, 0, 86)
roleLabel.Size = UDim2.new(0.46, 0, 0, 28)
roleLabel.Font = Enum.Font.SourceSansBold
roleLabel.TextScaled = true
roleLabel.TextColor3 = Color3.new(1, 1, 1)
roleLabel.Visible = false
roleLabel.Parent = gui
rounded(roleLabel, 0.5)
local roleMax = Instance.new("UISizeConstraint"); roleMax.MaxSize = Vector2.new(560, 28); roleMax.Parent = roleLabel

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
	return player:GetAttribute("PatRole")
end

-- show the Patintero screens only near the court, or while you're in a match
local function nearCourt()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local p = root.Position
	return math.abs(p.X) <= 52 and p.Z <= -88 and p.Z >= -156
end
local function relevant()
	return myRole() ~= nil or nearCourt()
end

local flashToken = 0
PatMessage.OnClientEvent:Connect(function(text, kind)
	if not relevant() then return end
	flashToken += 1
	local my = flashToken
	flash.Text = text
	flash.TextStrokeColor3 = KIND_COLORS[kind] or Color3.new(0, 0, 0)
	flash.TextTransparency = 0
	flash.TextStrokeTransparency = 0.2
	flash.Visible = true
	task.delay(2.4, function()
		if flashToken ~= my then return end
		TweenService:Create(flash, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.delay(0.5, function() if flashToken == my then flash.Visible = false end end)
	end)
end)

local function refreshRole()
	local role, team = myRole(), player:GetAttribute("PatTeam")
	if not role then
		roleLabel.Visible = false
		return
	end
	local text
	if role == "Runner" then
		local goal = player:GetAttribute("PatGoal")
		text = goal == "Home" and "RUNNER: now run back HOME!" or "RUNNER: get past every line to the FAR END!"
	elseif role == "Guard" then
		text = "GUARD: stay on your purple line and tag the runners!"
	else
		text = "OUT: cheer for your team from the side"
	end
	roleLabel.Text = (team and (team:upper() .. " ") or "") .. text
	roleLabel.BackgroundColor3 = (role == "Out") and Color3.fromRGB(90, 90, 100) or (TEAM_COLORS[team] or TEAL)
	roleLabel.Visible = true
end
for _, a in ipairs({ "PatRole", "PatTeam", "PatGoal" }) do
	player:GetAttributeChangedSignal(a):Connect(refreshRole)
end
refreshRole()

-- guards: keep your character on your line every frame
RunService.Heartbeat:Connect(function()
	if myRole() ~= "Guard" or folder:GetAttribute("Phase") ~= "Play" then return end
	local info = LINE_NAMES[player:GetAttribute("PatLine") or ""]
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not (info and root) or root.Anchored then return end
	local p = root.Position
	local target, v = nil, root.AssemblyLinearVelocity
	if info.Axis == "X" then
		target = Vector3.new(info.Value, p.Y, math.clamp(p.Z, F.CENTER_Z - F.HALF_WIDTH, F.CENTER_Z + F.HALF_WIDTH))
		v = Vector3.new(0, v.Y, v.Z)
	else
		target = Vector3.new(math.clamp(p.X, info.Min or F.FAR_X, info.Max or F.HOME_X), p.Y, info.Value)
		v = Vector3.new(v.X, v.Y, 0)
	end
	if (target - p).Magnitude > 0.01 then
		root.CFrame = CFrame.new(target) * root.CFrame.Rotation
		root.AssemblyLinearVelocity = v
	end
end)

-- keep the screens up to date
while true do
	local show = relevant()
	bar.Visible = show
	if show then
		local t = folder:GetAttribute("TimeLeft") or -1
		statusLabel.Text = folder:GetAttribute("Status") or ""
		timeLabel.Text = (t >= 0) and string.format("%d:%02d", math.floor(t / 60), t % 60) or "DASH"
		scoreLabel.Text = ("BLUE %d - %d GOLD"):format(folder:GetAttribute("ScoreBlue") or 0, folder:GetAttribute("ScoreGold") or 0)
	end
	roleLabel.Visible = show and myRole() ~= nil
	task.wait(0.25)
end
