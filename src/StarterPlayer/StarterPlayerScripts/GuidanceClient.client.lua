--[[
  GuidanceClient  (LocalScript in StarterPlayerScripts)
  The windows for the Guidance Office (the server side is GuidanceServer):
   - MEMORY CHECK: Ma'am Grace's questions with 4 answer buttons and a timer
   - SLAM BOOK: pick your answers and write your page on the Slam Book Wall
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Guidance", 60)
remote = remote and remote:WaitForChild("GuidanceEvent", 30)
if not remote then return end

local TEAL = Color3.fromRGB(60, 140, 140)
local TEAL_DARK = Color3.fromRGB(35, 95, 95)
local CREAM = Color3.fromRGB(250, 245, 232)
local INK = Color3.fromRGB(50, 45, 55)
local GOLD = Color3.fromRGB(245, 190, 60)
local GREEN = Color3.fromRGB(80, 185, 110)
local RED = Color3.fromRGB(215, 80, 80)
local PINK = Color3.fromRGB(235, 120, 165)
local WHITE = Color3.new(1, 1, 1)

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local function corner(parent, r)
	new("UICorner", { CornerRadius = UDim.new(r or 0.12, 0) }, parent)
end

local gui = new("ScreenGui", { Name = "GuidanceGui", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 8 }, player:WaitForChild("PlayerGui"))

local function panel(name, w, h, color)
	local f = new("Frame", {
		Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(w, h), BackgroundColor3 = CREAM, Visible = false,
	}, gui)
	corner(f, 0.04)
	new("UISizeConstraint", { MaxSize = Vector2.new(720, 560), MinSize = Vector2.new(300, 260) }, f)
	new("UIStroke", { Color = color, Thickness = 4 }, f)
	local head = new("Frame", { Name = "Header", Size = UDim2.new(1, 0, 0.13, 0), BackgroundColor3 = color }, f)
	corner(head, 0.25)
	return f, head
end

local function button(parent, text, color, props)
	local b = new("TextButton", {
		Text = text, TextScaled = true, Font = Enum.Font.FredokaOne, TextColor3 = WHITE,
		BackgroundColor3 = color, AutoButtonColor = true,
	}, parent)
	new("UIPadding", { PaddingLeft = UDim.new(0.04, 0), PaddingRight = UDim.new(0.04, 0), PaddingTop = UDim.new(0.12, 0), PaddingBottom = UDim.new(0.12, 0) }, b)
	corner(b, 0.2)
	for k, v in pairs(props or {}) do b[k] = v end
	return b
end

------------------------------------------------------------------------
-- Memory Check window
------------------------------------------------------------------------
local quiz, quizHead = panel("MemoryCheck", 0.62, 0.66, TEAL)
local title = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.5, 0.8), Position = UDim2.fromScale(0.04, 0.1), Text = "MEMORY CHECK", TextScaled = true, Font = Enum.Font.FredokaOne, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left }, quizHead)
local progress = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.22, 0.6), Position = UDim2.fromScale(0.62, 0.2), Text = "", TextScaled = true, Font = Enum.Font.GothamBold, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Right }, quizHead)
local closeQuiz = button(quizHead, "X", RED, { Size = UDim2.fromScale(0.08, 0.8), Position = UDim2.fromScale(0.905, 0.1) })
local timerBack = new("Frame", { Size = UDim2.fromScale(0.92, 0.025), Position = UDim2.fromScale(0.04, 0.16), BackgroundColor3 = Color3.fromRGB(220, 215, 205) }, quiz)
corner(timerBack, 1)
local timerBar = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = GOLD }, timerBack)
corner(timerBar, 1)
local question = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.92, 0.22), Position = UDim2.fromScale(0.04, 0.21), Text = "", TextScaled = true, TextWrapped = true, Font = Enum.Font.FredokaOne, TextColor3 = INK }, quiz)
local choiceButtons = {}
for i = 1, 4 do
	local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
	local b = button(quiz, "", TEAL, { Size = UDim2.fromScale(0.45, 0.17), Position = UDim2.fromScale(0.04 + col * 0.47, 0.46 + row * 0.2) })
	b.Name = "Choice" .. i
	choiceButtons[i] = b
end
local feedback = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.92, 0.1), Position = UDim2.fromScale(0.04, 0.87), Text = "", TextScaled = true, Font = Enum.Font.FredokaOne, TextColor3 = TEAL_DARK }, quiz)

-- the summary at the end
local summary = new("Frame", { Name = "Summary", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0.85), Position = UDim2.fromScale(0, 0.15), Visible = false }, quiz)
local bigScore = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.9, 0.3), Position = UDim2.fromScale(0.05, 0.05), Text = "", TextScaled = true, Font = Enum.Font.FredokaOne, TextColor3 = TEAL_DARK }, summary)
local verdict = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.9, 0.14), Position = UDim2.fromScale(0.05, 0.36), Text = "", TextScaled = true, Font = Enum.Font.FredokaOne, TextColor3 = GOLD }, summary)
local sayLine = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.86, 0.16), Position = UDim2.fromScale(0.07, 0.52), Text = "", TextScaled = true, TextWrapped = true, Font = Enum.Font.GothamMedium, TextColor3 = INK }, summary)
local again = button(summary, "Ask me again!", TEAL, { Size = UDim2.fromScale(0.4, 0.14), Position = UDim2.fromScale(0.07, 0.75) })
local done = button(summary, "Close", Color3.fromRGB(140, 140, 150), { Size = UDim2.fromScale(0.4, 0.14), Position = UDim2.fromScale(0.53, 0.75) })

local answered = false
local timerTween

local function showQuestionArea(on)
	question.Visible = on
	timerBack.Visible = on
	feedback.Visible = on
	for _, b in ipairs(choiceButtons) do b.Visible = on end
	summary.Visible = not on
end

for i, b in ipairs(choiceButtons) do
	b.MouseButton1Click:Connect(function()
		if answered then return end
		answered = true
		b.BackgroundColor3 = GOLD
		remote:FireServer("Answer", i)
	end)
end

closeQuiz.MouseButton1Click:Connect(function()
	quiz.Visible = false
	remote:FireServer("Quit")
end)
done.MouseButton1Click:Connect(function() quiz.Visible = false end)
again.MouseButton1Click:Connect(function()
	quiz.Visible = false
	feedback.Text = "Walk up to Ma'am Grace and press E!"
end)

------------------------------------------------------------------------
-- Slam Book window
------------------------------------------------------------------------
local slam, slamHead = panel("SlamBook", 0.7, 0.78, PINK)
new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.8, 0.8), Position = UDim2.fromScale(0.04, 0.1), Text = "MY SLAM BOOK PAGE", TextScaled = true, Font = Enum.Font.FredokaOne, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left }, slamHead)
local closeSlam = button(slamHead, "X", RED, { Size = UDim2.fromScale(0.08, 0.8), Position = UDim2.fromScale(0.905, 0.1) })
local slamRows = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.94, 0.7), Position = UDim2.fromScale(0.03, 0.15) }, slam)
local slamNote = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.6, 0.07), Position = UDim2.fromScale(0.03, 0.89), Text = "Pick one answer in every row.", TextScaled = true, Font = Enum.Font.GothamMedium, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left }, slam)
local submit = button(slam, "Write it!", PINK, { Size = UDim2.fromScale(0.3, 0.09), Position = UDim2.fromScale(0.67, 0.875) })
local picks = {}
local slamCount = 0

local function buildSlam(qs)
	for _, c in ipairs(slamRows:GetChildren()) do c:Destroy() end
	picks = {}
	slamCount = #qs
	local rowH = 1 / #qs
	for i, q in ipairs(qs) do
		local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, rowH), Position = UDim2.fromScale(0, (i - 1) * rowH) }, slamRows)
		new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0.38), Text = q.q, TextScaled = true, Font = Enum.Font.FredokaOne, TextColor3 = Color3.fromRGB(190, 70, 120), TextXAlignment = Enum.TextXAlignment.Left }, row)
		local buttons = {}
		local n = #q.options
		for j, opt in ipairs(q.options) do
			local b = button(row, opt, Color3.fromRGB(200, 195, 205), {
				Size = UDim2.fromScale(1 / n - 0.012, 0.52), Position = UDim2.fromScale((j - 1) / n, 0.42), TextColor3 = INK,
			})
			buttons[j] = b
			b.MouseButton1Click:Connect(function()
				picks[i] = j
				for k, other in ipairs(buttons) do
					other.BackgroundColor3 = (k == j) and PINK or Color3.fromRGB(200, 195, 205)
					other.TextColor3 = (k == j) and WHITE or INK
				end
			end)
		end
	end
end

submit.MouseButton1Click:Connect(function()
	for i = 1, slamCount do
		if not picks[i] then
			slamNote.Text = "Pick one answer in every row."
			slamNote.TextColor3 = RED
			return
		end
	end
	remote:FireServer("Slam", picks)
end)
closeSlam.MouseButton1Click:Connect(function() slam.Visible = false end)

------------------------------------------------------------------------
-- Messages from the server
------------------------------------------------------------------------
remote.OnClientEvent:Connect(function(kind, data)
	if kind == "Question" then
		slam.Visible = false
		quiz.Visible = true
		showQuestionArea(true)
		answered = false
		progress.Text = "Question " .. data.n .. " of " .. data.total
		question.Text = data.text
		feedback.Text = "Pick an answer!"
		feedback.TextColor3 = TEAL_DARK
		for i, b in ipairs(choiceButtons) do
			b.Text = data.choices[i] or ""
			b.BackgroundColor3 = TEAL
		end
		if timerTween then timerTween:Cancel() end
		timerBar.Size = UDim2.fromScale(1, 1)
		timerBar.BackgroundColor3 = GOLD
		timerTween = TweenService:Create(timerBar, TweenInfo.new(data.time, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(0, 1), BackgroundColor3 = RED })
		timerTween:Play()
	elseif kind == "Result" then
		answered = true
		if timerTween then timerTween:Cancel() end
		for i, b in ipairs(choiceButtons) do
			if i == data.answer then
				b.BackgroundColor3 = GREEN
			elseif i == data.picked then
				b.BackgroundColor3 = RED
			else
				b.BackgroundColor3 = Color3.fromRGB(170, 175, 175)
			end
		end
		feedback.Text = data.line
		feedback.TextColor3 = data.right and GREEN or RED
	elseif kind == "Done" then
		quiz.Visible = true
		showQuestionArea(false)
		progress.Text = ""
		bigScore.Text = data.score .. " / " .. data.total
		verdict.Text = data.passed and "PASSED! Ang galing!" or "Try again, batchmate!"
		verdict.TextColor3 = data.passed and GREEN or RED
		sayLine.Text = "Ma'am Grace: \"" .. data.line .. "\""
	elseif kind == "Cancel" then
		quiz.Visible = false
	elseif kind == "SlamOpen" then
		quiz.Visible = false
		buildSlam(data)
		slamNote.Text = "Pick one answer in every row."
		slamNote.TextColor3 = INK
		slam.Visible = true
	elseif kind == "SlamDone" then
		slamNote.Text = data
		slamNote.TextColor3 = GREEN
		task.delay(1.5, function() slam.Visible = false end)
	elseif kind == "Toast" then
		slamNote.Text = data
		slamNote.TextColor3 = RED
	end
end)
