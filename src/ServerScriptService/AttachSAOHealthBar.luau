--!strict
-- AttachSAOHealthBar.luau
-- Attaches a 3D curved SAO stepped HP arc wrapping around the character,
-- a floating faceted 3D crimson crystal above the head, a clean nameplate,
-- and a reactive Heartbeat controller for smooth HP drain + crystal bob/spin.

local Workspace = game:GetService("Workspace")
local npc = Workspace:FindFirstChild("Red Commander")
assert(npc, "Red Commander NPC not found in Workspace")

local torso = npc:FindFirstChild("Torso") :: BasePart?
local head = npc:FindFirstChild("Head") :: BasePart?
local humanoid = npc:FindFirstChildOfClass("Humanoid")
assert(torso and head and humanoid, "Missing Torso, Head, or Humanoid on Red Commander")

-- Hide default Roblox nameplate/healthbar
humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None

-- Remove previous UI/models if re-running
for _, old in ipairs({
	head:FindFirstChild("SAOHealthBarGui"),
	head:FindFirstChild("SAONameplateGui"),
	head:FindFirstChild("CrystalMotor"),
	npc:FindFirstChild("SAOHealthBarController"),
	npc:FindFirstChild("SAOCurvedHPBar"),
	npc:FindFirstChild("SAOCrystal"),
}) do
	if old then old:Destroy() end
end

-- ==========================================
-- 1. FLOATING FACETED 3D SAO CRYSTAL ABOVE HEAD
-- ==========================================
local crystalModel = Instance.new("Model")
crystalModel.Name = "SAOCrystal"
crystalModel.Parent = npc

local crystalRoot = Instance.new("Part")
crystalRoot.Name = "CrystalRoot"
crystalRoot.Size = Vector3.new(0.1, 0.1, 0.1)
crystalRoot.Transparency = 1
crystalRoot.Anchored = false
crystalRoot.CanCollide = false
crystalRoot.Massless = true
crystalRoot.CastShadow = false
crystalRoot.CFrame = head.CFrame * CFrame.new(0, 2.80, 0)
crystalRoot.Parent = crystalModel
crystalModel.PrimaryPart = crystalRoot

local crystalMotor = Instance.new("Motor6D")
crystalMotor.Name = "CrystalMotor"
crystalMotor.Part0 = head
crystalMotor.Part1 = crystalRoot
crystalMotor.C0 = CFrame.new(0, 2.80, 0)
crystalMotor.C1 = CFrame.new(0, 0, 0)
crystalMotor.Parent = head

local w = 0.30
local topH = 0.44
local botH = 0.72

local topColors = {
	Color3.fromRGB(250, 72, 72),
	Color3.fromRGB(224, 38, 44),
	Color3.fromRGB(242, 58, 62),
	Color3.fromRGB(205, 30, 36),
}
local botColors = {
	Color3.fromRGB(215, 34, 40),
	Color3.fromRGB(168, 18, 24),
	Color3.fromRGB(196, 26, 32),
	Color3.fromRGB(150, 14, 20),
}

for i = 0, 3 do
	local rotY = CFrame.Angles(0, math.rad(i * 90), 0)

	local topCW = Instance.new("CornerWedgePart")
	topCW.Name = "TopCorner_" .. i
	topCW.Size = Vector3.new(w, topH, w)
	topCW.Color = topColors[i + 1]
	topCW.Material = Enum.Material.SmoothPlastic
	topCW.Anchored = false
	topCW.CanCollide = false
	topCW.Massless = true
	topCW.CastShadow = false
	topCW.CFrame = crystalRoot.CFrame * rotY * CFrame.new(-w / 2, topH / 2, w / 2)
	topCW.Parent = crystalModel
	local w1 = Instance.new("WeldConstraint")
	w1.Part0 = crystalRoot
	w1.Part1 = topCW
	w1.Parent = topCW

	local botCW = Instance.new("CornerWedgePart")
	botCW.Name = "BotCorner_" .. i
	botCW.Size = Vector3.new(w, botH, w)
	botCW.Color = botColors[i + 1]
	botCW.Material = Enum.Material.SmoothPlastic
	botCW.Anchored = false
	botCW.CanCollide = false
	botCW.Massless = true
	botCW.CastShadow = false
	botCW.CFrame = crystalRoot.CFrame * rotY * CFrame.new(w / 2, -botH / 2, w / 2) * CFrame.Angles(0, 0, math.pi)
	botCW.Parent = crystalModel
	local w2 = Instance.new("WeldConstraint")
	w2.Part0 = crystalRoot
	w2.Part1 = botCW
	w2.Parent = botCW
end

local crystalOutline = Instance.new("Highlight")
crystalOutline.Name = "CrystalOutline"
crystalOutline.Adornee = crystalModel
crystalOutline.FillTransparency = 1
crystalOutline.OutlineColor = Color3.fromRGB(36, 10, 14)
crystalOutline.OutlineTransparency = 0.05
crystalOutline.DepthMode = Enum.HighlightDepthMode.Occluded
crystalOutline.Parent = crystalModel

-- ==========================================
-- 2. CLEAN NAMEPLATE BETWEEN HEAD & CRYSTAL
-- ==========================================
local nameGui = Instance.new("BillboardGui")
nameGui.Name = "SAONameplateGui"
nameGui.Adornee = head
nameGui.Size = UDim2.new(4.8, 0, 1.05, 0)
nameGui.StudsOffset = Vector3.new(0, 1.60, 0)
nameGui.AlwaysOnTop = false
nameGui.MaxDistance = 100
nameGui.LightInfluence = 0
nameGui.Parent = head

local nameLbl = Instance.new("TextLabel")
nameLbl.Name = "NameLabel"
nameLbl.Position = UDim2.fromScale(0, 0)
nameLbl.Size = UDim2.fromScale(1, 0.56)
nameLbl.BackgroundTransparency = 1
nameLbl.Text = "Red Commander"
nameLbl.TextColor3 = Color3.fromRGB(250, 250, 252)
nameLbl.TextStrokeColor3 = Color3.fromRGB(16, 18, 22)
nameLbl.TextStrokeTransparency = 0.15
nameLbl.Font = Enum.Font.GothamMedium
nameLbl.TextScaled = true
nameLbl.Parent = nameGui

local titleLbl = Instance.new("TextLabel")
titleLbl.Name = "TitleLabel"
titleLbl.Position = UDim2.fromScale(0, 0.54)
titleLbl.Size = UDim2.fromScale(1, 0.42)
titleLbl.BackgroundTransparency = 1
titleLbl.Text = "Boss"
titleLbl.TextColor3 = Color3.fromRGB(235, 58, 66)
titleLbl.TextStrokeColor3 = Color3.fromRGB(18, 12, 14)
titleLbl.TextStrokeTransparency = 0.15
titleLbl.Font = Enum.Font.GothamBold
titleLbl.TextScaled = true
titleLbl.Parent = nameGui

-- ==========================================
-- 3. 3D CURVED SAO ARC HP BAR WRAPPING AROUND HEAD / SHOULDER
-- ==========================================
local arcModel = Instance.new("Model")
arcModel.Name = "SAOCurvedHPBar"
arcModel.Parent = npc

local SEGMENTS = 24
local RADIUS = 2.85
local TOP_Y = 2.65
local START_ANGLE = math.rad(28)
local END_ANGLE   = math.rad(126)
local TILT_ANGLE  = math.rad(28)

local arcLength = RADIUS * math.abs(END_ANGLE - START_ANGLE)
local segWidth = (arcLength / SEGMENTS) * 1.15

local function getSegmentHeight(t: number): number
	if t <= 0.52 then
		return 0.32
	elseif t <= 0.60 then
		local k = (t - 0.52) / 0.08
		return 0.32 - (0.32 - 0.17) * k
	else
		local k = (t - 0.60) / 0.40
		return 0.17 * (1 - k * 0.86)
	end
end

local function addFaceGui(part: Part, face: Enum.NormalId, segIndex: number)
	local sg = Instance.new("SurfaceGui")
	sg.Name = (face == Enum.NormalId.Front) and "FrontUI" or "BackUI"
	sg.Face = face
	sg.LightInfluence = 0
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 120
	sg.Parent = part

	local border = Instance.new("Frame")
	border.Name = "Border"
	border.Size = UDim2.fromScale(1, 1)
	border.BackgroundColor3 = Color3.fromRGB(238, 244, 248)
	border.BorderSizePixel = 0
	border.Parent = sg

	local leftPad = (segIndex == 1) and 0.14 or 0
	local rightPad = (segIndex == SEGMENTS) and 0.14 or 0
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.Position = UDim2.fromScale(leftPad, 0.13)
	track.Size = UDim2.fromScale(1 - leftPad - rightPad, 0.74)
	track.BackgroundColor3 = Color3.fromRGB(38, 42, 48)
	track.BackgroundTransparency = 0.22
	track.BorderSizePixel = 0
	track.ClipsDescendants = true
	track.Parent = border

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Position = UDim2.fromScale(0, 0)
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(122, 232, 42)
	fill.BorderSizePixel = 0
	fill.Parent = track
end

for i = 1, SEGMENTS do
	local t = (i - 0.5) / SEGMENTS
	local theta = START_ANGLE + (END_ANGLE - START_ANGLE) * t
	local h = getSegmentHeight(t)

	local px = -math.sin(theta) * RADIUS
	local pz = -math.cos(theta) * RADIUS
	local py = TOP_Y - (h / 2)

	local outward = Vector3.new(-math.sin(theta), 0, -math.cos(theta))
	local pos = Vector3.new(px, py, pz)
	local segLocalCF = CFrame.lookAt(pos, pos + outward) * CFrame.Angles(TILT_ANGLE, 0, 0)

	local seg = Instance.new("Part")
	seg.Name = string.format("ArcSeg_%02d", i)
	seg.Size = Vector3.new(segWidth, h, 0.02)
	seg.Transparency = 1
	seg.Anchored = false
	seg.CanCollide = false
	seg.Massless = true
	seg.CastShadow = false
	seg.CFrame = torso.CFrame * segLocalCF
	seg.Parent = arcModel

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = torso
	weld.Part1 = seg
	weld.Parent = seg

	addFaceGui(seg, Enum.NormalId.Front, i)
	addFaceGui(seg, Enum.NormalId.Back, i)
end

-- ==========================================
-- 4. REACTIVE CONTROLLER (Curved HP Drain + Crystal Bob/Spin)
-- ==========================================
local controller = Instance.new("Script")
controller.Name = "SAOHealthBarController"
controller.Source = [[
local RunService = game:GetService("RunService")

local npc = script.Parent
local humanoid = npc:WaitForChild("Humanoid")
local head = npc:WaitForChild("Head")
local arcModel = npc:WaitForChild("SAOCurvedHPBar")
local crystalMotor = head:WaitForChild("CrystalMotor")

local SEGMENTS = 24
local COLOR_GREEN  = Color3.fromRGB(122, 232, 42)
local COLOR_YELLOW = Color3.fromRGB(244, 206, 46)
local COLOR_RED    = Color3.fromRGB(232, 54, 54)

local segFills = {}
for i = 1, SEGMENTS do
	local seg = arcModel:WaitForChild(string.format("ArcSeg_%02d", i))
	segFills[i] = {
		front = seg.FrontUI.Border.Track.Fill,
		back  = seg.BackUI.Border.Track.Fill,
	}
end

local displayedRatio = math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1)
local targetRatio = displayedRatio

local function onHealthChanged()
	local maxHp = math.max(humanoid.MaxHealth, 1)
	targetRatio = math.clamp(humanoid.Health / maxHp, 0, 1)
end

humanoid.HealthChanged:Connect(onHealthChanged)
humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(onHealthChanged)

local baseCrystalC0 = CFrame.new(0, 2.80, 0)
local elapsed = 0

RunService.Heartbeat:Connect(function(dt)
	elapsed += dt

	-- Gentle SAO crystal hover bob + slow spin
	local bobY = math.sin(elapsed * 2.4) * 0.12
	crystalMotor.C0 = baseCrystalC0 * CFrame.new(0, bobY, 0) * CFrame.Angles(0, elapsed * 1.1, 0)

	-- Smoothly interpolate HP bar ratio
	displayedRatio += (targetRatio - displayedRatio) * math.min(dt * 10, 1)

	local barColor = COLOR_GREEN
	if displayedRatio <= 0.20 then
		barColor = COLOR_RED
	elseif displayedRatio <= 0.50 then
		barColor = COLOR_YELLOW
	end

	for i = 1, SEGMENTS do
		local segStart = (i - 1) / SEGMENTS
		local segEnd   = i / SEGMENTS
		local segFill  = math.clamp((displayedRatio - segStart) / (segEnd - segStart), 0, 1)

		local pair = segFills[i]
		pair.front.Size = UDim2.fromScale(segFill, 1)
		pair.front.BackgroundColor3 = barColor
		pair.back.Size  = UDim2.fromScale(segFill, 1)
		pair.back.BackgroundColor3  = barColor
	end
end)
]]
controller.Parent = npc
