--[[
  PhotoStudio  (ModuleScript inside LegendsServer)
  ---------------------------------------------------------------
  Turns a saved photo "recipe" into two little 3D scenes that screens can show:

     THEN  - everyone in the outfit they picked in the booth, in front of a chalkboard
     NOW   - everyone as their own avatar, at the reunion party

  A recipe looks like:
     { id = "ab12...", t = <time>, ppl = {
         { u = <UserId>, n = "Name", p = "Wave", th = "BluePolo", nw = "" }, ... } }
  An empty outfit ("") means the person's own avatar clothes. (Older photos may
  still have an alumni outfit in nw; those keep showing it.)

  Each person is rebuilt from their Roblox avatar (face, hair, skin), dressed in
  the chosen uniform, bent into the chosen pose and frozen in place (anchored).
  The result goes into ReplicatedStorage > Legends > PhotoCache > <id>, with a
  "Then" and a "Now" model. Screens copy them into ViewportFrames.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = ReplicatedStorage:WaitForChild("Legends")
local Config = require(folder:WaitForChild("LegendsConfig"))
local Cache = folder:WaitForChild("PhotoCache")
local Catalog = require(ReplicatedStorage:WaitForChild("UniformGallery"):WaitForChild("OutfitCatalog"))

local PhotoStudio = {}

local SPACING = 3.1
local CACHE_LIMIT = 120
local descCache = {}      -- [userId] = HumanoidDescription
local building = {}       -- [photoId] = true while being built

local SKINS = { Color3.fromRGB(224, 172, 128), Color3.fromRGB(198, 140, 100), Color3.fromRGB(240, 200, 160), Color3.fromRGB(170, 120, 85) }

local function plainDescription(u)
	local d = Instance.new("HumanoidDescription")
	local skin = SKINS[(math.abs(u) % #SKINS) + 1]
	d.HeadColor, d.TorsoColor, d.LeftArmColor, d.RightArmColor, d.LeftLegColor, d.RightLegColor = skin, skin, skin, skin, skin, skin
	return d
end

local function descriptionFor(u)
	if descCache[u] then return descCache[u] end
	local d
	if type(u) == "number" and u > 0 then
		local ok, result = pcall(function() return Players:GetHumanoidDescriptionFromUserId(u) end)
		if ok and result then d = result end
	end
	d = d or plainDescription(tonumber(u) or 0)
	descCache[u] = d
	return d
end

------------------------------------------------------------------------
-- Poses: bend the joints, then work out where every body part ends up
------------------------------------------------------------------------
local function rad(d) return math.rad(d or 0) end

-- turns a pose from LegendsConfig into a rotation for each joint name
local function poseRotations(pose)
	local rot = {}
	if not pose then return rot end
	for _, side in ipairs({ "Right", "Left" }) do
		local arm = (side == "Right") and pose.R or pose.L
		local s = (side == "Right") and 1 or -1
		if arm then
			rot[side .. "Shoulder"] = CFrame.Angles(rad(arm.Fwd), 0, s * rad(arm.Up))
			rot[side .. "Elbow"] = CFrame.Angles(rad(arm.Bend), 0, -s * rad(arm.BendIn))
		end
	end
	if pose.HeadTilt then rot.Neck = CFrame.Angles(0, 0, rad(pose.HeadTilt)) end
	if pose.Lean then rot.Waist = CFrame.Angles(0, 0, rad(-pose.Lean)) end
	if pose.LegOut then rot.LeftHip = CFrame.Angles(0, 0, rad(-pose.LegOut)) end
	if pose.Hips then
		rot.RightHip = CFrame.Angles(rad(pose.Hips), 0, 0)
		rot.LeftHip = CFrame.Angles(rad(pose.Hips * 0.6), 0, 0)
	end
	if pose.Knees then
		rot.RightKnee = CFrame.Angles(rad(-pose.Knees), 0, 0)
		rot.LeftKnee = CFrame.Angles(rad(-pose.Knees * 0.8), 0, 0)
	end
	return rot
end

-- places every part from the HumanoidRootPart outward, following the joints
-- (avatars use AnimationConstraint joints; older rigs use Motor6D)
local function solve(model, rootCF, rot)
	rot = rot or {}
	local I = CFrame.identity
	local root = model:FindFirstChild("HumanoidRootPart")
	root.CFrame = rootCF
	local known = { [root] = true }
	local links = {}
	for _, j in ipairs(model:GetDescendants()) do
		if j:IsA("AnimationConstraint") and j.Attachment0 and j.Attachment1 then
			local a0, a1 = j.Attachment0, j.Attachment1
			if a0.Parent:IsA("BasePart") and a1.Parent:IsA("BasePart") then
				table.insert(links, { a = a0.Parent, b = a1.Parent, ab = a0.CFrame * (rot[j.Name] or I) * a1.CFrame:Inverse() })
			end
		elseif j:IsA("JointInstance") and j.Part0 and j.Part1 and not j:FindFirstAncestorWhichIsA("Accoutrement") then
			table.insert(links, { a = j.Part0, b = j.Part1, ab = j.C0 * (rot[j.Name] or I) * j.C1:Inverse() })
		elseif j:IsA("RigidConstraint") and j.Attachment0 and j.Attachment1 and not j:FindFirstAncestorWhichIsA("Accoutrement") then
			local a0, a1 = j.Attachment0, j.Attachment1
			if a0.Parent:IsA("BasePart") and a1.Parent:IsA("BasePart") then
				table.insert(links, { a = a0.Parent, b = a1.Parent, ab = a0.CFrame * a1.CFrame:Inverse() })
			end
		end
	end
	local progress = true
	while progress do
		progress = false
		for _, l in ipairs(links) do
			if known[l.a] and not known[l.b] then
				l.b.CFrame = l.a.CFrame * l.ab
				known[l.b], progress = true, true
			elseif known[l.b] and not known[l.a] then
				l.a.CFrame = l.b.CFrame * l.ab:Inverse()
				known[l.a], progress = true, true
			end
		end
	end
	-- hair and hats: line up each accessory's attachment with the matching one on the body
	local bodyAttachments = {}
	for _, part in ipairs(model:GetChildren()) do
		if part:IsA("BasePart") then
			for _, a in ipairs(part:GetChildren()) do
				if a:IsA("Attachment") then bodyAttachments[a.Name] = a end
			end
		end
	end
	for _, acc in ipairs(model:GetChildren()) do
		local handle = acc:IsA("Accoutrement") and acc:FindFirstChild("Handle")
		if handle then
			for _, a in ipairs(handle:GetChildren()) do
				local match = a:IsA("Attachment") and bodyAttachments[a.Name]
				if match then
					handle.CFrame = match.Parent.CFrame * match.CFrame * a.CFrame:Inverse()
					break
				end
			end
		end
	end
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		end
	end
end

------------------------------------------------------------------------
-- One person, dressed for THEN or NOW
------------------------------------------------------------------------
local function buildPerson(person, era)
	local desc = descriptionFor(person.u):Clone()
	-- no outfit picked ("" or missing) = the player's own avatar clothes, exactly as they are
	local outfit = Catalog.Get(era == "Then" and person.th or person.nw)
	if outfit then
		-- 3D layered clothing would cover the uniform, so it comes off; hair (even 3D hair) and hats stay
		local keep = {}
		for _, acc in ipairs(desc:GetAccessories(true)) do
			if not acc.IsLayered or acc.AccessoryType == Enum.AccessoryType.Hair then table.insert(keep, acc) end
		end
		desc:SetAccessories(keep, true)
		desc.Shirt = outfit.ShirtAssetId or 0
		desc.Pants = outfit.PantsAssetId or 0
		desc.GraphicTShirt = 0
	end
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		warn("[PhotoStudio] Couldn't build", person.n, model)
		return nil
	end
	for _, s in ipairs(model:GetDescendants()) do
		if s:IsA("LuaSourceContainer") then s:Destroy() end
	end
	if outfit and (outfit.ShirtTemplate or 0) > 0 then
		for _, c in ipairs(model:GetChildren()) do if c:IsA("Shirt") or c:IsA("ShirtGraphic") then c:Destroy() end end
		local shirt = Instance.new("Shirt")
		shirt.ShirtTemplate = "rbxassetid://" .. outfit.ShirtTemplate
		shirt.Parent = model
	end
	if outfit and (outfit.PantsTemplate or 0) > 0 then
		for _, c in ipairs(model:GetChildren()) do if c:IsA("Pants") then c:Destroy() end end
		local pants = Instance.new("Pants")
		pants.PantsTemplate = "rbxassetid://" .. outfit.PantsTemplate
		pants.Parent = model
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
	model.Name = person.n or "Batchmate"
	return model, poseRotations(Config.GetPose(person.p))
end

------------------------------------------------------------------------
-- Backgrounds (made of parts: text can't be drawn inside a 3D picture frame,
-- so the screen adds the words on top)
------------------------------------------------------------------------
local function block(parent, size, cf, color, material, shape)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then p.Shape = shape end
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function balloons(m, width, colors)
	for side = -1, 1, 2 do
		for i = 1, 4 do
			local x = side * (width / 2 + 0.8 + (i % 2) * 0.8)
			local y = 5.2 + i * 0.9
			block(m, Vector3.new(1.2, 1.4, 1.2), CFrame.new(x, y, -1.8 + (i % 2) * 0.4), colors[(i + side) % #colors + 1], Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		end
	end
end

local function plant(m, x)
	block(m, Vector3.new(1.2, 1.4, 1.2), CFrame.new(x, 0.7, -1.6), Color3.fromRGB(150, 90, 55), Enum.Material.Wood, Enum.PartType.Cylinder).CFrame =
		CFrame.new(x, 0.7, -1.6) * CFrame.Angles(0, 0, math.rad(90))
	block(m, Vector3.new(2.2, 2.2, 2.2), CFrame.new(x, 2.4, -1.6), Color3.fromRGB(60, 120, 60), Enum.Material.Grass, Enum.PartType.Ball)
	local flowers = { Color3.fromRGB(240, 90, 130), Color3.fromRGB(255, 210, 70), Color3.fromRGB(255, 255, 255) }
	for k = 1, 5 do
		local a = k * 1.3
		block(m, Vector3.new(0.5, 0.5, 0.5), CFrame.new(x + math.cos(a) * 0.9, 2.6 + math.sin(a * 2) * 0.6, -1.0), flowers[k % 3 + 1], Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	end
end

-- the NOW backgrounds (see Config.SCENES)
local NOW_SCENES = {}

NOW_SCENES.Party = function(m, W, width)
	block(m, Vector3.new(W, 0.4, 14), CFrame.new(0, -0.2, 3), Color3.fromRGB(95, 25, 45), Enum.Material.Carpet)
	block(m, Vector3.new(W, 16, 0.5), CFrame.new(0, 8, -3), Color3.fromRGB(112, 24, 48), Enum.Material.Fabric)
	block(m, Vector3.new(width + 2, 1.1, 0.2), CFrame.new(0, 8.4, -2.65), Color3.fromRGB(222, 178, 70), Enum.Material.Metal)
	for i = 0, math.floor(W / 1.5) do
		local x = -W / 2 + i * 1.5
		block(m, Vector3.new(0.3, 0.3, 0.3), CFrame.new(x, 10 + math.sin(i * 0.9) * 0.25, -2.6), Color3.fromRGB(255, 230, 160), Enum.Material.Neon, Enum.PartType.Ball)
	end
	balloons(m, width, { Color3.fromRGB(222, 178, 70), Color3.fromRGB(245, 245, 250), Color3.fromRGB(170, 40, 70) })
end

NOW_SCENES.Grad = function(m, W, width)
	-- wooden stage, navy curtain, a tarpaulin and flowers
	block(m, Vector3.new(W, 0.4, 14), CFrame.new(0, -0.2, 3), Color3.fromRGB(140, 96, 60), Enum.Material.WoodPlanks)
	block(m, Vector3.new(W, 16, 0.5), CFrame.new(0, 8, -3), Color3.fromRGB(26, 36, 84), Enum.Material.Fabric)
	for i = 0, math.floor(W / 1.2) do   -- curtain folds
		block(m, Vector3.new(0.35, 16, 0.3), CFrame.new(-W / 2 + i * 1.2, 8, -2.7), Color3.fromRGB(20, 28, 66), Enum.Material.Fabric)
	end
	local tw = width + 2
	block(m, Vector3.new(tw + 0.4, 2.6, 0.2), CFrame.new(0, 7.8, -2.45), Color3.fromRGB(222, 178, 70), Enum.Material.Metal)
	block(m, Vector3.new(tw, 2.2, 0.2), CFrame.new(0, 7.8, -2.35), Color3.fromRGB(250, 246, 236))
	block(m, Vector3.new(tw, 0.35, 0.05), CFrame.new(0, 8.6, -2.22), Color3.fromRGB(0, 56, 168))
	block(m, Vector3.new(tw, 0.35, 0.05), CFrame.new(0, 7.0, -2.22), Color3.fromRGB(206, 17, 38))
	-- a gold seal in the middle of the tarp
	block(m, Vector3.new(0.1, 1.0, 1.0), CFrame.new(0, 7.8, -2.2) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(222, 178, 70), Enum.Material.Metal, Enum.PartType.Cylinder)
	-- podium on the side and flowers
	local px = width / 2 + 1.6
	block(m, Vector3.new(1.6, 3.2, 1.2), CFrame.new(-px, 1.6, -1.4), Color3.fromRGB(110, 70, 40), Enum.Material.Wood)
	block(m, Vector3.new(0.8, 0.8, 0.1), CFrame.new(-px, 2.2, -0.75), Color3.fromRGB(222, 178, 70), Enum.Material.Metal, Enum.PartType.Cylinder).CFrame =
		CFrame.new(-px, 2.2, -0.75) * CFrame.Angles(0, math.rad(90), 0)
	plant(m, px)
	plant(m, -px - 1.8)
end

NOW_SCENES.Gate = function(m, W, width)
	-- the school gate on a sunny day
	block(m, Vector3.new(W, 0.4, 14), CFrame.new(0, -0.2, 3), Color3.fromRGB(170, 166, 158), Enum.Material.Concrete)
	block(m, Vector3.new(W, 16, 0.5), CFrame.new(0, 8, -3.4), Color3.fromRGB(150, 200, 236), Enum.Material.SmoothPlastic)
	block(m, Vector3.new(W, 1.8, 0.8), CFrame.new(0, 0.9, -2.9), Color3.fromRGB(70, 130, 70), Enum.Material.Grass)   -- hedge
	local gx = width / 2 + 1.4
	for _, s in ipairs({ -1, 1 }) do
		block(m, Vector3.new(1.6, 8.5, 1.6), CFrame.new(s * gx, 4.25, -2.2), Color3.fromRGB(150, 80, 62), Enum.Material.Brick)
		block(m, Vector3.new(2.0, 0.5, 2.0), CFrame.new(s * gx, 8.7, -2.2), Color3.fromRGB(78, 52, 76))
		block(m, Vector3.new(0.7, 0.7, 0.7), CFrame.new(s * gx, 9.3, -2.2), Color3.fromRGB(255, 236, 180), Enum.Material.Neon, Enum.PartType.Ball)
		-- open iron gate leaves
		for b = 0, 4 do
			block(m, Vector3.new(0.12, 5.5, 0.12), CFrame.new(s * (gx + 1.2 + b * 0.45), 2.9, -2.6), Color3.fromRGB(40, 40, 44), Enum.Material.Metal)
		end
	end
	block(m, Vector3.new(gx * 2 + 1.6, 1.2, 0.6), CFrame.new(0, 8.0, -2.2), Color3.fromRGB(122, 28, 54))         -- arch sign board
	block(m, Vector3.new(gx * 2 - 1.0, 0.2, 0.1), CFrame.new(0, 8.0, -1.88), Color3.fromRGB(222, 178, 70), Enum.Material.Metal)
	-- clouds and a tree
	for _, c in ipairs({ { -width / 2 - 2, 10.4 }, { width / 2 + 3, 11.2 }, { 0.5, 11.8 } }) do
		block(m, Vector3.new(3.2, 1.2, 0.3), CFrame.new(c[1], c[2], -3.1), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	end
	block(m, Vector3.new(4.5, 4.5, 2), CFrame.new(width / 2 + 4.2, 6.2, -2.8), Color3.fromRGB(70, 120, 60), Enum.Material.Grass, Enum.PartType.Ball)
end

NOW_SCENES.Fiesta = function(m, W, width)
	-- sunset fiesta with banderitas and capiz star lanterns
	block(m, Vector3.new(W, 0.4, 14), CFrame.new(0, -0.2, 3), Color3.fromRGB(176, 120, 80), Enum.Material.Brick)
	block(m, Vector3.new(W, 8, 0.5), CFrame.new(0, 12, -3), Color3.fromRGB(255, 150, 90), Enum.Material.SmoothPlastic)
	block(m, Vector3.new(W, 8, 0.5), CFrame.new(0, 4, -3), Color3.fromRGB(255, 200, 120), Enum.Material.SmoothPlastic)
	-- a bamboo nipa-hut wall low in the back
	for i = 0, math.floor(W / 0.7) do
		block(m, Vector3.new(3.2, 0.5, 0.5), CFrame.new(-W / 2 + i * 0.7, 1.6, -2.6), Color3.fromRGB(196, 160, 90), Enum.Material.Wood, Enum.PartType.Cylinder).CFrame =
			CFrame.new(-W / 2 + i * 0.7, 1.6, -2.6) * CFrame.Angles(0, 0, math.rad(90))
	end
	-- banderitas: two strings of little colored flags
	local colors = { Color3.fromRGB(230, 50, 60), Color3.fromRGB(255, 210, 50), Color3.fromRGB(40, 110, 200), Color3.fromRGB(60, 170, 90), Color3.fromRGB(240, 120, 200) }
	for row, yy in ipairs({ 9.6, 8.2 }) do
		local n = math.floor(W / 0.9)
		for i = 0, n do
			local x = -W / 2 + i * 0.9 + row * 0.3
			local sag = math.cos((x / (W / 2)) * math.pi / 2) * 0.6
			block(m, Vector3.new(0.55, 0.55, 0.05), CFrame.new(x, yy - sag, -2.5) * CFrame.Angles(0, 0, math.rad(45)), colors[(i + row) % #colors + 1])
		end
	end
	-- capiz star lanterns (parol)
	for _, sx in ipairs({ -width / 2 - 1.6, width / 2 + 1.6 }) do
		for k = 0, 1 do
			block(m, Vector3.new(1.3, 1.3, 0.2), CFrame.new(sx, 6.4, -2.2) * CFrame.Angles(0, 0, math.rad(k * 45)), Color3.fromRGB(255, 240, 200), Enum.Material.Neon)
		end
		block(m, Vector3.new(0.05, 2.5, 0.05), CFrame.new(sx, 8.2, -2.2), Color3.fromRGB(60, 50, 40))
	end
	balloons(m, width + 3, { Color3.fromRGB(230, 50, 60), Color3.fromRGB(255, 210, 50), Color3.fromRGB(40, 110, 200) })
end

local function backdrop(era, width, sc)
	local m = Instance.new("Model")
	m.Name = "Backdrop"
	local W = width + 14
	if era == "Now" then
		(NOW_SCENES[sc] or NOW_SCENES.Party)(m, W, width)
		return m
	end
	if era == "Then" then
		block(m, Vector3.new(W, 0.4, 14), CFrame.new(0, -0.2, 3), Color3.fromRGB(150, 105, 65), Enum.Material.WoodPlanks)
		block(m, Vector3.new(W, 16, 0.5), CFrame.new(0, 8, -3), Color3.fromRGB(240, 228, 200), Enum.Material.Plaster)
		block(m, Vector3.new(W, 1.2, 0.6), CFrame.new(0, 0.6, -2.75), Color3.fromRGB(110, 70, 40), Enum.Material.Wood)
		local bw = width + 3
		block(m, Vector3.new(bw + 0.6, 5.4, 0.3), CFrame.new(0, 5.9, -2.7), Color3.fromRGB(120, 78, 40), Enum.Material.Wood)
		block(m, Vector3.new(bw, 4.8, 0.3), CFrame.new(0, 5.9, -2.6), Color3.fromRGB(38, 70, 52), Enum.Material.Slate)
		block(m, Vector3.new(bw, 0.15, 0.5), CFrame.new(0, 3.45, -2.35), Color3.fromRGB(120, 78, 40), Enum.Material.Wood)
		-- chalk doodles
		local chalk = Color3.fromRGB(235, 235, 225)
		for i = 0, 4 do
			block(m, Vector3.new(1.4 - i * 0.15, 0.08, 0.05), CFrame.new(-bw / 2 + 1.6, 7.4 - i * 0.45, -2.42), chalk)
		end
		block(m, Vector3.new(0.9, 0.9, 0.05), CFrame.new(bw / 2 - 1.5, 7.1, -2.42) * CFrame.Angles(0, 0, math.rad(45)), chalk)
		block(m, Vector3.new(0.75, 0.75, 0.06), CFrame.new(bw / 2 - 1.5, 7.1, -2.4) * CFrame.Angles(0, 0, math.rad(45)), Color3.fromRGB(38, 70, 52))
		-- wall clock
		block(m, Vector3.new(0.2, 1.4, 1.4), CFrame.new(0, 10.2, -2.7) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(250, 250, 245), nil, Enum.PartType.Cylinder)
		block(m, Vector3.new(0.06, 0.5, 0.05), CFrame.new(0, 10.4, -2.55), Color3.fromRGB(30, 30, 30))
		block(m, Vector3.new(0.35, 0.06, 0.05), CFrame.new(0.15, 10.2, -2.55), Color3.fromRGB(30, 30, 30))
	end
	return m
end

------------------------------------------------------------------------
-- Build a photo (once); returns true when it's ready in PhotoCache
------------------------------------------------------------------------
function PhotoStudio.ensure(photo)
	if type(photo) ~= "table" or type(photo.id) ~= "string" or type(photo.ppl) ~= "table" then return false end
	if Cache:FindFirstChild(photo.id) then return true end
	if building[photo.id] then
		local t = os.clock()
		while building[photo.id] and os.clock() - t < 30 do task.wait(0.1) end
		return Cache:FindFirstChild(photo.id) ~= nil
	end
	building[photo.id] = true
	local ok, err = pcall(function()
		local f = Instance.new("Folder")
		f.Name = photo.id
		local n = math.min(#photo.ppl, Config.BOOTH_MAX_PEOPLE + Config.STUDIO_PHOTO_BUDDIES)
		local group = type(photo.g) == "string" and Config.GetGroupPose(photo.g) or nil
		local spacing = (group and group.Spacing) or SPACING
		local width = math.max(n * spacing, 5)
		for _, era in ipairs({ "Then", "Now" }) do
			local scene = Instance.new("Model")
			scene.Name = era
			backdrop(era, width, photo.sc).Parent = scene
			if era == "Now" and group and group.Caps then
				-- graduation caps flying in the air
				for k = 1, n + 2 do
					local cx = (k - (n + 3) / 2) * spacing * 0.9
					local cy = 7.2 + (k % 3) * 0.6
					local tilt = CFrame.Angles(math.rad(20 + k * 17), math.rad(k * 40), math.rad(-15 + k * 11))
					local cap = CFrame.new(cx, cy, 0.6) * tilt
					block(scene, Vector3.new(1.5, 0.12, 1.5), cap, Color3.fromRGB(25, 25, 30))
					block(scene, Vector3.new(0.45, 0.9, 0.9), cap * CFrame.new(0, -0.28, 0), Color3.fromRGB(25, 25, 30), nil, Enum.PartType.Cylinder).CFrame =
						cap * CFrame.new(0, -0.28, 0) * CFrame.Angles(0, 0, math.rad(90))
					block(scene, Vector3.new(0.08, 0.7, 0.08), cap * CFrame.new(0.6, -0.35, 0.3), Color3.fromRGB(222, 178, 70))
				end
			end
			for i = 1, n do
				local person = photo.ppl[i]
				local fig, rot = buildPerson(person, era)
				if fig then
					local x = (i - (n + 1) / 2) * spacing
					local hum = fig:FindFirstChildOfClass("Humanoid")
					local root = fig:FindFirstChild("HumanoidRootPart")
					local y = (hum and hum.HipHeight or 2) + root.Size.Y / 2 + ((group and group.Jump) or 0)
					-- face the camera, turned a little toward the middle of the group
					local cf = CFrame.new(x, y, 0) * CFrame.Angles(0, math.rad(180 - x * 4), 0)
					solve(fig, cf, rot)
					fig.Parent = scene
				end
			end
			scene:SetAttribute("Width", width)
			scene:SetAttribute("Lift", (group and (group.Jump or (group.Caps and 1.2))) or 0)
			scene.Parent = f
		end
		f:SetAttribute("People", n)
		-- keep the cache from growing forever
		local list = Cache:GetChildren()
		if #list >= CACHE_LIMIT then list[1]:Destroy() end
		f.Parent = Cache
	end)
	building[photo.id] = nil
	if not ok then warn("[PhotoStudio] Photo build failed:", err) end
	return ok and Cache:FindFirstChild(photo.id) ~= nil
end

PhotoStudio._solve = solve   -- for testing poses

return PhotoStudio
