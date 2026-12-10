--[[
  DevPanelClient  (LocalScript in StarterPlayerScripts)
  ---------------------------------------------------------------
  The 🛠 Dev panel screen. The button only shows for the game's owner
  (and in Studio); DevPanelServer decides who that is and checks
  every server button again.

  What's inside:
   - INFO: where you are, your titles, DJ booth status, players, place version
   - TELEPORT: jump to any part of the campus
   - MOVE: walk speed and Fly (Space = up, Shift = down)
   - TITLES: give yourself every title, or reset titles and progress
   - DJ BOOTH: force unlock / lock / normal rules, skip the song
   - PLAYER: heal, respawn
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local devFolder = ReplicatedStorage:WaitForChild("DevPanel", 30)
if not devFolder then return end
local request = devFolder:WaitForChild("Request")

-- wait until the server says whether we're a dev
while player:GetAttribute("IsDev") == nil do task.wait(0.2) end
if player:GetAttribute("IsDev") ~= true then return end

local PLUM = Color3.fromRGB(46, 30, 52)
local PLUM_LIGHT = Color3.fromRGB(78, 52, 84)
local GOLD = Color3.fromRGB(232, 190, 72)
local CREAM = Color3.fromRGB(250, 240, 220)
local GREEN = Color3.fromRGB(60, 160, 90)
local RED = Color3.fromRGB(190, 55, 60)

local TELEPORTS = {
	{ "Lobby (spawn)",    Vector3.new(0, 5, 100) },
	{ "Photobooth",       Vector3.new(22, 5, 82) },
	{ "Hallway",          Vector3.new(0, 5, 0) },
	{ "Canteen",          Vector3.new(-27, 5, 0) },
	{ "Library",          Vector3.new(35, 5, 30) },
	{ "Classrooms",       Vector3.new(30, 5, -15) },
	{ "Gardens",          Vector3.new(0, 5, -75) },
	{ "Court / Patintero", Vector3.new(0, 5, -100) },
	{ "Party Stage",      Vector3.new(-120, 6, -6) },
	{ "DJ Booth",         Vector3.new(-120, 7, -36.5) },
	{ "Pageant Lawn",     Vector3.new(88, 4, -100) },
	{ "School Entrance",  Vector3.new(0, 4, -164) },
	{ "Cleaners' Duty",   Vector3.new(31, 5, -192) },
	{ "School 2nd Floor", Vector3.new(20, 18, -184) },
}

------------------------------------------------------------------ small UI helpers
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function round(o, r) new("UICorner", { CornerRadius = UDim.new(0, r) }, o) end

local gui = new("ScreenGui", { Name = "DevPanelGui", ResetOnSpawn = false, DisplayOrder = 20 }, player:WaitForChild("PlayerGui"))

local devButton = new("TextButton", { Name = "DevButton", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 158),
	Size = UDim2.fromOffset(110, 36), BackgroundColor3 = Color3.fromRGB(40, 40, 48), Font = Enum.Font.GothamBlack,
	TextScaled = true, TextColor3 = GOLD, Text = "🛠 Dev" }, gui)
round(devButton, 10)
new("UIStroke", { Color = GOLD, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, devButton)
new("UIPadding", { PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7) }, devButton)
-- join the button list on the left (LegendsClient's Hud), so buttons never overlap
task.spawn(function()
	local legends = player.PlayerGui:WaitForChild("LegendsGui", 20)
	local hud = legends and legends:WaitForChild("Hud", 10)
	if hud and devButton.Parent then
		devButton.AnchorPoint = Vector2.new(0, 0)
		devButton.Position = UDim2.new()
		devButton.LayoutOrder = 20
		devButton.Parent = hud
	end
end)

local panel = new("Frame", { Name = "DevPanel", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 182, 0.5, 0),
	Size = UDim2.fromOffset(330, 470), BackgroundColor3 = PLUM, Visible = false }, gui)
round(panel, 14)
new("UIStroke", { Color = GOLD, Thickness = 3 }, panel)
new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -100, 0, 26), Font = Enum.Font.GothamBlack,
	TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD, Text = "🛠 DEV PANEL" }, panel)
local closeBtn = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(70, 28),
	BackgroundColor3 = PLUM_LIGHT, Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = CREAM, Text = "Close" }, panel)
round(closeBtn, 8)
new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, closeBtn)

local status = new("TextLabel", { Name = "Status", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -8), Size = UDim2.new(1, -28, 0, 20),
	BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD, Text = "" }, panel)

local list = new("ScrollingFrame", { Position = UDim2.fromOffset(10, 42), Size = UDim2.new(1, -20, 1, -76), BackgroundTransparency = 1,
	BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = GOLD, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, panel)
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)
new("UIPadding", { PaddingRight = UDim.new(0, 10) }, list)

local order = 0
local function nextOrder() order += 1 return order end

local function say(text, good)
	status.Text = text
	status.TextColor3 = good == false and Color3.fromRGB(255, 140, 140) or GOLD
end

local function heading(text)
	new("TextLabel", { LayoutOrder = nextOrder(), BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20), Font = Enum.Font.GothamBlack,
		TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD, Text = text }, list)
end

-- a row of buttons; each item is { label, function, color }
local function buttonRow(items, height)
	local row = new("Frame", { LayoutOrder = nextOrder(), BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height or 32) }, list)
	new("UIGridLayout", { CellSize = UDim2.new(1 / #items, -5, 1, 0), CellPadding = UDim2.fromOffset(5, 0), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	local made = {}
	for i, it in ipairs(items) do
		local b = new("TextButton", { Name = it[1], LayoutOrder = i, BackgroundColor3 = it[3] or PLUM_LIGHT, Font = Enum.Font.GothamBold,
			TextScaled = true, TextColor3 = CREAM, Text = it[1] }, row)
		round(b, 8)
		new("UIPadding", { PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, b)
		b.Activated:Connect(it[2])
		made[i] = b
	end
	return made
end

local function server(action, arg)
	local ok, good, msg = pcall(request.InvokeServer, request, action, arg)
	if not ok then say("Server didn't answer", false) return end
	say(msg or (good and "Done" or "Didn't work"), good)
end

------------------------------------------------------------------ INFO
heading("INFO")
local info = new("TextLabel", { LayoutOrder = nextOrder(), BackgroundColor3 = Color3.fromRGB(30, 20, 36), Size = UDim2.new(1, 0, 0, 74),
	Font = Enum.Font.Code, TextSize = 14, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
	TextColor3 = CREAM, Text = "" }, list)
round(info, 8)
new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, info)

------------------------------------------------------------------ TELEPORT
heading("TELEPORT")
for i = 1, #TELEPORTS, 2 do
	local items = {}
	for j = i, math.min(i + 1, #TELEPORTS) do
		local name, pos = TELEPORTS[j][1], TELEPORTS[j][2]
		table.insert(items, { name, function()
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if not root then return end
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = CFrame.new(pos) * root.CFrame.Rotation
			say("Teleported to " .. name)
		end })
	end
	buttonRow(items)
end

------------------------------------------------------------------ MOVE
heading("MOVE")
local function setSpeed(s)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed = s end
	say("Walk speed " .. s)
end
buttonRow({ { "Speed 16", function() setSpeed(16) end }, { "Speed 32", function() setSpeed(32) end }, { "Speed 64", function() setSpeed(64) end } })

local flying = false
local flyParts = {}
local flyConn
local function stopFly()
	flying = false
	if flyConn then flyConn:Disconnect() flyConn = nil end
	for _, o in ipairs(flyParts) do o:Destroy() end
	flyParts = {}
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum.PlatformStand = false end
end
local flyButton
local function startFly()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and hum) then return end
	flying = true
	local bv = Instance.new("BodyVelocity")
	bv.MaxForce = Vector3.new(1e6, 1e6, 1e6)
	bv.Velocity = Vector3.zero
	bv.Parent = root
	local bg = Instance.new("BodyGyro")
	bg.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
	bg.P = 2e4
	bg.CFrame = root.CFrame
	bg.Parent = root
	flyParts = { bv, bg }
	hum.PlatformStand = true
	flyConn = RunService.RenderStepped:Connect(function()
		if not bv.Parent then stopFly() return end
		local cam = workspace.CurrentCamera
		local move = hum.MoveDirection * 60
		local up = 0
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then up += 40 end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then up -= 40 end
		bv.Velocity = move + Vector3.new(0, up, 0)
		local look = cam.CFrame.LookVector
		bg.CFrame = CFrame.lookAt(root.Position, root.Position + Vector3.new(look.X, 0, look.Z))
	end)
end
flyButton = buttonRow({ { "Fly: Off", function()
	if flying then stopFly() else startFly() end
	flyButton.Text = flying and "Fly: On" or "Fly: Off"
	flyButton.BackgroundColor3 = flying and GREEN or PLUM_LIGHT
	say(flying and "Flying! Space = up, Shift = down" or "Fly off")
end } })[1]
player.CharacterAdded:Connect(function()
	stopFly()
	flyButton.Text = "Fly: Off"
	flyButton.BackgroundColor3 = PLUM_LIGHT
end)

------------------------------------------------------------------ TITLES
heading("TITLES (your real saved progress)")
local resetArmed = 0
local resetBtn
resetBtn = buttonRow({
	{ "Give all titles", function() server("GrantAllTitles") end, GREEN },
	{ "Reset titles", function()
		if os.clock() - resetArmed > 4 then
			resetArmed = os.clock()
			resetBtn.Text = "Tap again!"
			say("Tap again within 4 seconds to reset titles AND progress", false)
			task.delay(4, function() resetBtn.Text = "Reset titles" end)
			return
		end
		resetArmed = 0
		resetBtn.Text = "Reset titles"
		server("ResetTitles")
	end, RED },
})[2]

------------------------------------------------------------------ DJ BOOTH
heading("DJ BOOTH (just for you, this visit)")
buttonRow({
	{ "Unlock", function() server("DJForce", "unlock") end, GREEN },
	{ "Lock", function() server("DJForce", "lock") end, RED },
	{ "Normal", function() server("DJForce", "normal") end },
	{ "Next song", function() server("DJNext") end },
})

------------------------------------------------------------------ PAGEANT
heading("MUSE & ESCORT (your real saved votes)")
buttonRow({
	{ "Finish task", function() server("Pageant", "CompleteTask") end, GREEN },
	{ "Clear today", function() server("Pageant", "ResetToday") end, RED },
})
buttonRow({
	{ "Crown preview", function() server("Pageant", "CrownMe") end },
	{ "Coronation FX", function() server("Pageant", "Coronation") end },
})

------------------------------------------------------------------ PLAYER
heading("PLAYER")
buttonRow({ { "Heal", function() server("Heal") end }, { "Respawn", function() server("Respawn") end } })

------------------------------------------------------------------ open / close + live info
devButton.Activated:Connect(function() panel.Visible = not panel.Visible end)
closeBtn.Activated:Connect(function() panel.Visible = false end)

task.spawn(function()
	while true do
		if panel.Visible then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local p = root and root.Position
			local dj = ReplicatedStorage:FindFirstChild("PartyDJ")
			local need = dj and dj:GetAttribute("TitlesNeeded") or 5
			info.Text = string.format("Position  %s\nTitles    %d (DJ needs %d)\nDJ booth  %s%s\nPlayers   %d   Place v%d",
				p and string.format("%.0f, %.0f, %.0f", p.X, p.Y, p.Z) or "-",
				player:GetAttribute("TitlesEarned") or 0, need,
				player:GetAttribute("DJUnlocked") and "unlocked" or "locked",
				player:GetAttribute("DJOverride") and (" (forced " .. player:GetAttribute("DJOverride") .. ")") or "",
				#Players:GetPlayers(), game.PlaceVersion)
		end
		task.wait(0.5)
	end
end)
