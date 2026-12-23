--!strict
-- SwordCombatServer.luau
-- Equips players with an Iron Sword & diagonal back scabbard (supports both R6 and R15),
-- handles smooth back draw/sheath Motor6D handoffs, 4-hit M1 combo state, and server hitboxes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local swordRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SwordAction") :: RemoteEvent
local weaponsFolder = ReplicatedStorage:WaitForChild("Weapons")
local swordTemplate = weaponsFolder:WaitForChild("IronSword") :: Model
local scabbardTemplate = weaponsFolder:WaitForChild("IronScabbard") :: Model

local SCABBARD_BACK_R6 = CFrame.new(0.05, -0.15, 0.62)
	* CFrame.Angles(0, 0, math.rad(-34))
	* CFrame.Angles(0, math.rad(90), 0)

local SWORD_SHEATHED_R6 = CFrame.new(0.95, 1.15, 0.64)
	* CFrame.Angles(0, 0, math.rad(146))
	* CFrame.Angles(0, math.rad(90), 0)

local SCABBARD_BACK_R15 = CFrame.new(0.05, -0.35, 0.58)
	* CFrame.Angles(0, 0, math.rad(-34))
	* CFrame.Angles(0, math.rad(90), 0)

local SWORD_SHEATHED_R15 = CFrame.new(0.95, 0.95, 0.60)
	* CFrame.Angles(0, 0, math.rad(146))
	* CFrame.Angles(0, math.rad(90), 0)

local SWORD_EQUIPPED_R6  = CFrame.new(0, -0.96, -0.14) * CFrame.Angles(math.rad(-86), 0, 0)
local SWORD_EQUIPPED_R15 = CFrame.new(0, -0.18, -0.14) * CFrame.Angles(math.rad(-86), 0, 0)

local COMBO_DAMAGE = { 85, 90, 105, 160 }
local COMBO_COOLDOWN = { 0.34, 0.34, 0.36, 0.58 }
local COMBO_RESET_TIME = 1.25
local HIT_DELAY = { 0.09, 0.09, 0.10, 0.12 }

local playerState: { [Player]: any } = {}

local function setupCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 5) :: Humanoid?
	if not humanoid then return end

	local isR6 = (humanoid.RigType == Enum.HumanoidRigType.R6)
	local torso = (if isR6 then character:WaitForChild("Torso", 5) else character:WaitForChild("UpperTorso", 5)) :: BasePart?
	local hand  = (if isR6 then character:WaitForChild("Right Arm", 5) else character:WaitForChild("RightHand", 5)) :: BasePart?
	if not (torso and hand) then return end

	local scabC0   = if isR6 then SCABBARD_BACK_R6 else SCABBARD_BACK_R15
	local sheathC0 = if isR6 then SWORD_SHEATHED_R6 else SWORD_SHEATHED_R15
	local equipC0  = if isR6 then SWORD_EQUIPPED_R6 else SWORD_EQUIPPED_R15

	for _, n in ipairs({ "PlayerIronSword", "PlayerIronScabbard" }) do
		local old = character:FindFirstChild(n)
		if old then old:Destroy() end
	end

	local scabbard = scabbardTemplate:Clone()
	scabbard.Name = "PlayerIronScabbard"
	scabbard.Parent = character
	local scabBody = scabbard.PrimaryPart :: BasePart
	scabBody.CFrame = torso.CFrame * scabC0

	local scabWeld = Instance.new("WeldConstraint")
	scabWeld.Part0 = torso
	scabWeld.Part1 = scabBody
	scabWeld.Parent = scabBody

	local sword = swordTemplate:Clone()
	sword.Name = "PlayerIronSword"
	sword.Parent = character
	local handle = sword.PrimaryPart :: BasePart
	handle.CFrame = torso.CFrame * sheathC0

	local swordMotor = Instance.new("Motor6D")
	swordMotor.Name = "SwordMotor"
	swordMotor.Part0 = torso
	swordMotor.Part1 = handle
	swordMotor.C0 = sheathC0
	swordMotor.C1 = CFrame.new()
	swordMotor.Parent = handle

	character:SetAttribute("SwordEquipped", false)
	character:SetAttribute("IsBusy", false)

	playerState[player] = {
		character = character,
		torso = torso,
		hand = hand,
		humanoid = humanoid,
		sword = sword,
		swordMotor = swordMotor,
		sheathC0 = sheathC0,
		equipC0 = equipC0,
		equipped = false,
		busy = false,
		comboStep = 0,
		lastSwingTime = 0,
		nextAllowedSwing = 0,
		nextSkillZ = 0,
	}
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(character)
		setupCharacter(player, character)
	end)
	if player.Character then
		setupCharacter(player, player.Character)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	playerState[player] = nil
end)

local function performHitbox(state: any, step: number)
	local char = state.character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp or state.humanoid.Health <= 0 then return end

	local boxSize = if step == 4 then Vector3.new(6.2, 5.0, 6.2) else Vector3.new(5.4, 4.5, 5.4)
	local boxCF = hrp.CFrame * CFrame.new(0, 0, -3.2)

	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }

	local parts = Workspace:GetPartBoundsInBox(boxCF, boxSize, params)
	local hitHumanoids: { [Humanoid]: boolean } = {}
	local dmg = COMBO_DAMAGE[step] or 85

	for _, part in ipairs(parts) do
		local model = part:FindFirstAncestorOfClass("Model")
		if model and model ~= char then
			local targetHum = model:FindFirstChildOfClass("Humanoid")
			local targetRoot = (model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso")) :: BasePart?
			if targetHum and targetHum.Health > 0 and not hitHumanoids[targetHum] then
				hitHumanoids[targetHum] = true
				targetHum:TakeDamage(dmg)

				local hitPos = if targetRoot then targetRoot.Position else part.Position
				swordRemote:FireAllClients("HitVFX", hitPos, dmg, step, hrp.CFrame)
			end
		end
	end
end

swordRemote.OnServerEvent:Connect(function(player, action)
	local state = playerState[player]
	if not state or not state.character or state.humanoid.Health <= 0 then return end
	local now = os.clock()

	if action == "ToggleEquip" then
		if state.busy or now < state.nextAllowedSwing then return end
		state.busy = true
		state.character:SetAttribute("IsBusy", true)

		if not state.equipped then
			swordRemote:FireAllClients("PlayDraw", player)
			task.delay(0.16, function()
				if not state.swordMotor or not state.swordMotor.Parent then return end
				state.swordMotor.Part0 = state.hand
				state.swordMotor.C0 = state.equipC0
				state.equipped = true
				state.character:SetAttribute("SwordEquipped", true)
			end)
			task.delay(0.38, function()
				state.busy = false
				if state.character then state.character:SetAttribute("IsBusy", false) end
			end)
		else
			swordRemote:FireAllClients("PlaySheath", player)
			task.delay(0.10, function()
				if not state.swordMotor or not state.swordMotor.Parent then return end
				state.swordMotor.Part0 = state.torso
				state.swordMotor.C0 = state.sheathC0
				state.equipped = false
				state.comboStep = 0
				state.character:SetAttribute("SwordEquipped", false)
			end)
			task.delay(0.24, function()
				state.busy = false
				if state.character then state.character:SetAttribute("IsBusy", false) end
			end)
		end

	elseif action == "Attack" then
		if not state.equipped or state.busy or now < state.nextAllowedSwing then return end

		if now - state.lastSwingTime > COMBO_RESET_TIME then
			state.comboStep = 1
		else
			state.comboStep = (state.comboStep % 4) + 1
		end

		local step = state.comboStep
		state.lastSwingTime = now
		state.nextAllowedSwing = now + (COMBO_COOLDOWN[step] or 0.35)

		swordRemote:FireAllClients("PlaySwing", player, step)

		task.delay(HIT_DELAY[step] or 0.11, function()
			performHitbox(state, step)
		end)

	elseif action == "SkillZ" then
		-- SAO "Vertical" Overhead Blue Charge Slash
		if not state.equipped or state.busy or now < state.nextSkillZ then return end
		state.busy = true
		state.nextSkillZ = now + 5.0
		state.nextAllowedSwing = now + 1.55
		state.character:SetAttribute("IsBusy", true)

		swordRemote:FireAllClients("PlaySkillZ", player, 5.0)

		task.delay(1.08, function()
			local char = state.character
			local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not hrp or state.humanoid.Health <= 0 then return end

			local boxSize = Vector3.new(5.5, 6.8, 7.8)
			local boxCF = hrp.CFrame * CFrame.new(0, 0.2, -3.8)

			local params = OverlapParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { char }

			local parts = Workspace:GetPartBoundsInBox(boxCF, boxSize, params)
			local hitHumanoids: { [Humanoid]: boolean } = {}
			local skillDmg = 280

			for _, part in ipairs(parts) do
				local model = part:FindFirstAncestorOfClass("Model")
				if model and model ~= char then
					local targetHum = model:FindFirstChildOfClass("Humanoid")
					local targetRoot = (model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso")) :: BasePart?
					if targetHum and targetHum.Health > 0 and not hitHumanoids[targetHum] then
						hitHumanoids[targetHum] = true
						targetHum:TakeDamage(skillDmg)

						local hitPos = if targetRoot then targetRoot.Position else part.Position
						swordRemote:FireAllClients("SkillZHitVFX", hitPos, skillDmg, hrp.CFrame)
					end
				end
			end
		end)

		task.delay(1.55, function()
			state.busy = false
			if state.character then state.character:SetAttribute("IsBusy", false) end
		end)
	end
end)
