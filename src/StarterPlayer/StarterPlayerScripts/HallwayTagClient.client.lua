--[[
  HallwayTagClient  (LocalScript in StarterPlayer > StarterPlayerScripts)
  ---------------------------------------------------------------
  What each player SEES for the Hall Monitor tag game:
  - a bar at the top with the round status and the time left
  - a badge saying your job this round (Hall Monitor, Student, or Detention)
  - big short messages like "Caught!" or "Time's up!"
  It only shows these when you're in the hallway or playing a round.
  It also hides the "High-five!" prompt from anyone who isn't a free student.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local folder = ReplicatedStorage:WaitForChild("HallwayTag")
local TagMessage = folder:WaitForChild("TagMessage")

local PLUM = Color3.fromRGB(92, 38, 76)
local GOLD = Color3.fromRGB(236, 204, 130)
local KIND_COLORS = {
	alert = Color3.fromRGB(220, 60, 70), caught = Color3.fromRGB(70, 140, 230), monitor = Color3.fromRGB(220, 60, 70),
	good = Color3.fromRGB(60, 170, 90), win = Color3.fromRGB(214, 160, 40), info = Color3.fromRGB(90, 90, 100),
}
local ROLES = {
	Monitor = { "HALL MONITOR: tag every student!", Color3.fromRGB(220, 50, 60) },
	Runner = { "STUDENT: don't get caught! High-five caught friends.", Color3.fromRGB(60, 170, 90) },
	Detention = { "DETENTION: wait for a friend's high-five!", Color3.fromRGB(70, 140, 230) },
}

local gui = Instance.new("ScreenGui")
gui.Name = "HallwayTagUI"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function rounded(obj, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(r or 0.3, 0)
	c.Parent = obj
end

-- top bar: status and time
local bar = Instance.new("Frame")
bar.Name = "StatusBar"
bar.AnchorPoint = Vector2.new(0.5, 0)
bar.Position = UDim2.new(0.5, 0, 0, 6)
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
roleLabel.Position = UDim2.new(0.5, 0, 0, 50)
roleLabel.Size = UDim2.new(0.4, 0, 0, 28)
roleLabel.Font = Enum.Font.SourceSansBold
roleLabel.TextScaled = true
roleLabel.TextColor3 = Color3.new(1, 1, 1)
roleLabel.Visible = false
roleLabel.Parent = gui
rounded(roleLabel, 0.5)
local roleMax = Instance.new("UISizeConstraint"); roleMax.MaxSize = Vector2.new(480, 28); roleMax.Parent = roleLabel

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

-- the "High-five!" prompt is only for free students
local function updatePrompt(prompt)
	prompt.Enabled = (myRole() == "Runner")
end
local function updateAllPrompts()
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("ProximityPrompt") and d:GetAttribute("TagRescue") then updatePrompt(d) end
	end
end
workspace.DescendantAdded:Connect(function(d)
	if d:IsA("ProximityPrompt") then
		task.defer(function()
			if d:GetAttribute("TagRescue") then updatePrompt(d) end
		end)
	end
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
	updateAllPrompts()
end
player:GetAttributeChangedSignal("TagRole"):Connect(refreshRole)
refreshRole()

-- keep the top bar up to date
while true do
	local show = relevant()
	bar.Visible = show
	if show then
		statusLabel.Text = folder:GetAttribute("Status") or ""
		local t = folder:GetAttribute("TimeLeft") or -1
		timeLabel.Text = (t >= 0) and string.format("%d:%02d", math.floor(t / 60), t % 60) or "TAG"
	end
	if not show then roleLabel.Visible = false elseif myRole() then roleLabel.Visible = true end
	task.wait(0.25)
end
