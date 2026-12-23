--!strict
-- SwordCombatClient.luau
-- Input Action System bindings ([E / 1] Draw/Sheath, [LMB] 4-Hit M1 Combo),
-- smooth procedural upper-body R6 & R15 animations, blade slash trail, and SAO hit VFX.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local localPlayer = Players.LocalPlayer
local swordRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SwordAction") :: RemoteEvent
local combatContext = ReplicatedStorage:WaitForChild("Inputs"):WaitForChild("CombatContext")
local toggleAction = combatContext:WaitForChild("ToggleSword") :: InputAction
local attackAction = combatContext:WaitForChild("LightAttack") :: InputAction

local function easeInOutCubic(t: number): number
	if t < 0.5 then
		return 4 * t * t * t
	else
		return 1 - ((-2 * t + 2) ^ 3) / 2
	end
end

local function easeOutCubic(t: number): number
	return 1 - ((1 - t) ^ 3)
end

local function easeOutBack(t: number): number
	local c1 = 1.4
	local c3 = c1 + 1
	return 1 + c3 * ((t - 1) ^ 3) + c1 * ((t - 1) ^ 2)
end

local function rad(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local ZERO = CFrame.new()

local READY_R6 = {
	root = rad(4, 0, -14),
	rArm = rad(-14, 12, 26),
	lArm = rad(10, -8, -18),
	neck = rad(-3, 0, 14),
}

local ANIMS_R6: { [string]: any } = {
	Draw = {
		duration = 0.42, trailStart = 0.16, trailEnd = 0.34,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = ZERO,          rArm = ZERO,               lArm = ZERO,             neck = ZERO },
			{ t = 0.16, ease = easeInOutCubic, root = rad(6,0,-24),  rArm = rad(-26,-32,162),   lArm = rad(12,0,-28),    neck = rad(-4,0,20) },
			{ t = 0.28, ease = easeOutCubic,   root = rad(-4,0,16),  rArm = rad(-34,24,96),     lArm = rad(16,-12,-32),  neck = rad(2,0,-12) },
			{ t = 0.42, ease = easeOutCubic,   root = READY_R6.root, rArm = READY_R6.rArm,      lArm = READY_R6.lArm,    neck = READY_R6.neck },
		},
	},
	Sheath = {
		duration = 0.40, trailStart = 99, trailEnd = 99,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = READY_R6.root, rArm = READY_R6.rArm,      lArm = READY_R6.lArm,    neck = READY_R6.neck },
			{ t = 0.18, ease = easeInOutCubic, root = rad(6,0,-22),  rArm = rad(-24,-30,164),   lArm = rad(10,0,-20),    neck = rad(-4,0,18) },
			{ t = 0.40, ease = easeOutCubic,   root = ZERO,          rArm = ZERO,               lArm = ZERO,             neck = ZERO },
		},
	},
	Swing1 = {
		duration = 0.38, trailStart = 0.08, trailEnd = 0.23,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = READY_R6.root, rArm = READY_R6.rArm,      lArm = READY_R6.lArm,    neck = READY_R6.neck },
			{ t = 0.08, ease = easeOutCubic,   root = rad(-6,0,-34), rArm = rad(-46,-24,108),   lArm = rad(18,0,-40),    neck = rad(4,0,28) },
			{ t = 0.20, ease = easeOutBack,    root = rad(10,0,40),  rArm = rad(34,48,42),      lArm = rad(12,16,26),    neck = rad(-6,0,-32) },
			{ t = 0.38, ease = easeInOutCubic, root = READY_R6.root, rArm = READY_R6.rArm,      lArm = READY_R6.lArm,    neck = READY_R6.neck },
		},
	},
	Swing2 = {
		duration = 0.38, trailStart = 0.08, trailEnd = 0.23,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = rad(10,0,36),  rArm = rad(32,46,48),      lArm = rad(12,14,24),    neck = rad(-4,0,-28) },
			{ t = 0.08, ease = easeOutCubic,   root = rad(6,0,48),   rArm = rad(42,62,76),      lArm = rad(16,20,32),    neck = rad(-4,0,-36) },
			{ t = 0.20, ease = easeOutBack,    root = rad(6,0,-42),  rArm = rad(-56,-18,86),    lArm = rad(20,-14,-46),  neck = rad(-4,0,34) },
			{ t = 0.38, ease = easeInOutCubic, root = READY_R6.root, rArm = READY_R6.rArm,      lArm = READY_R6.lArm,    neck = READY_R6.neck },
		},
	},
	Swing3 = {
		duration = 0.40, trailStart = 0.09, trailEnd = 0.24,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = READY_R6.root, rArm = READY_R6.rArm,      lArm = READY_R6.lArm,    neck = READY_R6.neck },
			{ t = 0.09, ease = easeOutCubic,   root = rad(14,0,-32), rArm = rad(-18,-16,-24),   lArm = rad(12,0,-34),    neck = rad(-8,0,26) },
			{ t = 0.22, ease = easeOutBack,    root = rad(-10,0,34), rArm = rad(22,36,144),     lArm = rad(18,12,24),    neck = rad(8,0,-26) },
			{ t = 0.40, ease = easeInOutCubic, root = READY_R6.root, rArm = READY_R6.rArm,      lArm = READY_R6.lArm,    neck = READY_R6.neck },
		},
	},
	Swing4 = {
		duration = 0.54, trailStart = 0.14, trailEnd = 0.31,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = READY_R6.root, rArm = READY_R6.rArm,      lArm = READY_R6.lArm,    neck = READY_R6.neck },
			{ t = 0.14, ease = easeInOutCubic, root = rad(-14,0,-16),rArm = rad(-16,10,174),    lArm = rad(-10,-14,-125),neck = rad(10,0,12) },
			{ t = 0.28, ease = easeOutBack,    root = rad(22,0,28),  rArm = rad(18,22,16),      lArm = rad(16,12,38),    neck = rad(-14,0,-20) },
			{ t = 0.36, ease = easeOutCubic,   root = rad(18,0,24),  rArm = rad(16,20,20),      lArm = rad(14,10,34),    neck = rad(-10,0,-18) },
			{ t = 0.54, ease = easeInOutCubic, root = READY_R6.root, rArm = READY_R6.rArm,      lArm = READY_R6.lArm,    neck = READY_R6.neck },
		},
	},
}

local READY_R15 = {
	root = rad(-4, -14, 0),
	rArm = rad(28, -12, 16),
	lArm = rad(18, 10, -12),
	neck = rad(3, 14, 0),
}

local ANIMS_R15: { [string]: any } = {
	Draw = {
		duration = 0.42, trailStart = 0.16, trailEnd = 0.34,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = ZERO,           rArm = ZERO,              lArm = ZERO,            neck = ZERO },
			{ t = 0.16, ease = easeInOutCubic, root = rad(-6,-22,0),  rArm = rad(158,28,22),    lArm = rad(24,0,-14),   neck = rad(4,20,0) },
			{ t = 0.28, ease = easeOutCubic,   root = rad(4,16,0),    rArm = rad(92,-24,34),    lArm = rad(28,12,-18),  neck = rad(-2,-12,0) },
			{ t = 0.42, ease = easeOutCubic,   root = READY_R15.root, rArm = READY_R15.rArm,    lArm = READY_R15.lArm,  neck = READY_R15.neck },
		},
	},
	Sheath = {
		duration = 0.40, trailStart = 99, trailEnd = 99,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = READY_R15.root, rArm = READY_R15.rArm,    lArm = READY_R15.lArm,  neck = READY_R15.neck },
			{ t = 0.18, ease = easeInOutCubic, root = rad(-6,-20,0),  rArm = rad(162,28,20),    lArm = rad(18,0,-12),   neck = rad(4,18,0) },
			{ t = 0.40, ease = easeOutCubic,   root = ZERO,           rArm = ZERO,              lArm = ZERO,            neck = ZERO },
		},
	},
	Swing1 = {
		duration = 0.38, trailStart = 0.08, trailEnd = 0.23,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = READY_R15.root, rArm = READY_R15.rArm,    lArm = READY_R15.lArm,  neck = READY_R15.neck },
			{ t = 0.08, ease = easeOutCubic,   root = rad(6,-32,0),   rArm = rad(112,24,44),    lArm = rad(36,0,-18),   neck = rad(-4,28,0) },
			{ t = 0.20, ease = easeOutBack,    root = rad(-10,38,0),  rArm = rad(44,-48,-32),   lArm = rad(-22,-14,-12),neck = rad(6,-30,0) },
			{ t = 0.38, ease = easeInOutCubic, root = READY_R15.root, rArm = READY_R15.rArm,    lArm = READY_R15.lArm,  neck = READY_R15.neck },
		},
	},
	Swing2 = {
		duration = 0.38, trailStart = 0.08, trailEnd = 0.23,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = rad(-10,34,0),  rArm = rad(48,-46,-30),   lArm = rad(-20,-12,-12),neck = rad(4,-26,0) },
			{ t = 0.08, ease = easeOutCubic,   root = rad(-6,46,0),   rArm = rad(76,-58,-38),   lArm = rad(-28,-16,-16),neck = rad(4,-34,0) },
			{ t = 0.20, ease = easeOutBack,    root = rad(-6,-40,0),  rArm = rad(88,18,54),     lArm = rad(42,14,-20),  neck = rad(4,32,0) },
			{ t = 0.38, ease = easeInOutCubic, root = READY_R15.root, rArm = READY_R15.rArm,    lArm = READY_R15.lArm,  neck = READY_R15.neck },
		},
	},
	Swing3 = {
		duration = 0.40, trailStart = 0.09, trailEnd = 0.24,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = READY_R15.root, rArm = READY_R15.rArm,    lArm = READY_R15.lArm,  neck = READY_R15.neck },
			{ t = 0.09, ease = easeOutCubic,   root = rad(-14,-30,0), rArm = rad(-24,18,18),    lArm = rad(30,0,-14),   neck = rad(8,24,0) },
			{ t = 0.22, ease = easeOutBack,    root = rad(10,32,0),   rArm = rad(142,-34,-20),  lArm = rad(-20,-12,-16),neck = rad(-8,-24,0) },
			{ t = 0.40, ease = easeInOutCubic, root = READY_R15.root, rArm = READY_R15.rArm,    lArm = READY_R15.lArm,  neck = READY_R15.neck },
		},
	},
	Swing4 = {
		duration = 0.54, trailStart = 0.14, trailEnd = 0.31,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = READY_R15.root, rArm = READY_R15.rArm,    lArm = READY_R15.lArm,  neck = READY_R15.neck },
			{ t = 0.14, ease = easeInOutCubic, root = rad(14,-14,0),  rArm = rad(172,-10,16),   lArm = rad(120,14,10),  neck = rad(-10,12,0) },
			{ t = 0.28, ease = easeOutBack,    root = rad(-20,26,0),  rArm = rad(18,-22,-18),   lArm = rad(-34,-12,-16),neck = rad(12,-20,0) },
			{ t = 0.36, ease = easeOutCubic,   root = rad(-16,22,0),  rArm = rad(22,-18,-14),   lArm = rad(-30,-10,-14),neck = rad(10,-16,0) },
			{ t = 0.54, ease = easeInOutCubic, root = READY_R15.root, rArm = READY_R15.rArm,    lArm = READY_R15.lArm,  neck = READY_R15.neck },
		},
	},
}

local activeAnims: { [Model]: any } = {}
local idleWeights: { [Model]: number } = {}
local breathTime = 0

local function sampleAnim(anim: any, elapsed: number): (CFrame, CFrame, CFrame, CFrame)
	local keys = anim.keys
	if elapsed <= keys[1].t then
		return keys[1].root, keys[1].rArm, keys[1].lArm, keys[1].neck
	end
	for i = 1, #keys - 1 do
		local k0 = keys[i]
		local k1 = keys[i + 1]
		if elapsed <= k1.t then
			local raw = (elapsed - k0.t) / math.max(k1.t - k0.t, 0.001)
			local a = k1.ease(math.clamp(raw, 0, 1))
			return
				k0.root:Lerp(k1.root, a),
				k0.rArm:Lerp(k1.rArm, a),
				k0.lArm:Lerp(k1.lArm, a),
				k0.neck:Lerp(k1.neck, a)
		end
	end
	local last = keys[#keys]
	return last.root, last.rArm, last.lArm, last.neck
end

local function setSwordTrail(character: Model, enabled: boolean)
	local sword = character:FindFirstChild("PlayerIronSword")
	local blade = sword and sword:FindFirstChild("BladeCore")
	local trail = blade and blade:FindFirstChild("SlashTrail") :: Trail?
	if trail then trail.Enabled = enabled end
end

local function getRigJoints(char: Model)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return nil end

	if hum.RigType == Enum.HumanoidRigType.R6 then
		local hrp = char:FindFirstChild("HumanoidRootPart")
		local torso = char:FindFirstChild("Torso")
		if not (hrp and torso) then return nil end
		return {
			isR6 = true,
			root = hrp:FindFirstChild("RootJoint") :: Motor6D?,
			rArm = torso:FindFirstChild("Right Shoulder") :: Motor6D?,
			lArm = torso:FindFirstChild("Left Shoulder") :: Motor6D?,
			neck = torso:FindFirstChild("Neck") :: Motor6D?,
		}
	else
		local uTorso = char:FindFirstChild("UpperTorso")
		local rUpper = char:FindFirstChild("RightUpperArm")
		local lUpper = char:FindFirstChild("LeftUpperArm")
		local head   = char:FindFirstChild("Head")
		if not (uTorso and rUpper and lUpper and head) then return nil end
		return {
			isR6 = false,
			root = uTorso:FindFirstChild("Waist") :: Motor6D?,
			rArm = rUpper:FindFirstChild("RightShoulder") :: Motor6D?,
			lArm = lUpper:FindFirstChild("LeftShoulder") :: Motor6D?,
			neck = head:FindFirstChild("Neck") :: Motor6D?,
		}
	end
end

local function playAnimForPlayer(targetPlayer: Player?, animName: string)
	local char = targetPlayer and targetPlayer.Character
	if not char then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local lib = if hum and hum.RigType == Enum.HumanoidRigType.R6 then ANIMS_R6 else ANIMS_R15
	local anim = lib[animName]
	if not anim then return end

	activeAnims[char] = { anim = anim, name = animName, elapsed = 0 }
end

RunService.Stepped:Connect(function(_, dt)
	breathTime += dt

	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		if not char then continue end

		local joints = getRigJoints(char)
		if not (joints and joints.root and joints.rArm and joints.lArm and joints.neck) then continue end

		local equipped = char:GetAttribute("SwordEquipped") == true
		local track = activeAnims[char]

		if track then
			track.elapsed += dt
			local anim = track.anim
			local rCF, raCF, laCF, nCF = sampleAnim(anim, track.elapsed)

			local trailOn = (track.elapsed >= anim.trailStart and track.elapsed <= anim.trailEnd)
			setSwordTrail(char, trailOn)

			joints.root.Transform = joints.root.Transform:Lerp(rCF, 0.92)
			joints.rArm.Transform = raCF
			joints.lArm.Transform = joints.lArm.Transform:Lerp(laCF, 0.78)
			joints.neck.Transform = joints.neck.Transform:Lerp(nCF, 0.80)

			if track.elapsed >= anim.duration then
				setSwordTrail(char, false)
				activeAnims[char] = nil
				idleWeights[char] = if equipped then 1 else 0
			end
		else
			local targetW = if equipped then 1 else 0
			local w = idleWeights[char] or 0
			w += (targetW - w) * math.min(dt * 10, 1)
			idleWeights[char] = w

			if w > 0.01 then
				local ready = if joints.isR6 then READY_R6 else READY_R15
				local sway = math.sin(breathTime * 2.3) * 2.2
				local rIdle  = ready.root * (if joints.isR6 then rad(sway * 0.35, 0, 0) else rad(-sway * 0.35, 0, 0))
				local raIdle = ready.rArm * (if joints.isR6 then rad(0, 0, sway) else rad(sway, 0, 0))
				local laIdle = ready.lArm * (if joints.isR6 then rad(0, 0, -sway * 0.6) else rad(-sway * 0.6, 0, 0))

				joints.root.Transform = joints.root.Transform:Lerp(rIdle, w * 0.65)
				joints.rArm.Transform = joints.rArm.Transform:Lerp(raIdle, w * 0.92)
				joints.lArm.Transform = joints.lArm.Transform:Lerp(laIdle, w * 0.45)
				joints.neck.Transform = joints.neck.Transform:Lerp(ready.neck, w * 0.55)
			end
		end
	end
end)

local function spawnHitVFX(pos: Vector3, damage: number, isFinisher: boolean)
	local flash = Instance.new("Part")
	flash.Name = "SAOHitFlash"
	flash.Shape = Enum.PartType.Ball
	flash.Size = Vector3.new(0.4, 0.4, 0.4)
	flash.Color = if isFinisher then Color3.fromRGB(255, 168, 62) else Color3.fromRGB(235, 246, 255)
	flash.Material = Enum.Material.Neon
	flash.Anchored = true
	flash.CanCollide = false
	flash.CastShadow = false
	flash.CFrame = CFrame.new(pos)
	flash.Parent = workspace

	local endSize = if isFinisher then Vector3.new(3.4, 3.4, 3.4) else Vector3.new(2.2, 2.2, 2.2)
	TweenService:Create(flash, TweenInfo.new(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = endSize,
		Transparency = 1,
	}):Play()
	Debris:AddItem(flash, 0.25)

	local anchor = Instance.new("Part")
	anchor.Size = Vector3.new(0.1, 0.1, 0.1)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CFrame = CFrame.new(pos + Vector3.new((math.random() - 0.5) * 1.4, 1.2, (math.random() - 0.5) * 1.4))
	anchor.Parent = workspace

	local bg = Instance.new("BillboardGui")
	bg.Size = UDim2.new(2.4, 0, 1.0, 0)
	bg.AlwaysOnTop = true
	bg.Parent = anchor

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = "-" .. tostring(damage)
	lbl.TextColor3 = if isFinisher then Color3.fromRGB(255, 196, 66) else Color3.fromRGB(255, 255, 255)
	lbl.TextStrokeColor3 = Color3.fromRGB(20, 22, 28)
	lbl.TextStrokeTransparency = 0.15
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.Parent = bg

	TweenService:Create(anchor, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = anchor.CFrame * CFrame.new(0, 1.8, 0),
	}):Play()
	TweenService:Create(lbl, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	Debris:AddItem(anchor, 0.70)
end

local function setupHintUI()
	local pg = localPlayer:WaitForChild("PlayerGui")
	local old = pg:FindFirstChild("SwordControlsHint")
	if old then old:Destroy() end

	local sg = Instance.new("ScreenGui")
	sg.Name = "SwordControlsHint"
	sg.ResetOnSpawn = false
	sg.Parent = pg

	local pill = Instance.new("Frame")
	pill.AnchorPoint = Vector2.new(0.5, 1)
	pill.Position = UDim2.new(0.5, 0, 1, -18)
	pill.Size = UDim2.new(0, 320, 0, 34)
	pill.BackgroundColor3 = Color3.fromRGB(20, 24, 30)
	pill.BackgroundTransparency = 0.28
	pill.BorderSizePixel = 0
	pill.Parent = sg

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = pill

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(220, 228, 240)
	stroke.Thickness = 1.2
	stroke.Transparency = 0.45
	stroke.Parent = pill

	local txt = Instance.new("TextLabel")
	txt.Name = "HintText"
	txt.Size = UDim2.fromScale(1, 1)
	txt.BackgroundTransparency = 1
	txt.Text = "[E / 1] Draw Iron Sword"
	txt.TextColor3 = Color3.fromRGB(242, 246, 252)
	txt.Font = Enum.Font.GothamMedium
	txt.TextSize = 14
	txt.Parent = pill

	local function bindChar(char: Model)
		local function refresh()
			if char:GetAttribute("SwordEquipped") then
				txt.Text = "[LMB] M1 Slash Combo   •   [E / 1] Sheath"
			else
				txt.Text = "[E / 1] Draw Iron Sword"
			end
		end
		char:GetAttributeChangedSignal("SwordEquipped"):Connect(refresh)
		refresh()
	end

	localPlayer.CharacterAdded:Connect(bindChar)
	if localPlayer.Character then
		bindChar(localPlayer.Character)
	end
end

setupHintUI()

toggleAction.Pressed:Connect(function()
	swordRemote:FireServer("ToggleEquip")
end)

attackAction.Pressed:Connect(function()
	swordRemote:FireServer("Attack")
end)

swordRemote.OnClientEvent:Connect(function(eventType, arg1, arg2, arg3)
	if eventType == "PlayDraw" then
		playAnimForPlayer(arg1, "Draw")
	elseif eventType == "PlaySheath" then
		playAnimForPlayer(arg1, "Sheath")
	elseif eventType == "PlaySwing" then
		playAnimForPlayer(arg1, "Swing" .. tostring(arg2 or 1))
	elseif eventType == "HitVFX" then
		spawnHitVFX(arg1, arg2, arg3)
	end
end)
