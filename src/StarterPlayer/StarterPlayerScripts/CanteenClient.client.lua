--[[
  CanteenClient  (LocalScript in StarterPlayerScripts)
  The canteen food menu. It opens when you press E ("Order Food") at
  (also the drinks menu: E "Get a Drink" at the Ice Cold Drinks fridge)
  Ate Nena or Manang Lorna. Each food has a real photo, a price and a short
  description. Pick one and it goes into your hand.
  While you hold canteen food, a big EAT button shows. Press it (or click)
  and your character eats it in 3 bites.
  It also shows small messages ("toasts") from CanteenNPCServer.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Canteen")
local openMenu = remotes:WaitForChild("OpenMenu")
local orderEvent = remotes:WaitForChild("Order")
local toastEvent = remotes:WaitForChild("Toast")
local eatEvent = remotes:WaitForChild("Eat")
local menuValue = remotes:WaitForChild("Menu")

local COUNTER = Vector3.new(-65, 3, 0)
local CLOSE_DISTANCE = 22

-- colors
local CREAM = Color3.fromRGB(255, 250, 240)
local MAROON = Color3.fromRGB(128, 28, 40)
local GOLD = Color3.fromRGB(245, 190, 60)
local INK = Color3.fromRGB(45, 35, 30)
local SOFT = Color3.fromRGB(120, 105, 95)

local gui = Instance.new("ScreenGui")
gui.Name = "CanteenMenu"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(obj, r)
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r); c.Parent = obj
end
local function text(parent, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.TextColor3 = INK
	l.Font = Enum.Font.GothamBold
	l.TextXAlignment = Enum.TextXAlignment.Left
	for k, v in pairs(props) do l[k] = v end
	l.Parent = parent
	return l
end

-- Menu panel --------------------------------------------------------------
local CARD_W, CARD_H, GAP = 160, 188, 10
local PANEL_W = CARD_W * 3 + GAP * 2 + 32
local PANEL_H = 86 + CARD_H * 3 + GAP * 2 + 46

local panel = Instance.new("Frame")
panel.Name = "Menu"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(PANEL_W, PANEL_H)
panel.BackgroundColor3 = CREAM
panel.Visible = false
panel.Parent = gui
corner(panel, 18)
do
	local s = Instance.new("UIStroke"); s.Color = MAROON; s.Thickness = 3; s.Parent = panel
end
-- shrink to fit small screens (phones)
local scale = Instance.new("UIScale"); scale.Parent = panel
local function fit()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	scale.Scale = math.min(1, (vp.Y - 60) / PANEL_H, (vp.X - 20) / PANEL_W)
end
fit()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

-- header
local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 70)
header.BackgroundColor3 = MAROON
header.Parent = panel
corner(header, 18)
do -- square off the bottom corners of the header
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = MAROON
	fill.BorderSizePixel = 0
	fill.Position = UDim2.new(0, 0, 1, -18)
	fill.Size = UDim2.new(1, 0, 0, 18)
	fill.Parent = header
	local stripe = Instance.new("Frame")
	stripe.BackgroundColor3 = GOLD
	stripe.BorderSizePixel = 0
	stripe.Position = UDim2.new(0, 0, 1, 0)
	stripe.Size = UDim2.new(1, 0, 0, 4)
	stripe.Parent = header
end
local title = text(header, {
	Position = UDim2.fromOffset(20, 10), Size = UDim2.new(1, -80, 0, 32),
	Font = Enum.Font.FredokaOne, TextSize = 28, TextColor3 = Color3.new(1, 1, 1),
	Text = "HALLWAY LEGENDS CANTEEN",
})
local sub = text(header, {
	Position = UDim2.fromOffset(20, 42), Size = UDim2.new(1, -80, 0, 18),
	Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = Color3.fromRGB(255, 225, 190),
	Text = "Served by Ate Nena  •  Fresh today",
})

local close = Instance.new("TextButton")
close.Name = "Close"
close.AnchorPoint = Vector2.new(1, 0.5)
close.Position = UDim2.new(1, -16, 0, 35)
close.Size = UDim2.fromOffset(36, 36)
close.BackgroundColor3 = Color3.new(1, 1, 1)
close.BackgroundTransparency = 0.1
close.Font = Enum.Font.GothamBold
close.TextSize = 18
close.TextColor3 = MAROON
close.Text = "X"
close.Parent = header
corner(close, 18)

local grid = Instance.new("Frame")
grid.BackgroundTransparency = 1
grid.Position = UDim2.fromOffset(16, 86)
grid.Size = UDim2.new(1, -32, 0, CARD_H * 3 + GAP * 2)
grid.Parent = panel
local layout = Instance.new("UIGridLayout")
layout.CellSize = UDim2.fromOffset(CARD_W, CARD_H)
layout.CellPadding = UDim2.fromOffset(GAP, GAP)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = grid

-- footer
local footer = text(panel, {
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(1, -32, 0, 22),
	Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = MAROON, TextXAlignment = Enum.TextXAlignment.Center,
	Text = "🎉 Reunion treat: everything is LIBRE today!  Tap a food to order.",
})

local currentLady = nil
local function hide() panel.Visible = false end
close.Activated:Connect(hide)

local function decode(value)
	local ok, list = pcall(function() return HttpService:JSONDecode(value.Value) end)
	return (ok and type(list) == "table") and list or {}
end
local menu = decode(menuValue)
local drinkValue = remotes:WaitForChild("DrinkMenu", 10)
local drinkMenu = drinkValue and decode(drinkValue) or {}
local showing = nil       -- "Food" or "Drinks"
local menuCenter = COUNTER

local function buildCards(list, isDrink)
for _, old in ipairs(grid:GetChildren()) do
	if old:IsA("GuiButton") then old:Destroy() end
end
for index, food in ipairs(list) do
	local card = Instance.new("TextButton")
	card.Name = food.Id
	card.LayoutOrder = index
	card.BackgroundColor3 = Color3.new(1, 1, 1)
	card.AutoButtonColor = false
	card.Text = ""
	card.Parent = grid
	corner(card, 14)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(235, 220, 200)
	stroke.Thickness = 1.5
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = card

	-- photo (rounded top)
	local photo = Instance.new("ImageLabel")
	photo.Name = "Photo"
	photo.Size = UDim2.new(1, 0, 0, 108)
	photo.BackgroundColor3 = Color3.fromRGB(245, 235, 220)
	if isDrink and type(food.Color) == "table" then
		-- drinks have no photo: a big emoji on the drink's own color
		photo.BackgroundColor3 = Color3.fromRGB(food.Color[1], food.Color[2], food.Color[3]):Lerp(Color3.new(1, 1, 1), 0.55)
	end
	photo.ScaleType = Enum.ScaleType.Crop
	photo.Image = food.Img and ("rbxthumb://type=Asset&id=" .. tostring(food.Img) .. "&w=420&h=420") or ""
	photo.Parent = card
	corner(photo, 14)
	local fallback = text(photo, {
		Size = UDim2.fromScale(1, 1), TextSize = 44, Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Center, Text = food.Emoji or "🍽", ZIndex = 0,
	})
	fallback.Visible = (food.Img == nil)

	-- price tag on the photo
	local tag = Instance.new("TextLabel")
	tag.AnchorPoint = Vector2.new(1, 0)
	tag.Position = UDim2.new(1, -6, 0, 6)
	tag.Size = UDim2.fromOffset(48, 24)
	tag.BackgroundColor3 = GOLD
	tag.Font = Enum.Font.GothamBlack
	tag.TextSize = 14
	tag.TextColor3 = INK
	tag.Text = "₱" .. tostring(food.Price or 0)
	tag.Parent = photo
	corner(tag, 12)

	text(card, {
		Position = UDim2.fromOffset(10, 114), Size = UDim2.new(1, -20, 0, 22),
		Font = Enum.Font.GothamBlack, TextSize = 17, Text = food.Name, TextTruncate = Enum.TextTruncate.AtEnd,
	})
	text(card, {
		Position = UDim2.fromOffset(10, 136), Size = UDim2.new(1, -20, 0, 30),
		Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = SOFT, TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top, Text = food.Desc or "",
	})
	text(card, {
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -6), Size = UDim2.new(1, -20, 0, 16),
		Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = MAROON, TextXAlignment = Enum.TextXAlignment.Right,
		Text = isDrink and "GRAB  ›" or "ORDER  ›",
	})

	card.MouseEnter:Connect(function() stroke.Color = GOLD; stroke.Thickness = 3 end)
	card.MouseLeave:Connect(function() stroke.Color = Color3.fromRGB(235, 220, 200); stroke.Thickness = 1.5 end)
	card.Activated:Connect(function()
		orderEvent:FireServer(food.Id, currentLady)
		hide()
	end)
end
-- the panel is as tall as the rows of cards it shows
local rows = math.max(1, math.ceil(#list / 3))
PANEL_H = 86 + CARD_H * rows + GAP * (rows - 1) + 46
panel.Size = UDim2.fromOffset(PANEL_W, PANEL_H)
grid.Size = UDim2.new(1, -32, 0, CARD_H * rows + GAP * (rows - 1))
end

local FRIDGE = Vector3.new(-65.8, 3, -27.5)
local ICE_BLUE = Color3.fromRGB(30, 110, 170)

openMenu.OnClientEvent:Connect(function(ladyName, kind)
	local wantDrinks = kind == "Drinks"
	local want = wantDrinks and "Drinks" or "Food"
	if showing ~= want then
		buildCards(wantDrinks and drinkMenu or menu, wantDrinks)
		showing = want
	end
	if wantDrinks then
		currentLady = nil
		menuCenter = FRIDGE
		title.Text = "❄ ICE COLD DRINKS ❄"
		sub.Text = "Self-service fridge  •  Super cold"
		footer.Text = "🎉 Reunion treat: drinks are LIBRE too!  Tap one to grab it."
		header.BackgroundColor3 = ICE_BLUE
		header.Fill.BackgroundColor3 = ICE_BLUE
	else
		currentLady = ladyName
		menuCenter = COUNTER
		title.Text = "HALLWAY LEGENDS CANTEEN"
		sub.Text = "Served by " .. tostring(ladyName or "Ate Nena") .. "  •  Fresh today"
		footer.Text = "🎉 Reunion treat: everything is LIBRE today!  Tap a food to order."
		header.BackgroundColor3 = MAROON
		header.Fill.BackgroundColor3 = MAROON
	end
	fit()
	panel.Visible = true
end)

-- close the menu if you walk away from the counter
RunService.Heartbeat:Connect(function()
	if not panel.Visible then return end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp or (hrp.Position - menuCenter).Magnitude > CLOSE_DISTANCE then hide() end
end)

-- EAT button (shows while you hold canteen food) ----------------------------
local eat = Instance.new("TextButton")
eat.Name = "EatButton"
eat.AnchorPoint = Vector2.new(0.5, 1)
eat.Position = UDim2.new(0.5, 0, 1, -170)
eat.Size = UDim2.fromOffset(190, 54)
eat.BackgroundColor3 = Color3.fromRGB(40, 170, 90)
eat.Font = Enum.Font.GothamBlack
eat.TextSize = 22
eat.TextColor3 = Color3.new(1, 1, 1)
eat.Text = "🍴  EAT"
eat.Visible = false
eat.Parent = gui
corner(eat, 27)
-- on phones: a smaller pill near the top of the screen, so you can watch
-- your character eat (the big button used to cover the middle)
local function placeEat()
	local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	if phone then
		eat.AnchorPoint = Vector2.new(0.5, 0)
		eat.Position = UDim2.new(0.5, 0, 0, 12)
		eat.Size = UDim2.fromOffset(150, 38)
		eat.TextSize = 16
	else
		eat.AnchorPoint = Vector2.new(0.5, 1)
		eat.Position = UDim2.new(0.5, 0, 1, -150)
		eat.Size = UDim2.fromOffset(170, 46)
		eat.TextSize = 19
	end
end
placeEat()
UserInputService.LastInputTypeChanged:Connect(placeEat)
do
	local s = Instance.new("UIStroke"); s.Color = Color3.new(1, 1, 1); s.Thickness = 2
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = eat
end

local function heldFood()
	local char = player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	if tool and tool:GetAttribute("CanteenFood") then return tool end
	return nil
end

eat.Activated:Connect(function()
	local tool = heldFood()
	if tool and not tool:GetAttribute("Eating") then eatEvent:FireServer() end
end)

RunService.Heartbeat:Connect(function()
	local tool = heldFood()
	eat.Visible = tool ~= nil
	if tool then
		local drink = tool:GetAttribute("IsDrink")
		if tool:GetAttribute("Eating") then
			eat.Text = (drink and "🥤  Sipping... " or "😋  Eating... ") .. tostring(3 - (tool:GetAttribute("Bites") or 3)) .. "/3"
			eat.BackgroundColor3 = Color3.fromRGB(230, 140, 40)
		else
			eat.Text = (drink and "🥤  DRINK " or "🍴  EAT ") .. string.upper(tool.Name)
			eat.BackgroundColor3 = drink and ICE_BLUE or Color3.fromRGB(40, 170, 90)
		end
	end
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
	corner(toast, 12)
	local p = Instance.new("UIPadding"); p.PaddingLeft = UDim.new(0, 12); p.PaddingRight = UDim.new(0, 12); p.Parent = toast
end

local token = 0
toastEvent.OnClientEvent:Connect(function(msg)
	token += 1
	local mine = token
	toast.Text = tostring(msg)
	toast.Visible = true
	task.delay(4, function()
		if token == mine then toast.Visible = false end
	end)
end)
