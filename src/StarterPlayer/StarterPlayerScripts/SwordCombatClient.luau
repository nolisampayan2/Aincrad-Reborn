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
	SkillZ = {
		duration = 1.60, trailStart = 1.00, trailEnd = 1.30, glintAt = 0.96,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = READY_R6.root, rArm = READY_R6.rArm,      lArm = READY_R6.lArm,    neck = READY_R6.neck },
			{ t = 0.24, ease = easeInOutCubic, root = rad(-14,0,-8), rArm = rad(-8,4,178),      lArm = rad(-6,-8,-115),  neck = rad(8,0,6) },
			{ t = 1.00, ease = easeInOutCubic, root = rad(-18,0,-10),rArm = rad(-6,6,184),      lArm = rad(-8,-10,-125), neck = rad(10,0,8) },
			{ t = 1.16, ease = easeOutExpo,    root = rad(26,0,8),   rArm = rad(4,6,-16),       lArm = rad(14,10,36),    neck = rad(-16,0,-6) },
			{ t = 1.34, ease = easeOutCubic,   root = rad(22,0,6),   rArm = rad(4,6,-12),       lArm = rad(12,8,30),     neck = rad(-12,0,-4) },
			{ t = 1.60, ease = easeInOutCubic, root = READY_R6.root, rArm = READY_R6.rArm,      lArm = READY_R6.lArm,    neck = READY_R6.neck },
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
	SkillZ = {
		duration = 1.60, trailStart = 1.00, trailEnd = 1.30, glintAt = 0.96,
		keys = {
			{ t = 0.00, ease = easeOutCubic,   root = READY_R15.root, rArm = READY_R15.rArm,    lArm = READY_R15.lArm,  neck = READY_R15.neck },
			{ t = 0.24, ease = easeInOutCubic, root = rad(14,-8,0),   rArm = rad(176,-4,8),     lArm = rad(115,8,6),    neck = rad(-8,6,0) },
			{ t = 1.00, ease = easeInOutCubic, root = rad(18,-10,0),  rArm = rad(182,-6,6),     lArm = rad(125,10,8),   neck = rad(-10,8,0) },
			{ t = 1.16, ease = easeOutExpo,    root = rad(-24,8,0),   rArm = rad(-14,-6,-4),    lArm = rad(-34,-10,-14),neck = rad(14,-6,0) },
			{ t = 1.34, ease = easeOutCubic,   root = rad(-20,6,0),   rArm = rad(-10,-6,-4),    lArm = rad(-28,-8,-12), neck = rad(10,-4,0) },
			{ t = 1.60, ease = easeInOutCubic, root = READY_R15.root, rArm = READY_R15.rArm,    lArm = READY_R15.lArm,  neck = READY_R15.neck },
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
local SFX_HIT            = "rbxassetid://127083126906441" -- Unified default M1 sword hit SFX
local SFX_SKILL_Z_CHARGE = "rbxassetid://81159401817357"  -- SAO Sword Skill Charge (replace with uploaded asset ID if desired)

task.spawn(function()
	local preloadList: { Instance } = {}
	for _, id in ipairs({ SFX_DRAW, SFX_SHEATH, SFX_SWING, SFX_HEAVY, SFX_HIT, SFX_SKILL_Z_CHARGE }) do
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
	play3DAudio(SFX_HIT, pos, if isFinisher then 1.02 else 0.88, (if isFinisher then 0.94 else 1.00) + (math.random() - 0.5) * 0.04)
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

-- ==========================================
-- [Z] SAO "VERTICAL" BLUE GLOWING SWORD & VERTICAL SLASH VFX
-- ==========================================
local COL_SAO_BLUE     = Color3.fromRGB(48, 198, 255)
local COL_SAO_BLUE_HOT = Color3.fromRGB(224, 248, 255)

local function activateBlueSwordGlow(targetPlayer: Player?, duration: number?)
	local char = targetPlayer and targetPlayer.Character
	local sword = char and char:FindFirstChild("PlayerIronSword")
	local blade = sword and sword:FindFirstChild("BladeCore") :: BasePart?
	if not (sword and blade) then return end

	local oldHl = sword:FindFirstChild("SAOBlueGlow")
	if oldHl then oldHl:Destroy() end
	local hl = Instance.new("Highlight")
	hl.Name = "SAOBlueGlow"
	hl.Adornee = sword
	hl.FillColor = COL_SAO_BLUE
	hl.FillTransparency = 0.85
	hl.OutlineColor = COL_SAO_BLUE_HOT
	hl.OutlineTransparency = 0.1
	hl.Parent = sword

	TweenService:Create(hl, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		FillTransparency = 0.12,
		OutlineTransparency = 0,
	}):Play()

	local origStates: { [BasePart]: { color: Color3, material: Enum.Material } } = {}
	for _, partName in ipairs({ "BladeCore", "BladeTipTop", "BladeTipBot" }) do
		local p = sword:FindFirstChild(partName)
		if p and p:IsA("BasePart") then
			origStates[p] = { color = p.Color, material = p.Material }
			p.Color = COL_SAO_BLUE
			p.Material = Enum.Material.Neon
		end
	end

	local light = Instance.new("PointLight")
	light.Name = "SAOBladeLight"
	light.Color = COL_SAO_BLUE
	light.Range = 12
	light.Brightness = 0.5
	light.Parent = blade
	TweenService:Create(light, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Brightness = 3.2,
	}):Play()

	local trail = blade:FindFirstChild("SlashTrail") :: Trail?
	local origTrailColor = if trail then trail.Color else nil
	if trail then
		trail.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, COL_SAO_BLUE_HOT),
			ColorSequenceKeypoint.new(0.4, COL_SAO_BLUE),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 110, 255)),
		})
	end

	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < 1.02 and blade.Parent do
			local spark = Instance.new("Part")
			spark.Name = "SAOChargeSpark"
			spark.Size = Vector3.new(0.10, 0.24, 0.10)
			spark.Color = if math.random() > 0.35 then COL_SAO_BLUE else COL_SAO_BLUE_HOT
			spark.Material = Enum.Material.Neon
			spark.Anchored = true
			spark.CanCollide = false
			spark.CastShadow = false
			local offset = Vector3.new((math.random() - 0.5) * 0.9, (math.random() - 0.3) * 2.4, (math.random() - 0.5) * 0.9)
			spark.CFrame = blade.CFrame * CFrame.new(offset)
			spark.Parent = workspace

			TweenService:Create(spark, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = spark.CFrame * CFrame.new(0, 1.4, 0),
				Size = Vector3.new(0.02, 0.02, 0.02),
				Transparency = 1,
			}):Play()
			Debris:AddItem(spark, 0.35)
			task.wait(0.05)
		end
	end)

	task.delay(duration or 1.42, function()
		if hl.Parent then
			TweenService:Create(hl, TweenInfo.new(0.25), { FillTransparency = 1, OutlineTransparency = 1 }):Play()
			Debris:AddItem(hl, 0.28)
		end
		if light.Parent then
			TweenService:Create(light, TweenInfo.new(0.25), { Brightness = 0 }):Play()
			Debris:AddItem(light, 0.28)
		end
		for p, st in pairs(origStates) do
			if p.Parent then
				p.Color = st.color
				p.Material = st.material
			end
		end
		if trail and trail.Parent and origTrailColor then
			trail.Color = origTrailColor
		end
	end)
end

local function spawnBlueVerticalHitVFX(hitPos: Vector3, damage: number, attackerCF: CFrame?)
	local lookDir = if attackerCF then attackerCF.LookVector else Vector3.new(0, 0, -1)
	local flatLook = Vector3.new(lookDir.X, 0, lookDir.Z)
	if flatLook.Magnitude < 0.01 then flatLook = Vector3.new(0, 0, -1) else flatLook = flatLook.Unit end

	local baseCF = CFrame.lookAt(hitPos - flatLook * 0.95, hitPos + flatLook * 2) * CFrame.Angles(0, 0, math.rad(90))
	local SEGMENTS = 9
	local ARC_RADIUS = 3.25
	local ARC_SPAN = math.rad(94)
	local MAX_THICK = 0.32
	local LINGER = 1.15

	local folder = Instance.new("Folder")
	folder.Name = "SAOBlueVerticalSlash"
	folder.Parent = workspace

	for i = 1, SEGMENTS do
		local t = (i - 0.5) / SEGMENTS
		local centered = (t - 0.5) * 2
		local taper = math.max(0.16, 1 - (centered * centered) * 0.85)
		local theta = centered * (ARC_SPAN / 2)
		local segLen = (ARC_RADIUS * ARC_SPAN / SEGMENTS) * 1.18
		local thick = MAX_THICK * taper

		local lx = math.sin(theta) * ARC_RADIUS
		local lz = (1 - math.cos(theta)) * ARC_RADIUS * 0.85
		local segCF = baseCF * CFrame.new(lx, 0, lz) * CFrame.Angles(0, -theta, 0)

		local outer = Instance.new("Part")
		outer.Size = Vector3.new(segLen, thick, 0.08)
		outer.Color = COL_SAO_BLUE
		outer.Material = Enum.Material.Neon
		outer.Anchored = true
		outer.CanCollide = false
		outer.CastShadow = false
		outer.CFrame = segCF
		outer.Parent = folder

		local core = Instance.new("Part")
		core.Size = Vector3.new(segLen * 0.96, thick * 0.45, 0.10)
		core.Color = COL_SAO_BLUE_HOT
		core.Material = Enum.Material.Neon
		core.Anchored = true
		core.CanCollide = false
		core.CastShadow = false
		core.CFrame = segCF
		core.Parent = folder

		task.delay(0.18, function()
			if not outer.Parent then return end
			TweenService:Create(outer, TweenInfo.new(LINGER, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Size = Vector3.new(segLen * 1.08, 0.01, 0.02),
				Transparency = 1,
			}):Play()
			TweenService:Create(core, TweenInfo.new(LINGER * 0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Size = Vector3.new(segLen, 0.005, 0.02),
				Transparency = 1,
			}):Play()
		end)
	end
	Debris:AddItem(folder, LINGER + 0.3)

	local flash = Instance.new("Part")
	flash.Shape = Enum.PartType.Ball
	flash.Size = Vector3.new(0.8, 0.8, 0.8)
	flash.Color = COL_SAO_BLUE
	flash.Material = Enum.Material.Neon
	flash.Anchored = true
	flash.CanCollide = false
	flash.CastShadow = false
	flash.CFrame = CFrame.new(hitPos)
	flash.Parent = workspace
	TweenService:Create(flash, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(5.2, 5.2, 5.2),
		Transparency = 1,
	}):Play()
	Debris:AddItem(flash, 0.32)

	local anchor = Instance.new("Part")
	anchor.Size = Vector3.new(0.1, 0.1, 0.1)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CFrame = CFrame.new(hitPos + Vector3.new(0, 1.5, 0))
	anchor.Parent = workspace

	local bg = Instance.new("BillboardGui")
	bg.Size = UDim2.new(3.0, 0, 1.25, 0)
	bg.AlwaysOnTop = true
	bg.Parent = anchor

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = "-" .. tostring(damage)
	lbl.TextColor3 = Color3.fromRGB(110, 232, 255)
	lbl.TextStrokeColor3 = Color3.fromRGB(12, 24, 42)
	lbl.TextStrokeTransparency = 0.1
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextScaled = true
	lbl.Parent = bg

	TweenService:Create(anchor, TweenInfo.new(0.80, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = anchor.CFrame * CFrame.new(0, 2.2, 0),
	}):Play()
	TweenService:Create(lbl, TweenInfo.new(0.80, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	Debris:AddItem(anchor, 0.85)

	play3DAudio(SFX_HIT, hitPos, 1.15, 0.86)
end

local triggerSkillZCooldown: ((number) -> ())? = nil

local StarterGui = game:GetService("StarterGui")

local skillZAction = combatContext:WaitForChild("SkillZ") :: InputAction
local skillXAction = combatContext:WaitForChild("SkillX") :: InputAction
local skillCAction = combatContext:WaitForChild("SkillC") :: InputAction

local function setupCombatHotbar()
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	end)

	local pg = localPlayer:WaitForChild("PlayerGui")
	for _, oldName in ipairs({ "SwordControlsHint", "AincradHotbarGui" }) do
		local old = pg:FindFirstChild(oldName)
		if old then old:Destroy() end
	end

	local sg = Instance.new("ScreenGui")
	sg.Name = "AincradHotbarGui"
	sg.ResetOnSpawn = false
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sg.Parent = pg

	local dock = Instance.new("Frame")
	dock.Name = "HotbarDock"
	dock.AnchorPoint = Vector2.new(0.5, 1)
	dock.Position = UDim2.new(0.5, 0, 1, -18)
	dock.Size = UDim2.new(0, 356, 0, 84)
	dock.BackgroundColor3 = Color3.fromRGB(14, 18, 25)
	dock.BackgroundTransparency = 0.24
	dock.BorderSizePixel = 0
	dock.Parent = sg

	local dockCorner = Instance.new("UICorner")
	dockCorner.CornerRadius = UDim.new(0, 14)
	dockCorner.Parent = dock

	local dockStroke = Instance.new("UIStroke")
	dockStroke.Color = Color3.fromRGB(165, 184, 210)
	dockStroke.Thickness = 1.4
	dockStroke.Transparency = 0.45
	dockStroke.Parent = dock

	local dockGrad = Instance.new("UIGradient")
	dockGrad.Rotation = 90
	dockGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(32, 40, 54)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(12, 16, 22)),
	})
	dockGrad.Parent = dock

	local accentLine = Instance.new("Frame")
	accentLine.Name = "TopAccent"
	accentLine.AnchorPoint = Vector2.new(0.5, 0)
	accentLine.Position = UDim2.new(0.5, 0, 0, 0)
	accentLine.Size = UDim2.new(0.45, 0, 0, 2)
	accentLine.BackgroundColor3 = Color3.fromRGB(96, 228, 255)
	accentLine.BackgroundTransparency = 0.25
	accentLine.BorderSizePixel = 0
	accentLine.Parent = dock

	local m1Hint = Instance.new("TextLabel")
	m1Hint.Name = "M1Hint"
	m1Hint.AnchorPoint = Vector2.new(0.5, 1)
	m1Hint.Position = UDim2.new(0.5, 0, 0, -6)
	m1Hint.Size = UDim2.new(0, 220, 0, 18)
	m1Hint.BackgroundTransparency = 1
	m1Hint.Text = "[1 / E] Draw Iron Sword"
	m1Hint.TextColor3 = Color3.fromRGB(220, 232, 248)
	m1Hint.TextStrokeColor3 = Color3.fromRGB(10, 14, 20)
	m1Hint.TextStrokeTransparency = 0.25
	m1Hint.Font = Enum.Font.GothamMedium
	m1Hint.TextSize = 12
	m1Hint.Parent = dock

	local function makeSlot(name: string, xPos: number, keyText: string, labelText: string, isWeapon: boolean)
		local btn = Instance.new("TextButton")
		btn.Name = name
		btn.AnchorPoint = Vector2.new(0, 0.5)
		btn.Position = UDim2.new(0, xPos, 0.5, 0)
		btn.Size = UDim2.new(0, 68, 0, 68)
		btn.BackgroundColor3 = Color3.fromRGB(22, 28, 38)
		btn.BackgroundTransparency = 0.15
		btn.BorderSizePixel = 0
		btn.Text = ""
		btn.AutoButtonColor = false
		btn.Parent = dock

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = btn

		local stroke = Instance.new("UIStroke")
		stroke.Name = "SlotStroke"
		stroke.Color = Color3.fromRGB(130, 146, 170)
		stroke.Thickness = 1.5
		stroke.Transparency = 0.35
		stroke.Parent = btn

		local bgGrad = Instance.new("UIGradient")
		bgGrad.Rotation = 135
		bgGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(40, 50, 66)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(16, 20, 28)),
		})
		bgGrad.Parent = btn

		local keyBadge = Instance.new("Frame")
		keyBadge.Name = "KeyBadge"
		keyBadge.Position = UDim2.new(0, 4, 0, 4)
		keyBadge.Size = UDim2.new(0, 20, 0, 18)
		keyBadge.BackgroundColor3 = if isWeapon then Color3.fromRGB(56, 70, 92) else Color3.fromRGB(36, 44, 58)
		keyBadge.BackgroundTransparency = 0.1
		keyBadge.BorderSizePixel = 0
		keyBadge.ZIndex = 5
		keyBadge.Parent = btn

		local kbCorner = Instance.new("UICorner")
		kbCorner.CornerRadius = UDim.new(0, 5)
		kbCorner.Parent = keyBadge

		local keyLbl = Instance.new("TextLabel")
		keyLbl.Size = UDim2.fromScale(1, 1)
		keyLbl.BackgroundTransparency = 1
		keyLbl.Text = keyText
		keyLbl.TextColor3 = Color3.fromRGB(244, 248, 255)
		keyLbl.Font = Enum.Font.GothamBold
		keyLbl.TextSize = 11
		keyLbl.ZIndex = 6
		keyLbl.Parent = keyBadge

		local title = Instance.new("TextLabel")
		title.Name = "SlotTitle"
		title.AnchorPoint = Vector2.new(0.5, 1)
		title.Position = UDim2.new(0.5, 0, 1, -3)
		title.Size = UDim2.new(1, -6, 0, 14)
		title.BackgroundTransparency = 1
		title.Text = labelText
		title.TextColor3 = Color3.fromRGB(205, 218, 236)
		title.TextStrokeColor3 = Color3.fromRGB(10, 12, 16)
		title.TextStrokeTransparency = 0.35
		title.Font = Enum.Font.GothamMedium
		title.TextSize = 10
		title.TextTruncate = Enum.TextTruncate.AtEnd
		title.ZIndex = 5
		title.Parent = btn

		local cdOverlay = Instance.new("Frame")
		cdOverlay.Name = "CooldownOverlay"
		cdOverlay.AnchorPoint = Vector2.new(0, 1)
		cdOverlay.Position = UDim2.fromScale(0, 1)
		cdOverlay.Size = UDim2.fromScale(1, 0)
		cdOverlay.BackgroundColor3 = Color3.fromRGB(8, 12, 18)
		cdOverlay.BackgroundTransparency = 0.35
		cdOverlay.BorderSizePixel = 0
		cdOverlay.ZIndex = 7
		cdOverlay.Parent = btn
		local cdCorner = Instance.new("UICorner")
		cdCorner.CornerRadius = UDim.new(0, 10)
		cdCorner.Parent = cdOverlay

		return btn, stroke, keyBadge
	end

	-- Slot 1: Live 3D Iron Sword ViewportFrame
	local slot1, slot1Stroke, slot1Badge = makeSlot("Slot1_Weapon", 12, "1", "Iron Sword", true)

	local vp = Instance.new("ViewportFrame")
	vp.Name = "SwordViewport"
	vp.Size = UDim2.new(1, -6, 1, -12)
	vp.Position = UDim2.new(0, 3, 0, 2)
	vp.BackgroundTransparency = 1
	vp.Ambient = Color3.fromRGB(190, 208, 232)
	vp.LightColor = Color3.fromRGB(255, 255, 255)
	vp.LightDirection = Vector3.new(-1, -1, -1)
	vp.ZIndex = 3
	vp.Parent = slot1

	local vpCam = Instance.new("Camera")
	vpCam.FieldOfView = 38
	vpCam.CFrame = CFrame.lookAt(Vector3.new(0, 1.55, 5.2), Vector3.new(0, 1.55, 0))
	vpCam.Parent = vp
	vp.CurrentCamera = vpCam

	local weaponsFolder = ReplicatedStorage:FindFirstChild("Weapons")
	local swordTemplate = weaponsFolder and weaponsFolder:FindFirstChild("IronSword") :: Model?
	if swordTemplate then
		local preview = swordTemplate:Clone()
		preview.Parent = vp
		preview:PivotTo(CFrame.new(-0.75, 0.45, 0) * CFrame.Angles(0, math.rad(72), math.rad(-42)))
	end

	local equipDot = Instance.new("Frame")
	equipDot.Name = "EquippedDot"
	equipDot.AnchorPoint = Vector2.new(1, 0)
	equipDot.Position = UDim2.new(1, -6, 0, 6)
	equipDot.Size = UDim2.new(0, 8, 0, 8)
	equipDot.BackgroundColor3 = Color3.fromRGB(96, 232, 255)
	equipDot.BackgroundTransparency = 1
	equipDot.BorderSizePixel = 0
	equipDot.ZIndex = 6
	equipDot.Parent = slot1
	local dotCorner = Instance.new("UICorner")
	dotCorner.CornerRadius = UDim.new(1, 0)
	dotCorner.Parent = equipDot

	slot1.MouseButton1Click:Connect(function()
		swordRemote:FireServer("ToggleEquip")
	end)

	local divider = Instance.new("Frame")
	divider.Name = "Divider"
	divider.AnchorPoint = Vector2.new(0, 0.5)
	divider.Position = UDim2.new(0, 92, 0.5, 0)
	divider.Size = UDim2.new(0, 2, 0, 48)
	divider.BackgroundColor3 = Color3.fromRGB(120, 140, 168)
	divider.BackgroundTransparency = 0.55
	divider.BorderSizePixel = 0
	divider.Parent = dock

	-- Skill Slots: [Z], [X], [C]
	local skillSlots: { [string]: () -> () } = {}
	local skillMeta = {
		{ key = "Z", name = "SkillZ", title = "Skill 1", x = 106, accent = Color3.fromRGB(96, 224, 255) },
		{ key = "X", name = "SkillX", title = "Skill 2", x = 186, accent = Color3.fromRGB(255, 112, 124) },
		{ key = "C", name = "SkillC", title = "Skill 3", x = 266, accent = Color3.fromRGB(255, 198, 76) },
	}

	for _, meta in ipairs(skillMeta) do
		local btn, stroke = makeSlot("Slot_" .. meta.key, meta.x, meta.key, meta.title, false)

		local diamond = Instance.new("Frame")
		diamond.Name = "SkillEmblem"
		diamond.AnchorPoint = Vector2.new(0.5, 0.5)
		diamond.Position = UDim2.new(0.5, 0, 0.44, 0)
		diamond.Size = UDim2.new(0, 20, 0, 20)
		diamond.Rotation = 45
		diamond.BackgroundColor3 = meta.accent
		diamond.BackgroundTransparency = 0.72
		diamond.BorderSizePixel = 0
		diamond.ZIndex = 3
		diamond.Parent = btn

		local dStroke = Instance.new("UIStroke")
		dStroke.Color = meta.accent
		dStroke.Thickness = 1.4
		dStroke.Transparency = 0.45
		dStroke.Parent = diamond

		local innerDot = Instance.new("Frame")
		innerDot.AnchorPoint = Vector2.new(0.5, 0.5)
		innerDot.Position = UDim2.fromScale(0.5, 0.5)
		innerDot.Size = UDim2.new(0, 6, 0, 6)
		innerDot.BackgroundColor3 = Color3.fromRGB(240, 248, 255)
		innerDot.BackgroundTransparency = 0.35
		innerDot.BorderSizePixel = 0
		innerDot.Parent = diamond

		local function pulseSlot()
			TweenService:Create(btn, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.new(0, meta.x, 0.5, -5),
			}):Play()
			TweenService:Create(stroke, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Color = meta.accent,
				Transparency = 0.05,
			}):Play()
			task.delay(0.14, function()
				TweenService:Create(btn, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Position = UDim2.new(0, meta.x, 0.5, 0),
				}):Play()
				TweenService:Create(stroke, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Color = Color3.fromRGB(130, 146, 170),
					Transparency = 0.35,
				}):Play()
			end)
		end

		btn.MouseButton1Click:Connect(pulseSlot)
		skillSlots[meta.key] = pulseSlot
	end

	skillZAction.Pressed:Connect(function() if skillSlots.Z then skillSlots.Z() end end)
	skillXAction.Pressed:Connect(function() if skillSlots.X then skillSlots.X() end end)
	skillCAction.Pressed:Connect(function() if skillSlots.C then skillSlots.C() end end)

	local function bindChar(char: Model)
		local function refresh()
			local eq = (char:GetAttribute("SwordEquipped") == true)
			TweenService:Create(slot1, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.new(0, 12, 0.5, if eq then -5 else 0),
			}):Play()
			TweenService:Create(slot1Stroke, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Color = if eq then Color3.fromRGB(96, 232, 255) else Color3.fromRGB(130, 146, 170),
				Thickness = if eq then 2.2 else 1.5,
				Transparency = if eq then 0.05 else 0.35,
			}):Play()
			TweenService:Create(slot1Badge, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				BackgroundColor3 = if eq then Color3.fromRGB(46, 168, 210) else Color3.fromRGB(56, 70, 92),
			}):Play()
			TweenService:Create(equipDot, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				BackgroundTransparency = if eq then 0 else 1,
			}):Play()

			m1Hint.Text = if eq then "[LMB] M1 Slash Combo  •  [1 / E] Sheath" else "[1 / E] Draw Iron Sword"
		end
		char:GetAttributeChangedSignal("SwordEquipped"):Connect(refresh)
		refresh()
	end

	localPlayer.CharacterAdded:Connect(bindChar)
	if localPlayer.Character then
		bindChar(localPlayer.Character)
	end
end

setupCombatHotbar()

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
	elseif eventType == "PlaySkillZ" then
		playAnimForPlayer(arg1, "SkillZ")
		activateBlueSwordGlow(arg1, 1.42)
		local hrp = arg1 and arg1.Character and arg1.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp then
			play3DAudio(SFX_SKILL_Z_CHARGE, hrp.Position, 0.95, 1.0)
		end
		if arg1 == localPlayer and triggerSkillZCooldown then
			triggerSkillZCooldown(arg2 or 5.0)
		end
		task.delay(1.02, function()
			local hrp2 = arg1 and arg1.Character and arg1.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hrp2 then
				play3DAudio(SFX_HEAVY, hrp2.Position, 1.05, 0.95)
			end
		end)
	elseif eventType == "SkillZHitVFX" then
		spawnBlueVerticalHitVFX(arg1, arg2, arg3)
	end
end)
