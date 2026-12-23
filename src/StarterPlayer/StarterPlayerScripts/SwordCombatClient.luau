--!strict
-- SwordCombatClient.luau
-- Original Aincrad Reborn M1 combat client:
-- Relaxed low-guard stance, steel tip-glint windup flashes, snappy exponential slash arcs,
-- grounded follow-through holds for fluid 4-hit chaining, wide blade trails, and SAO hit VFX.
-- Supports both R6 and R15 avatars via Roblox's Input Action System.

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

local function easeOutExpo(t: number): number
	if t >= 1 then return 1 end
	return 1 - (2 ^ (-9 * t))
end

local function easeOutBack(t: number): number
	local c1 = 1.15
	local c3 = c1 + 1
	return 1 + c3 * ((t - 1) ^ 3) + c1 * ((t - 1) ^ 2)
end

local function rad(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local ZERO = CFrame.new()

local READY_R6 = {
	root = rad(2, 0, -10),
	rArm = rad(-26, 14, -12),
	lArm = rad(6, -6, -8),
	neck = rad(-2, 0, 10),
}

local ANIMS_R6: { [string]: any } = {
	Draw = {
		duration = 0.44, trailStart = 0.16, trailEnd = 0.34, glintAt = 0.24,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = ZERO,          rArm = ZERO,               lArm = ZERO,             neck = ZERO },
			{ t = 0.16, ease = easeInOutCubic, root = rad(6,0,-24),  rArm = rad(-26,-32,162),   lArm = rad(12,0,-26),    neck = rad(-4,0,20) },
			{ t = 0.28, ease = easeOutCubic,   root = rad(-4,0,14),  rArm = rad(-34,20,88),     lArm = rad(14,-10,-28),  neck = rad(2,0,-10) },
			{ t = 0.44, ease = easeInOutCubic, root = READY_R6.root, rArm = READY_R6.rArm,      lArm = READY_R6.lArm,    neck = READY_R6.neck },
		},
	},
	Sheath = {
		duration = 0.25, trailStart = 99, trailEnd = 99, glintAt = nil,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = READY_R6.root, rArm = READY_R6.rArm,      lArm = READY_R6.lArm,    neck = READY_R6.neck },
			{ t = 0.10, ease = easeOutCubic,   root = rad(5,0,-20),  rArm = rad(-24,-28,164),   lArm = rad(8,0,-16),     neck = rad(-3,0,16) },
			{ t = 0.25, ease = easeOutCubic,   root = ZERO,          rArm = ZERO,               lArm = ZERO,             neck = ZERO },
		},
	},
	Swing1 = {
		duration = 0.48, trailStart = 0.09, trailEnd = 0.22, glintAt = 0.07,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = READY_R6.root, rArm = READY_R6.rArm,      lArm = READY_R6.lArm,    neck = READY_R6.neck },
			{ t = 0.09, ease = easeOutCubic,   root = rad(-8,0,-32), rArm = rad(-48,-22,124),   lArm = rad(16,0,-36),    neck = rad(4,0,28) },
			{ t = 0.19, ease = easeOutExpo,    root = rad(12,0,42),  rArm = rad(38,52,22),      lArm = rad(14,18,28),    neck = rad(-6,0,-36) },
			{ t = 0.30, ease = easeOutCubic,   root = rad(10,0,38),  rArm = rad(36,48,24),      lArm = rad(12,16,24),    neck = rad(-5,0,-32) },
			{ t = 0.48, ease = easeInOutCubic, root = READY_R6.root, rArm = READY_R6.rArm,      lArm = READY_R6.lArm,    neck = READY_R6.neck },
		},
	},
	Swing2 = {
		duration = 0.48, trailStart = 0.08, trailEnd = 0.21, glintAt = nil,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = rad(10,0,38),  rArm = rad(36,48,26),      lArm = rad(12,16,24),    neck = rad(-5,0,-32) },
			{ t = 0.08, ease = easeOutCubic,   root = rad(6,0,50),   rArm = rad(46,66,72),      lArm = rad(16,22,34),    neck = rad(-4,0,-40) },
			{ t = 0.19, ease = easeOutExpo,    root = rad(6,0,-44),  rArm = rad(-58,-18,74),    lArm = rad(20,-16,-44),  neck = rad(-4,0,36) },
			{ t = 0.30, ease = easeOutCubic,   root = rad(5,0,-40),  rArm = rad(-54,-16,68),    lArm = rad(18,-14,-40),  neck = rad(-3,0,32) },
			{ t = 0.48, ease = easeInOutCubic, root = READY_R6.root, rArm = READY_R6.rArm,      lArm = READY_R6.lArm,    neck = READY_R6.neck },
		},
	},
	Swing3 = {
		duration = 0.50, trailStart = 0.10, trailEnd = 0.23, glintAt = 0.08,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = rad(5,0,-38),  rArm = rad(-50,-16,58),    lArm = rad(16,-12,-36),  neck = rad(-3,0,30) },
			{ t = 0.10, ease = easeOutCubic,   root = rad(14,0,-36), rArm = rad(-22,-18,-28),   lArm = rad(12,0,-32),    neck = rad(-8,0,30) },
			{ t = 0.21, ease = easeOutExpo,    root = rad(-12,0,38), rArm = rad(28,42,148),     lArm = rad(18,14,26),    neck = rad(8,0,-30) },
			{ t = 0.32, ease = easeOutCubic,   root = rad(-10,0,34), rArm = rad(24,38,142),     lArm = rad(16,12,24),    neck = rad(6,0,-26) },
			{ t = 0.50, ease = easeInOutCubic, root = READY_R6.root, rArm = READY_R6.rArm,      lArm = READY_R6.lArm,    neck = READY_R6.neck },
		},
	},
	Swing4 = {
		duration = 0.56, trailStart = 0.10, trailEnd = 0.24, glintAt = 0.08,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = rad(-8,0,28),  rArm = rad(20,32,134),     lArm = rad(14,10,20),    neck = rad(5,0,-22) },
			{ t = 0.10, ease = easeOutCubic,   root = rad(-16,0,-14),rArm = rad(-14,8,176),     lArm = rad(-8,-12,-120), neck = rad(10,0,10) },
			{ t = 0.20, ease = easeOutBack,    root = rad(24,0,26),  rArm = rad(16,18,4),       lArm = rad(18,14,42),    neck = rad(-14,0,-20) },
			{ t = 0.35, ease = easeOutCubic,   root = rad(20,0,22),  rArm = rad(14,16,8),       lArm = rad(16,12,36),    neck = rad(-10,0,-16) },
			{ t = 0.56, ease = easeInOutCubic, root = READY_R6.root, rArm = READY_R6.rArm,      lArm = READY_R6.lArm,    neck = READY_R6.neck },
		},
	},
}

local READY_R15 = {
	root = rad(-2, -10, 0),
	rArm = rad(-10, -14, 26),
	lArm = rad(8, 6, -8),
	neck = rad(2, 10, 0),
}

local ANIMS_R15: { [string]: any } = {
	Draw = {
		duration = 0.44, trailStart = 0.16, trailEnd = 0.34, glintAt = 0.24,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = ZERO,           rArm = ZERO,              lArm = ZERO,            neck = ZERO },
			{ t = 0.16, ease = easeInOutCubic, root = rad(-6,-22,0),  rArm = rad(158,28,22),    lArm = rad(24,0,-14),   neck = rad(4,20,0) },
			{ t = 0.28, ease = easeOutCubic,   root = rad(4,14,0),    rArm = rad(86,-20,34),    lArm = rad(26,10,-16),  neck = rad(-2,-10,0) },
			{ t = 0.44, ease = easeInOutCubic, root = READY_R15.root, rArm = READY_R15.rArm,    lArm = READY_R15.lArm,  neck = READY_R15.neck },
		},
	},
	Sheath = {
		duration = 0.25, trailStart = 99, trailEnd = 99, glintAt = nil,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = READY_R15.root, rArm = READY_R15.rArm,    lArm = READY_R15.lArm,  neck = READY_R15.neck },
			{ t = 0.10, ease = easeOutCubic,   root = rad(-5,-18,0),  rArm = rad(162,26,18),    lArm = rad(14,0,-10),   neck = rad(3,16,0) },
			{ t = 0.25, ease = easeOutCubic,   root = ZERO,           rArm = ZERO,              lArm = ZERO,            neck = ZERO },
		},
	},
	Swing1 = {
		duration = 0.48, trailStart = 0.09, trailEnd = 0.22, glintAt = 0.07,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = READY_R15.root, rArm = READY_R15.rArm,    lArm = READY_R15.lArm,  neck = READY_R15.neck },
			{ t = 0.09, ease = easeOutCubic,   root = rad(8,-30,0),   rArm = rad(124,22,46),    lArm = rad(34,0,-16),   neck = rad(-4,26,0) },
			{ t = 0.19, ease = easeOutExpo,    root = rad(-12,40,0),  rArm = rad(24,-52,-36),   lArm = rad(-24,-16,-14),neck = rad(6,-34,0) },
			{ t = 0.30, ease = easeOutCubic,   root = rad(-10,36,0),  rArm = rad(26,-48,-34),   lArm = rad(-20,-14,-12),neck = rad(5,-30,0) },
			{ t = 0.48, ease = easeInOutCubic, root = READY_R15.root, rArm = READY_R15.rArm,    lArm = READY_R15.lArm,  neck = READY_R15.neck },
		},
	},
	Swing2 = {
		duration = 0.48, trailStart = 0.08, trailEnd = 0.21, glintAt = nil,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = rad(-10,36,0),  rArm = rad(26,-48,-34),   lArm = rad(-20,-14,-12),neck = rad(5,-30,0) },
			{ t = 0.08, ease = easeOutCubic,   root = rad(-6,48,0),   rArm = rad(72,-62,-42),   lArm = rad(-30,-18,-16),neck = rad(4,-38,0) },
			{ t = 0.19, ease = easeOutExpo,    root = rad(-6,-42,0),  rArm = rad(74,18,56),     lArm = rad(42,16,-20),  neck = rad(4,34,0) },
			{ t = 0.30, ease = easeOutCubic,   root = rad(-5,-38,0),  rArm = rad(68,16,52),     lArm = rad(38,14,-18),  neck = rad(3,30,0) },
			{ t = 0.48, ease = easeInOutCubic, root = READY_R15.root, rArm = READY_R15.rArm,    lArm = READY_R15.lArm,  neck = READY_R15.neck },
		},
	},
	Swing3 = {
		duration = 0.50, trailStart = 0.10, trailEnd = 0.23, glintAt = 0.08,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = rad(-5,-36,0),  rArm = rad(58,16,48),     lArm = rad(34,12,-16),  neck = rad(3,28,0) },
			{ t = 0.10, ease = easeOutCubic,   root = rad(-14,-34,0), rArm = rad(-28,18,22),    lArm = rad(30,0,-14),   neck = rad(8,28,0) },
			{ t = 0.21, ease = easeOutExpo,    root = rad(12,36,0),   rArm = rad(146,-40,-24),  lArm = rad(-22,-14,-16),neck = rad(-8,-28,0) },
			{ t = 0.32, ease = easeOutCubic,   root = rad(10,32,0),   rArm = rad(140,-36,-22),  lArm = rad(-20,-12,-14),neck = rad(-6,-24,0) },
			{ t = 0.50, ease = easeInOutCubic, root = READY_R15.root, rArm = READY_R15.rArm,    lArm = READY_R15.lArm,  neck = READY_R15.neck },
		},
	},
	Swing4 = {
		duration = 0.56, trailStart = 0.10, trailEnd = 0.24, glintAt = 0.08,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = rad(8,26,0),    rArm = rad(132,-30,-18),  lArm = rad(-18,-10,-12),neck = rad(-5,-20,0) },
			{ t = 0.10, ease = easeOutCubic,   root = rad(16,-14,0),  rArm = rad(174,-8,14),    lArm = rad(118,12,8),   neck = rad(-10,10,0) },
			{ t = 0.20, ease = easeOutBack,    root = rad(-22,24,0),  rArm = rad(6,-18,-16),    lArm = rad(-38,-14,-18),neck = rad(12,-18,0) },
			{ t = 0.35, ease = easeOutCubic,   root = rad(-18,20,0),  rArm = rad(10,-16,-14),   lArm = rad(-32,-12,-16),neck = rad(10,-14,0) },
			{ t = 0.56, ease = easeInOutCubic, root = READY_R15.root, rArm = READY_R15.rArm,    lArm = READY_R15.lArm,  neck = READY_R15.neck },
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

local function triggerTipGlint(character: Model)
	local sword = character:FindFirstChild("PlayerIronSword")
	local blade = sword and sword:FindFirstChild("BladeCore")
	local att = blade and blade:FindFirstChild("TipGlintAttachment")
	local gui = att and att:FindFirstChild("TipGlintGui") :: BillboardGui?
	if not gui then return end

	gui.Enabled = true
	gui.Size = UDim2.new(0.2, 0, 0.2, 0)

	local grow = TweenService:Create(gui, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.new(1.55, 0, 1.55, 0),
	})
	local shrink = TweenService:Create(gui, TweenInfo.new(0.11, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Size = UDim2.new(0, 0, 0, 0),
	})
	grow:Play()
	grow.Completed:Once(function()
		shrink:Play()
		shrink.Completed:Once(function()
			gui.Enabled = false
		end)
	end)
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

	activeAnims[char] = { anim = anim, name = animName, elapsed = 0, glintFired = false }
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

			if anim.glintAt and not track.glintFired and track.elapsed >= anim.glintAt then
				track.glintFired = true
				triggerTipGlint(char)
			end

			local trailOn = (track.elapsed >= anim.trailStart and track.elapsed <= anim.trailEnd)
			setSwordTrail(char, trailOn)

			joints.root.Transform = joints.root.Transform:Lerp(rCF, 0.94)
			joints.rArm.Transform = raCF
			joints.lArm.Transform = joints.lArm.Transform:Lerp(laCF, 0.80)
			joints.neck.Transform = joints.neck.Transform:Lerp(nCF, 0.85)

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
				local sway = math.sin(breathTime * 2.1) * 1.8
				local rIdle  = ready.root * (if joints.isR6 then rad(sway * 0.3, 0, 0) else rad(-sway * 0.3, 0, 0))
				local raIdle = ready.rArm * (if joints.isR6 then rad(0, 0, sway) else rad(sway, 0, 0))
				local laIdle = ready.lArm * (if joints.isR6 then rad(0, 0, -sway * 0.5) else rad(-sway * 0.5, 0, 0))

				joints.root.Transform = joints.root.Transform:Lerp(rIdle, w * 0.65)
				joints.rArm.Transform = joints.rArm.Transform:Lerp(raIdle, w * 0.92)
				joints.lArm.Transform = joints.lArm.Transform:Lerp(laIdle, w * 0.45)
				joints.neck.Transform = joints.neck.Transform:Lerp(ready.neck, w * 0.55)
			end
		end
	end
end)

-- ==========================================
-- ROBLOX AUDIO API (AudioPlayer + Wire + AudioEmitter)
-- ==========================================
local ContentProvider = game:GetService("ContentProvider")

local SFX_DRAW     = "rbxassetid://5752235534"      -- Crisp metallic Sword Unsheathe
local SFX_SHEATH   = "rbxassetid://76330370205277"  -- Smooth Sword Equip/Sheath slide
local SFX_SWING    = "rbxassetid://134671877618939" -- Clean smooth sword swing whoosh (no noise)
local SFX_HEAVY    = "rbxassetid://6241709963"      -- Heavy metallic sword swing (Hit 4 finisher)
local SFX_HIT_1    = "rbxassetid://127083126906441" -- Punchy sword M1 hit 1
local SFX_HIT_3    = "rbxassetid://96944301354568"  -- Punchy sword M1 hit 3 variation
local SFX_FINISHER = "rbxassetid://113348440996081" -- Heavy cleave/slice finisher hit

task.spawn(function()
	local preloadList: { Instance } = {}
	for _, id in ipairs({ SFX_DRAW, SFX_SHEATH, SFX_SWING, SFX_HEAVY, SFX_HIT_1, SFX_HIT_3, SFX_FINISHER }) do
		local ap = Instance.new("AudioPlayer")
		ap.Asset = id
		table.insert(preloadList, ap)
	end
	pcall(function()
		ContentProvider:PreloadAsync(preloadList)
	end)
	for _, ap in ipairs(preloadList) do
		ap:Destroy()
	end
end)

local function play3DAudio(assetId: string, position: Vector3, volume: number?, pitch: number?)
	local holder = Instance.new("Part")
	holder.Name = "SwordSFXHolder"
	holder.Size = Vector3.new(0.2, 0.2, 0.2)
	holder.Transparency = 1
	holder.Anchored = true
	holder.CanCollide = false
	holder.CastShadow = false
	holder.CFrame = CFrame.new(position)
	holder.Parent = workspace

	local player = Instance.new("AudioPlayer")
	player.Asset = assetId
	player.Volume = volume or 0.9
	player.PlaybackSpeed = pitch or 1.0
	player.Looping = false
	player.Parent = holder

	local emitter = Instance.new("AudioEmitter")
	emitter.Parent = holder

	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = emitter
	wire.Parent = holder

	player:Play()
	Debris:AddItem(holder, 2.5)
end

-- ==========================================
-- RED CURVED M1 SLASH VFX (Matches each of the 4 M1 combo angles!)
-- ==========================================
local SLASH_ANGLES = {
	[1] = math.rad(38),
	[2] = math.rad(-10),
	[3] = math.rad(-38),
	[4] = math.rad(90),
}

local function spawnRedSlashArc(hitPos: Vector3, attackerCF: CFrame?, step: number)
	local isFinisher = (step == 4)
	local roll = SLASH_ANGLES[step] or math.rad(35)
	local jitter = Vector3.new((math.random() - 0.5) * 0.45, (math.random() - 0.5) * 0.55, (math.random() - 0.5) * 0.25)

	local lookDir = if attackerCF then attackerCF.LookVector else Vector3.new(0, 0, -1)
	local flatLook = Vector3.new(lookDir.X, 0, lookDir.Z)
	if flatLook.Magnitude < 0.01 then flatLook = Vector3.new(0, 0, -1) else flatLook = flatLook.Unit end

	local baseCF = CFrame.lookAt(hitPos - flatLook * 0.85 + jitter, hitPos + flatLook * 2 + jitter)
		* CFrame.Angles(0, 0, roll)

	local SEGMENTS = 7
	local ARC_RADIUS = if isFinisher then 2.55 else 2.15
	local ARC_SPAN = math.rad(if isFinisher then 82 else 72)
	local MAX_THICK = if isFinisher then 0.22 else 0.16
	local LINGER_TIME = if isFinisher then 1.05 else 0.80

	local slashFolder = Instance.new("Folder")
	slashFolder.Name = "RedSlashMark"
	slashFolder.Parent = workspace

	for i = 1, SEGMENTS do
		local t = (i - 0.5) / SEGMENTS
		local centered = (t - 0.5) * 2
		local taper = math.max(0.18, 1 - (centered * centered) * 0.85)

		local theta = centered * (ARC_SPAN / 2)
		local segLen = (ARC_RADIUS * ARC_SPAN / SEGMENTS) * 1.18
		local thick = MAX_THICK * taper

		local lx = math.sin(theta) * ARC_RADIUS
		local lz = (1 - math.cos(theta)) * ARC_RADIUS * 0.85
		local segCF = baseCF * CFrame.new(lx, 0, lz) * CFrame.Angles(0, -theta, 0)

		local outer = Instance.new("Part")
		outer.Name = "RedOuter_" .. i
		outer.Size = Vector3.new(segLen, thick, 0.06)
		outer.Color = Color3.fromRGB(255, 26, 42)
		outer.Material = Enum.Material.Neon
		outer.Anchored = true
		outer.CanCollide = false
		outer.CastShadow = false
		outer.CFrame = segCF
		outer.Parent = slashFolder

		local core = Instance.new("Part")
		core.Name = "WhiteCore_" .. i
		core.Size = Vector3.new(segLen * 0.96, thick * 0.42, 0.08)
		core.Color = Color3.fromRGB(255, 240, 244)
		core.Material = Enum.Material.Neon
		core.Anchored = true
		core.CanCollide = false
		core.CastShadow = false
		core.CFrame = segCF
		core.Parent = slashFolder

		task.delay(0.14, function()
			if not outer.Parent then return end
			TweenService:Create(outer, TweenInfo.new(LINGER_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Size = Vector3.new(segLen * 1.05, 0.01, 0.02),
				Transparency = 1,
			}):Play()
			TweenService:Create(core, TweenInfo.new(LINGER_TIME * 0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Size = Vector3.new(segLen, 0.005, 0.02),
				Transparency = 1,
			}):Play()
		end)
	end

	Debris:AddItem(slashFolder, LINGER_TIME + 0.25)

	local starAnchor = Instance.new("Part")
	starAnchor.Size = Vector3.new(0.1, 0.1, 0.1)
	starAnchor.Transparency = 1
	starAnchor.Anchored = true
	starAnchor.CanCollide = false
	starAnchor.CFrame = CFrame.new(hitPos - flatLook * 0.9 + jitter)
	starAnchor.Parent = workspace

	local starGui = Instance.new("BillboardGui")
	starGui.Size = UDim2.new(if isFinisher then 4.2 else 2.8, 0, if isFinisher then 4.2 else 2.8, 0)
	starGui.AlwaysOnTop = true
	starGui.LightInfluence = 0
	starGui.Parent = starAnchor

	local function makeBeam(wScale: number, hScale: number, col: Color3)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.fromScale(wScale, hScale)
		f.BackgroundColor3 = col
		f.BorderSizePixel = 0
		f.Parent = starGui
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = f
		return f
	end

	makeBeam(1, 0.09, Color3.fromRGB(255, 255, 255))
	makeBeam(0.09, 1, Color3.fromRGB(255, 255, 255))
	makeBeam(0.32, 0.32, Color3.fromRGB(255, 210, 215))

	TweenService:Create(starGui, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, 0, 0, 0),
	}):Play()
	Debris:AddItem(starAnchor, 0.22)

	local sparkCount = if isFinisher then 10 else 6
	for _ = 1, sparkCount do
		local spark = Instance.new("Part")
		spark.Name = "RedHitSpark"
		spark.Size = Vector3.new(0.06, 0.06, 0.36 + math.random() * 0.28)
		spark.Color = if math.random() > 0.3 then Color3.fromRGB(255, 42, 56) else Color3.fromRGB(255, 235, 238)
		spark.Material = Enum.Material.Neon
		spark.Anchored = true
		spark.CanCollide = false
		spark.CastShadow = false
		local dir = Vector3.new((math.random() - 0.5) * 2, (math.random() - 0.3) * 1.6, (math.random() - 0.5) * 2).Unit
		local p0 = hitPos - flatLook * 0.8 + jitter
		spark.CFrame = CFrame.lookAt(p0, p0 + dir)
		spark.Parent = workspace

		local dist = (if isFinisher then 2.6 else 1.8) + math.random() * 1.4
		TweenService:Create(spark, TweenInfo.new(0.28 + math.random() * 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.lookAt(p0 + dir * dist, p0 + dir * (dist + 1)),
			Size = Vector3.new(0.02, 0.02, 0.05),
			Transparency = 1,
		}):Play()
		Debris:AddItem(spark, 0.48)
	end
end

local function spawnHitVFX(pos: Vector3, damage: number, step: number?, attackerCF: CFrame?)
	local hitStep = step or 1
	local isFinisher = (hitStep == 4)
	spawnRedSlashArc(pos, attackerCF, hitStep)
	local hitSfx = if isFinisher then SFX_FINISHER elseif hitStep == 3 then SFX_HIT_3 else SFX_HIT_1
	play3DAudio(hitSfx, pos, if isFinisher then 1.05 else 0.88, (if isFinisher then 0.98 else 1.02) + (math.random() - 0.5) * 0.06)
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

swordRemote.OnClientEvent:Connect(function(eventType, arg1, arg2, arg3, arg4)
	if eventType == "PlayDraw" then
		playAnimForPlayer(arg1, "Draw")
		task.delay(0.10, function()
			local hrp = arg1 and arg1.Character and arg1.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hrp then play3DAudio(SFX_DRAW, hrp.Position, 0.72, 1.04) end
		end)
	elseif eventType == "PlaySheath" then
		playAnimForPlayer(arg1, "Sheath")
		local hrp = arg1 and arg1.Character and arg1.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp then play3DAudio(SFX_SHEATH, hrp.Position, 0.68, 1.16) end
	elseif eventType == "PlaySwing" then
		local s = arg2 or 1
		playAnimForPlayer(arg1, "Swing" .. tostring(s))
		local delayTime = if s == 4 then 0.04 else 0.02
		task.delay(delayTime, function()
			local hrp = arg1 and arg1.Character and arg1.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hrp then
				local pitches = { 1.04, 0.97, 1.08, 0.96 }
				local asset = if s == 4 then SFX_HEAVY else SFX_SWING
				play3DAudio(asset, hrp.Position, if s == 4 then 0.95 else 0.80, pitches[s] or 1.0)
			end
		end)
	elseif eventType == "HitVFX" then
		spawnHitVFX(arg1, arg2, arg3, arg4)
	end
end)
