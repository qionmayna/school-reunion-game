--[[
  CleanersDutyClient  (LocalScript in StarterPlayerScripts)
  The screen side of CLEANERS' DUTY (CleanersDutyServer runs the game):
    - a chore card at the top while you are in Room 103 (or helping):
      the timer, and how much is swept / wiped / fixed
    - short messages ("Ma'am is coming!")
    - Ma'am's verdict with 1 to 3 stars at the end
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local folder = ReplicatedStorage:WaitForChild("Cleaners", 60)
if not folder then return end
local Event = folder:WaitForChild("CleanersEvent")

-- Room 103 (the back school building), a little bigger than the room
local ROOM_MIN = Vector3.new(12, -5, -206)
local ROOM_MAX = Vector3.new(42, 14, -185)

local GREEN_DARK = Color3.fromRGB(28, 52, 40)
local GREEN = Color3.fromRGB(46, 84, 62)
local CHALK = Color3.fromRGB(240, 240, 228)
local GOLD = Color3.fromRGB(255, 214, 100)
local GOOD = Color3.fromRGB(130, 220, 140)

local function new(class, props, parent)
	local i = Instance.new(class)
	for k, v in pairs(props) do i[k] = v end
	if parent then i.Parent = parent end
	return i
end
local function round(o, r) new("UICorner", { CornerRadius = UDim.new(0, r or 10) }, o) end

local gui = new("ScreenGui", { Name = "CleanersGui", ResetOnSpawn = false, IgnoreGuiInset = false, DisplayOrder = 5 },
	player:WaitForChild("PlayerGui"))

------------------------------------------------------------------ chore card
local card = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(430, 92),
	BackgroundColor3 = GREEN_DARK, BackgroundTransparency = 0.05, Visible = false }, gui)
round(card, 14)
new("UIStroke", { Color = Color3.fromRGB(150, 110, 60), Thickness = 3 }, card)
local title = new("TextLabel", { Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -120, 0, 24), BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD, Text = "🧹 CLEANERS' DUTY" }, card)
local timer = new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 6), Size = UDim2.fromOffset(100, 26),
	BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Right,
	TextColor3 = CHALK, Text = "2:00" }, card)
local row = new("Frame", { Position = UDim2.fromOffset(10, 36), Size = UDim2.new(1, -20, 0, 32), BackgroundTransparency = 1 }, card)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }, row)
local chips = {}
for i, c in ipairs({ { "Swept", "SweepGoal", "🧹 Floor" }, { "Wiped", "WipeGoal", "✨ Windows" }, { "Fixed", "FixGoal", "🪑 Chairs" } }) do
	local chip = new("TextLabel", { LayoutOrder = i, Size = UDim2.new(1 / 3, -4, 1, 0), BackgroundColor3 = GREEN, Font = Enum.Font.GothamBold,
		TextScaled = true, TextColor3 = CHALK, Text = "" }, row)
	round(chip, 8)
	new("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, chip)
	chips[i] = { label = chip, have = c[1], goal = c[2], name = c[3] }
end
local hint = new("TextLabel", { Position = UDim2.fromOffset(14, 70), Size = UDim2.new(1, -28, 0, 16), BackgroundTransparency = 1,
	Font = Enum.Font.Gotham, TextScaled = true, TextColor3 = Color3.fromRGB(200, 215, 200), Text = "Hold E on dirt, windows and messy chairs. Work together!" }, card)

------------------------------------------------------------------ messages
local toast = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 108), Size = UDim2.fromOffset(440, 40),
	BackgroundColor3 = Color3.fromRGB(30, 30, 36), BackgroundTransparency = 0.15, Font = Enum.Font.GothamBold, TextScaled = true,
	TextColor3 = Color3.new(1, 1, 1), Visible = false, Text = "" }, gui)
round(toast, 10)
new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7) }, toast)
local toastToken = 0
local function say(text, seconds)
	toastToken += 1
	local my = toastToken
	toast.Text = text
	toast.Visible = true
	task.delay(seconds or 4, function() if toastToken == my then toast.Visible = false end end)
end

------------------------------------------------------------------ verdict with stars
local verdict = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(420, 210),
	BackgroundColor3 = GREEN_DARK, Visible = false, ZIndex = 20 }, gui)
round(verdict, 16)
new("UIStroke", { Color = GOLD, Thickness = 3 }, verdict)
local vHead = new("TextLabel", { Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, ZIndex = 21,
	Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = GOLD, Text = "MA'AM ROSA SAYS" }, verdict)
local vStars = new("TextLabel", { Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 0, 52), BackgroundTransparency = 1, ZIndex = 21,
	Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = GOLD, Text = "" }, verdict)
local vLine = new("TextLabel", { Position = UDim2.fromOffset(20, 100), Size = UDim2.new(1, -40, 0, 46), BackgroundTransparency = 1, ZIndex = 21,
	Font = Enum.Font.GothamBold, TextScaled = true, TextWrapped = true, TextColor3 = CHALK, Text = "" }, verdict)
local vMine = new("TextLabel", { Position = UDim2.fromOffset(20, 152), Size = UDim2.new(1, -40, 0, 44), BackgroundTransparency = 1, ZIndex = 21,
	Font = Enum.Font.Gotham, TextScaled = true, TextWrapped = true, TextColor3 = GOOD, Text = "" }, verdict)

local function showVerdict(stars, line, done, total, mine, credited)
	vStars.Text = string.rep("⭐", stars) .. string.rep("☆", 3 - stars)
	vLine.Text = line:gsub("%s*⭐+", "")
	local pct = total > 0 and math.floor(done / total * 100 + 0.5) or 0
	if credited then
		vMine.Text = ("Room %d%% clean. You did %d chore%s. Daily task done! ✅"):format(pct, mine, mine == 1 and "" or "s")
		vMine.TextColor3 = GOOD
	elseif mine > 0 then
		vMine.Text = ("Room %d%% clean. You did %d chore%s. Try again for the daily task!"):format(pct, mine, mine == 1 and "" or "s")
		vMine.TextColor3 = Color3.fromRGB(255, 200, 120)
	else
		vMine.Text = ("Room %d%% clean. Press E at the board to join next time!"):format(pct)
		vMine.TextColor3 = Color3.fromRGB(200, 215, 200)
	end
	verdict.Size = UDim2.fromOffset(380, 190)
	verdict.Visible = true
	TweenService:Create(verdict, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(420, 210) }):Play()
	task.delay(7, function() verdict.Visible = false end)
end

Event.OnClientEvent:Connect(function(kind, a, b, c, d, e, f)
	if kind == "Notice" then
		say(a, 5)
	elseif kind == "Go" then
		say("Go! Clean the room before Ma'am Rosa comes! 🧹", 4)
	elseif kind == "Maam" then
		say(a, 4)
	elseif kind == "Verdict" then
		showVerdict(a, b, c, d, e, f)
	end
end)

------------------------------------------------------------------ keep the card up to date
local function inRoom()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local p = root.Position
	return p.X >= ROOM_MIN.X and p.X <= ROOM_MAX.X and p.Y >= ROOM_MIN.Y and p.Y <= ROOM_MAX.Y and p.Z >= ROOM_MIN.Z and p.Z <= ROOM_MAX.Z
end

while true do
	task.wait(0.25)
	local phase = folder:GetAttribute("Phase")
	local show = (phase == "Ready" or phase == "Cleaning" or phase == "Check") and inRoom()
	card.Visible = show
	if show then
		if phase == "Cleaning" then
			local left = math.max(0, math.ceil((folder:GetAttribute("EndsAt") or 0) - workspace:GetServerTimeNow()))
			timer.Text = ("⏰ %d:%02d"):format(left // 60, left % 60)
			timer.TextColor3 = left <= 15 and Color3.fromRGB(255, 120, 110) or CHALK
		elseif phase == "Ready" then
			timer.Text = "Ready..."
			timer.TextColor3 = CHALK
		else
			timer.Text = "Checking"
			timer.TextColor3 = GOLD
		end
		for _, ch in ipairs(chips) do
			local have, goal = folder:GetAttribute(ch.have) or 0, folder:GetAttribute(ch.goal) or 0
			ch.label.Text = ch.name .. " " .. have .. "/" .. goal
			ch.label.BackgroundColor3 = (goal > 0 and have >= goal) and Color3.fromRGB(60, 130, 80) or GREEN
		end
	end
end
