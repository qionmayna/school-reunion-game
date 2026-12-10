--[[
  LegendsClient  (LocalScript in StarterPlayer > StarterPlayerScripts)
  ---------------------------------------------------------------
  Everything the player SEES for the Hallway Legends features:
    - the two buttons on the left: TITLES and MY LOCKER
    - the inside of a locker (6 photo spots) and the album to pick photos from
    - the Photobooth panel (pick THEN uniform, NOW outfit, pose, Take Photo)
    - countdown, camera flash and the finished photo
    - the Legend Titles list (progress bars, Wear button)
    - small pinned photos on the outside of claimed locker doors
  The server (LegendsServer) checks and saves everything; this script only
  draws things and sends button presses.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")

local player = Players.LocalPlayer
local folder = ReplicatedStorage:WaitForChild("Legends")
local Config = require(folder:WaitForChild("LegendsConfig"))
local passFolder = ReplicatedStorage:WaitForChild("Passes")
local Passes = require(passFolder:WaitForChild("PassConfig"))
local Request = folder:WaitForChild("LegendsRequest")
local Event = folder:WaitForChild("LegendsEvent")
local PhotoCache = folder:WaitForChild("PhotoCache")
local zone = workspace:WaitForChild("GameplayMarkers"):WaitForChild("Photobooth"):WaitForChild("PhotoboothZone")
local lockersFolder = workspace:WaitForChild("School"):WaitForChild("Hallway"):WaitForChild("Lockers")

local PURPLE = Color3.fromRGB(104, 82, 178)
local DEEP = Color3.fromRGB(44, 30, 72)
local GOLD = Color3.fromRGB(232, 188, 80)
local CREAM = Color3.fromRGB(250, 246, 236)
local MAROON = Color3.fromRGB(122, 28, 54)
local WHITE = Color3.new(1, 1, 1)

local OUTFIT_LABELS = {
	BluePolo = "Blue Polo", BlueBlouse = "Blue Blouse", MaroonPolo = "Maroon Polo", MaroonBlouse = "Maroon Blouse",
	PERaglan = "PE Raglan", PEStripe = "PE Stripe", AlumniBarong = "Barong", AlumniFilipiniana = "Filipiniana",
}

local state = nil   -- my titles/progress/choices from the server

------------------------------------------------------------------------
-- UI helpers
------------------------------------------------------------------------
local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function corner(o, r) make("UICorner", { CornerRadius = UDim.new(0, r or 10) }, o) return o end
local function stroke(o, c, t) make("UIStroke", { Color = c or GOLD, Thickness = t or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o) return o end
local function text(parent, str, props)
	local t = make("TextLabel", { BackgroundTransparency = 1, Text = str, TextScaled = true, Font = Enum.Font.GothamBold,
		TextColor3 = WHITE, Size = UDim2.fromScale(1, 1) }, parent)
	for k, v in pairs(props or {}) do t[k] = v end
	return t
end
local function button(parent, str, props, onClick)
	local b = make("TextButton", { Text = str, TextScaled = true, Font = Enum.Font.GothamBold, TextColor3 = WHITE,
		BackgroundColor3 = PURPLE, AutoButtonColor = true }, parent)
	for k, v in pairs(props or {}) do b[k] = v end
	corner(b, 8)
	make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, b)
	if onClick then b.Activated:Connect(onClick) end
	return b
end

local gui = make("ScreenGui", { Name = "LegendsGui", ResetOnSpawn = false, DisplayOrder = 5, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	IgnoreGuiInset = true }, player:WaitForChild("PlayerGui"))
local uiScale = make("UIScale", {}, gui)
local function rescale()
	local cam = workspace.CurrentCamera
	local v = cam and cam.ViewportSize or Vector2.new(1280, 760)
	uiScale.Scale = math.clamp(math.min(v.X / 1280, v.Y / 760), 0.5, 1.25)
end
rescale()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

-- one popup at a time sits in this layer
local modal = make("Frame", { Name = "Modal", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.45, Visible = false, ZIndex = 20 }, gui)
local function closeModal()
	modal.Visible = false
	for _, c in ipairs(modal:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
end
local function openModal(w, h, title, titleColor)
	closeModal()
	modal.Visible = true
	local panel = make("Frame", { Size = UDim2.fromOffset(w, h), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = DEEP, ZIndex = 21 }, modal)
	corner(panel, 14)
	stroke(panel, GOLD, 3)
	text(panel, title, { Size = UDim2.new(1, -120, 0, 34), Position = UDim2.fromOffset(18, 12), TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = titleColor or GOLD, ZIndex = 22 })
	button(panel, "Close", { Size = UDim2.fromOffset(90, 34), Position = UDim2.new(1, -104, 0, 12), BackgroundColor3 = MAROON, ZIndex = 22 }, closeModal)
	return panel
end

-- little messages near the bottom of the screen
local toastHolder = make("Frame", { Size = UDim2.fromOffset(620, 200), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14),
	BackgroundTransparency = 1, ZIndex = 40 }, gui)
make("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Center,
	Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, toastHolder)
local toastCount = 0
local KIND_COLORS = { info = DEEP, good = Color3.fromRGB(40, 120, 70), alert = MAROON, title = Color3.fromRGB(150, 100, 20) }
local function toast(msg, kind, seconds)
	toastCount += 1
	local t = make("TextLabel", { Size = UDim2.fromOffset(600, kind == "title" and 54 or 40), BackgroundColor3 = KIND_COLORS[kind] or DEEP,
		BackgroundTransparency = 0.1, Text = msg, TextScaled = true, Font = Enum.Font.GothamBold, TextColor3 = WHITE,
		LayoutOrder = toastCount, ZIndex = 41 }, toastHolder)
	corner(t, 10)
	stroke(t, GOLD, kind == "title" and 3 or 1.5)
	make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, t)
	task.delay(seconds or 4, function()
		TweenService:Create(t, TweenInfo.new(0.4), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
		task.wait(0.45)
		t:Destroy()
	end)
end

local function ask(action, ...)
	local ok, a, b = pcall(function(...) return Request:InvokeServer(action, ...) end, ...)
	if not ok then return false end
	return a, b
end

-- opens Roblox's buy window for a Game Pass (PassConfig key, like "VIP")
local function promptPass(key)
	local pass = Passes.Get(key)
	if not pass then return end
	if pass.Id == 0 then
		toast(pass.Icon .. " " .. pass.Name .. " is coming soon!", "info")
		return
	end
	MarketplaceService:PromptGamePassPurchase(player, pass.Id)
end

------------------------------------------------------------------------
-- Photos: a polaroid with a THEN picture and a NOW picture side by side
------------------------------------------------------------------------
local function fillViewport(vp, scene, aspect)
	local world = make("WorldModel", {}, vp)
	scene:Clone().Parent = world
	local cam = make("Camera", { FieldOfView = 30 }, vp)
	vp.CurrentCamera = cam
	local width = scene:GetAttribute("Width") or 6
	local lift = scene:GetAttribute("Lift") or 0   -- jumps and flying caps need a taller picture
	local half = math.max(4.1 + lift * 0.6, (width / 2 + 0.9) / aspect)
	local dist = half / math.tan(math.rad(cam.FieldOfView / 2))
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 3.9 + lift * 0.8, dist), Vector3.new(0, 3.5 + lift * 0.8, 0))
end

local function shortDate(t)
	local ok, s = pcall(function() return os.date("%b %d, %Y", t) end)
	return ok and s or ""
end

-- "You with Ana, Mark & Joy" when you are in the photo, otherwise everyone's names
local function namesOf(photo)
	local names, me = {}, false
	for _, p in ipairs(photo.ppl or {}) do
		if p.u == player.UserId then me = true else table.insert(names, p.n) end
	end
	local list = #names > 1 and (table.concat(names, ", ", 1, #names - 1) .. " & " .. names[#names]) or (names[1] or "")
	if me then return #names > 0 and ("You with " .. list) or "Just you!" end
	return list
end

-- "Batch 2010", or "Batch 2008 & 2010" when batchmates from different years are in it
local function batchOf(photo)
	local seen, years = {}, {}
	for _, p in ipairs(photo.ppl or {}) do
		if type(p.yr) == "number" and not seen[p.yr] then
			seen[p.yr] = true
			table.insert(years, p.yr)
		end
	end
	if #years == 0 then return nil end
	table.sort(years)
	if #years > 3 then return "Batches " .. years[1] .. " - " .. years[#years] end
	return "Batch " .. table.concat(years, " & ")
end

-- returns a Frame w pixels wide (height is worked out from it)
-- frameId = a Yearbook Pro photo frame (PassConfig.FRAMES); nil = Classic
local function photoCard(parent, photo, w, z, frameId)
	z = z or 23
	local frame = Passes.GetFrame(frameId or "Classic")
	local pad = math.floor(w * 0.035)
	local vw = math.floor((w - pad * 3) / 2)
	local vh = math.floor(vw * 1.1)
	local capH = math.max(18, math.floor(w * 0.085))
	local h = pad + vh + capH * 2 + pad
	local card = make("Frame", { Size = UDim2.fromOffset(w, h), BackgroundColor3 = frame.Bg, ZIndex = z }, parent)
	corner(card, 4)
	if frame.Line then
		stroke(card, frame.Line, math.max(2, math.floor(w / 80)))
		if frame.Badge ~= "" then
			text(card, frame.Badge, { Size = UDim2.fromOffset(capH * 1.3, capH * 1.3), AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(1, -4, 1, -4), ZIndex = z + 5 })
		end
	end
	local inkMain = frame.Dark and CREAM or DEEP
	local inkSub = frame.Dark and Color3.fromRGB(230, 200, 150) or Color3.fromRGB(120, 100, 110)
	local vps = {}
	for i, era in ipairs({ "Then", "Now" }) do
		local vp = make("ViewportFrame", { Size = UDim2.fromOffset(vw, vh), Position = UDim2.fromOffset(pad + (i - 1) * (vw + pad), pad),
			BackgroundColor3 = era == "Then" and Color3.fromRGB(38, 70, 52) or MAROON, Ambient = Color3.fromRGB(160, 155, 150),
			LightColor = Color3.fromRGB(255, 250, 240), LightDirection = Vector3.new(-0.4, -1, -0.8), ZIndex = z + 1 }, card)
		vps[era] = vp
		local tag = make("Frame", { Size = UDim2.fromOffset(math.floor(vw * 0.34), math.floor(capH * 0.9)), Position = UDim2.fromOffset(4, 4),
			BackgroundColor3 = era == "Then" and Color3.fromRGB(240, 240, 228) or GOLD, ZIndex = z + 2 }, vp)
		corner(tag, 4)
		text(tag, era:upper(), { TextColor3 = era == "Then" and Color3.fromRGB(38, 70, 52) or MAROON, ZIndex = z + 3,
			Font = Enum.Font.GothamBlack, Size = UDim2.fromScale(0.86, 0.8), Position = UDim2.fromScale(0.07, 0.1) })
	end
	local loading = text(card, "Developing photo...", { Size = UDim2.fromOffset(w - pad * 2, capH), Position = UDim2.fromOffset(pad, pad + vh / 2 - capH / 2),
		TextColor3 = WHITE, ZIndex = z + 4, TextStrokeTransparency = 0.4 })
	text(card, namesOf(photo), { Size = UDim2.fromOffset(w - pad * 2, capH), Position = UDim2.fromOffset(pad, pad + vh + capH * 0.15),
		TextColor3 = inkMain, Font = Enum.Font.PermanentMarker, ZIndex = z + 1, TextTruncate = Enum.TextTruncate.AtEnd })
	local batch = batchOf(photo)
	local yrs = batch and batch:match("%d%d%d%d")
	if yrs then
		-- chalk writing on the THEN classroom board
		text(vps.Then, "Class of " .. yrs, { Size = UDim2.new(0.6, 0, 0.09, 0), Position = UDim2.new(0.2, 0, 0.16, 0),
			Font = Enum.Font.PermanentMarker, TextColor3 = Color3.fromRGB(240, 240, 228), ZIndex = z + 2 })
	end
	if batch then
		-- gold ribbon with the batch year across the top of the NOW picture
		local rib = make("Frame", { Size = UDim2.fromOffset(math.floor(vw * 0.56), math.floor(capH * 0.95)), AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -4, 0, 4), BackgroundColor3 = GOLD, ZIndex = z + 2 }, vps.Now)
		corner(rib, 4)
		text(rib, batch:upper(), { TextColor3 = MAROON, ZIndex = z + 3, Font = Enum.Font.GothamBlack,
			Size = UDim2.fromScale(0.9, 0.78), Position = UDim2.fromScale(0.05, 0.11) })
	end
	text(card, (batch and (batch .. "  •  ") or "") .. "Then & Now  •  " .. shortDate(photo.t), { Size = UDim2.fromOffset(w - pad * 2, math.floor(capH * 0.75)),
		Position = UDim2.fromOffset(pad, pad + vh + capH * 1.15), TextColor3 = inkSub, Font = Enum.Font.Gotham, ZIndex = z + 1 })
	task.spawn(function()
		local f = PhotoCache:FindFirstChild(photo.id)
		if not f then
			ask("EnsurePhoto", photo.id)
			f = PhotoCache:WaitForChild(photo.id, 20)
		end
		if not card.Parent then return end
		if not f then loading.Text = "Photo couldn't develop" return end
		local thenScene, nowScene = f:WaitForChild("Then", 10), f:WaitForChild("Now", 10)
		if thenScene then fillViewport(vps.Then, thenScene, vw / vh) end
		if nowScene then fillViewport(vps.Now, nowScene, vw / vh) end
		loading:Destroy()
	end)
	return card, h
end

------------------------------------------------------------------------
-- Album picker and locker
------------------------------------------------------------------------
local showLocker, showMyAlbum, refreshAlbumNote   -- defined below

local function showAlbum(slot)
	local album = ask("Album") or {}
	local panel = openModal(800, 560, "Pick a photo for spot " .. slot)
	if #album == 0 then
		text(panel, "Your album is empty.\nTake a photo at the Then & Now Photobooth in the lobby!", { Size = UDim2.new(1, -60, 0, 90),
			Position = UDim2.fromOffset(30, 200), Font = Enum.Font.GothamMedium, ZIndex = 22 })
		return
	end
	local scroll = make("ScrollingFrame", { Size = UDim2.new(1, -36, 1, -70), Position = UDim2.fromOffset(18, 58), BackgroundTransparency = 1,
		ScrollBarThickness = 8, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 22 }, panel)
	make("UIGridLayout", { CellSize = UDim2.fromOffset(240, 200), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
	for i = #album, 1, -1 do   -- newest first
		local photo = album[i]
		local holder = make("TextButton", { Text = "", BackgroundTransparency = 1, LayoutOrder = #album - i, ZIndex = 22 }, scroll)
		photoCard(holder, photo, 240, 23, state and state.frame)
		holder.Activated:Connect(function()
			local ok, view = ask("Pin", slot, photo.id)
			if ok and view then
				toast("Pinned in your locker!", "good", 2.5)
				showLocker(view)
			else
				toast(view or "Couldn't pin that photo.", "alert")
			end
		end)
	end
end

local function bigPhoto(photo, fromAlbum, frameId)
	local panel = openModal(720, fromAlbum and 580 or 520, "Then & Now")
	local card = photoCard(panel, photo, 660, 23, frameId or (fromAlbum and state and state.frame))
	card.Position = UDim2.fromOffset(30, 60)
	if fromAlbum then
		button(panel, "◀  Back to My Album", { Size = UDim2.fromOffset(260, 40), Position = UDim2.new(0.5, -130, 1, -54), BackgroundColor3 = PURPLE, ZIndex = 22 },
			function() showMyAlbum() end)
	end
end

showLocker = function(view)
	if not view then return end
	local titleInfo = Config.GetTitle(view.title)
	local heading = view.mine and ("My Locker  •  No. " .. view.no) or (view.ownerName .. "'s Locker  •  No. " .. view.no)
	local panel = openModal(820, 590, heading)
	panel.BackgroundColor3 = Color3.fromRGB(78, 62, 140)
	-- the inside of the locker: a darker back wall with a shelf
	local inside = make("Frame", { Size = UDim2.new(1, -40, 1, -110), Position = UDim2.fromOffset(20, 58), BackgroundColor3 = Color3.fromRGB(58, 46, 98), ZIndex = 22 }, panel)
	corner(inside, 6)
	stroke(inside, Color3.fromRGB(40, 30, 70), 4)
	make("Frame", { Size = UDim2.new(1, 0, 0, 10), Position = UDim2.new(0, 0, 0.5, -5), BackgroundColor3 = Color3.fromRGB(120, 105, 170), ZIndex = 22, BorderSizePixel = 0 }, inside)
	if titleInfo then
		text(panel, "★ " .. titleInfo.Name .. " ★", { Size = UDim2.new(1, -40, 0, 28), Position = UDim2.new(0, 20, 1, -44), TextColor3 = titleInfo.Color, ZIndex = 22 })
	end
	if view.mine then
		local ab = button(panel, "📒 My Album", { Size = UDim2.fromOffset(150, 34), Position = UDim2.new(1, -264, 0, 12), BackgroundColor3 = PURPLE, ZIndex = 22 },
			function() showMyAlbum() end)
		stroke(ab, GOLD, 1.5)
	end
	local cols, gap = 3, 14
	local cw = 236
	for slot = 1, Config.LOCKER_SLOTS do
		local col, row = (slot - 1) % cols, math.floor((slot - 1) / cols)
		local x, y = 22 + col * (cw + gap), 14 + row * 212
		local photo = view.slots[slot]
		if photo then
			local holder = make("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromOffset(cw, 196), Position = UDim2.fromOffset(x, y),
				Rotation = (slot % 2 == 0) and 2 or -2, ZIndex = 22 }, inside)
			photoCard(holder, photo, cw, 23, view.frame)
			-- a strip of tape
			make("Frame", { Size = UDim2.fromOffset(60, 14), Position = UDim2.new(0.5, -30, 0, -6), BackgroundColor3 = Color3.fromRGB(250, 240, 180),
				BackgroundTransparency = 0.2, ZIndex = 28 }, holder)
			holder.Activated:Connect(function()
				if view.mine then showAlbum(slot) else bigPhoto(photo, false, view.frame) end
			end)
			if view.mine then
				button(holder, "Unpin", { Size = UDim2.fromOffset(64, 24), Position = UDim2.new(1, -66, 0, 4), BackgroundColor3 = MAROON, ZIndex = 29 }, function()
					local ok, newView = ask("Unpin", slot)
					if ok then showLocker(newView) end
				end)
			end
		else
			local empty = make("TextButton", { Size = UDim2.fromOffset(cw, 186), Position = UDim2.fromOffset(x, y + 5), BackgroundColor3 = Color3.fromRGB(70, 56, 116),
				Text = view.mine and "+  Pin a photo" or "(empty)", TextScaled = false, TextSize = 20, Font = Enum.Font.GothamBold,
				TextColor3 = Color3.fromRGB(200, 190, 235), AutoButtonColor = view.mine, ZIndex = 23 }, inside)
			corner(empty, 6)
			stroke(empty, Color3.fromRGB(150, 135, 210), 2)
			if view.mine then empty.Activated:Connect(function() showAlbum(slot) end) end
		end
	end
end

------------------------------------------------------------------------
-- My Album: every photo you've taken. They stay until you delete them.
------------------------------------------------------------------------
local function confirmDelete(panel, onYes)
	local shade = make("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.35, ZIndex = 60 }, panel)
	corner(shade, 14)
	local box = make("Frame", { Size = UDim2.fromOffset(380, 170), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = DEEP, ZIndex = 61 }, shade)
	corner(box, 12)
	stroke(box, GOLD, 2)
	text(box, "Delete this photo?", { Size = UDim2.new(1, -30, 0, 30), Position = UDim2.fromOffset(15, 18), TextColor3 = GOLD, Font = Enum.Font.GothamBlack, ZIndex = 62 })
	text(box, "It will be gone from your album and locker for good.", { Size = UDim2.new(1, -30, 0, 18), Position = UDim2.fromOffset(15, 56),
		Font = Enum.Font.Gotham, TextColor3 = CREAM, ZIndex = 62 })
	button(box, "Keep it", { Size = UDim2.fromOffset(160, 42), Position = UDim2.fromOffset(20, 108), BackgroundColor3 = PURPLE, ZIndex = 62 }, function()
		shade:Destroy()
	end)
	button(box, "🗑  Delete", { Size = UDim2.fromOffset(160, 42), Position = UDim2.new(1, -180, 0, 108), BackgroundColor3 = MAROON, ZIndex = 62 }, function()
		shade:Destroy()
		onYes()
	end)
end

showMyAlbum = function()
	local album = ask("Album") or {}
	state = ask("GetState") or state
	local max = (state and state.albumMax) or Config.ALBUM_MAX
	local myFrame = state and state.frame or "Classic"
	local panel = openModal(840, 640, string.format("📒  My Album  •  %d / %d photos", #album, max))
	text(panel, "Your photos stay here until you delete them. Click a photo to see it bigger.", { Size = UDim2.new(1, -40, 0, 16),
		Position = UDim2.fromOffset(20, 50), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(214, 200, 225), ZIndex = 22 })
	-- photo frames (Yearbook Pro)
	local pro = Passes.Has(player, "YearbookPro")
	local frameRow = make("Frame", { Size = UDim2.new(1, -36, 0, 30), Position = UDim2.fromOffset(18, 74), BackgroundTransparency = 1, ZIndex = 22 }, panel)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Center }, frameRow)
	text(frameRow, pro and "🖼 Frame:" or "🖼 Frames:", { Size = UDim2.fromOffset(76, 22), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 0,
		TextColor3 = GOLD, ZIndex = 22 })
	for i, f in ipairs(Passes.FRAMES) do
		local locked = not f.Free and not pro
		local chip = button(frameRow, (locked and "🔒 " or "") .. f.Name, { Size = UDim2.fromOffset(98, 28), LayoutOrder = i, BackgroundColor3 = f.Bg,
			TextColor3 = f.Dark and CREAM or DEEP, ZIndex = 23 }, function()
			if locked then
				toast("📒 Photo frames come with Yearbook Pro (also 150 album photos).", "info", 4)
				promptPass("YearbookPro")
				return
			end
			if myFrame == f.Id then return end
			local ok, newState = ask("SetFrame", f.Id)
			if ok then
				state = newState or state
				showMyAlbum()
			else
				toast(newState or "Couldn't change the frame.", "alert")
			end
		end)
		stroke(chip, myFrame == f.Id and GOLD or (f.Line or Color3.fromRGB(150, 140, 130)), myFrame == f.Id and 3 or 1)
	end
	if #album == 0 then
		text(panel, "Your album is empty.\nTake a photo at the Then & Now Photobooth in the lobby!", { Size = UDim2.new(1, -60, 0, 90),
			Position = UDim2.fromOffset(30, 240), Font = Enum.Font.GothamMedium, ZIndex = 22 })
		return
	end
	local scroll = make("ScrollingFrame", { Size = UDim2.new(1, -36, 1, -124), Position = UDim2.fromOffset(18, 112), BackgroundTransparency = 1,
		ScrollBarThickness = 8, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 22 }, panel)
	make("UIGridLayout", { CellSize = UDim2.fromOffset(250, 236), CellPadding = UDim2.fromOffset(14, 14), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
	for i = #album, 1, -1 do   -- newest first
		local photo = album[i]
		local cell = make("Frame", { BackgroundTransparency = 1, LayoutOrder = #album - i, ZIndex = 22 }, scroll)
		local holder = make("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromOffset(250, 196), ZIndex = 22 }, cell)
		photoCard(holder, photo, 250, 23, myFrame)
		holder.Activated:Connect(function() bigPhoto(photo, true) end)
		button(cell, "🗑  Delete", { Size = UDim2.fromOffset(120, 30), Position = UDim2.new(1, -120, 1, -32), BackgroundColor3 = MAROON, ZIndex = 23 }, function()
			confirmDelete(panel, function()
				local ok, count = ask("DeletePhoto", photo.id)
				if ok then
					if state then state.albumCount = count refreshAlbumNote() end
					toast("Photo deleted.", "info", 2.5)
					showMyAlbum()
				else
					toast(count or "Couldn't delete that photo.", "alert")
				end
			end)
		end)
	end
end

------------------------------------------------------------------------
-- Legend Titles list
------------------------------------------------------------------------
local function showTitles()
	state = ask("GetState") or state
	if not state then toast("Still loading... try again in a second.", "info") return end
	local panel = openModal(760, 580, "Legend Titles")
	local scroll = make("ScrollingFrame", { Size = UDim2.new(1, -36, 1, -72), Position = UDim2.fromOffset(18, 58), BackgroundTransparency = 1,
		ScrollBarThickness = 8, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 22 }, panel)
	make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
	for i, t in ipairs(Config.TITLES) do
		local earned = state.earned[t.Id] == true
		local row = make("Frame", { Size = UDim2.new(1, -14, 0, 74), BackgroundColor3 = earned and Color3.fromRGB(66, 50, 108) or Color3.fromRGB(50, 40, 78),
			LayoutOrder = i, ZIndex = 22 }, scroll)
		corner(row, 10)
		if state.title == t.Id then stroke(row, GOLD, 2) end
		text(row, (earned and "★ " or "🔒 ") .. t.Name, { Size = UDim2.new(0.6, 0, 0, 28), Position = UDim2.fromOffset(14, 6), TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = earned and t.Color or Color3.fromRGB(170, 160, 190), ZIndex = 23 })
		text(row, t.Desc, { Size = UDim2.new(0.68, 0, 0, 18), Position = UDim2.fromOffset(14, 34), TextXAlignment = Enum.TextXAlignment.Left,
			Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(225, 220, 240), ZIndex = 23 })
		if t.Goal then
			local have = math.min(state.progress[t.Id] or 0, t.Goal)
			local bar = make("Frame", { Size = UDim2.new(0.5, 0, 0, 8), Position = UDim2.fromOffset(14, 58), BackgroundColor3 = Color3.fromRGB(30, 22, 50), ZIndex = 23 }, row)
			corner(bar, 4)
			local fill = make("Frame", { Size = UDim2.fromScale(have / t.Goal, 1), BackgroundColor3 = t.Color, ZIndex = 24 }, bar)
			corner(fill, 4)
			text(row, have .. " / " .. t.Goal, { Size = UDim2.fromOffset(80, 14), Position = UDim2.new(0.5, 22, 0, 55), TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(200, 195, 220), ZIndex = 23 })
		end
		if earned then
			local wearing = state.title == t.Id
			button(row, wearing and "Wearing" or "Wear", { Size = UDim2.fromOffset(120, 38), Position = UDim2.new(1, -134, 0.5, -19),
				BackgroundColor3 = wearing and Color3.fromRGB(150, 110, 30) or PURPLE, ZIndex = 23 }, function()
				if wearing then return end
				local ok, newState = ask("EquipTitle", t.Id)
				if ok then
					state = newState or state
					toast("You are now: " .. t.Name, "good", 2.5)
					showTitles()
				end
			end)
		end
	end
end

------------------------------------------------------------------------
-- Left-side buttons
------------------------------------------------------------------------
-- other scripts (music, dev panel) also put their buttons in this list
local hud = make("Frame", { Name = "Hud", Size = UDim2.fromOffset(150, 0), AutomaticSize = Enum.AutomaticSize.Y,
	AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), BackgroundTransparency = 1 }, gui)
make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, hud)

-- Batch Level card: your level and how full the bar to the next level is
local levelCard = make("Frame", { Name = "BatchLevel", Size = UDim2.fromOffset(150, 44), BackgroundColor3 = DEEP, BackgroundTransparency = 0.1,
	LayoutOrder = 0 }, hud)
corner(levelCard, 8)
stroke(levelCard, GOLD, 2)
local levelText = text(levelCard, "Lv 1", { Size = UDim2.new(1, -12, 0, 20), Position = UDim2.fromOffset(8, 3),
	TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD, Font = Enum.Font.GothamBlack })
local levelBar = make("Frame", { Size = UDim2.new(1, -16, 0, 8), Position = UDim2.fromOffset(8, 25), BackgroundColor3 = Color3.fromRGB(25, 18, 40) }, levelCard)
corner(levelBar, 4)
local levelFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GOLD }, levelBar)
corner(levelFill, 4)
local levelSub = text(levelCard, "", { Size = UDim2.new(1, -16, 0, 9), Position = UDim2.fromOffset(8, 34), Font = Enum.Font.Gotham,
	TextColor3 = Color3.fromRGB(210, 200, 230), TextXAlignment = Enum.TextXAlignment.Left })
local function refreshLevel()
	local lv = player:GetAttribute("BatchLevel") or 1
	local into = player:GetAttribute("LevelInto") or 0
	local need = player:GetAttribute("LevelNeed") or Config.PointsForLevel(1)
	levelText.Text = "Batch Level " .. lv
	levelSub.Text = into .. " / " .. need .. " BP"
	TweenService:Create(levelFill, TweenInfo.new(0.4), { Size = UDim2.fromScale(math.clamp(into / need, 0, 1), 1) }):Play()
end
for _, a in ipairs({ "BatchLevel", "LevelInto", "LevelNeed" }) do
	player:GetAttributeChangedSignal(a):Connect(refreshLevel)
end
refreshLevel()

-- "+10 BP" floats up next to the level card
local function floatPoints(amount, reason)
	local doubled = reason ~= "Dev" and Passes.BPMultiplier(player) > 1
	local f = text(levelCard, "+" .. amount .. " BP" .. (doubled and " ⚡2x" or ""), { Size = UDim2.fromOffset(140, 22), AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(1, 8, 0.5, 0), TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = GOLD, Font = Enum.Font.GothamBlack, TextStrokeTransparency = 0.3, ZIndex = 30 })
	TweenService:Create(f, TweenInfo.new(1.4, Enum.EasingStyle.Quad), { Position = f.Position - UDim2.fromOffset(0, 40), TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1.5, function() f:Destroy() end)
end
local titlesBtn = button(hud, "★ Titles", { Size = UDim2.fromOffset(150, 46), BackgroundColor3 = Color3.fromRGB(150, 105, 25), LayoutOrder = 1 }, showTitles)
stroke(titlesBtn, GOLD, 2)
local lockerBtn = button(hud, "My Locker", { Size = UDim2.fromOffset(150, 46), LayoutOrder = 2 }, function()
	local view = ask("MyLocker")
	if view then showLocker(view)
	else toast("Go to the Hallway and press \"Claim Locker\" on any free locker!", "info", 5) end
end)
stroke(lockerBtn, GOLD, 2)
local albumBtn = button(hud, "My Album", { Size = UDim2.fromOffset(150, 46), LayoutOrder = 3, BackgroundColor3 = Color3.fromRGB(122, 28, 54) }, function()
	showMyAlbum()
end)
stroke(albumBtn, GOLD, 2)

------------------------------------------------------------------------
-- Reunion Shop (Game Passes from PassConfig)
------------------------------------------------------------------------
local shopPanel
local function showShop()
	local panel = openModal(860, 570, "🛒  Reunion Shop")
	shopPanel = panel
	text(panel, "Passes are yours forever. Everything else in the game stays free for everyone!", { Size = UDim2.new(1, -40, 0, 16),
		Position = UDim2.fromOffset(20, 50), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(214, 200, 225), ZIndex = 22 })
	local grid = make("Frame", { Size = UDim2.new(1, -36, 0, 384), Position = UDim2.fromOffset(18, 76), BackgroundTransparency = 1, ZIndex = 22 }, panel)
	make("UIGridLayout", { CellSize = UDim2.fromOffset(404, 186), CellPadding = UDim2.fromOffset(16, 12), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i, pass in ipairs(Passes.PASSES) do
		local card = make("Frame", { BackgroundColor3 = Color3.fromRGB(62, 46, 100), LayoutOrder = i, ZIndex = 22 }, grid)
		corner(card, 12)
		stroke(card, pass.Color, 2)
		text(card, pass.Icon, { Size = UDim2.fromOffset(52, 52), Position = UDim2.fromOffset(12, 12), ZIndex = 23 })
		text(card, pass.Name, { Size = UDim2.new(1, -200, 0, 26), Position = UDim2.fromOffset(74, 12), TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = pass.Color, Font = Enum.Font.GothamBlack, ZIndex = 23 })
		text(card, "R$ " .. pass.Price, { Size = UDim2.fromOffset(100, 22), Position = UDim2.new(1, -112, 0, 14), TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = GOLD, ZIndex = 23 })
		text(card, "• " .. table.concat(pass.Perks, "\n• "), { Size = UDim2.new(1, -88, 0, 84), Position = UDim2.fromOffset(74, 42),
			TextScaled = false, TextSize = 15, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
			Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(232, 226, 245), ZIndex = 23 })
		local owned = Passes.Has(player, pass.Key)
		local included = pass.IncludedIn and Passes.Has(player, pass.IncludedIn)
		local label, color, canBuy
		if owned then
			label, color = "✓ Owned", Color3.fromRGB(46, 110, 70)
		elseif included then
			label, color = "✓ Included in VIP", Color3.fromRGB(46, 110, 70)
		elseif pass.Id == 0 then
			label, color = "Coming soon", Color3.fromRGB(90, 84, 104)
		else
			label, color, canBuy = "Buy  •  R$ " .. pass.Price, Color3.fromRGB(36, 150, 80), true
		end
		local b = button(card, label, { Size = UDim2.fromOffset(190, 38), Position = UDim2.new(1, -202, 1, -48), BackgroundColor3 = color,
			AutoButtonColor = canBuy == true, ZIndex = 23 }, function()
			if canBuy then promptPass(pass.Key) end
		end)
		if canBuy then stroke(b, GOLD, 2) end
	end
	local row = make("Frame", { Size = UDim2.new(1, -36, 0, 70), Position = UDim2.new(0, 18, 1, -84), BackgroundColor3 = Color3.fromRGB(36, 84, 78), ZIndex = 22 }, panel)
	corner(row, 12)
	stroke(row, Color3.fromRGB(120, 210, 180), 2)
	text(row, "🎓  Private Reunion Server", { Size = UDim2.new(1, -24, 0, 24), Position = UDim2.fromOffset(12, 8), TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(170, 240, 210), Font = Enum.Font.GothamBlack, ZIndex = 23 })
	text(row, "Host your real batch's reunion with only your classmates! On the game's Roblox page, open Servers > Create Private Server.",
		{ Size = UDim2.new(1, -24, 0, 30), Position = UDim2.fromOffset(12, 34), TextScaled = false, TextSize = 15, TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Font = Enum.Font.Gotham, TextColor3 = WHITE, ZIndex = 23 })
end

local shopBtn = button(hud, "🛒 Shop", { Size = UDim2.fromOffset(150, 46), LayoutOrder = 4, BackgroundColor3 = Color3.fromRGB(36, 130, 76) }, showShop)
stroke(shopBtn, GOLD, 2)

-- a pass was bought (or finished loading): update the shop and my album size
for _, pass in ipairs(Passes.PASSES) do
	player:GetAttributeChangedSignal(Passes.Attr(pass.Key)):Connect(function()
		state = ask("GetState") or state
		if shopPanel and shopPanel.Parent and modal.Visible then showShop() end
	end)
end

------------------------------------------------------------------------
-- Private Reunion Server banner
------------------------------------------------------------------------
local hostBanner
local function showHost()
	local host = passFolder:GetAttribute("PrivateHost")
	if not host or hostBanner then return end
	hostBanner = make("Frame", { Name = "PrivateReunion", Size = UDim2.fromOffset(380, 30), AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8), BackgroundColor3 = Color3.fromRGB(36, 84, 78), BackgroundTransparency = 0.1, ZIndex = 15 }, gui)
	corner(hostBanner, 15)
	stroke(hostBanner, GOLD, 2)
	text(hostBanner, "🎓 Private Reunion  •  hosted by " .. host, { Size = UDim2.new(1, -20, 1, -8), Position = UDim2.fromOffset(10, 4), ZIndex = 16 })
	toast("🎓 Welcome to " .. host .. "'s private reunion! Only invited batchmates are here.", "good", 7)
end
passFolder:GetAttributeChangedSignal("PrivateHost"):Connect(showHost)
task.spawn(showHost)

-- the VIP elevator: fade to black and back
local fader = make("Frame", { Name = "Fader", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1,
	ZIndex = 100, Active = false }, gui)
local function fade()
	TweenService:Create(fader, TweenInfo.new(0.4), { BackgroundTransparency = 0 }):Play()
	task.delay(0.7, function()
		TweenService:Create(fader, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	end)
end

------------------------------------------------------------------------
-- Photobooth panel (shows while you stand on the booth stage)
------------------------------------------------------------------------
local PANEL_TOP = Color3.fromRGB(56, 30, 54)
local PANEL_BOTTOM = Color3.fromRGB(30, 17, 36)
local CHIP = Color3.fromRGB(74, 46, 76)
local CHIP_LINE = Color3.fromRGB(128, 96, 126)
local INK = Color3.fromRGB(42, 24, 44)

local PW = 360   -- panel width
local boothPanel = make("Frame", { Name = "BoothPanel", Size = UDim2.fromOffset(PW, 560), AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -16, 0.5, 0), BackgroundColor3 = WHITE, Visible = false, ZIndex = 10 }, gui)
corner(boothPanel, 16)
stroke(boothPanel, GOLD, 2)
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(PANEL_TOP, PANEL_BOTTOM) }, boothPanel)

-- header: maroon band with the booth name
local header = make("Frame", { Size = UDim2.new(1, 0, 0, 70), BackgroundColor3 = WHITE, ZIndex = 11 }, boothPanel)
corner(header, 16)
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(140, 34, 62), Color3.fromRGB(96, 20, 44)) }, header)
make("Frame", { Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 1, -16), BackgroundColor3 = Color3.fromRGB(96, 20, 44),
	BorderSizePixel = 0, ZIndex = 11 }, header)   -- squares off the bottom corners
make("Frame", { Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, 0), BackgroundColor3 = GOLD, BorderSizePixel = 0, ZIndex = 12 }, header)
text(header, "📸", { Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(14, 15), ZIndex = 12 })
text(header, "THEN & NOW", { Size = UDim2.new(1, -76, 0, 32), Position = UDim2.fromOffset(62, 10), TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamBlack, TextColor3 = GOLD, ZIndex = 12 })
text(header, "REUNION PHOTOBOOTH", { Size = UDim2.new(1, -76, 0, 14), Position = UDim2.fromOffset(63, 44), TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamMedium, TextColor3 = CREAM, ZIndex = 12 })

local choiceButtons = { th = {}, pose = {}, grp = {}, sc = {} }
local current = { th = Config.THEN_OUTFITS[1], pose = "Smile", yr = Config.DEFAULT_BATCH_YEAR,
	grp = "None", sc = Config.SCENES[1].Id }
local yearLabel, yearRows = nil, {}
local lookHint = nil

local function paintChoices()
	if lookHint then
		local th = current.th
		local thenText = (th == nil or th == "") and "your own clothes" or (OUTFIT_LABELS[th] or th)
		lookHint.Text = "THEN: " .. thenText .. "  •  NOW: your own avatar\nTap a chosen outfit again to take it off"
	end
	for kind, list in pairs(choiceButtons) do
		for id, b in pairs(list) do
			local on = current[kind] == id
			b.BackgroundColor3 = on and GOLD or CHIP
			b.TextColor3 = on and INK or CREAM
			b.UIStroke.Color = on and Color3.fromRGB(255, 226, 140) or CHIP_LINE
		end
	end
	if yearLabel then yearLabel.Text = "Batch " .. tostring(current.yr or Config.DEFAULT_BATCH_YEAR) end
	for yr, row in pairs(yearRows) do
		local on = current.yr == yr
		row.BackgroundColor3 = on and GOLD or CREAM
		row.Font = on and Enum.Font.GothamBlack or Enum.Font.GothamMedium
	end
end

-- two tabs: YOUR LOOK (year, uniforms) and POSE & PLACE (poses, background)
local TAB_Y, PAGE_Y = 82, 128
local pages, tabs = {}, {}
local page   -- the page being filled in below
local function showPage(i)
	for k, p in ipairs(pages) do
		p.Visible = (k == i)
		tabs[k].BackgroundColor3 = (k == i) and GOLD or CHIP
		tabs[k].TextColor3 = (k == i) and INK or CREAM
	end
end
local tabW = math.floor((PW - 32 - 8) / 2)
for i, name in ipairs({ "YOUR LOOK", "POSE & PLACE" }) do
	local t = make("TextButton", { Text = name, Font = Enum.Font.GothamBlack, TextSize = 15, TextColor3 = CREAM, BackgroundColor3 = CHIP,
		AutoButtonColor = true, Size = UDim2.fromOffset(tabW, 34), Position = UDim2.fromOffset(16 + (i - 1) * (tabW + 8), TAB_Y), ZIndex = 12 }, boothPanel)
	corner(t, 10)
	make("UIStroke", { Color = GOLD, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, t)
	tabs[i] = t
	pages[i] = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, PAGE_Y), Size = UDim2.new(1, 0, 0, 10), ZIndex = 11 }, boothPanel)
end
page = pages[1]

local y = 0
local function sectionTitle(str)
	text(page, str, { Size = UDim2.new(1, -32, 0, 14), Position = UDim2.fromOffset(16, y), TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.GothamBlack, TextColor3 = GOLD, ZIndex = 11 })
	make("Frame", { Size = UDim2.new(1, -32, 0, 1), Position = UDim2.fromOffset(16, y + 19), BackgroundColor3 = Color3.fromRGB(110, 80, 100),
		BorderSizePixel = 0, ZIndex = 11 }, page)
	y += 27
end

local function chip(str, pos, size, onClick)
	local b = make("TextButton", { Text = str, Font = Enum.Font.GothamBold, TextScaled = true, TextColor3 = CREAM, BackgroundColor3 = CHIP,
		AutoButtonColor = true, Size = size, Position = pos, ZIndex = 12 }, page)
	corner(b, 15)
	make("UIStroke", { Color = CHIP_LINE, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	make("UITextSizeConstraint", { MaxTextSize = 15 }, b)
	make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7) }, b)
	b.Activated:Connect(onClick)
	return b
end

-- canDeselect: pressing the chosen chip again turns it off (value "")
local function section(title, kind, ids, labelOf, perRow, canDeselect)
	sectionTitle(title)
	local bw = math.floor((PW - 32 - (perRow - 1) * 6) / perRow)
	for i, id in ipairs(ids) do
		local col, row = (i - 1) % perRow, math.floor((i - 1) / perRow)
		choiceButtons[kind][id] = chip(labelOf(id), UDim2.fromOffset(16 + col * (bw + 6), y + row * 36), UDim2.fromOffset(bw, 30), function()
			local value = (canDeselect and current[kind] == id) and "" or id
			current[kind] = value
			paintChoices()
			ask("BoothChoice", kind, value)
		end)
	end
	y += math.ceil(#ids / perRow) * 36 + 8
end

-- 1. Batch year dropdown
sectionTitle("BATCH YEAR")
local yearBox = make("TextButton", { Text = "", AutoButtonColor = true, BackgroundColor3 = CREAM, Size = UDim2.new(1, -32, 0, 38),
	Position = UDim2.fromOffset(16, y), ZIndex = 12 }, page)
corner(yearBox, 10)
stroke(yearBox, GOLD, 2)
text(yearBox, "🎓", { Size = UDim2.fromOffset(24, 24), Position = UDim2.fromOffset(10, 7), ZIndex = 13 })
yearLabel = text(yearBox, "Batch " .. current.yr, { Size = UDim2.new(1, -90, 0, 22), Position = UDim2.fromOffset(42, 8),
	TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, TextColor3 = INK, ZIndex = 13 })
local arrow = text(yearBox, "▼", { Size = UDim2.fromOffset(18, 14), Position = UDim2.new(1, -30, 0, 12), TextColor3 = MAROON, ZIndex = 13 })
local listY = y + 42
y += 50

local yearList = make("ScrollingFrame", { Size = UDim2.new(1, -32, 0, 0), Position = UDim2.fromOffset(16, listY), BackgroundColor3 = CREAM,
	ScrollBarThickness = 6, ScrollBarImageColor3 = MAROON, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Visible = false, ZIndex = 40, ClipsDescendants = true }, page)
corner(yearList, 10)
stroke(yearList, GOLD, 2)
make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, yearList)
make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 10) }, yearList)

local function closeYears()
	yearList.Visible = false
	arrow.Text = "▼"
end
local ROW_H = 30
for yr = Config.BATCH_YEAR_LAST, Config.BATCH_YEAR_FIRST, -1 do
	local row = make("TextButton", { Text = "Batch " .. yr, Font = Enum.Font.GothamMedium, TextSize = 17, TextColor3 = INK,
		BackgroundColor3 = CREAM, AutoButtonColor = true, Size = UDim2.new(1, 0, 0, ROW_H), LayoutOrder = Config.BATCH_YEAR_LAST - yr, ZIndex = 41 }, yearList)
	corner(row, 6)
	yearRows[yr] = row
	row.Activated:Connect(function()
		current.yr = yr
		closeYears()
		paintChoices()
		ask("BoothChoice", "yr", yr)
	end)
end
yearBox.Activated:Connect(function()
	if yearList.Visible then closeYears() return end
	yearList.Size = UDim2.new(1, -32, 0, 6 * (ROW_H + 2) + 8)
	yearList.Visible = true
	arrow.Text = "▲"
	-- scroll so the chosen year is near the top
	local index = Config.BATCH_YEAR_LAST - (current.yr or Config.DEFAULT_BATCH_YEAR)
	yearList.CanvasPosition = Vector2.new(0, math.max(0, (index - 2) * (ROW_H + 2)))
end)

-- 2-3. THEN outfit: one school uniform OR one alumni outfit, or none (tap again = your own clothes).
-- The NOW picture is always your own avatar.
section("THEN  •  SCHOOL UNIFORM", "th", Config.THEN_OUTFITS, function(id) return OUTFIT_LABELS[id] or id end, 2, true)
section("THEN  •  ALUMNI OUTFIT", "th", Config.NOW_OUTFITS, function(id) return OUTFIT_LABELS[id] or id end, 2, true)
lookHint = text(page, "", { Size = UDim2.new(1, -32, 0, 30), Position = UDim2.fromOffset(16, y - 4), TextWrapped = true,
	Font = Enum.Font.GothamMedium, TextColor3 = Color3.fromRGB(214, 196, 210), ZIndex = 11 })
make("UITextSizeConstraint", { MaxTextSize = 13 }, lookHint)
y += 30
local lookH = y

-- second page: poses and background
page, y = pages[2], 0
local poseIds = {}
for _, p in ipairs(Config.POSES) do table.insert(poseIds, p.Id) end
section("YOUR POSE", "pose", poseIds, function(id) return Config.GetPose(id).Name end, 3)
local groupIds = { "None" }
for _, p in ipairs(Config.GROUP_POSES) do table.insert(groupIds, p.Id) end
section("GROUP POSE  •  EVERYONE ON STAGE", "grp", groupIds, function(id) return id == "None" and "Off" or Config.GetGroupPose(id).Name end, 3)
local sceneIds = {}
for _, s in ipairs(Config.SCENES) do table.insert(sceneIds, s.Id) end
section("BACKGROUND  •  NOW PHOTO", "sc", sceneIds, function(id) return Config.GetScene(id).Name end, 2)
local placeH = y

local pageH = math.max(lookH, placeH)
for _, p in ipairs(pages) do p.Size = UDim2.new(1, 0, 0, pageH) end
for i, t in ipairs(tabs) do t.Activated:Connect(function() closeYears() showPage(i) end) end
showPage(1)
y = PAGE_Y + pageH

-- 5. The big button and the album note
local shootBtn = make("TextButton", { Text = "📸  TAKE PHOTO", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = WHITE,
	BackgroundColor3 = Color3.fromRGB(172, 36, 64), AutoButtonColor = true, Size = UDim2.new(1, -32, 0, 52), Position = UDim2.fromOffset(16, y + 2), ZIndex = 12 }, boothPanel)
corner(shootBtn, 12)
stroke(shootBtn, GOLD, 2)
make("UITextSizeConstraint", { MaxTextSize = 24 }, shootBtn)
make("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12) }, shootBtn)
shootBtn.Activated:Connect(function()
	closeYears()
	local ok, msg = ask("TakePhoto")
	if not ok and msg then toast(msg, "alert") end
end)
y += 60
local albumNote = text(boothPanel, "Every photo saves to My Album automatically", { Size = UDim2.new(1, -32, 0, 14), Position = UDim2.fromOffset(16, y),
	Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(214, 196, 210), ZIndex = 11 })
boothPanel.Size = UDim2.fromOffset(PW, y + 26)
paintChoices()
page = nil

refreshAlbumNote = function()
	if state and state.albumCount then
		albumNote.Text = string.format("Every photo saves to My Album  •  %d / %d", state.albumCount, state.albumMax or Config.ALBUM_MAX)
	end
end

local function inZone()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local p = zone.CFrame:PointToObjectSpace(root.Position)
	local h = zone.Size / 2
	return math.abs(p.X) <= h.X and math.abs(p.Y) <= h.Y and math.abs(p.Z) <= h.Z
end

task.spawn(function()
	while true do
		local show = inZone()
		if show ~= boothPanel.Visible then
			boothPanel.Visible = show
			if not show then closeYears() end
			if show then
				state = ask("GetState") or state
				if state and state.choice then
					for k, v in pairs(state.choice) do current[k] = v end
					paintChoices()
				end
				refreshAlbumNote()
			end
		end
		task.wait(0.25)
	end
end)

-- countdown and flash
local countLabel = text(gui, "", { Size = UDim2.fromOffset(420, 320), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42),
	Font = Enum.Font.GothamBlack, TextColor3 = GOLD, TextStrokeTransparency = 0.2, Visible = false, ZIndex = 30 })
local countSub = text(gui, "", { Size = UDim2.fromOffset(520, 46), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.42, 150),
	Font = Enum.Font.GothamBlack, TextColor3 = CREAM, TextStrokeTransparency = 0.2, Visible = false, ZIndex = 30 })
local flashFrame = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 35 }, gui)

local function showResult(photo, result)
	result = result or {}
	if state and result.count then state.albumCount = result.count refreshAlbumNote() end
	local panel = openModal(720, 640, "Snap! Your Then & Now photo")
	local card = photoCard(panel, photo, 660, 23)
	card.Position = UDim2.fromOffset(30, 58)
	-- what happened to the photo
	local status
	if result.saved then
		status = string.format("✓ Saved to My Album (%d / %d)", result.count or 0, result.max or Config.ALBUM_MAX)
		if result.pinned then status ..= "   ✓ Pinned in your locker, spot " .. result.pinned end
	elseif result.full then
		status = "Your album is full! Delete some photos in My Album to save new ones."
	else
		status = "This photo couldn't be saved (your data didn't load)."
	end
	text(panel, status, { Size = UDim2.new(1, -60, 0, 22), Position = UDim2.new(0, 30, 1, -100),
		TextColor3 = result.saved and Color3.fromRGB(150, 230, 160) or Color3.fromRGB(255, 170, 170), Font = Enum.Font.GothamBold, ZIndex = 22 })
	local albumBtn = button(panel, "📒  Open My Album", { Size = UDim2.fromOffset(300, 44), Position = UDim2.new(0.5, -310, 1, -64),
		BackgroundColor3 = PURPLE, ZIndex = 22 }, function() showMyAlbum() end)
	stroke(albumBtn, GOLD, 2)
	local hasLocker = player:GetAttribute("LockerNo") ~= nil
	local lockerText = (result.pinned and "🔒  See it in My Locker") or (hasLocker and "📌  Pin to My Locker") or "Claim a hallway locker to pin it"
	local pinBtn = button(panel, lockerText, { Size = UDim2.fromOffset(300, 44),
		Position = UDim2.new(0.5, 10, 1, -64), BackgroundColor3 = hasLocker and Color3.fromRGB(40, 120, 70) or Color3.fromRGB(80, 70, 100),
		ZIndex = 22, AutoButtonColor = hasLocker }, function()
		if not hasLocker then return end
		local view = ask("MyLocker")
		if not view then return end
		if result.pinned then showLocker(view) return end
		local free
		for i = 1, Config.LOCKER_SLOTS do if not view.slots[i] then free = i break end end
		if not free then
			toast("Your locker is full. Pick a spot to swap.", "info")
			showLocker(view)
			return
		end
		local ok, newView = ask("Pin", free, photo.id)
		if ok then
			toast("Pinned in your locker!", "good", 2.5)
			showLocker(newView)
		else
			toast(newView or "Couldn't pin it.", "alert")
		end
	end)
	stroke(pinBtn, GOLD, 2)
end

------------------------------------------------------------------------
-- Small photos on the outside of locker doors, and my own prompt text
------------------------------------------------------------------------
local doorGuis = {}
local function refreshDoor(locker)
	if doorGuis[locker] then doorGuis[locker]:Destroy() doorGuis[locker] = nil end
	local id = locker:GetAttribute("DoorPhoto")
	local framePart = locker:FindFirstChild("DoorPhotoFrame")
	if not (id and framePart) then return end
	local sg = make("SurfaceGui", { Name = "DoorPhoto", Adornee = framePart, Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 80, LightInfluence = 0.5, MaxDistance = 45, ResetOnSpawn = false }, player.PlayerGui)
	doorGuis[locker] = sg
	local vp = make("ViewportFrame", { Size = UDim2.new(1, -8, 1, -14), Position = UDim2.fromOffset(4, 4), BackgroundColor3 = Color3.fromRGB(38, 70, 52),
		Ambient = Color3.fromRGB(160, 155, 150), LightDirection = Vector3.new(-0.4, -1, -0.8) }, sg)
	task.spawn(function()
		local f = PhotoCache:FindFirstChild(id)
		if not f then
			ask("EnsurePhoto", id)
			f = PhotoCache:WaitForChild(id, 20)
		end
		local scene = f and f:FindFirstChild("Then")
		if scene and sg.Parent then fillViewport(vp, scene, 1.5 / 1.05) end
	end)
end

local function fixMyPrompt(locker)
	local body = locker:FindFirstChild("LockerBody")
	local prompt = body and body:FindFirstChild("LockerPrompt")
	if prompt and locker:GetAttribute("OwnerId") == player.UserId and prompt.ActionText ~= "Open My Locker" then
		prompt.ActionText = "Open My Locker"
		prompt.ObjectText = "Locker No. " .. tostring(locker:GetAttribute("LockerNo"))
	end
end

local function watchLocker(locker)
	locker:GetAttributeChangedSignal("DoorPhoto"):Connect(function() refreshDoor(locker) end)
	locker.ChildAdded:Connect(function(c) if c.Name == "DoorPhotoFrame" then refreshDoor(locker) end end)
	locker.ChildRemoved:Connect(function(c) if c.Name == "DoorPhotoFrame" then refreshDoor(locker) end end)
	locker:GetAttributeChangedSignal("OwnerId"):Connect(function() task.defer(fixMyPrompt, locker) end)
	local function hookPrompt(prompt)
		prompt:GetPropertyChangedSignal("ActionText"):Connect(function() task.defer(fixMyPrompt, locker) end)
		fixMyPrompt(locker)
	end
	local body = locker:WaitForChild("LockerBody", 10)
	if body then
		local prompt = body:FindFirstChild("LockerPrompt")
		if prompt then hookPrompt(prompt) end
		body.ChildAdded:Connect(function(c) if c.Name == "LockerPrompt" then hookPrompt(c) end end)
	end
	refreshDoor(locker)
end
for _, l in ipairs(lockersFolder:GetChildren()) do task.spawn(watchLocker, l) end

------------------------------------------------------------------------
-- Messages from the server
------------------------------------------------------------------------
Event.OnClientEvent:Connect(function(kind, a, b)
	if kind == "Notice" then
		toast(a, b)
	elseif kind == "State" then
		state = a
	elseif kind == "ShowLocker" then
		showLocker(a)
	elseif kind == "BoothCountdown" then
		countLabel.Visible = true
		countLabel.Text = tostring(a)
		countSub.Visible = b ~= nil
		countSub.Text = b and ("Everyone: " .. b .. "!") or ""
		countLabel.TextTransparency = 0
		TweenService:Create(countLabel, TweenInfo.new(0.9), { TextTransparency = 0.6 }):Play()
		if a == 1 then
			task.delay(1, function()
				countLabel.Visible = false
				countSub.Visible = false
				flashFrame.BackgroundTransparency = 0
				TweenService:Create(flashFrame, TweenInfo.new(0.7), { BackgroundTransparency = 1 }):Play()
			end)
		end
	elseif kind == "PhotoTaken" then
		task.wait(0.6)
		showResult(a, b)
	elseif kind == "TitleEarned" then
		local t = Config.GetTitle(a)
		if t then toast("NEW LEGEND TITLE: " .. t.Name .. "!  Press Titles to wear it.", "title", 6) end
		state = ask("GetState") or state
	elseif kind == "BP" then
		floatPoints(a, b)
	elseif kind == "Fade" then
		fade()
	elseif kind == "LevelUp" then
		toast("⭐ LEVEL UP!  You are now Batch Level " .. tostring(a) .. "!", "title", 5)
		levelCard.BackgroundColor3 = Color3.fromRGB(150, 105, 25)
		TweenService:Create(levelCard, TweenInfo.new(1.2), { BackgroundColor3 = DEEP }):Play()
	elseif kind == "Daily" then
		local nextAmount = Config.DailyReward((b or 1) + 1)
		toast(("🎁 Daily reward! Day %d in a row: +%d Batch Points. Come back tomorrow for +%d!"):format(b or 1, a, nextAmount), "good", 7)
	end
end)

task.spawn(function()
	state = ask("GetState") or state
end)
