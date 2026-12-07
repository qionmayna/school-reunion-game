--[[
  QuietPleaseClient  (LocalScript in StarterPlayerScripts)
  The screen for "Quiet Please!":
   - top banner: READING (sneak) / Hmm...? / FREEZE!, time left and points
   - countdown when you stand on the mat
   - Tiptoe: hold C, or tap the Tiptoe button (phones)
   - messages and the end-of-round results
  The rules live in ServerScriptService.QuietPleaseServer.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local folder = ReplicatedStorage:WaitForChild("QuietPlease")
local Config = require(folder:WaitForChild("QuietConfig"))
local QuietEvent = folder:WaitForChild("QuietEvent")

local gui = Instance.new("ScreenGui")
gui.Name = "QuietPleaseGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(p, r)
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 12); c.Parent = p
end
local function stroke(p, color, t)
	local s = Instance.new("UIStroke"); s.Color = color; s.Thickness = t or 2; s.Parent = p
end
local function text(parent, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = Color3.new(1, 1, 1)
	for k, v in pairs(props) do l[k] = v end
	l.Parent = parent
	return l
end

-- Top banner -----------------------------------------------------------
local banner = Instance.new("Frame")
banner.Name = "Banner"
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0, 8)
banner.Size = UDim2.fromOffset(440, 86)
banner.BackgroundColor3 = Color3.fromRGB(40, 110, 70)
banner.Visible = false
banner.Parent = gui
corner(banner, 16)
stroke(banner, Color3.fromRGB(255, 255, 255), 3)
local phaseLabel = text(banner, { Size = UDim2.new(1, -20, 0, 46), Position = UDim2.fromOffset(10, 4), Text = "" })
local infoLabel = text(banner, { Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 54), Text = "", TextColor3 = Color3.fromRGB(255, 245, 220) })

local PHASE_COLORS = {
	Read = Color3.fromRGB(40, 120, 70),
	Warn = Color3.fromRGB(200, 150, 30),
	Look = Color3.fromRGB(190, 40, 50),
}
local PHASE_TEXT = {
	Read = "📖 " .. Config.TEXT.Read,
	Warn = "🤔 " .. Config.TEXT.Warn,
	Look = "👀 " .. Config.TEXT.Look,
}

-- Countdown -------------------------------------------------------------
local countLabel = text(gui, {
	Name = "Countdown", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.35),
	Size = UDim2.fromOffset(520, 120), Text = "", Visible = false, TextStrokeTransparency = 0.2,
	TextColor3 = Color3.fromRGB(170, 255, 190),
})

-- Toasts ----------------------------------------------------------------
local toastFrame = Instance.new("Frame")
toastFrame.AnchorPoint = Vector2.new(0.5, 1)
toastFrame.Position = UDim2.new(0.5, 0, 1, -70)
toastFrame.Size = UDim2.fromOffset(560, 46)
toastFrame.BackgroundColor3 = Color3.fromRGB(25, 30, 40)
toastFrame.BackgroundTransparency = 0.15
toastFrame.Visible = false
toastFrame.Parent = gui
corner(toastFrame, 12)
local toastLabel = text(toastFrame, { Size = UDim2.new(1, -20, 1, -10), Position = UDim2.fromOffset(10, 5), Text = "" })
local toastId = 0
local function toast(msg, color)
	toastId += 1
	local id = toastId
	toastLabel.Text = msg
	toastLabel.TextColor3 = color or Color3.new(1, 1, 1)
	toastFrame.Visible = true
	task.delay(3.5, function()
		if toastId == id then toastFrame.Visible = false end
	end)
end

-- Red flash when caught -------------------------------------------------
local flash = Instance.new("Frame")
flash.Size = UDim2.fromScale(1, 1)
flash.BackgroundColor3 = Color3.fromRGB(255, 60, 60)
flash.BackgroundTransparency = 1
flash.BorderSizePixel = 0
flash.ZIndex = 0
flash.Parent = gui

-- Tiptoe ----------------------------------------------------------------
local tiptoeButton = Instance.new("TextButton")
tiptoeButton.Name = "Tiptoe"
tiptoeButton.AnchorPoint = Vector2.new(1, 1)
tiptoeButton.Position = UDim2.new(1, -16, 1, -150)
tiptoeButton.Size = UDim2.fromOffset(150, 56)
tiptoeButton.BackgroundColor3 = Color3.fromRGB(90, 70, 140)
tiptoeButton.Font = Enum.Font.FredokaOne
tiptoeButton.TextScaled = true
tiptoeButton.TextColor3 = Color3.new(1, 1, 1)
tiptoeButton.Text = "🤫 Tiptoe (C)"
tiptoeButton.Visible = false
tiptoeButton.Parent = gui
corner(tiptoeButton, 14)
stroke(tiptoeButton, Color3.fromRGB(255, 255, 255), 2)

local holdingC = false
local toggled = false
local changedSpeed = false

local function inGame()
	return player:GetAttribute("QP_InGame") == true
end

local function tiptoeing()
	return holdingC or toggled
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.C then holdingC = true end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.C then holdingC = false end
end)
tiptoeButton.Activated:Connect(function()
	toggled = not toggled
end)

RunService.Heartbeat:Connect(function()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	if inGame() then
		hum.WalkSpeed = tiptoeing() and Config.TIPTOE_SPEED or Config.NORMAL_SPEED
		changedSpeed = true
	elseif changedSpeed then
		hum.WalkSpeed = Config.NORMAL_SPEED
		changedSpeed = false
		toggled = false
	end
	tiptoeButton.BackgroundColor3 = tiptoeing() and Color3.fromRGB(150, 110, 230) or Color3.fromRGB(90, 70, 140)
	tiptoeButton.Text = tiptoeing() and "🤫 Tiptoeing..." or "🤫 Tiptoe (C)"
end)

-- Results ---------------------------------------------------------------
local results = Instance.new("Frame")
results.AnchorPoint = Vector2.new(0.5, 0.5)
results.Position = UDim2.fromScale(0.5, 0.45)
results.Size = UDim2.fromOffset(380, 320)
results.BackgroundColor3 = Color3.fromRGB(40, 70, 55)
results.Visible = false
results.Parent = gui
corner(results, 18)
stroke(results, Color3.fromRGB(255, 230, 150), 3)
text(results, { Size = UDim2.new(1, -20, 0, 44), Position = UDim2.fromOffset(10, 8), Text = "🤫 Quiet Please! Results", TextColor3 = Color3.fromRGB(255, 230, 150) })
local winLabel = text(results, { Size = UDim2.new(1, -20, 0, 28), Position = UDim2.fromOffset(10, 54), Text = "" })
local rows = Instance.new("Frame")
rows.BackgroundTransparency = 1
rows.Position = UDim2.fromOffset(20, 90)
rows.Size = UDim2.new(1, -40, 1, -150)
rows.Parent = results
local layout = Instance.new("UIListLayout"); layout.Padding = UDim.new(0, 4); layout.Parent = rows
local closeBtn = Instance.new("TextButton")
closeBtn.AnchorPoint = Vector2.new(0.5, 1)
closeBtn.Position = UDim2.new(0.5, 0, 1, -12)
closeBtn.Size = UDim2.fromOffset(140, 40)
closeBtn.BackgroundColor3 = Color3.fromRGB(255, 220, 120)
closeBtn.Font = Enum.Font.FredokaOne
closeBtn.TextScaled = true
closeBtn.Text = "OK"
closeBtn.Parent = results
corner(closeBtn, 10)
closeBtn.Activated:Connect(function() results.Visible = false end)

local function showResults(list, winners, minBooks)
	for _, c in ipairs(rows:GetChildren()) do
		if c:IsA("TextLabel") then c:Destroy() end
	end
	for i, r in ipairs(list) do
		text(rows, { Size = UDim2.new(1, 0, 0, 26), Text = ("%d. %s  -  %d pts"):format(i, r.name, r.score), TextXAlignment = Enum.TextXAlignment.Left })
	end
	if #winners > 0 then
		winLabel.Text = "🏆 Winner: " .. table.concat(winners, ", ")
	else
		winLabel.Text = ("No winner (need %d points)"):format(minBooks)
	end
	results.Visible = true
	task.delay(10, function() results.Visible = false end)
end

QuietEvent.OnClientEvent:Connect(function(kind, a, b, c)
	if kind == "Toast" then
		toast(a, b)
	elseif kind == "Caught" then
		flash.BackgroundTransparency = 0.45
		TweenService:Create(flash, TweenInfo.new(0.8), { BackgroundTransparency = 1 }):Play()
	elseif kind == "Returned" then
		local id = Config.SOUNDS and Config.SOUNDS.Returned
		if id and id ~= 0 then
			local snd = Instance.new("Sound")
			snd.SoundId = "rbxassetid://" .. id
			snd.Volume = 0.5
			snd.Parent = gui
			snd.Ended:Connect(function() snd:Destroy() end)
			snd:Play()
		end
		local t = TweenService:Create(banner, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true), { Size = UDim2.fromOffset(470, 92) })
		t:Play()
	elseif kind == "Results" then
		showResults(a, b, c)
	end
end)

-- Banner + countdown refresh --------------------------------------------
local function onMat()
	local zone = workspace:FindFirstChild("GameplayMarkers") and workspace.GameplayMarkers:FindFirstChild("QuietPlease")
	zone = zone and zone:FindFirstChild("JoinZone")
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not zone or not root then return false end
	local rel = zone.CFrame:PointToObjectSpace(root.Position)
	return math.abs(rel.X) <= zone.Size.X / 2 and math.abs(rel.Y) <= zone.Size.Y / 2 and math.abs(rel.Z) <= zone.Size.Z / 2
end

local function refresh()
	local state = folder:GetAttribute("State")
	if state == "Countdown" and onMat() then
		countLabel.Visible = true
		countLabel.Text = ("Quiet Please! starts in %d..."):format(folder:GetAttribute("Countdown") or 0)
	else
		countLabel.Visible = false
	end

	local playing = inGame()
	banner.Visible = playing
	tiptoeButton.Visible = playing
	if not playing then return end
	local phase = folder:GetAttribute("Phase") or "Read"
	banner.BackgroundColor3 = PHASE_COLORS[phase] or PHASE_COLORS.Read
	phaseLabel.Text = PHASE_TEXT[phase] or ""
	local left = folder:GetAttribute("TimeLeft") or 0
	local carry = player:GetAttribute("QP_Carrying") or 0
	local carryText = ""
	if carry > 1 then carryText = "  |  Carrying: GOLDEN book!"
	elseif carry == 1 then carryText = "  |  Carrying: a book" end
	infoLabel.Text = ("⏱ %d:%02d   |   Points: %d%s"):format(left // 60, left % 60, player:GetAttribute("QP_Score") or 0, carryText)
end

while true do
	refresh()
	task.wait(0.1)
end
