--!strict
-- AttachSAOHealthBar.luau
-- Attaches the Sword Art Online-style stepped HP bar BillboardGui, "+" buff badge,
-- and reactive TweenService health controller to Workspace["Red Commander"].

local Workspace = game:GetService("Workspace")
local npc = Workspace:FindFirstChild("Red Commander")
assert(npc, "Red Commander NPC not found in Workspace")

local head = npc:FindFirstChild("Head") :: BasePart?
local humanoid = npc:FindFirstChildOfClass("Humanoid")
assert(head and humanoid, "Missing Head or Humanoid on Red Commander")

-- Hide default Roblox nameplate/healthbar
humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None

local oldGui = head:FindFirstChild("SAOHealthBarGui")
if oldGui then oldGui:Destroy() end
local oldScript = npc:FindFirstChild("SAOHealthBarController")
if oldScript then oldScript:Destroy() end

local billboard = Instance.new("BillboardGui")
billboard.Name = "SAOHealthBarGui"
billboard.Adornee = head
billboard.Size = UDim2.new(6.8, 0, 2.0, 0)
billboard.StudsOffset = Vector3.new(0, 2.35, 0)
billboard.AlwaysOnTop = false
billboard.MaxDistance = 120
billboard.LightInfluence = 0
billboard.Parent = head

local root = Instance.new("Frame")
root.Name = "Root"
root.Size = UDim2.fromScale(1, 1)
root.BackgroundTransparency = 1
root.Parent = billboard

-- Boss Nameplate
local nameLabel = Instance.new("TextLabel")
nameLabel.Name = "BossName"
nameLabel.Position = UDim2.fromScale(0.03, 0.08)
nameLabel.Size = UDim2.fromScale(0.62, 0.30)
nameLabel.BackgroundTransparency = 1
nameLabel.Text = "Red Commander"
nameLabel.TextColor3 = Color3.fromRGB(246, 248, 252)
nameLabel.TextStrokeColor3 = Color3.fromRGB(20, 24, 30)
nameLabel.TextStrokeTransparency = 0.25
nameLabel.Font = Enum.Font.GothamBold
nameLabel.TextScaled = true
nameLabel.TextXAlignment = Enum.TextXAlignment.Left
nameLabel.Parent = root

-- SAO "+" Status Badge
local badge = Instance.new("Frame")
badge.Name = "StatusBadge"
badge.Position = UDim2.fromScale(0.66, 0.02)
badge.Size = UDim2.fromScale(0.115, 0.38)
badge.BackgroundColor3 = Color3.fromRGB(246, 248, 250)
badge.BackgroundTransparency = 0.06
badge.BorderSizePixel = 0
badge.Parent = root

local badgeAspect = Instance.new("UIAspectRatioConstraint")
badgeAspect.AspectRatio = 1
badgeAspect.Parent = badge

local badgeCorner = Instance.new("UICorner")
badgeCorner.CornerRadius = UDim.new(0.22, 0)
badgeCorner.Parent = badge

local badgeStroke = Instance.new("UIStroke")
badgeStroke.Color = Color3.fromRGB(95, 100, 108)
badgeStroke.Thickness = 1.6
badgeStroke.Transparency = 0.15
badgeStroke.Parent = badge

local plusV = Instance.new("Frame")
plusV.Name = "PlusV"
plusV.AnchorPoint = Vector2.new(0.5, 0.5)
plusV.Position = UDim2.fromScale(0.5, 0.5)
plusV.Size = UDim2.fromScale(0.14, 0.56)
plusV.BackgroundColor3 = Color3.fromRGB(82, 86, 94)
plusV.BorderSizePixel = 0
plusV.Parent = badge

local plusH = Instance.new("Frame")
plusH.Name = "PlusH"
plusH.AnchorPoint = Vector2.new(0.5, 0.5)
plusH.Position = UDim2.fromScale(0.5, 0.5)
plusH.Size = UDim2.fromScale(0.56, 0.14)
plusH.BackgroundColor3 = Color3.fromRGB(82, 86, 94)
plusH.BorderSizePixel = 0
plusH.Parent = badge

-- Stepped SAO HP Bar
local barContainer = Instance.new("Frame")
barContainer.Name = "BarContainer"
barContainer.Position = UDim2.fromScale(0.03, 0.45)
barContainer.Size = UDim2.fromScale(0.94, 0.34)
barContainer.BackgroundTransparency = 1
barContainer.Parent = root

local bezelLeft = Instance.new("Frame")
bezelLeft.Name = "BezelLeft"
bezelLeft.Position = UDim2.fromScale(0, 0)
bezelLeft.Size = UDim2.fromScale(0.68, 1)
bezelLeft.BackgroundColor3 = Color3.fromRGB(238, 242, 246)
bezelLeft.BackgroundTransparency = 0.08
bezelLeft.BorderSizePixel = 0
bezelLeft.ZIndex = 1
bezelLeft.Parent = barContainer

local bezelRight = Instance.new("Frame")
bezelRight.Name = "BezelRight"
bezelRight.Position = UDim2.fromScale(0.67, 0)
bezelRight.Size = UDim2.fromScale(0.33, 0.64)
bezelRight.BackgroundColor3 = Color3.fromRGB(238, 242, 246)
bezelRight.BackgroundTransparency = 0.08
bezelRight.BorderSizePixel = 0
bezelRight.ZIndex = 1
bezelRight.Parent = barContainer

local trackLeft = Instance.new("Frame")
trackLeft.Name = "TrackLeft"
trackLeft.Position = UDim2.fromScale(0.012, 0.12)
trackLeft.Size = UDim2.fromScale(0.658, 0.76)
trackLeft.BackgroundColor3 = Color3.fromRGB(58, 62, 68)
trackLeft.BackgroundTransparency = 0.18
trackLeft.BorderSizePixel = 0
trackLeft.ClipsDescendants = true
trackLeft.ZIndex = 2
trackLeft.Parent = barContainer

local trackRight = Instance.new("Frame")
trackRight.Name = "TrackRight"
trackRight.Position = UDim2.fromScale(0.668, 0.12)
trackRight.Size = UDim2.fromScale(0.320, 0.42)
trackRight.BackgroundColor3 = Color3.fromRGB(58, 62, 68)
trackRight.BackgroundTransparency = 0.18
trackRight.BorderSizePixel = 0
trackRight.ClipsDescendants = true
trackRight.ZIndex = 2
trackRight.Parent = barContainer

local function makeFill(parentFrame: Frame, name: string): Frame
	local fill = Instance.new("Frame")
	fill.Name = name
	fill.Position = UDim2.fromScale(0, 0)
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(112, 226, 56)
	fill.BorderSizePixel = 0
	fill.ZIndex = 3
	fill.Parent = parentFrame

	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0.0, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(0.35, Color3.fromRGB(232, 255, 224)),
		ColorSequenceKeypoint.new(1.0, Color3.fromRGB(178, 205, 175)),
	})
	grad.Parent = fill

	local gloss = Instance.new("Frame")
	gloss.Name = "TopGloss"
	gloss.Position = UDim2.fromScale(0, 0)
	gloss.Size = UDim2.fromScale(1, 0.28)
	gloss.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	gloss.BackgroundTransparency = 0.72
	gloss.BorderSizePixel = 0
	gloss.ZIndex = 4
	gloss.Parent = fill

	return fill
end

makeFill(trackLeft, "FillLeft")
makeFill(trackRight, "FillRight")

local hpText = Instance.new("TextLabel")
hpText.Name = "HPText"
hpText.Position = UDim2.fromScale(0.66, 0.68)
hpText.Size = UDim2.fromScale(0.34, 0.30)
hpText.BackgroundTransparency = 1
hpText.Text = string.format("%d / %d", math.floor(humanoid.Health), math.floor(humanoid.MaxHealth))
hpText.TextColor3 = Color3.fromRGB(238, 242, 248)
hpText.TextStrokeColor3 = Color3.fromRGB(20, 24, 30)
hpText.TextStrokeTransparency = 0.3
hpText.Font = Enum.Font.GothamMedium
hpText.TextScaled = true
hpText.TextXAlignment = Enum.TextXAlignment.Right
hpText.ZIndex = 5
hpText.Parent = barContainer

-- Reactive Controller Script
local controller = Instance.new("Script")
controller.Name = "SAOHealthBarController"
controller.Source = [[
local TweenService = game:GetService("TweenService")

local npc = script.Parent
local humanoid = npc:WaitForChild("Humanoid")
local head = npc:WaitForChild("Head")
local gui = head:WaitForChild("SAOHealthBarGui")

local barContainer = gui.Root.BarContainer
local fillLeft = barContainer.TrackLeft.FillLeft
local fillRight = barContainer.TrackRight.FillRight
local hpText = barContainer.HPText

local SPLIT_RATIO = 0.68
local COLOR_GREEN  = Color3.fromRGB(112, 226, 56) -- > 50%
local COLOR_YELLOW = Color3.fromRGB(242, 202, 48) -- 20% - 50%
local COLOR_RED    = Color3.fromRGB(230, 56, 56)  -- < 20%

local tweenInfo = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function updateBar()
	local maxHp = math.max(humanoid.MaxHealth, 1)
	local hp = math.clamp(humanoid.Health, 0, maxHp)
	local ratio = hp / maxHp

	local leftScale = math.clamp(ratio / SPLIT_RATIO, 0, 1)
	local rightScale = math.clamp((ratio - SPLIT_RATIO) / (1 - SPLIT_RATIO), 0, 1)

	local barColor = COLOR_GREEN
	if ratio <= 0.20 then
		barColor = COLOR_RED
	elseif ratio <= 0.50 then
		barColor = COLOR_YELLOW
	end

	TweenService:Create(fillLeft, tweenInfo, {
		Size = UDim2.fromScale(leftScale, 1),
		BackgroundColor3 = barColor,
	}):Play()

	TweenService:Create(fillRight, tweenInfo, {
		Size = UDim2.fromScale(rightScale, 1),
		BackgroundColor3 = barColor,
	}):Play()

	hpText.Text = string.format("%d / %d", math.ceil(hp), math.floor(maxHp))
end

humanoid.HealthChanged:Connect(updateBar)
humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(updateBar)
updateBar()
]]
controller.Parent = npc
