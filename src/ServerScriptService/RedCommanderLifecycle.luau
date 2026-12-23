--!strict
-- RedCommanderLifecycle.luau
-- Manages Red Commander's SAO death shatter sequence (no ragdoll),
-- automatic respawn timer, and SAO teleport pillar materialization.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local bossVfxRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BossVFX") :: RemoteEvent

local RESPAWN_DELAY = 6.0
local SHATTER_DELAY = 0.45

local templatesFolder = ServerStorage:FindFirstChild("BossTemplates")
if not templatesFolder then
	templatesFolder = Instance.new("Folder")
	templatesFolder.Name = "BossTemplates"
	templatesFolder.Parent = ServerStorage
end

local initialBoss = Workspace:WaitForChild("Red Commander", 10) :: Model?
if not initialBoss then
	warn("[RedCommanderLifecycle] Red Commander not found in Workspace")
	return
end

local spawnCF = initialBoss:GetPivot()

local initHum = initialBoss:FindFirstChildOfClass("Humanoid")
if initHum then
	initHum.BreakJointsOnDeath = false
end

local oldTemplate = templatesFolder:FindFirstChild("Red Commander")
if oldTemplate then oldTemplate:Destroy() end
local bossTemplate = initialBoss:Clone()
bossTemplate.Parent = templatesFolder

local function setModelVisibility(model: Model, hidden: boolean)
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("BasePart") then
			if hidden then
				if desc:GetAttribute("OrigTransparency") == nil then
					desc:SetAttribute("OrigTransparency", desc.Transparency)
				end
				desc.Transparency = 1
			else
				local orig = desc:GetAttribute("OrigTransparency")
				if typeof(orig) == "number" then
					desc.Transparency = orig
				end
			end
		elseif desc:IsA("SurfaceGui") or desc:IsA("BillboardGui") or desc:IsA("Highlight") then
			desc.Enabled = not hidden
		end
	end
end

local bindBoss: (Model) -> ()

local function spawnBoss(playEffect: boolean)
	local boss = bossTemplate:Clone()
	local hum = boss:FindFirstChildOfClass("Humanoid")
	local hrp = boss:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hum then
		hum.BreakJointsOnDeath = false
		hum.Health = hum.MaxHealth
	end

	boss:PivotTo(spawnCF)

	if playEffect then
		if hrp then hrp.Anchored = true end
		setModelVisibility(boss, true)
		boss.Parent = Workspace

		bossVfxRemote:FireAllClients("BossSpawn", spawnCF.Position, boss)

		task.delay(0.75, function()
			if not boss.Parent then return end
			setModelVisibility(boss, false)
			if hrp then hrp.Anchored = false end
		end)
	else
		boss.Parent = Workspace
	end

	bindBoss(boss)
end

bindBoss = function(boss: Model)
	local hum = boss:FindFirstChildOfClass("Humanoid")
	local hrp = boss:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hum then return end

	local dead = false
	local function triggerDeath()
		if dead then return end
		dead = true

		local deathPos = if hrp then hrp.Position else boss:GetPivot().Position
		if hrp then hrp.Anchored = true end

		bossVfxRemote:FireAllClients("BossDeathStart", deathPos, boss)

		task.delay(SHATTER_DELAY, function()
			if boss.Parent then
				setModelVisibility(boss, true)
				bossVfxRemote:FireAllClients("BossDeathShatter", deathPos)
				task.delay(0.3, function()
					if boss.Parent then
						boss:Destroy()
					end
				end)
			end
		end)

		task.delay(RESPAWN_DELAY, function()
			spawnBoss(true)
		end)
	end

	hum.Died:Connect(triggerDeath)
	hum.HealthChanged:Connect(function(hp)
		if hp <= 0 then
			triggerDeath()
		end
	end)
end

bindBoss(initialBoss)

local introPlayed = false
Players.PlayerAdded:Connect(function(player)
	if introPlayed then return end
	introPlayed = true
	player.CharacterAdded:Wait()
	task.delay(0.8, function()
		if initialBoss and initialBoss.Parent then
			local hrp = initialBoss:FindFirstChild("HumanoidRootPart") :: BasePart?
			bossVfxRemote:FireAllClients("BossSpawn", if hrp then hrp.Position else spawnCF.Position, initialBoss)
		end
	end)
end)
