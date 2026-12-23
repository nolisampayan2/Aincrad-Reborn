--!strict
-- RedCommanderVFX.luau
-- Client-side Sword Art Online VFX for Red Commander:
-- 1) Death destabilize glow -> 64+ luminous glass polygon shatter burst + SAO "CONGRATULATIONS!" banner
-- 2) Spawn cyan teleport floor disc + vertical light pillar + converging polygon shards + materialize shimmer

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local localPlayer = Players.LocalPlayer
local bossVfxRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BossVFX") :: RemoteEvent

local COL_SAO_CYAN  = Color3.fromRGB(96, 232, 255)
local COL_SAO_WHITE = Color3.fromRGB(235, 252, 255)
local COL_BOSS_RED  = Color3.fromRGB(255, 76, 92)

local activeShards: { any } = {}

RunService.RenderStepped:Connect(function(dt)
	for i = #activeShards, 1, -1 do
		local s = activeShards[i]
		s.elapsed += dt
		local t = s.elapsed / s.life
		if t >= 1 or not s.part or not s.part.Parent then
			if s.part and s.part.Parent then
				s.part:Destroy()
			end
			table.remove(activeShards, i)
		else
			if s.mode == "shatter" then
				local drag = math.exp(-dt * 2.2)
				s.vel = s.vel * drag + Vector3.new(0, 2.4 * dt, 0)
				s.pos += s.vel * dt
				s.rot += s.rotVel * dt
				s.part.CFrame = CFrame.new(s.pos) * CFrame.Angles(s.rot.X, s.rot.Y, s.rot.Z)
				s.part.Transparency = math.clamp(t * t * 1.15, 0, 1)
			elseif s.mode == "converge" then
				local ease = 1 - ((1 - t) ^ 3)
				local curRadius = s.startRadius * (1 - ease)
				local curAngle = s.startAngle + ease * s.spinTotal
				local curY = s.startY + (s.targetY - s.startY) * ease
				local px = s.center.X + math.cos(curAngle) * curRadius
				local pz = s.center.Z + math.sin(curAngle) * curRadius
				s.rot += s.rotVel * dt
				s.part.CFrame = CFrame.new(px, curY, pz) * CFrame.Angles(s.rot.X, s.rot.Y, s.rot.Z)
				s.part.Transparency = if t < 0.15 then (1 - t / 0.15) else math.clamp((t - 0.72) / 0.28, 0, 1)
			end
		end
	end
end)

local function makePolygonShard(color: Color3, size: Vector3): WedgePart
	local p = Instance.new("WedgePart")
	p.Name = "SAOPolygonShard"
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.Neon
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = workspace
	return p
end

local function showBossDefeatedBanner()
	local pg = localPlayer:WaitForChild("PlayerGui")
	local old = pg:FindFirstChild("SAOBossDefeatedBanner")
	if old then old:Destroy() end

	local sg = Instance.new("ScreenGui")
	sg.Name = "SAOBossDefeatedBanner"
	sg.ResetOnSpawn = false
	sg.Parent = pg

	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Position = UDim2.new(0.5, 0, 0.14, 0)
	frame.Size = UDim2.new(0, 0, 0, 74)
	frame.BackgroundColor3 = Color3.fromRGB(242, 246, 252)
	frame.BackgroundTransparency = 0.14
	frame.BorderSizePixel = 0
	frame.ClipsDescendants = true
	frame.Parent = sg

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(160, 174, 194)
	stroke.Thickness = 2
	stroke.Parent = frame

	local topLine = Instance.new("Frame")
	topLine.Size = UDim2.new(1, 0, 0, 4)
	topLine.BackgroundColor3 = COL_SAO_CYAN
	topLine.BorderSizePixel = 0
	topLine.Parent = frame

	local title = Instance.new("TextLabel")
	title.Position = UDim2.new(0, 0, 0.12, 0)
	title.Size = UDim2.new(1, 0, 0.48, 0)
	title.BackgroundTransparency = 1
	title.Text = "CONGRATULATIONS!"
	title.TextColor3 = Color3.fromRGB(36, 44, 56)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 24
	title.Parent = frame

	local sub = Instance.new("TextLabel")
	sub.Position = UDim2.new(0, 0, 0.58, 0)
	sub.Size = UDim2.new(1, 0, 0.34, 0)
	sub.BackgroundTransparency = 1
	sub.Text = "Red Commander Defeated"
	sub.TextColor3 = Color3.fromRGB(185, 36, 46)
	sub.Font = Enum.Font.GothamMedium
	sub.TextSize = 15
	sub.Parent = frame

	TweenService:Create(frame, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, 390, 0, 74),
	}):Play()

	task.delay(3.2, function()
		if not sg.Parent then return end
		TweenService:Create(frame, TweenInfo.new(0.30, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Size = UDim2.new(0, 0, 0, 74),
			BackgroundTransparency = 1,
		}):Play()
		Debris:AddItem(sg, 0.35)
	end)
end

local function playDeathStart(bossModel: Model?)
	if not (bossModel and bossModel.Parent) then return end

	local hl = Instance.new("Highlight")
	hl.Name = "SAODeathGlow"
	hl.Adornee = bossModel
	hl.FillColor = COL_SAO_CYAN
	hl.FillTransparency = 0.85
	hl.OutlineColor = COL_SAO_WHITE
	hl.OutlineTransparency = 0.2
	hl.Parent = bossModel

	TweenService:Create(hl, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		FillTransparency = 0.05,
		OutlineTransparency = 0,
	}):Play()
	Debris:AddItem(hl, 0.6)
end

local function playDeathShatter(centerPos: Vector3)
	local flash = Instance.new("Part")
	flash.Shape = Enum.PartType.Ball
	flash.Size = Vector3.new(1.5, 1.5, 1.5)
	flash.Color = COL_SAO_WHITE
	flash.Material = Enum.Material.Neon
	flash.Anchored = true
	flash.CanCollide = false
	flash.CastShadow = false
	flash.CFrame = CFrame.new(centerPos)
	flash.Parent = workspace

	TweenService:Create(flash, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(9.5, 9.5, 9.5),
		Transparency = 1,
	}):Play()
	Debris:AddItem(flash, 0.4)

	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.08, 1.5, 1.5)
	ring.Color = COL_SAO_CYAN
	ring.Material = Enum.Material.Neon
	ring.Anchored = true
	ring.CanCollide = false
	ring.CastShadow = false
	ring.CFrame = CFrame.new(centerPos + Vector3.new(0, -2.8, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace

	TweenService:Create(ring, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.08, 13, 13),
		Transparency = 1,
	}):Play()
	Debris:AddItem(ring, 0.6)

	local palette = { COL_SAO_CYAN, COL_SAO_WHITE, COL_SAO_CYAN, COL_BOSS_RED }
	for _ = 1, 64 do
		local col = palette[math.random(1, #palette)]
		local scale = 0.25 + math.random() * 0.45
		local shard = makePolygonShard(col, Vector3.new(0.05, scale, scale * (0.7 + math.random() * 0.6)))

		local spawnOffset = Vector3.new(
			(math.random() - 0.5) * 2.6,
			(math.random() - 0.5) * 4.8,
			(math.random() - 0.5) * 2.2
		)
		local startPos = centerPos + spawnOffset
		local outDir = (spawnOffset + Vector3.new((math.random() - 0.5) * 1.2, 0.6, (math.random() - 0.5) * 1.2)).Unit
		local speed = 5.5 + math.random() * 9.5

		table.insert(activeShards, {
			mode = "shatter",
			part = shard,
			pos = startPos,
			vel = outDir * speed + Vector3.new(0, 1.5 + math.random() * 3.5, 0),
			rot = Vector3.new(math.random() * 6, math.random() * 6, math.random() * 6),
			rotVel = Vector3.new((math.random() - 0.5) * 7, (math.random() - 0.5) * 7, (math.random() - 0.5) * 7),
			elapsed = 0,
			life = 1.15 + math.random() * 0.85,
		})
	end

	showBossDefeatedBanner()
end

local function playBossSpawn(centerPos: Vector3, bossModel: Model?)
	local groundPos = Vector3.new(centerPos.X, centerPos.Y - 2.95, centerPos.Z)

	local disc = Instance.new("Part")
	disc.Name = "SAOSpawnDisc"
	disc.Shape = Enum.PartType.Cylinder
	disc.Size = Vector3.new(0.08, 0.6, 0.6)
	disc.Color = COL_SAO_CYAN
	disc.Material = Enum.Material.Neon
	disc.Transparency = 0.25
	disc.Anchored = true
	disc.CanCollide = false
	disc.CastShadow = false
	disc.CFrame = CFrame.new(groundPos) * CFrame.Angles(0, 0, math.rad(90))
	disc.Parent = workspace

	TweenService:Create(disc, TweenInfo.new(0.40, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.08, 8.2, 8.2),
		Transparency = 0.35,
	}):Play()

	local pillar = Instance.new("Part")
	pillar.Name = "SAOSpawnPillar"
	pillar.Shape = Enum.PartType.Cylinder
	pillar.Size = Vector3.new(18, 0.4, 0.4)
	pillar.Color = COL_SAO_CYAN
	pillar.Material = Enum.Material.Neon
	pillar.Transparency = 0.45
	pillar.Anchored = true
	pillar.CanCollide = false
	pillar.CastShadow = false
	pillar.CFrame = CFrame.new(groundPos + Vector3.new(0, 9, 0)) * CFrame.Angles(0, 0, math.rad(90))
	pillar.Parent = workspace

	local innerCore = Instance.new("Part")
	innerCore.Name = "SAOSpawnCore"
	innerCore.Shape = Enum.PartType.Cylinder
	innerCore.Size = Vector3.new(18, 0.2, 0.2)
	innerCore.Color = COL_SAO_WHITE
	innerCore.Material = Enum.Material.Neon
	innerCore.Transparency = 0.30
	innerCore.Anchored = true
	innerCore.CanCollide = false
	innerCore.CastShadow = false
	innerCore.CFrame = pillar.CFrame
	innerCore.Parent = workspace

	TweenService:Create(pillar, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(18, 6.2, 6.2),
		Transparency = 0.58,
	}):Play()
	TweenService:Create(innerCore, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(18, 2.8, 2.8),
		Transparency = 0.40,
	}):Play()

	local palette = { COL_SAO_CYAN, COL_SAO_WHITE, COL_BOSS_RED }
	for i = 1, 42 do
		local col = palette[(i % 3) + 1]
		local scale = 0.22 + math.random() * 0.34
		local shard = makePolygonShard(col, Vector3.new(0.05, scale, scale * 0.8))

		table.insert(activeShards, {
			mode = "converge",
			part = shard,
			center = centerPos,
			startRadius = 4.5 + math.random() * 3.5,
			startAngle = math.random() * math.pi * 2,
			spinTotal = (if math.random() > 0.5 then 1 else -1) * (3.2 + math.random() * 2.5),
			startY = groundPos.Y + 0.5 + math.random() * 8.0,
			targetY = centerPos.Y + (math.random() - 0.5) * 4.2,
			rot = Vector3.new(math.random() * 6, math.random() * 6, math.random() * 6),
			rotVel = Vector3.new((math.random() - 0.5) * 6, (math.random() - 0.5) * 6, (math.random() - 0.5) * 6),
			elapsed = 0,
			life = 0.72 + math.random() * 0.28,
		})
	end

	task.delay(0.75, function()
		if bossModel and bossModel.Parent then
			local hl = Instance.new("Highlight")
			hl.Name = "SAOSpawnShimmer"
			hl.Adornee = bossModel
			hl.FillColor = COL_SAO_WHITE
			hl.FillTransparency = 0.15
			hl.OutlineColor = COL_SAO_CYAN
			hl.OutlineTransparency = 0
			hl.Parent = bossModel

			TweenService:Create(hl, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				FillTransparency = 1,
				OutlineTransparency = 1,
			}):Play()
			Debris:AddItem(hl, 0.70)
		end

		TweenService:Create(pillar, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Size = Vector3.new(22, 0.1, 0.1),
			Transparency = 1,
		}):Play()
		TweenService:Create(innerCore, TweenInfo.new(0.40, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Size = Vector3.new(22, 0.05, 0.05),
			Transparency = 1,
		}):Play()
		TweenService:Create(disc, TweenInfo.new(0.50, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Size = Vector3.new(0.08, 10.5, 10.5),
			Transparency = 1,
		}):Play()
		Debris:AddItem(pillar, 0.55)
		Debris:AddItem(innerCore, 0.50)
		Debris:AddItem(disc, 0.55)
	end)
end

bossVfxRemote.OnClientEvent:Connect(function(eventType, pos, bossModel)
	if eventType == "BossDeathStart" then
		playDeathStart(bossModel)
	elseif eventType == "BossDeathShatter" then
		playDeathShatter(pos)
	elseif eventType == "BossSpawn" then
		playBossSpawn(pos, bossModel)
	end
end)
