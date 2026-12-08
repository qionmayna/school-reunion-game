--[[
  CanteenClient  (LocalScript in StarterPlayerScripts)
  The canteen food menu. It opens when you press E ("Order Food") at
  Ate Nena or Manang Lorna. Pick a food and it goes into your hand.
  Click while holding it to take a bite (3 bites = eaten).
  It also shows small messages ("toasts") from CanteenNPCServer.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Canteen")
local openMenu = remotes:WaitForChild("OpenMenu")
local orderEvent = remotes:WaitForChild("Order")
local toastEvent = remotes:WaitForChild("Toast")
local menuValue = remotes:WaitForChild("Menu")

local COUNTER = Vector3.new(-65, 3, 0)
local CLOSE_DISTANCE = 22

local gui = Instance.new("ScreenGui")
gui.Name = "CanteenMenu"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = player:WaitForChild("PlayerGui")

-- Menu panel --------------------------------------------------------------
local panel = Instance.new("Frame")
panel.Name = "Menu"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(380, 390)
panel.BackgroundColor3 = Color3.fromRGB(255, 244, 220)
panel.Visible = false
panel.Parent = gui
do
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 16); c.Parent = panel
	local s = Instance.new("UIStroke"); s.Color = Color3.fromRGB(150, 90, 40); s.Thickness = 3; s.Parent = panel
end

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(0, 10)
title.Size = UDim2.new(1, 0, 0, 34)
title.Font = Enum.Font.FredokaOne
title.TextSize = 28
title.TextColor3 = Color3.fromRGB(150, 70, 30)
title.Text = "🍽 Canteen Menu"
title.Parent = panel

local sub = Instance.new("TextLabel")
sub.BackgroundTransparency = 1
sub.Position = UDim2.fromOffset(0, 44)
sub.Size = UDim2.new(1, 0, 0, 20)
sub.Font = Enum.Font.GothamMedium
sub.TextSize = 14
sub.TextColor3 = Color3.fromRGB(110, 80, 60)
sub.Text = "Pick one! It's free for batchmates :)"
sub.Parent = panel

local close = Instance.new("TextButton")
close.Name = "Close"
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -10, 0, 10)
close.Size = UDim2.fromOffset(34, 34)
close.BackgroundColor3 = Color3.fromRGB(220, 90, 80)
close.Font = Enum.Font.FredokaOne
close.TextSize = 20
close.TextColor3 = Color3.new(1, 1, 1)
close.Text = "X"
close.Parent = panel
do local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = close end

local grid = Instance.new("Frame")
grid.BackgroundTransparency = 1
grid.Position = UDim2.fromOffset(16, 74)
grid.Size = UDim2.new(1, -32, 1, -90)
grid.Parent = panel
local layout = Instance.new("UIGridLayout")
layout.CellSize = UDim2.fromOffset(108, 96)
layout.CellPadding = UDim2.fromOffset(8, 8)
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = grid

local currentLady = nil

local function hide() panel.Visible = false end
close.Activated:Connect(hide)

local index = 0
for entry in string.gmatch(menuValue.Value, "[^;]+") do
	local id, name, emoji = string.match(entry, "^([^|]+)|([^|]+)|(.+)$")
	if id then
		index += 1
		local b = Instance.new("TextButton")
		b.Name = id
		b.LayoutOrder = index
		b.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		b.AutoButtonColor = true
		b.Text = ""
		b.Parent = grid
		local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 12); c.Parent = b
		local s = Instance.new("UIStroke"); s.Color = Color3.fromRGB(230, 190, 140); s.Thickness = 2
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = b
		local e = Instance.new("TextLabel")
		e.BackgroundTransparency = 1
		e.Size = UDim2.new(1, 0, 0, 56)
		e.Position = UDim2.fromOffset(0, 4)
		e.TextSize = 40
		e.Font = Enum.Font.GothamBold
		e.Text = emoji
		e.Parent = b
		local n = Instance.new("TextLabel")
		n.BackgroundTransparency = 1
		n.Size = UDim2.new(1, -6, 0, 28)
		n.Position = UDim2.new(0, 3, 1, -32)
		n.TextScaled = true
		n.Font = Enum.Font.FredokaOne
		n.TextColor3 = Color3.fromRGB(110, 60, 30)
		n.Text = name
		n.Parent = b
		b.Activated:Connect(function()
			orderEvent:FireServer(id, currentLady)
			hide()
		end)
	end
end

openMenu.OnClientEvent:Connect(function(ladyName)
	currentLady = ladyName
	panel.Visible = true
end)

-- close the menu if you walk away from the counter
RunService.Heartbeat:Connect(function()
	if not panel.Visible then return end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp or (hrp.Position - COUNTER).Magnitude > CLOSE_DISTANCE then hide() end
end)

-- Toast messages ------------------------------------------------------------
local toast = Instance.new("TextLabel")
toast.Name = "Toast"
toast.AnchorPoint = Vector2.new(0.5, 1)
toast.Position = UDim2.new(0.5, 0, 1, -110)
toast.Size = UDim2.fromOffset(520, 44)
toast.BackgroundColor3 = Color3.fromRGB(40, 35, 30)
toast.BackgroundTransparency = 0.15
toast.TextColor3 = Color3.fromRGB(255, 240, 210)
toast.Font = Enum.Font.GothamBold
toast.TextSize = 17
toast.TextWrapped = true
toast.Visible = false
toast.Parent = gui
do
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 12); c.Parent = toast
	local p = Instance.new("UIPadding"); p.PaddingLeft = UDim.new(0, 12); p.PaddingRight = UDim.new(0, 12); p.Parent = toast
end

local token = 0
toastEvent.OnClientEvent:Connect(function(text)
	token += 1
	local mine = token
	toast.Text = tostring(text)
	toast.Visible = true
	task.delay(4, function()
		if token == mine then toast.Visible = false end
	end)
end)
