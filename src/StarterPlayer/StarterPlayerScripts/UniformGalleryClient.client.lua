--[[
  UniformGalleryClient  (LocalScript in StarterPlayer > StarterPlayerScripts)
  ---------------------------------------------------------------
  The player's screen for the Uniform Gallery. It runs on each player's own
  device and only shows things to that player.

  1. When the player uses a "Preview & Wear" prompt (E key, tap, or the
     controller button), it opens a preview window with a slowly turning
     copy of that display character, the uniform's name and style.
  2. Buttons: Wear Uniform, Wear Complete Look, Restore My Avatar, Cancel. They work with mouse,
     touch and controller (B closes the window on a controller).
  3. It ASKS the server to change clothes; the server decides. Then it shows
     a short message saying what happened.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ContextActionService = game:GetService("ContextActionService")

local player = Players.LocalPlayer
local folder = ReplicatedStorage:WaitForChild("UniformGallery")
local Catalog = require(folder:WaitForChild("OutfitCatalog"))
local RequestOutfit = folder:WaitForChild("RequestOutfit")
local OutfitNotice = folder:WaitForChild("OutfitNotice")

local PLUM = Color3.fromRGB(92, 38, 76)
local GOLD = Color3.fromRGB(236, 204, 130)
local CREAM = Color3.fromRGB(250, 244, 230)
local WALNUT = Color3.fromRGB(92, 56, 36)
local okFont = pcall(function() return Enum.Font.Merriweather end)
local SERIF = okFont and Enum.Font.Merriweather or Enum.Font.Garamond

------------------------------------------------------------------------
-- Build the window (made from code, no images needed)
------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "UniformGalleryUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(parent, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r); c.Parent = parent end
local function stroke(parent, color, t) local s = Instance.new("UIStroke"); s.Color = color; s.Thickness = t; s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = parent end
local function label(parent, text, pos, size, color, font)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = pos
	l.Size = size
	l.Text = text
	l.TextScaled = true
	l.TextWrapped = true
	l.Font = font or Enum.Font.SourceSans
	l.TextColor3 = color
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end

local shade = Instance.new("Frame")
shade.Name = "Shade"
shade.Size = UDim2.fromScale(1, 1)
shade.BackgroundColor3 = Color3.new(0, 0, 0)
shade.BackgroundTransparency = 0.45
shade.Visible = false
shade.Parent = gui

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromScale(0.9, 0.8)
panel.BackgroundColor3 = CREAM
panel.Parent = shade
corner(panel, 16)
stroke(panel, Color3.fromRGB(214, 172, 72), 3)
local aspect = Instance.new("UIAspectRatioConstraint"); aspect.AspectRatio = 1.6; aspect.Parent = panel
local maxSize = Instance.new("UISizeConstraint"); maxSize.MaxSize = Vector2.new(680, 425); maxSize.Parent = panel

local header = Instance.new("Frame")
header.Size = UDim2.fromScale(1, 0.15)
header.BackgroundColor3 = PLUM
header.Parent = panel
corner(header, 16)
local title = label(header, "UNIFORM GALLERY", UDim2.fromScale(0.05, 0.18), UDim2.fromScale(0.9, 0.64), GOLD, SERIF)
title.TextXAlignment = Enum.TextXAlignment.Center

local viewport = Instance.new("ViewportFrame")
viewport.Name = "Preview"
viewport.Position = UDim2.fromScale(0.03, 0.19)
viewport.Size = UDim2.fromScale(0.42, 0.77)
viewport.BackgroundColor3 = WALNUT
viewport.Ambient = Color3.fromRGB(190, 180, 170)
viewport.LightColor = Color3.fromRGB(255, 236, 200)
viewport.LightDirection = Vector3.new(-1, -1, -0.3)
viewport.Parent = panel
corner(viewport, 12)
local camera = Instance.new("Camera")
camera.FieldOfView = 45
camera.Parent = viewport
viewport.CurrentCamera = camera

local nameLabel = label(panel, "", UDim2.fromScale(0.49, 0.2), UDim2.fromScale(0.48, 0.12), PLUM, SERIF)
local styleLabel = label(panel, "", UDim2.fromScale(0.49, 0.32), UDim2.fromScale(0.48, 0.08), Color3.fromRGB(90, 70, 60), Enum.Font.SourceSansSemibold)
local statusLabel = label(panel, "", UDim2.fromScale(0.49, 0.39), UDim2.fromScale(0.48, 0.09), Color3.fromRGB(120, 90, 40), Enum.Font.SourceSansItalic)

local function button(name, text, y, bg, fg, outline)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Position = UDim2.fromScale(0.49, y)
	b.Size = UDim2.fromScale(0.48, 0.1)
	b.BackgroundColor3 = bg
	b.Text = text
	b.TextScaled = true
	b.Font = Enum.Font.SourceSansBold
	b.TextColor3 = fg
	b.Selectable = true
	b.Parent = panel
	corner(b, 10)
	if outline then stroke(b, outline, 2) end
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.18, 0); pad.PaddingBottom = UDim.new(0.18, 0)
	pad.Parent = b
	return b
end
local LOOK_COLOR = Color3.fromRGB(150, 84, 120)
local wearButton = button("WearButton", "Wear Uniform", 0.5, PLUM, GOLD)
local lookButton = button("LookButton", "Wear Complete Look", 0.615, LOOK_COLOR, CREAM)
local restoreButton = button("RestoreButton", "Restore My Avatar", 0.73, CREAM, PLUM, PLUM)
local cancelButton = button("CancelButton", "Cancel", 0.845, Color3.fromRGB(225, 220, 212), Color3.fromRGB(70, 60, 55))

-- short message at the top of the screen
local toast = Instance.new("TextLabel")
toast.Name = "Toast"
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.fromScale(0.5, 0.06)
toast.Size = UDim2.fromScale(0.6, 0.065)
toast.BackgroundColor3 = PLUM
toast.TextColor3 = Color3.new(1, 1, 1)
toast.Font = Enum.Font.SourceSansBold
toast.TextScaled = true
toast.Visible = false
toast.Parent = gui
corner(toast, 10)
local toastMax = Instance.new("UISizeConstraint"); toastMax.MaxSize = Vector2.new(560, 46); toastMax.Parent = toast
local toastPad = Instance.new("UIPadding"); toastPad.PaddingTop = UDim.new(0.15, 0); toastPad.PaddingBottom = UDim.new(0.15, 0); toastPad.Parent = toast

local toastToken = 0
local function showToast(ok, text)
	toastToken += 1
	local my = toastToken
	toast.Text = text
	toast.BackgroundColor3 = ok and Color3.fromRGB(46, 120, 70) or Color3.fromRGB(150, 60, 50)
	toast.Visible = true
	task.delay(3, function() if toastToken == my then toast.Visible = false end end)
end

------------------------------------------------------------------------
-- Opening / closing the preview
------------------------------------------------------------------------
local currentId = nil
local previewModel = nil
local spinConn = nil
local pending = false

local function setWearLook(ready)
	wearButton.BackgroundColor3 = ready and PLUM or Color3.fromRGB(170, 160, 160)
	wearButton.TextColor3 = ready and GOLD or Color3.fromRGB(245, 240, 235)
	wearButton.Text = ready and "Wear Uniform" or "Wear Uniform (coming soon)"
	lookButton.BackgroundColor3 = ready and LOOK_COLOR or Color3.fromRGB(170, 160, 160)
	lookButton.Text = ready and "Wear Complete Look" or "Complete Look (coming soon)"
end

-- After changing clothes: check that the uniform's pictures really load on this device
local function checkClothesLoaded(outfit)
	local probes = {}
	for _, id in ipairs({ outfit.ShirtTemplate or 0, outfit.PantsTemplate or 0 }) do
		if id > 0 then
			local probe = Instance.new("ImageLabel")
			probe.Size = UDim2.fromOffset(1, 1)
			probe.BackgroundTransparency = 1
			probe.ImageTransparency = 0.99
			probe.Image = "rbxassetid://" .. id
			probe.Parent = gui
			table.insert(probes, probe)
		end
	end
	local waited, allLoaded = 0, false
	repeat
		waited += task.wait(0.25)
		allLoaded = true
		for _, probe in ipairs(probes) do if not probe.IsLoaded then allLoaded = false end end
	until allLoaded or waited > 8
	for _, probe in ipairs(probes) do probe:Destroy() end
	if not allLoaded then
		showToast(false, "The uniform's clothing picture didn't load. Try again in a moment.")
	end
end

local function close()
	if spinConn then spinConn:Disconnect(); spinConn = nil end
	if previewModel then previewModel:Destroy(); previewModel = nil end
	currentId = nil
	shade.Visible = false
	ProximityPromptService.Enabled = true
	ContextActionService:UnbindAction("CloseUniformPreview")
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then GuiService.SelectedObject = nil end
end

local function open(outfitId, prompt)
	local outfit = Catalog.Get(outfitId)
	if not outfit then return end
	close()
	currentId = outfitId
	nameLabel.Text = outfit.Name
	styleLabel.Text = outfit.Style
	local ready = Catalog.IsReady(outfit)
	setWearLook(ready)
	statusLabel.Text = ready and "Ready to wear." or "Preview only for now: the clothing for this uniform hasn't been uploaded yet."

	-- copy the display character into the preview and turn it slowly
	local link = prompt.Parent and prompt.Parent:FindFirstChild("Display")
	local source = link and link.Value
	if source then
		previewModel = source:Clone()
		previewModel.Parent = viewport
		local cf, size = previewModel:GetBoundingBox()
		local center = cf.Position
		local start = previewModel:GetPivot()
		local tallest = math.max(size.X, size.Y, size.Z)   -- the box can be turned, so use its biggest side
		camera.CFrame = CFrame.lookAt(center + Vector3.new(tallest * 1.75, 0.3, 0), center)
		local angle = 0
		spinConn = RunService.RenderStepped:Connect(function(dt)
			angle += dt * 0.5
			local swing = math.sin(angle) * math.rad(35)
			previewModel:PivotTo(CFrame.new(center) * CFrame.Angles(0, swing, 0) * CFrame.new(-center) * start)
		end)
	end

	shade.Visible = true
	ProximityPromptService.Enabled = false
	-- controller: highlight a button and let B close the window
	ContextActionService:BindAction("CloseUniformPreview", function(_, state)
		if state == Enum.UserInputState.Begin then close() end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.ButtonB)
	if UserInputService.GamepadEnabled then
		GuiService.SelectedObject = ready and wearButton or restoreButton
	end

	-- tell the player if they already have this uniform on
	task.spawn(function()
		local ok, _, wearing = pcall(function() return RequestOutfit:InvokeServer("Current") end)
		if ok and currentId == outfitId and wearing == outfitId then
			statusLabel.Text = "You're wearing this uniform."
		end
	end)
end

local function ask(action)
	if pending then return end
	pending = true
	local askedId = currentId
	statusLabel.Text = (action == "Restore") and "Changing back..." or "Putting it on..."
	local ok, success, message = pcall(function() return RequestOutfit:InvokeServer(action, currentId) end)
	pending = false
	if not ok then
		success, message = false, "Couldn't reach the server. Please try again."
	end
	message = message or (success and "Done!" or "That didn't work.")
	showToast(success, message)
	if currentId then statusLabel.Text = message end
	if success then
		task.delay(0.4, close)
		if action ~= "Restore" and Catalog.Get(askedId) then task.spawn(checkClothesLoaded, Catalog.Get(askedId)) end
	end
end

wearButton.Activated:Connect(function() ask("Wear") end)
lookButton.Activated:Connect(function() ask("WearLook") end)
restoreButton.Activated:Connect(function() ask("Restore") end)
cancelButton.Activated:Connect(close)

-- a gallery prompt was used by THIS player
ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if who ~= player then return end
	local id = prompt:GetAttribute("OutfitId")
	if id then open(id, prompt) end
end)

-- messages from the server (for example after respawning)
OutfitNotice.OnClientEvent:Connect(function(ok, text)
	showToast(ok, text)
end)

-- close the window if the player dies while it is open
player.CharacterAdded:Connect(function() if currentId then close() end end)
