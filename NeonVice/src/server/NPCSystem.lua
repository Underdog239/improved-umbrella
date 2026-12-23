--!strict
-- NEON VICE : Living NPC population, dialogue, AI
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.Config)
local Utils = require(ReplicatedStorage.Shared.Utils)

local NPC = {}
local C = Config.COLORS
local npcs: { [string]: any } = {}
local npcOrder: { string } = {}
local nextId = 1
local spawnTimer = 0
local thinkTimer = 0
local ctxRef: any = nil

local ROLES = {
	civilian = { weight = 46, hostile = false, armed = false, pay = 0 },
	criminal = { weight = 12, hostile = true,  armed = true,  weapon = "Pistol", pay = 130 },
	gang     = { weight = 8,  hostile = true,  armed = true,  weapon = "SMG", pay = 190 },
	dealer   = { weight = 5,  hostile = false, armed = true,  weapon = "Pistol", pay = 0 },
	cop      = { weight = 10, hostile = false, armed = true,  weapon = "Pistol", pay = 0 },
	swat     = { weight = 3,  hostile = false, armed = true,  weapon = "Rifle", pay = 0 },
	military = { weight = 3,  hostile = false, armed = true,  weapon = "Rifle", pay = 0 },
	paramedic= { weight = 3,  hostile = false, armed = false, pay = 0 },
	shopkeeper={ weight = 6, hostile = false, armed = false, pay = 0 },
	taxi     = { weight = 4,  hostile = false, armed = false, pay = 0 },
	teacher  = { weight = 2,  hostile = false, armed = false, pay = 0 },
	journalist={ weight = 2, hostile = false, armed = false, pay = 0 },
	worker   = { weight = 4,  hostile = false, armed = false, pay = 0 },
	prime_minister = { weight = 0, hostile = false, armed = true, weapon = "Pistol", pay = 0 },
}

local GREETINGS = {
	"Beautiful night, isn't it? Just don't ask what's in the alley.",
	"You hear about the hit the PM put out? This city is unhinged.",
	"Careful crossing Neon Boulevard. The drivers here are maniacs.",
	"Avo-uh... avocado, anyone? Fresh from Little Farm. Totally legal.",
	"Taxes went up again. Can't even afford ramen now.",
	"The Velvet Circuit is packed tonight. Best neon in town.",
	"Don't look at me. I didn't see anything.",
	"Got a light? Nah, I quit. Mostly.",
	"If you see a black SWAT van, walk the other way.",
	"I'm saving up for a Skyline Loft. One day.",
	"Police scanner says there's a chase on 5th. Popcorn time.",
	"Welcome to Neon Vice. Please don't shoot the help.",
}
local COP_LINES = {
	"Neon Vice Police. Keep your hands where I can see them.",
	"Anything to report, citizen?",
	"Wanted level's climbing. Don't make my shift harder.",
	"Customs checkpoint is active. Declare your fruit.",
	"Stay safe out there. We've got your back... mostly.",
}
local CRIMINAL_LINES = {
	"Nice watch. Shame if something happened to it.",
	"You got cash? I got... options.",
	"PM's got a bounty on somebody. Good business lately.",
	"Don't turn your back on me, friend.",
	"Ever tried smuggling avocado? Easy money if you don't get caught.",
}
local DEALER_LINES = {
	"Looking for hardware or something greener? I move both.",
	"Fresh beans, fresh sneakers, fresh printouts. Pick your poison.",
	"Gun dealer's on the corner. Tell 'em Rico sent you.",
	"Avocado's illegal in the capital. That's why it's worth ninety-five.",
}

local function pickWeightedRole(settlementKind: string): string
	local total, roll = 0, ctxRef.rng:NextNumber()
	for role, info in pairs(ROLES) do
		if info.weight > 0 then
			local w = info.weight
			if settlementKind == "village" and (role == "cop" or role == "swat" or role == "gang") then w *= 0.3 end
			if settlementKind == "capital" and (role == "cop" or role == "gang" or role == "swat") then w *= 1.7 end
			total += w
		end
	end
	roll *= total
	for role, info in pairs(ROLES) do
		if info.weight > 0 then
			local w = info.weight
			if settlementKind == "village" and (role == "cop" or role == "swat" or role == "gang") then w *= 0.3 end
			if settlementKind == "capital" and (role == "cop" or role == "gang" or role == "swat") then w *= 1.7 end
			roll -= w
			if roll <= 0 then return role end
		end
	end
	return "civilian"
end

local function buildRig(name: string, role: string, rng: Random): (Model, Humanoid, BasePart, { [string]: any })
	local model = Instance.new("Model")
	model.Name = "NPC_" .. name:gsub(" ", "_")

	local skin = Utils.pick(rng, Utils.SKIN_COLORS)
	local shirt = Utils.pick(rng, Utils.SHIRT_COLORS)
	local pants = Utils.pick(rng, Utils.PANTS_COLORS)
	if role == "cop" or role == "swat" or role == "military" then
		shirt = role == "swat" and Color3.fromRGB(24, 28, 36) or (role == "military" and Color3.fromRGB(48, 66, 44) or Color3.fromRGB(36, 52, 92))
		pants = Color3.fromRGB(26, 30, 40)
	elseif role == "paramedic" then
		shirt = Color3.fromRGB(245, 245, 245)
	elseif role == "criminal" or role == "gang" then
		shirt = Utils.pick(rng, { Color3.fromRGB(40, 24, 40), Color3.fromRGB(48, 26, 46), Color3.fromRGB(30, 36, 36) })
	end

	local function mk(partName: string, size: Vector3, pos: Vector3, color: Color3, transp: number?): Part
		local p = Instance.new("Part")
		p.Name = partName
		p.Size = size
		p.Position = pos
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = false
		p.CanCollide = partName ~= "HumanoidRootPart"
		p.Transparency = transp or 0
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = model
		return p
	end

	local root = mk("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), skin, 1)
	local torso = mk("Torso", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), shirt)
	local head = mk("Head", Vector3.new(1.4, 1.4, 1.4), Vector3.new(0, 4.7, 0), skin)
	local armL = mk("Left Arm", Vector3.new(1, 2, 1), Vector3.new(-1.5, 3, 0), skin)
	local armR = mk("Right Arm", Vector3.new(1, 2, 1), Vector3.new(1.5, 3, 0), skin)
	local legL = mk("Left Leg", Vector3.new(1, 2, 1), Vector3.new(-0.5, 1, 0), pants)
	local legR = mk("Right Leg", Vector3.new(1, 2, 1), Vector3.new(0.5, 1, 0), pants)

	local function joint(jname: string, p0: BasePart, p1: BasePart, c0: CFrame)
		local m = Instance.new("Motor6D")
		m.Name = jname
		m.Part0 = p0
		m.Part1 = p1
		m.C0 = c0
		m.Parent = p1
		return m
	end
	joint("RootJoint", root, torso, CFrame.new(0, 0, 0))
	joint("Neck", torso, head, CFrame.new(0, 1.7, 0))
	joint("LeftShoulder", torso, armL, CFrame.new(-1.5, 0, 0))
	joint("RightShoulder", torso, armR, CFrame.new(1.5, 0, 0))
	joint("LeftHip", torso, legL, CFrame.new(-0.5, -2, 0))
	joint("RightHip", torso, legR, CFrame.new(0.5, -2, 0))

	-- face eyes (small dark parts, gives player-like look)
	local eyeL = Instance.new("Part")
	eyeL.Name = "EyeL"; eyeL.Size = Vector3.new(0.18, 0.18, 0.08)
	eyeL.CFrame = CFrame.new(-0.28, 4.85, -0.72)
	eyeL.Color = Color3.fromRGB(20, 20, 28)
	eyeL.Material = Enum.Material.Neon
	eyeL.CanCollide = false
	eyeL.Parent = model
	local eyeW = Instance.new("WeldConstraint"); eyeW.Part0 = head; eyeW.Part1 = eyeL; eyeW.Parent = eyeL
	local eyeR = eyeL:Clone(); eyeR.Name = "EyeR"; eyeR.CFrame = CFrame.new(0.28, 4.85, -0.72); eyeR.Parent = model
	local eyeRW = Instance.new("WeldConstraint"); eyeRW.Part0 = head; eyeRW.Part1 = eyeR; eyeRW.Parent = eyeR

	-- hats / accessories
	if rng:NextNumber() < 0.42 or role == "cop" or role == "swat" or role == "military" or role == "paramedic" then
		local hatColor = if role == "cop" then Color3.fromRGB(22, 34, 70)
			elseif role == "swat" or role == "military" then Color3.fromRGB(22, 32, 26)
			elseif role == "paramedic" then Color3.fromRGB(240, 240, 240)
			else Utils.pick(rng, Utils.SHIRT_COLORS)
		local hat = Instance.new("Part")
		hat.Name = "Hat"
		hat.Size = Vector3.new(1.55, 0.45, 1.55)
		hat.CFrame = CFrame.new(0, 5.55, 0)
		hat.Color = hatColor
		hat.Material = Enum.Material.SmoothPlastic
		hat.CanCollide = false
		hat.Parent = model
		local w = Instance.new("WeldConstraint"); w.Part0 = head; w.Part1 = hat; w.Parent = hat
		if role == "cop" or role == "paramedic" then
			local badge = Instance.new("Part")
			badge.Name = "Badge"
			badge.Size = Vector3.new(0.4, 0.4, 0.1)
			badge.CFrame = CFrame.new(0, 5.7, -0.8)
			badge.Color = role == "cop" and C.NeonCyan or C.NeonGreen
			badge.Material = Enum.Material.Neon
			badge.CanCollide = false
			badge.Parent = model
			local bw = Instance.new("WeldConstraint"); bw.Part0 = hat; bw.Part1 = badge; bw.Parent = badge
		end
	end

	-- role armband / vest glow
	if role == "cop" or role == "swat" or role == "military" or role == "gang" or role == "criminal" then
		local bandColor = if role == "cop" then C.NeonCyan elseif role == "swat" then C.NeonRed
			elseif role == "military" then C.NeonGreen else C.NeonPink
		local band = Instance.new("Part")
		band.Name = "RoleBand"
		band.Size = Vector3.new(2.1, 0.25, 1.1)
		band.CFrame = CFrame.new(0, 3.5, 0)
		band.Color = bandColor
		band.Material = Enum.Material.Neon
		band.CanCollide = false
		band.Parent = model
		local bw = Instance.new("WeldConstraint"); bw.Part0 = torso; bw.Part1 = band; bw.Parent = band
	end

	local hum = Instance.new("Humanoid")
	hum.Name = "Humanoid"
	hum.MaxHealth = if role == "swat" then 140 elseif role == "military" then 130 elseif role == "cop" then 100 else 80
	hum.Health = hum.MaxHealth
	hum.WalkSpeed = if role == "cop" or role == "criminal" then 18 else 14
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None
	hum.Parent = model

	local bg = Instance.new("BillboardGui")
	bg.Name = "NameTag"
	bg.Size = UDim2.new(0, 160, 0, 46)
	bg.StudsOffset = Vector3.new(0, 2.4, 0)
	bg.MaxDistance = 95
	bg.AlwaysOnTop = true
	bg.Parent = head
	local nameLbl = Instance.new("TextLabel")
	nameLbl.Name = "NameLabel"
	nameLbl.Size = UDim2.new(1, 0, 0.55, 0)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Text = name
	nameLbl.TextColor3 = if role == "cop" or role == "swat" then C.NeonCyan
		elseif role == "criminal" or role == "gang" then C.NeonRed
		elseif role == "prime_minister" then C.NeonYellow
		else Color3.fromRGB(235, 238, 255)
	nameLbl.TextScaled = true
	nameLbl.Font = Enum.Font.GothamSemibold
	nameLbl.TextStrokeTransparency = 0.3
	nameLbl.Parent = bg
	local sayLbl = Instance.new("TextLabel")
	sayLbl.Name = "Speech"
	sayLbl.Size = UDim2.new(1, 0, 0.45, 0)
	sayLbl.Position = UDim2.new(0, 0, 0.55, 0)
	sayLbl.BackgroundTransparency = 0.35
	sayLbl.BackgroundColor3 = Color3.fromRGB(12, 12, 22)
	sayLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	sayLbl.TextScaled = true
	sayLbl.Font = Enum.Font.Gotham
	sayLbl.TextWrapped = true
	sayLbl.Text = ""
	sayLbl.Visible = false
	sayLbl.Parent = bg

	local anim = { armL = armL.LeftShoulder, armR = armR.RightShoulder, legL = legL.LeftHip, legR = legR.RightHip }
	return model, hum, root, anim
end

local function say(npc: any, text: string)
	if not npc or not npc.Speech then return end
	npc.Speech.Text = text
	npc.Speech.Visible = true
	npc.SayUntil = os.clock() + 4.5
end

NPC.Say = say

local function removeNPC(id: string)
	local npc = npcs[id]
	if not npc then return end
	npcs[id] = nil
	for i, v in ipairs(npcOrder) do
		if v == id then table.remove(npcOrder, i) break end
	end
	if npc.Model and npc.Model.Parent then npc.Model:Destroy() end
end
NPC.Remove = removeNPC

local function spawnNPC(role: string, settlement: any, pos: Vector3, extra: any?)
	local id = "n" .. nextId
	nextId += 1
	local name = Utils.pick(ctxRef.rng, Utils.NPC_NAMES)
	if role == "prime_minister" then name = "Victor Vale" end
	local model, hum, root, anim = buildRig(name, role, ctxRef.rng)
	root.CFrame = CFrame.new(pos)
	model.Parent = NPC.SpawnFolder

	-- interaction anchor on torso
	local anchor = Instance.new("Attachment")
	anchor.Name = "NPCAnchor"
	anchor.Parent = root
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "TalkPrompt"
	prompt.ActionText = "Talk to " .. name
	prompt.ObjectText = role:gsub("_", " ")
	prompt.KeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.Parent = root
	prompt.Triggered:Connect(function(player: Player)
		NPC:StartDialogue(player, id)
	end)

	local info = ROLES[role] or ROLES.civilian
	local npc = {
		Id = id, Name = name, Role = role, Model = model, Humanoid = hum, Root = root,
		Anim = anim, Speech = model:FindFirstChild("NameTag", true):FindFirstChild("Speech"),
		Settlement = settlement.id, Home = pos, Target = pos, State = "idle",
		Hostile = info.hostile or false, Armed = info.armed or false, Weapon = info.weapon,
		StunUntil = 0, StateUntil = 0, LastShot = 0, TalkTarget = nil, Phase = ctxRef.rng:NextNumber(0, 6.28),
		IsPM = role == "prime_minister", Aggro = {}, Bribed = false, Says = 0, Duty = extra,
	}
	hum.Died:Connect(function()
		if npcs[id] then
			ctxRef.System("Combat"):OnNPCDied(npc, npc.LastAttacker)
		end
	end)
	npcs[id] = npc
	table.insert(npcOrder, id)

	if role == "prime_minister" then
		local rootPart = model:FindFirstChild("HumanoidRootPart")
		if rootPart then
			local p = Instance.new("ProximityPrompt")
			p.Name = "SpecialPrompt"
			p.ActionText = "Assassinate Prime Minister"
			p.ObjectText = "PRIME MINISTER"
			p.KeyCode = Enum.KeyCode.G
			p.HoldDuration = 0.6
			p.MaxActivationDistance = 12
			p.Parent = rootPart
			p.Triggered:Connect(function(player: Player)
				ctxRef.System("Government"):AssassinatePM(player, id)
			end)
		end
	end
	return npc
end
NPC.Spawn = spawnNPC

function NPC.Get(id: string)
	return npcs[id]
end
NPC.Get = NPC.Get

function NPC:GetCount()
	return #npcOrder
end
NPC.GetCount = NPC.GetCount

function NPC.GetAll()
	return npcs
end
NPC.GetAll = NPC.GetAll

-- ======================= POPULATION / SPAWN =======================
local function targetPopulation(): number
	local n = #Players:GetPlayers()
	if n == 0 then return 0 end
	-- Per-player NPC budget shrinks as server grows, total rises sub-linearly
	local perPlayer = Config.NPC_PER_PLAYER / (n ^ (1 - Config.NPC_PER_PLAYER_DECAY))
	return math.clamp(math.floor(Config.NPC_BASE + n * perPlayer), 45, 250)
end

local function tooCrowdedNearPlayers(pos: Vector3): boolean
	local players = Players:GetPlayers()
	local limit = math.max(5, 17 - (#players - 1) * 2)
	for _, p in ipairs(players) do
		local root = Utils.rootOf(p.Character)
		if root and (root.Position - pos).Magnitude < 150 then
			local near = 0
			for _, id in ipairs(npcOrder) do
				local n = npcs[id]
				if n and n.Root and (n.Root.Position - pos).Magnitude < 150 then near += 1 end
			end
			if near >= limit then return true end
		end
	end
	return false
end

local function canSpawnAt(pos: Vector3): boolean
	if ctxRef.System("World"):IsWater(pos) then return false end
	for _, p in ipairs(Players:GetPlayers()) do
		if ctxRef.IsInView(p, pos) then return false end
		local root = Utils.rootOf(p.Character)
		if root and (root.Position - pos).Magnitude < Config.NPC_SPAWN_MIN_DIST then return false end
	end
	return not tooCrowdedNearPlayers(pos)
end

local function pickSpawnPosition(settlementId: string?): (Vector3, any)
	local nodes = ctxRef.System("World"):GetNavNodes()
	local tries = 24
	for i = 1, tries do
		local node = Utils.pick(ctxRef.rng, nodes)
		if not node then break end
		if settlementId and node:GetAttribute("Settlement") ~= settlementId then continue end
		local pos = node.Position + Vector3.new(ctxRef.rng:NextNumber(-7, 7), 0.2, ctxRef.rng:NextNumber(-7, 7))
		if canSpawnAt(pos) then
			for _, s in ipairs(Config.SETTLEMENTS) do
				if s.id == node:GetAttribute("Settlement") then return pos, s end
			end
			return pos, Config.SETTLEMENTS[1]
		end
	end
	for i = 1, tries do
		local node = Utils.pick(ctxRef.rng, nodes)
		if not node then break end
		local pos = node.Position + Vector3.new(ctxRef.rng:NextNumber(-5, 5), 0.2, ctxRef.rng:NextNumber(-5, 5))
		if canSpawnAt(pos) then
			for _, s in ipairs(Config.SETTLEMENTS) do
				if s.id == node:GetAttribute("Settlement") then return pos, s end
			end
			return pos, Config.SETTLEMENTS[1]
		end
	end
	return Vector3.zero, nil
end

function NPC.Update(dt: number, ctx)
	ctxRef = ctx
	spawnTimer += dt
	thinkTimer += dt

	if spawnTimer >= 0.35 then
		spawnTimer = 0
		local wanted = targetPopulation()
		if #npcOrder < wanted then
			local pos, settlement = pickSpawnPosition()
			if settlement then
				-- ensure a live PM exists when no player holds office
				local hasPM = false
				for _, id in ipairs(npcOrder) do
					if npcs[id] and npcs[id].IsPM then hasPM = true break end
				end
				if not hasPM and ctx.System("Government").PMUserId == 0 then
					spawnNPC("prime_minister", Config.SETTLEMENTS[1], Vector3.new(0, 1, -150))
				else
					local role = pickWeightedRole(settlement.kind)
					spawnNPC(role, settlement, pos)
				end
			end
		end
	end

	if thinkTimer >= 0.12 then
		NPC:Think(thinkTimer, ctx)
		thinkTimer = 0
	end

	-- animate + speech bubble lifetime
	local now = os.clock()
	local toRemove = {}
	for _, id in ipairs(npcOrder) do
		local n = npcs[id]
		if not n or not n.Humanoid or n.Humanoid.Health <= 0 then continue end
		n.Phase += dt * (if n.State == "walk" or n.State == "flee" or n.State == "chase" then 11 else 2)
		local swing = if n.State == "walk" or n.State == "chase" then 0.55 elseif n.State == "flee" then 1.05 else 0.06
		local s = math.sin(n.Phase) * swing
		if n.Anim then
			n.Anim.armL.Transform = CFrame.Angles(s, 0, 0)
			n.Anim.armR.Transform = CFrame.Angles(-s, 0, 0)
			n.Anim.legL.Transform = CFrame.Angles(-s, 0, 0)
			n.Anim.legR.Transform = CFrame.Angles(s, 0, 0)
		end
		if n.Speech and n.Speech.Visible and now > n.SayUntil then
			n.Speech.Visible = false
		end
		-- cleanup distant / despawn near crowded players
		if n.Root then
			local nearest = math.huge
			for _, p in ipairs(Players:GetPlayers()) do
				local pr = Utils.rootOf(p.Character)
				if pr then nearest = math.min(nearest, (pr.Position - n.Root.Position).Magnitude) end
			end
			if nearest > Config.NPC_DESPAWN_DIST or (nearest < 55 and tooCrowdedNearPlayers(n.Root.Position) and n.State ~= "talk" and not n.IsPM) then
				table.insert(toRemove, id)
			end
		end
	end
	for _, id in ipairs(toRemove) do removeNPC(id) end
end

function NPC:Think(dt: number, ctx)
	ctxRef = ctx
	local now = os.clock()
	local nodes = ctx.System("World"):GetNavNodes()
	local players = Players:GetPlayers()

	for _, id in ipairs(npcOrder) do
		local n = npcs[id]
		if not n or not n.Humanoid or n.Humanoid.Health <= 0 or not n.Root then continue end
		if now < n.StunUntil or n.State == "drive" then
			continue
		end

		-- find nearest player
		local nearPlayer, nearDist = nil, math.huge
		for _, p in ipairs(players) do
			local pr = Utils.rootOf(p.Character)
			if pr then
				local d = (pr.Position - n.Root.Position).Magnitude
				if d < nearDist then nearDist, nearPlayer = d, p end
			end
		end

		local st = nearPlayer and ctx.State(nearPlayer)
		local hostileToPlayer = st and st.Wanted > 0 and (n.Role == "cop" or n.Role == "swat" or n.Role == "military")
		local crimAggro = st and (n.Role == "criminal" or n.Role == "gang") and n.Aggro[nearPlayer.UserId]

		if hostileToPlayer and nearDist < 190 and not n.Bribed then
			n.State = "chase"
			n.Target = Utils.rootOf(nearPlayer.Character).Position
			n.Humanoid.WalkSpeed = n.Role == "swat" and 22 or 19
			if nearDist < 65 then
				if nearDist < 9 and n.Role == "cop" and (st.Wanted <= 2 or n.Duty == "arrest") then
					ctx.System("Wanted"):TryArrest(nearPlayer, n)
				elseif n.Armed and now - n.LastShot > (n.Role == "swat" and 0.55 or 1.1) then
					NPC:ShootAt(n, nearPlayer)
				end
			end
		elseif crimAggro and nearDist < 130 then
			n.State = "fight"
			n.Target = Utils.rootOf(nearPlayer.Character).Position
			n.Humanoid.WalkSpeed = 18
			if nearDist < 55 and n.Armed and now - n.LastShot > 0.95 then
				NPC:ShootAt(n, nearPlayer)
			elseif nearDist < 7 and now - n.LastShot > 0.8 then
				ctx.System("Combat"):DamagePlayer(nearPlayer, 9, n.Name, "Fists")
				n.LastShot = now
			end
		elseif n.State == "flee" and now < n.StateUntil then
			n.Humanoid.WalkSpeed = 23
			-- keep running away
			if (n.Target - n.Root.Position).Magnitude < 8 then
				n.Target = n.Root.Position + Vector3.new(ctxRef.rng:NextNumber(-60, 60), 0, ctxRef.rng:NextNumber(-60, 60))
			end
		elseif n.State == "talk" and n.TalkTarget then
			n.Humanoid.WalkSpeed = 0
		else
			n.Humanoid.WalkSpeed = n.Role == "cop" and 13 or 11
			if now > n.StateUntil or (n.Target - n.Root.Position).Magnitude < 6 then
				if ctxRef.rng:NextNumber() < 0.35 then
					n.State = "idle"
					n.StateUntil = now + ctxRef.rng:NextNumber(2, 7)
				else
					n.State = "walk"
					local localNodes = {}
					for _, node in ipairs(nodes) do
						if node:GetAttribute("Settlement") == n.Settlement then table.insert(localNodes, node) end
					end
					local pool = #localNodes > 0 and localNodes or nodes
					local node = Utils.pick(ctxRef.rng, pool)
					if node then
						n.Target = node.Position
					end
					n.StateUntil = now + 22
				end
			end
		end

		-- move toward target
		if n.State ~= "idle" and n.State ~= "talk" and n.Target then
			local delta = n.Target - n.Root.Position
			delta = Vector3.new(delta.X, 0, delta.Z)
			if delta.Magnitude > 3 then
				n.Humanoid:MoveTo(n.Root.Position + delta.Unit * 8)
			end
		end

		-- ambient chatter to nearby players
		if nearPlayer and nearDist < 13 and now - (n.Says or 0) > 28 and n.State ~= "chase" then
			n.Says = now
			local lines = if n.Role == "cop" or n.Role == "swat" then COP_LINES
				elseif n.Role == "criminal" or n.Role == "gang" then CRIMINAL_LINES
				elseif n.Role == "dealer" then DEALER_LINES else GREETINGS
			say(n, Utils.pick(ctxRef.rng, lines))
		end
	end
end

function NPC:ShootAt(npc: any, player: Player)
	local root = Utils.rootOf(player.Character)
	if not root then return end
	npc.LastShot = os.clock()
	local origin = npc.Root.Position + Vector3.new(0, 1.2, 0)
	local target = root.Position + Vector3.new(0, 0.5, 0)
	local dir = (target - origin).Unit + Vector3.new(ctxRef.rng:NextNumber(-0.11, 0.11), ctxRef.rng:NextNumber(-0.06, 0.06), ctxRef.rng:NextNumber(-0.11, 0.11))
	dir = dir.Unit
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { npc.Model }
	local result = game:GetService("Workspace"):Raycast(origin, dir * 90, params)
	if result and result.Instance then
		local hitModel = result.Instance:FindFirstAncestorOfClass("Model")
		if hitModel == player.Character then
			local dmg = if npc.Weapon == "Rifle" then 11 elseif npc.Weapon == "SMG" then 6 else 8
			ctxRef.System("Combat"):DamagePlayer(player, dmg, npc.Name, npc.Weapon or "Pistol")
		end
		ctxRef.System("Effects"):SpawnTracer(origin, result.Position, C.NeonRed)
	end
end

-- ======================= REACTIONS =======================
function NPC:Panic(origin: Vector3, radius: number, player: Player?)
	local now = os.clock()
	for _, id in ipairs(npcOrder) do
		local n = npcs[id]
		if not n or not n.Root or n.Humanoid.Health <= 0 then continue end
		local d = (n.Root.Position - origin).Magnitude
		if d < radius then
			if n.Role == "cop" or n.Role == "swat" or n.Role == "military" then
				if player then
					n.Duty = "arrest"
					n.Target = Utils.rootOf(player.Character) and Utils.rootOf(player.Character).Position or origin
				end
			elseif n.Role == "criminal" or n.Role == "gang" then
				n.Aggro[player and player.UserId or -1] = true
				n.State = "fight"
				n.StateUntil = now + 12
			else
				n.State = "flee"
				n.StateUntil = now + ctxRef.rng:NextNumber(7, 13)
				local away = (n.Root.Position - origin).Unit
				n.Target = n.Root.Position + away * ctxRef.rng:NextNumber(45, 85)
				if ctxRef.rng:NextNumber() < 0.25 then say(n, Utils.pick(rngOrFallback(ctxRef), { "AHH!", "RUN!", "CALL THE COPS!", "MY AVOCADOS!" })) end
			end
		end
	end
end
NPC.Panic = NPC.Panic

function rngOrFallback(ctx)
	return ctx.rng or Random.new()
end

function NPC:Provoke(player: Player, origin: Vector3, heat: number)
	NPC:Panic(origin, 110, player)
	-- some civilians fight back
	for _, id in ipairs(npcOrder) do
		local n = npcs[id]
		if n and n.Root and (n.Root.Position - origin).Magnitude < 75 then
			if (n.Role == "civilian" or n.Role == "worker") and ctxRef.rng:NextNumber() < 0.12 then
				n.Aggro[player.UserId] = true
				n.Armed = true
				n.Weapon = "Pistol"
				n.State = "fight"
				n.StateUntil = os.clock() + 14
				say(n, "You're not taking my stuff!")
			end
		end
	end
	if player then ctxRef.AddHeat(player, heat, "assault") end
end
NPC.Provoke = NPC.Provoke

-- Shove / throw police off your back
function NPC:Shove(player: Player, npcId: string)
	local n = npcs[npcId]
	if not n or not n.Root then return { ok = false, err = "They got away" } end
	n.StunUntil = os.clock() + 6
	n.Humanoid.WalkSpeed = 0
	n.Humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	n.Root.AssemblyLinearVelocity = (n.Root.Position - Utils.rootOf(player.Character).Position).Unit * 55 + Vector3.new(0, 22, 0)
	n.Aggro = {}
	n.Bribed = true
	n.Duty = nil
	n.State = "idle"
	say(n, "Whoa! Easy!! I'm off your back!")
	local st = ctxRef.State(player)
	if st and st.Wanted > 0 then
		ctxRef.System("Wanted"):AddHeat(player, -1, "shove")
	end
	return { ok = true, data = { text = "Officer thrown off your tail!" } }
end

function NPC:OnNPCKilled(npc: any, killer: Player?)
	removeNPC(npc.Id)
end
NPC.OnNPCKilled = NPC.OnNPCKilled

-- ======================= DIALOGUE =======================
local function replyOptions(role: string)
	local common = { "What's happening in town?", "Any work going?", "Got anything to sell?" }
	if role == "cop" or role == "swat" then
		return { "I want to join the police", "Any wanted criminals?", "Can I bribe you?", "What's the laws?" }
	elseif role == "criminal" or role == "gang" then
		return { "Got a job for me?", "Sell me a gun", "Want to start a fight?", "Got avocado?" }
	elseif role == "dealer" or role == "shopkeeper" then
		return { "Show me your goods", "How's business?", "Any cheap avocado?", "Can I buy this shop?" }
	elseif role == "prime_minister" then
		return { "Why are the taxes so high?", "Put a hit on someone", "I want to vote", "How do I run this city?" }
	elseif role == "paramedic" then
		return { "I need healing", "How do I join?", "Any hospitals nearby?" }
	elseif role == "taxi" then
		return { "Take me somewhere", "How's the fare?", "Seen any crashes?" }
	else
		return common
	end
end

local function buildReply(npc: any, text: string, player: Player, st: any): string
	local t = text:lower()
	if t:find("hello") or t:find("hi ") or t == "hi" or t:find("hey") then
		return "Hey there, " .. (st and st.Name or "friend") .. ". " .. Utils.pick(ctxRef.rng, GREETINGS)
	elseif t:find("name") then
		return "I'm " .. npc.Name .. ". " .. (if npc.Role == "cop" then "Neon Vice PD." elseif npc.Role == "criminal" then "Let's just say I'm not on the police payroll." else "Just another face in this neon jungle.")
	elseif t:find("work") or t:find("job") or t:find("hire") then
		if npc.Role == "cop" or npc.Role == "swat" then
			return "Head to Police HQ and apply, or open your phone → Jobs. We pay $28 a shift, SWAT pays $42."
		elseif npc.Role == "criminal" or npc.Role == "gang" then
			return "Heh. Shoot someone, rob a store, or smuggle avocado. Your phone's got missions. Just don't get caught."
		else
			return "Phone app has jobs: taxi, bus, mechanic, shops, government. Or buy a business and be your own boss."
		end
	elseif t:find("gun") or t:find("weapon") or t:find("arm") or t:find("ammo") then
		return "Iron & Neon Armory in the capital sells everything from bats to RPGs. Dealers on the street move cheaper iron."
	elseif t:find("avocado") or t:find("smuggl") or t:find("contraband") then
		return "Buy avocado dirt-cheap in Little Farm or the Docks, then drive it into the capital. Customs will search you — $95 profit if you make it."
	elseif t:find("bribe") or t:find("pay you") then
		if (npc.Role == "cop" or npc.Role == "swat") and st then
			if st.Money >= 400 then
				ctxRef.Charge(player, 400, "bribe")
				ctxRef.System("Wanted"):ClearForBribe(player)
				npc.Bribed = true
				return "Fine. $400 and I suddenly didn't see a thing. Move along."
			else
				return "Four hundred. Cash. Come back when you're serious."
			end
		end
		return "I'm not that kind of " .. npc.Role .. ". Try someone with a badge."
	elseif t:find("vote") or t:find("prime") or t:find("minister") or t:find("election") then
		return "Parliament's got the ballot box. Open your phone → Vote. The PM sets taxes... and can place hits. Yeah, really."
	elseif t:find("tax") then
		return "Tax is " .. tostring(ctxRef.System("Government").TaxRate) .. "% right now. The PM controls it. Every paycheck and purchase gets skimmed."
	elseif t:find("jail") or t:find("bail") then
		return "Cops haul you to the Correctional Facility. Pay your bail at the desk or call a lawyer from your phone. Or break out, if you're stupid."
	elseif t:find("heal") or t:find("hospital") or t:find("medic") then
		return "St. Lumina Hospital will patch you up — for a fee. Paramedics carry medkits. Or grab a burger from a diner."
	elseif t:find("shop") or t:find("buy") or t:find("business") or t:find("sell") then
		return "You can buy shops, diners, warehouses, garages and clubs from your phone → Business. Set your own prices and watch the cash roll in."
	elseif t:find("hit") or t:find("assassin") or t:find("kill") then
		if npc.Role == "prime_minister" then
			return "A hit? Careful. I control the treasury... and I can put one right back on you."
		end
		return "The PM can place bounties on players from Parliament. Check your phone → Contracts to see who's marked."
	elseif t:find("car") or t:find("taxi") or t:find("drive") then
		return "Phone → Cars to buy or call a taxi. Buses are free if you can catch one. Watch out — crashes explode."
	elseif t:find("news") or t:find("happen") or t:find("town") then
		return Utils.pick(ctxRef.rng, {
			"Neon Vice City just installed a new neon skyline. Beautiful, right?",
			"Rumor says a money printer blew up in an alley last night.",
			"Customs seized forty crates of avocado at the checkpoint. Forty!",
			"SWAT's been patrolling the capital all night. Something's going down.",
		})
	elseif t:find("screw") or t:find("threat") or t:find("shut up") or t:find("fight") then
		if npc.Role == "cop" then
			return "Threatening an officer? That's a one-way ticket to a cell. Back off."
		elseif npc.Role == "criminal" or npc.Role == "gang" then
			npc.Aggro[player.UserId] = true
			npc.State = "fight"
			say(npc, "You want a piece of me?!")
			return "Oh, you want to do this? Let's dance."
		end
		say(npc, "HELP! They're threatening me!")
		ctxRef.AddHeat(player, 1, "threat")
		return "Whoa! Relax! I'm calling the cops!"
	else
		return Utils.pick(ctxRef.rng, {
			"Huh? Keep your voice down, this is a nice neighborhood.",
			"Yeah, yeah. The city's crazy tonight. Stay sharp.",
			"I don't make the rules, I just live here. Try your phone for info.",
			"You can ask me about jobs, guns, avocado, the PM, or just say hi.",
		})
	end
end

function NPC:StartDialogue(player: Player, npcId: string)
	local n = npcs[npcId]
	if not n then return end
	n.TalkTarget = player
	n.State = "talk"
	n.StateUntil = os.clock() + 6
	local lines = if n.Role == "cop" or n.Role == "swat" then COP_LINES
		elseif n.Role == "criminal" or n.Role == "gang" then CRIMINAL_LINES
		elseif n.Role == "dealer" then DEALER_LINES else GREETINGS
	local line = Utils.pick(ctxRef.rng, lines)
	say(n, line)
	ctxRef.Track(player, "talk", 1)
	ctxRef.Emit(player, "dialogue", {
		id = n.Id, name = n.Name, role = n.Role, line = line,
		replies = replyOptions(n.Role),
	})
end

function NPC:ReplyToPlayer(player: Player, npcId: string, text: string)
	local n = npcs[npcId]
	if not n then return end
	if type(text) ~= "string" or #text > 220 then return end
	local st = ctxRef.State(player)
	local response = buildReply(n, text, player, st)
	n.TalkTarget = player
	n.StateUntil = os.clock() + 9
	say(n, response)
	ctxRef.Emit(player, "dialogue", {
		id = n.Id, name = n.Name, role = n.Role, line = response,
		replies = replyOptions(n.Role),
	})
end

function NPC:SendMessage(player: Player, text: string)
	-- local chat with nearest NPC if no dialogue open
	local root = Utils.rootOf(player.Character)
	if not root then return { ok = false } end
	local best, bd = nil, 15
	for _, id in ipairs(npcOrder) do
		local n = npcs[id]
		if n and n.Root then
			local d = (n.Root.Position - root.Position).Magnitude
			if d < bd then best, bd = n, d end
		end
	end
	if best then
		NPC:ReplyToPlayer(player, best.Id, text)
		return { ok = true, data = { name = best.Name } }
	end
	return { ok = false, err = "Nobody nearby to talk to" }
end

function NPC:PoliceScanner(player: Player)
	local st = ctxRef.State(player)
	if not st then return { ok = false } end
	if not st.Radio and st.Job ~= "Police" and st.Job ~= "SWAT" then
		return { ok = false, err = "Buy a Radio ($350) to use the police scanner." }
	end
	local active = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local s = ctxRef.State(p)
		if s and s.Wanted > 0 then
			local root = Utils.rootOf(p.Character)
			local loc = root and ctxRef.System("World"):GetSettlementAt(root.Position).name or "unknown"
			table.insert(active, p.Name .. " — " .. s.Wanted .. " stars — " .. loc)
		end
	end
	local bounties = ctxRef.System("Government"):GetBounties()
	for _, b in ipairs(bounties) do
		table.insert(active, "CONTRACT: " .. b.targetName .. " — $" .. tostring(b.amount))
	end
	return { ok = true, data = { calls = active } }
end

function NPC.Init(ctx)
	ctxRef = ctx
	NPC.SpawnFolder = ctx.System("World"):GetFolder("NPCs")
end

function NPC:OnPlayerAdded(player: Player)
	-- NPC count adapts automatically in Update
end

return NPC
