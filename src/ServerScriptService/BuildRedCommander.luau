--!strict
-- BuildRedCommander.luau
-- Builds the R6 "Red Commander" boss NPC with crimson armor, flowing white cape,
-- LiberatorShield (Left Arm), and LiberatorSword (Right Arm) in Workspace.

local Workspace = game:GetService("Workspace")

-- Remove previous version if re-running
local existing = Workspace:FindFirstChild("Red Commander")
if existing then
	existing:Destroy()
end

-- Determine spawn position cleanly in front of SpawnLocation
local spawnLoc = Workspace:FindFirstChildOfClass("SpawnLocation")
local basePos = Vector3.new(0, 0, -14)
if spawnLoc then
	basePos = Vector3.new(spawnLoc.Position.X, spawnLoc.Position.Y + spawnLoc.Size.Y / 2, spawnLoc.Position.Z - 14)
end

-- Palette
local COL_SKIN       = Color3.fromRGB(235, 200, 168)
local COL_RED        = Color3.fromRGB(178, 24, 30)
local COL_RED_DARK   = Color3.fromRGB(128, 16, 22)
local COL_WHITE      = Color3.fromRGB(238, 240, 246)
local COL_SILVER     = Color3.fromRGB(186, 194, 208)
local COL_STEEL      = Color3.fromRGB(220, 226, 238)
local COL_DARK       = Color3.fromRGB(34, 36, 42)
local COL_HAIR       = Color3.fromRGB(130, 122, 114)
local COL_HAIR_DARK  = Color3.fromRGB(92, 85, 78)
local COL_CAPE_INNER = Color3.fromRGB(196, 200, 212)
local COL_BUCKLE     = Color3.fromRGB(165, 170, 180)
local COL_TIP_SHADE  = Color3.fromRGB(170, 182, 202)

local npc = Instance.new("Model")
npc.Name = "Red Commander"

local function makeCorePart(name: string, size: Vector3, color: Color3, cf: CFrame, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = cf
	p.Anchored = false
	p.CanCollide = (name == "Torso" or name == "Head")
	p.Parent = npc
	return p
end

local rootCF = CFrame.new(basePos + Vector3.new(0, 3, 0)) * CFrame.Angles(0, math.rad(180), 0)

local hrp = makeCorePart("HumanoidRootPart", Vector3.new(2, 2, 1), COL_DARK, rootCF)
hrp.Transparency = 1
hrp.CanCollide = false

local torso = makeCorePart("Torso", Vector3.new(2, 2, 1), COL_RED, rootCF)
local head = makeCorePart("Head", Vector3.new(2, 1, 1), COL_SKIN, rootCF * CFrame.new(0, 1.5, 0))
local headMesh = Instance.new("SpecialMesh")
headMesh.MeshType = Enum.MeshType.Head
headMesh.Scale = Vector3.new(1.25, 1.25, 1.25)
headMesh.Parent = head

local leftArm  = makeCorePart("Left Arm",  Vector3.new(1, 2, 1), COL_RED,  rootCF * CFrame.new(-1.5, 0, 0))
local rightArm = makeCorePart("Right Arm", Vector3.new(1, 2, 1), COL_RED,  rootCF * CFrame.new(1.5, 0, 0))
local leftLeg  = makeCorePart("Left Leg",  Vector3.new(1, 2, 1), COL_DARK, rootCF * CFrame.new(-0.5, -2, 0))
local rightLeg = makeCorePart("Right Leg", Vector3.new(1, 2, 1), COL_DARK, rootCF * CFrame.new(0.5, -2, 0))

-- Standard R6 Motor6Ds
local function makeMotor(name: string, part0: BasePart, part1: BasePart, c0: CFrame, c1: CFrame): Motor6D
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0 = part0
	m.Part1 = part1
	m.C0 = c0
	m.C1 = c1
	m.Parent = part0
	return m
end

makeMotor("RootJoint", hrp, torso,
	CFrame.new(0, 0, 0) * CFrame.Angles(-math.pi / 2, 0, math.pi),
	CFrame.new(0, 0, 0) * CFrame.Angles(-math.pi / 2, 0, math.pi)
)
makeMotor("Neck", torso, head,
	CFrame.new(0, 1, 0) * CFrame.Angles(-math.pi / 2, 0, math.pi),
	CFrame.new(0, -0.5, 0) * CFrame.Angles(-math.pi / 2, 0, math.pi)
)
makeMotor("Right Shoulder", torso, rightArm,
	CFrame.new(1, 0.5, 0) * CFrame.Angles(0, math.pi / 2, 0),
	CFrame.new(-0.5, 0.5, 0) * CFrame.Angles(0, math.pi / 2, 0)
)
makeMotor("Left Shoulder", torso, leftArm,
	CFrame.new(-1, 0.5, 0) * CFrame.Angles(0, -math.pi / 2, 0),
	CFrame.new(0.5, 0.5, 0) * CFrame.Angles(0, -math.pi / 2, 0)
)
makeMotor("Right Hip", torso, rightLeg,
	CFrame.new(1, -1, 0) * CFrame.Angles(0, math.pi / 2, 0),
	CFrame.new(0.5, 1, 0) * CFrame.Angles(0, math.pi / 2, 0)
)
makeMotor("Left Hip", torso, leftLeg,
	CFrame.new(-1, -1, 0) * CFrame.Angles(0, -math.pi / 2, 0),
	CFrame.new(-0.5, 1, 0) * CFrame.Angles(0, -math.pi / 2, 0)
)

-- Boss Humanoid (R6)
local humanoid = Instance.new("Humanoid")
humanoid.RigType = Enum.HumanoidRigType.R6
humanoid.DisplayName = "Red Commander"
humanoid.MaxHealth = 2000
humanoid.Health = 2000
humanoid.WalkSpeed = 16
humanoid.JumpPower = 50
humanoid.HipHeight = 0
humanoid.Parent = npc

npc.PrimaryPart = hrp

local armorFolder = Instance.new("Folder")
armorFolder.Name = "Armor"
armorFolder.Parent = npc

local function addPart(
	container: Instance,
	parentPart: BasePart,
	name: string,
	size: Vector3,
	color: Color3,
	offsetCF: CFrame,
	material: Enum.Material?,
	shape: Enum.PartType?,
	className: string?
): BasePart
	local p = Instance.new(className or "Part") :: BasePart
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	if p:IsA("Part") and shape then
		p.Shape = shape
	end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = false
	p.CanCollide = false
	p.Massless = true
	p.CFrame = parentPart.CFrame * offsetCF
	p.Parent = container

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = parentPart
	weld.Part1 = p
	weld.Parent = p
	return p
end

local function aPart(
	parentPart: BasePart,
	name: string,
	size: Vector3,
	color: Color3,
	offsetCF: CFrame,
	material: Enum.Material?,
	shape: Enum.PartType?,
	className: string?
): BasePart
	return addPart(armorFolder, parentPart, name, size, color, offsetCF, material, shape, className)
end

-- ==========================================
-- 1. FACE (Flush properly-scaled FacePlate on Head front)
-- ==========================================
local facePlate = aPart(head, "FacePlate", Vector3.new(0.92, 0.96, 0.02), Color3.new(1, 1, 1), CFrame.new(0, -0.02, -0.635))
facePlate.Transparency = 1

local faceGui = Instance.new("SurfaceGui")
faceGui.Name = "CommanderFace"
faceGui.Face = Enum.NormalId.Front
faceGui.CanvasSize = Vector2.new(256, 256)
faceGui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
faceGui.LightInfluence = 0.25
faceGui.Parent = facePlate

local function addFaceBox(name: string, pos: UDim2, size: UDim2, color: Color3, rot: number?, radius: number?)
	local f = Instance.new("Frame")
	f.Name = name
	f.Position = pos
	f.Size = size
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Rotation = rot or 0
	f.Parent = faceGui
	if radius then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, radius)
		c.Parent = f
	end
end

addFaceBox("LeftBrow",  UDim2.new(0.16, 0, 0.30, 0), UDim2.new(0.26, 0, 0.042, 0), Color3.fromRGB(68, 60, 54), 8, 4)
addFaceBox("RightBrow", UDim2.new(0.58, 0, 0.30, 0), UDim2.new(0.26, 0, 0.042, 0), Color3.fromRGB(68, 60, 54), -8, 4)

local function makeEye(xPos: number)
	addFaceBox("EyeWhite",  UDim2.new(xPos, 0, 0.39, 0),          UDim2.new(0.22, 0, 0.12, 0),   Color3.fromRGB(246, 246, 250), 0, 8)
	addFaceBox("UpperLash", UDim2.new(xPos - 0.01, 0, 0.38, 0),   UDim2.new(0.24, 0, 0.032, 0),  Color3.fromRGB(24, 24, 30),    0, 3)
	addFaceBox("Iris",      UDim2.new(xPos + 0.055, 0, 0.405, 0), UDim2.new(0.105, 0, 0.095, 0), Color3.fromRGB(68, 80, 98),    0, 24)
	addFaceBox("Pupil",     UDim2.new(xPos + 0.082, 0, 0.428, 0), UDim2.new(0.052, 0, 0.052, 0), Color3.fromRGB(16, 18, 24),    0, 14)
	addFaceBox("Shine",     UDim2.new(xPos + 0.068, 0, 0.415, 0), UDim2.new(0.028, 0, 0.026, 0), Color3.fromRGB(255, 255, 255), 0, 8)
end
makeEye(0.18)
makeEye(0.60)

addFaceBox("Nose",  UDim2.new(0.485, 0, 0.54, 0), UDim2.new(0.03, 0, 0.11, 0), Color3.fromRGB(178, 142, 114), 0, 4)
addFaceBox("Mouth", UDim2.new(0.36, 0, 0.74, 0),  UDim2.new(0.28, 0, 0.028, 0), Color3.fromRGB(108, 72, 58),  0, 4)

-- ==========================================
-- 2. HAIR (Slicked-back ash grey-brown + iconic left-side strand)
-- ==========================================
aPart(head, "HairTopCenter",   Vector3.new(1.24, 0.30, 1.32), COL_HAIR,      CFrame.new(0, 0.56, 0.06) * CFrame.Angles(math.rad(-8), 0, 0))
aPart(head, "HairTopSlopeL",   Vector3.new(0.42, 0.28, 1.30), COL_HAIR_DARK, CFrame.new(-0.48, 0.48, 0.08) * CFrame.Angles(math.rad(-8), 0, math.rad(24)))
aPart(head, "HairTopSlopeR",   Vector3.new(0.42, 0.28, 1.30), COL_HAIR_DARK, CFrame.new(0.48, 0.48, 0.08) * CFrame.Angles(math.rad(-8), 0, math.rad(-24)))
aPart(head, "HairBackMain",    Vector3.new(1.30, 1.06, 0.40), COL_HAIR,      CFrame.new(0, 0.06, 0.56))
aPart(head, "HairBackNape",    Vector3.new(1.12, 0.36, 0.30), COL_HAIR_DARK, CFrame.new(0, -0.46, 0.54) * CFrame.Angles(math.rad(10), 0, 0))
aPart(head, "HairSideL",       Vector3.new(0.24, 0.74, 0.96), COL_HAIR,      CFrame.new(-0.62, 0.16, 0.16))
aPart(head, "HairSideR",       Vector3.new(0.24, 0.74, 0.96), COL_HAIR,      CFrame.new(0.62, 0.16, 0.16))
aPart(head, "HairStrandUpper", Vector3.new(0.09, 0.52, 0.10), COL_HAIR,      CFrame.new(-0.54, 0.22, -0.50) * CFrame.Angles(math.rad(6), 0, math.rad(8)))
aPart(head, "HairStrandLower", Vector3.new(0.07, 0.50, 0.09), COL_HAIR_DARK, CFrame.new(-0.58, -0.26, -0.48) * CFrame.Angles(math.rad(-4), 0, math.rad(-4)))

-- ==========================================
-- 3. TORSO ARMOR (High Collar, Gorget, Breastplate, Belt, Tabard)
-- ==========================================
aPart(torso, "NeckUndersuit",   Vector3.new(0.84, 0.44, 0.84), COL_DARK,  CFrame.new(0, 1.12, 0), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
aPart(torso, "NeckWhiteStripe", Vector3.new(0.07, 0.32, 0.08), COL_WHITE, CFrame.new(0, 1.12, -0.43))

aPart(torso, "CollarBack",      Vector3.new(1.52, 0.58, 0.16), COL_RED,   CFrame.new(0, 1.24, 0.48) * CFrame.Angles(math.rad(10), 0, 0), Enum.Material.Metal)
aPart(torso, "CollarBackTrim",  Vector3.new(1.56, 0.08, 0.20), COL_WHITE, CFrame.new(0, 1.53, 0.52) * CFrame.Angles(math.rad(10), 0, 0))
aPart(torso, "CollarLeft",      Vector3.new(0.16, 0.58, 0.84), COL_RED,   CFrame.new(-0.74, 1.24, 0.08) * CFrame.Angles(0, 0, math.rad(-10)), Enum.Material.Metal)
aPart(torso, "CollarLeftTrim",  Vector3.new(0.20, 0.08, 0.88), COL_WHITE, CFrame.new(-0.78, 1.53, 0.08) * CFrame.Angles(0, 0, math.rad(-10)))
aPart(torso, "CollarRight",     Vector3.new(0.16, 0.58, 0.84), COL_RED,   CFrame.new(0.74, 1.24, 0.08) * CFrame.Angles(0, 0, math.rad(10)), Enum.Material.Metal)
aPart(torso, "CollarRightTrim", Vector3.new(0.20, 0.08, 0.88), COL_WHITE, CFrame.new(0.78, 1.53, 0.08) * CFrame.Angles(0, 0, math.rad(10)))

aPart(torso, "ChestMain",   Vector3.new(2.12, 1.38, 1.16), COL_RED,      CFrame.new(0, 0.26, -0.02), Enum.Material.Metal)
aPart(torso, "ChestLower",  Vector3.new(1.94, 0.65, 1.08), COL_RED_DARK, CFrame.new(0, -0.62, 0), Enum.Material.Metal)
aPart(torso, "GorgetTrim",  Vector3.new(0.74, 0.52, 0.10), COL_WHITE,    CFrame.new(0, 0.68, -0.60))
aPart(torso, "GorgetPlate", Vector3.new(0.60, 0.38, 0.12), COL_RED,      CFrame.new(0, 0.68, -0.63), Enum.Material.Metal)
aPart(torso, "PecTrimL",    Vector3.new(0.72, 0.32, 0.10), COL_WHITE,    CFrame.new(-0.62, 0.44, -0.59) * CFrame.Angles(0, 0, math.rad(-10)))
aPart(torso, "PecPlateL",   Vector3.new(0.60, 0.20, 0.12), COL_RED,      CFrame.new(-0.62, 0.44, -0.62) * CFrame.Angles(0, 0, math.rad(-10)), Enum.Material.Metal)
aPart(torso, "PecTrimR",    Vector3.new(0.72, 0.32, 0.10), COL_WHITE,    CFrame.new(0.62, 0.44, -0.59) * CFrame.Angles(0, 0, math.rad(10)))
aPart(torso, "PecPlateR",   Vector3.new(0.60, 0.20, 0.12), COL_RED,      CFrame.new(0.62, 0.44, -0.62) * CFrame.Angles(0, 0, math.rad(10)), Enum.Material.Metal)

aPart(torso, "Belt",            Vector3.new(2.14, 0.30, 1.20), COL_DARK,   CFrame.new(0, -0.82, 0))
aPart(torso, "BeltBuckleOuter", Vector3.new(0.46, 0.38, 0.14), COL_BUCKLE, CFrame.new(0, -0.82, -0.60), Enum.Material.Metal)
aPart(torso, "BeltBuckleInner", Vector3.new(0.28, 0.22, 0.17), COL_DARK,   CFrame.new(0, -0.82, -0.61))

aPart(torso, "WaistTrim",    Vector3.new(2.18, 0.10, 1.24), COL_WHITE, CFrame.new(0, -1.01, 0))
aPart(torso, "TabardBorder", Vector3.new(0.92, 1.54, 0.08), COL_WHITE, CFrame.new(0, -1.78, -0.56) * CFrame.Angles(math.rad(-6), 0, 0))
aPart(torso, "TabardMain",   Vector3.new(0.78, 1.42, 0.10), COL_RED,   CFrame.new(0, -1.76, -0.59) * CFrame.Angles(math.rad(-6), 0, 0))
aPart(torso, "TabardCrossV", Vector3.new(0.13, 0.60, 0.12), COL_WHITE, CFrame.new(0, -1.96, -0.61) * CFrame.Angles(math.rad(-6), 0, 0))
aPart(torso, "TabardCrossH", Vector3.new(0.40, 0.13, 0.12), COL_WHITE, CFrame.new(0, -1.84, -0.61) * CFrame.Angles(math.rad(-6), 0, 0))

-- ==========================================
-- 4. ARMS (Pauldrons, Vambraces, White Gloves)
-- ==========================================
local function dressArm(arm: BasePart, side: number)
	aPart(arm, "SleeveWhite",    Vector3.new(1.04, 0.45, 1.04), COL_WHITE, CFrame.new(0, 0.30, 0))
	aPart(arm, "PauldronMain",   Vector3.new(1.30, 0.78, 1.30), COL_RED,   CFrame.new(side * 0.14, 0.78, 0) * CFrame.Angles(0, 0, math.rad(-side * 12)), Enum.Material.Metal)
	aPart(arm, "PauldronTop",    Vector3.new(1.08, 0.30, 1.12), COL_RED,   CFrame.new(side * 0.06, 1.12, 0) * CFrame.Angles(0, 0, math.rad(-side * 8)), Enum.Material.Metal)
	aPart(arm, "PauldronRimBot", Vector3.new(1.34, 0.10, 1.34), COL_WHITE, CFrame.new(side * 0.18, 0.38, 0) * CFrame.Angles(0, 0, math.rad(-side * 12)))
	aPart(arm, "PauldronRimTop", Vector3.new(1.12, 0.08, 1.16), COL_WHITE, CFrame.new(side * 0.06, 1.24, 0) * CFrame.Angles(0, 0, math.rad(-side * 8)))
	aPart(arm, "PauldronCrossV", Vector3.new(0.06, 0.34, 0.09), COL_WHITE, CFrame.new(side * 0.80, 0.76, 0) * CFrame.Angles(0, 0, math.rad(-side * 12)))
	aPart(arm, "PauldronCrossH", Vector3.new(0.06, 0.09, 0.26), COL_WHITE, CFrame.new(side * 0.80, 0.82, 0) * CFrame.Angles(0, 0, math.rad(-side * 12)))
	aPart(arm, "Vambrace",       Vector3.new(1.08, 0.76, 1.08), COL_RED,   CFrame.new(0, -0.18, 0), Enum.Material.Metal)
	aPart(arm, "VambraceTrim",   Vector3.new(1.12, 0.10, 1.12), COL_WHITE, CFrame.new(0, -0.52, 0))
	aPart(arm, "Glove",          Vector3.new(1.06, 0.54, 1.06), COL_WHITE, CFrame.new(0, -0.78, 0))
end

dressArm(leftArm, -1)
dressArm(rightArm, 1)

-- ==========================================
-- 5. LEGS (Thigh Tassets, Knee Guards, Red Boots)
-- ==========================================
local function dressLeg(leg: BasePart, side: number)
	aPart(leg, "TassetPlate",  Vector3.new(1.12, 1.02, 1.12), COL_RED,      CFrame.new(side * 0.05, 0.44, -0.02), Enum.Material.Metal)
	aPart(leg, "TassetRimBot", Vector3.new(1.16, 0.09, 1.16), COL_WHITE,    CFrame.new(side * 0.05, -0.04, -0.02))
	aPart(leg, "CoatPanel",    Vector3.new(0.14, 1.50, 0.84), COL_RED,      CFrame.new(side * 0.58, 0.06, 0.04) * CFrame.Angles(0, 0, math.rad(side * 5)))
	aPart(leg, "CoatStripe",   Vector3.new(0.16, 0.90, 0.09), COL_WHITE,    CFrame.new(side * 0.60, 0.04, -0.22) * CFrame.Angles(0, 0, math.rad(side * 5)))
	aPart(leg, "KneeTrim",     Vector3.new(0.68, 0.42, 0.14), COL_WHITE,    CFrame.new(0, -0.16, -0.53))
	aPart(leg, "KneePlate",    Vector3.new(0.54, 0.30, 0.16), COL_RED,      CFrame.new(0, -0.16, -0.56), Enum.Material.Metal)
	aPart(leg, "BootShaft",    Vector3.new(1.08, 0.92, 1.08), COL_RED,      CFrame.new(0, -0.56, 0), Enum.Material.Metal)
	aPart(leg, "BootCuff",     Vector3.new(1.12, 0.09, 1.12), COL_WHITE,    CFrame.new(0, -0.14, 0))
	aPart(leg, "BootToe",      Vector3.new(0.94, 0.32, 0.42), COL_RED,      CFrame.new(0, -0.84, -0.62), Enum.Material.Metal)
	aPart(leg, "BootSole",     Vector3.new(1.02, 0.12, 1.48), COL_RED_DARK, CFrame.new(0, -0.96, -0.16))
end

dressLeg(leftLeg, -1)
dressLeg(rightLeg, 1)

-- ==========================================
-- 6. SEAMLESS FLOWING WHITE COMMANDER CAPE
-- ==========================================
aPart(torso, "CapeMantle", Vector3.new(2.50, 0.26, 0.48), COL_WHITE, CFrame.new(0, 0.94, 0.58))

local capePivot = CFrame.new(0, 0.92, 0.68) * CFrame.Angles(math.rad(-11), 0, 0)
aPart(torso, "CapeCenterOuter", Vector3.new(2.40, 3.85, 0.10), COL_WHITE,      capePivot * CFrame.new(0, -1.92, 0.05))
aPart(torso, "CapeCenterInner", Vector3.new(2.34, 3.82, 0.05), COL_CAPE_INNER, capePivot * CFrame.new(0, -1.92, -0.02))

local leftFlarePivot  = capePivot * CFrame.new(-0.88, 0, 0.01) * CFrame.Angles(0, math.rad(6), math.rad(-5))
local rightFlarePivot = capePivot * CFrame.new(0.88, 0, 0.01)  * CFrame.Angles(0, math.rad(-6), math.rad(5))

aPart(torso, "CapeSideLOuter", Vector3.new(0.85, 3.84, 0.09), COL_WHITE,      leftFlarePivot  * CFrame.new(-0.18, -1.92, 0.04))
aPart(torso, "CapeSideLInner", Vector3.new(0.82, 3.80, 0.05), COL_CAPE_INNER, leftFlarePivot  * CFrame.new(-0.18, -1.92, -0.02))
aPart(torso, "CapeSideROuter", Vector3.new(0.85, 3.84, 0.09), COL_WHITE,      rightFlarePivot * CFrame.new(0.18, -1.92, 0.04))
aPart(torso, "CapeSideRInner", Vector3.new(0.82, 3.80, 0.05), COL_CAPE_INNER, rightFlarePivot * CFrame.new(0.18, -1.92, -0.02))

-- ==========================================
-- 7. LIBERATOR SHIELD (Mounted on Left Arm)
-- ==========================================
local shieldModel = Instance.new("Model")
shieldModel.Name = "LiberatorShield"
shieldModel.Parent = npc

local shieldRoot = addPart(
	shieldModel, leftArm, "ShieldHandle",
	Vector3.new(0.36, 0.90, 0.18), COL_DARK,
	CFrame.new(-0.88, -0.35, -0.68) * CFrame.Angles(0, math.rad(26), math.rad(4)),
	Enum.Material.Metal
)
shieldRoot.Transparency = 1
shieldModel.PrimaryPart = shieldRoot

local function sPart(name: string, size: Vector3, color: Color3, offsetCF: CFrame, material: Enum.Material?, className: string?)
	return addPart(shieldModel, shieldRoot, name, size, color, offsetCF, material, nil, className)
end

sPart("StrapUpper",     Vector3.new(0.70, 0.14, 0.42), COL_DARK,      CFrame.new(0.24, 0.35, 0.24))
sPart("StrapLower",     Vector3.new(0.70, 0.14, 0.42), COL_DARK,      CFrame.new(0.24, -0.25, 0.24))
-- Outer Silver Rim (Z = +0.05, thickness 0.12)
sPart("RimCrownL",      Vector3.new(0.12, 0.62, 1.06), COL_SILVER,    CFrame.new(-0.53, 2.09, 0.05) * CFrame.Angles(0, math.rad(90), 0), Enum.Material.Metal, "WedgePart")
sPart("RimCrownR",      Vector3.new(0.12, 0.62, 1.06), COL_SILVER,    CFrame.new(0.53, 2.09, 0.05) * CFrame.Angles(0, math.rad(-90), 0), Enum.Material.Metal, "WedgePart")
sPart("RimBodyUpper",   Vector3.new(2.12, 1.50, 0.12), COL_SILVER,    CFrame.new(0, 1.03, 0.05), Enum.Material.Metal)
sPart("RimBodyLower",   Vector3.new(1.88, 1.20, 0.12), COL_SILVER,    CFrame.new(0, -0.32, 0.05), Enum.Material.Metal)
sPart("RimTipL",        Vector3.new(0.12, 0.92, 0.94), COL_SILVER,    CFrame.new(-0.47, -1.38, 0.05) * CFrame.Angles(0, math.rad(90), math.pi), Enum.Material.Metal, "WedgePart")
sPart("RimTipR",        Vector3.new(0.12, 0.92, 0.94), COL_SILVER,    CFrame.new(0.47, -1.38, 0.05) * CFrame.Angles(0, math.rad(-90), math.pi), Enum.Material.Metal, "WedgePart")
-- Inner White Face (Z = -0.02, thickness 0.08, zero coplanar overlap)
sPart("FaceCrownL",     Vector3.new(0.08, 0.52, 0.94), COL_WHITE,     CFrame.new(-0.47, 1.98, -0.02) * CFrame.Angles(0, math.rad(90), 0), Enum.Material.SmoothPlastic, "WedgePart")
sPart("FaceCrownR",     Vector3.new(0.08, 0.52, 0.94), COL_WHITE,     CFrame.new(0.47, 1.98, -0.02) * CFrame.Angles(0, math.rad(-90), 0), Enum.Material.SmoothPlastic, "WedgePart")
sPart("FaceBodyUpper",  Vector3.new(1.88, 1.44, 0.08), COL_WHITE,     CFrame.new(0, 1.00, -0.02))
sPart("FaceBodyLower",  Vector3.new(1.66, 1.16, 0.08), COL_WHITE,     CFrame.new(0, -0.30, -0.02))
sPart("FaceTipL",       Vector3.new(0.08, 0.78, 0.83), COL_TIP_SHADE, CFrame.new(-0.415, -1.27, -0.02) * CFrame.Angles(0, math.rad(90), math.pi), Enum.Material.SmoothPlastic, "WedgePart")
sPart("FaceTipR",       Vector3.new(0.08, 0.78, 0.83), COL_TIP_SHADE, CFrame.new(0.415, -1.27, -0.02) * CFrame.Angles(0, math.rad(-90), math.pi), Enum.Material.SmoothPlastic, "WedgePart")
-- Bold Crimson Cross (Z = -0.08 / -0.085)
sPart("CrossVert",      Vector3.new(0.30, 2.58, 0.05), COL_RED,       CFrame.new(0, 0.28, -0.08))
sPart("CrossVertTop",   Vector3.new(0.44, 0.24, 0.05), COL_RED,       CFrame.new(0, 1.56, -0.08))
sPart("CrossTipL",      Vector3.new(0.05, 0.26, 0.15), COL_RED,       CFrame.new(-0.075, -1.14, -0.08) * CFrame.Angles(0, math.rad(90), math.pi), Enum.Material.SmoothPlastic, "WedgePart")
sPart("CrossTipR",      Vector3.new(0.05, 0.26, 0.15), COL_RED,       CFrame.new(0.075, -1.14, -0.08) * CFrame.Angles(0, math.rad(-90), math.pi), Enum.Material.SmoothPlastic, "WedgePart")
sPart("CrossHoriz",     Vector3.new(1.36, 0.28, 0.05), COL_RED,       CFrame.new(0, 0.88, -0.085))
sPart("CrossHorizCapL", Vector3.new(0.18, 0.42, 0.05), COL_RED,       CFrame.new(-0.67, 0.88, -0.085))
sPart("CrossHorizCapR", Vector3.new(0.18, 0.42, 0.05), COL_RED,       CFrame.new(0.67, 0.88, -0.085))

-- ==========================================
-- 8. LIBERATOR SWORD (Vertical Broadsword held in Right Arm)
-- ==========================================
local swordModel = Instance.new("Model")
swordModel.Name = "LiberatorSword"
swordModel.Parent = npc

local swordHandle = addPart(
	swordModel, rightArm, "SwordHandle",
	Vector3.new(0.16, 1.05, 0.20), COL_DARK,
	CFrame.new(0, -0.88, -0.18) * CFrame.Angles(math.rad(-76), 0, 0),
	Enum.Material.Fabric
)
swordModel.PrimaryPart = swordHandle

local function wPart(name: string, size: Vector3, color: Color3, offsetCF: CFrame, material: Enum.Material?, shape: Enum.PartType?, className: string?)
	return addPart(swordModel, swordHandle, name, size, color, offsetCF, material, shape, className)
end

wPart("PommelNeck",       Vector3.new(0.22, 0.14, 0.24), COL_SILVER, CFrame.new(0, -0.58, 0), Enum.Material.Metal)
wPart("PommelCap",        Vector3.new(0.26, 0.16, 0.30), COL_WHITE,  CFrame.new(0, -0.70, 0), Enum.Material.Metal)
wPart("CrossguardMain",   Vector3.new(0.22, 0.16, 1.34), COL_WHITE,  CFrame.new(0, 0.56, 0), Enum.Material.Metal)
wPart("CrossguardTipTop", Vector3.new(0.20, 0.24, 0.18), COL_SILVER, CFrame.new(0, 0.56, 0.70), Enum.Material.Metal)
wPart("CrossguardTipBot", Vector3.new(0.20, 0.24, 0.18), COL_SILVER, CFrame.new(0, 0.56, -0.70), Enum.Material.Metal)
wPart("CrossguardCollar", Vector3.new(0.26, 0.28, 0.34), COL_SILVER, CFrame.new(0, 0.56, 0), Enum.Material.Metal)
wPart("GuardCrossV",      Vector3.new(0.29, 0.42, 0.09), COL_RED,    CFrame.new(0, 0.62, 0))
wPart("GuardCrossH",      Vector3.new(0.29, 0.09, 0.48), COL_RED,    CFrame.new(0, 0.56, 0))
wPart("BladeCore",        Vector3.new(0.08, 3.15, 0.32), COL_STEEL,  CFrame.new(0, 2.22, 0), Enum.Material.Metal)
wPart("BladeFuller",      Vector3.new(0.11, 2.65, 0.10), COL_SILVER, CFrame.new(0, 2.00, 0), Enum.Material.Metal)
wPart("BladeTipTop",      Vector3.new(0.08, 0.58, 0.16), COL_STEEL,  CFrame.new(0, 4.085, 0.08) * CFrame.Angles(0, math.rad(180), 0), Enum.Material.Metal, nil, "WedgePart")
wPart("BladeTipBot",      Vector3.new(0.08, 0.58, 0.16), COL_STEEL,  CFrame.new(0, 4.085, -0.08), Enum.Material.Metal, nil, "WedgePart")

npc.Parent = Workspace
npc:PivotTo(rootCF)
