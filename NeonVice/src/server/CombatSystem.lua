--!strict
-- NEON VICE : Weapons, combat, fire, explosives, death & respawn
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local Config = require(ReplicatedStorage.Shared.Config)
local Utils = require(ReplicatedStorage.Shared.Utils)

local Combat = {}
local C = Config.COLORS
local ctxRef: any = nil
local cooldowns: { [number]: number } = {}
local bombCounter = 0

local function makeTool(name: string): Tool
	local cfg = Config.WEAPONS[name] or Config.WEAPONS.Fists
	local tool = Instance.new("Tool")
	tool.Name = name
	tool.RequiresHandle = false
	tool.CanBeDropped = false
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = if cfg.kind == "melee" then Vector3.new(0.5, 2.4, 0.5)
		elseif name == "RPG" then Vector3.new(0.7, 0.7, 3.4)
		else Vector3.new(0.5, 0.7, if name == "Sniper" then 3.4 elseif name == "SMG" then 1.7 else 2.2)
	handle.Color = if cfg.kind == "melee" then Color3.fromRGB(90, 62, 44) else Color3.fromRGB(36, 40, 52)
	handle.Material = Enum.Material.Metal
	handle.CanCollide = false
	handle.Parent = tool
	local glow = Instance.new("Part")
	glow.Name = "NeonAccent"
	glow.Size = Vector3.new(0.12, 0.12, handle.Size.Z * 0.7)
	glow.CFrame = CFrame.new(0, handle.Size.Y / 2 + 0.05, 0)
	glow.Color = if cfg.kind == "fire" then C.NeonOrange elseif cfg.kind == "explosive" then C.NeonRed else C.NeonCyan
	glow.Material = Enum.Material.Neon
	glow.CanCollide = false
	glow.Parent = handle
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = handle; weld.Part1 = glow; weld.Parent = glow
	return tool
end

function Combat:SyncTools(player: Player)
	local st = ctxRef.State(player)
	if not st then return end
	local backpack = player:WaitForChild("Backpack")
	for _, child in ipairs(backpack:GetChildren()) do
		if child:IsA("Tool") and Config.WEAPONS[child.Name] and not st.Weapons[child.Name] then
			child:Destroy()
		end
	end
	for weapon, info in pairs(st.Weapons) do
		if Config.WEAPONS[weapon] and not backpack:FindFirstChild(weapon) then
			makeTool(weapon).Parent = backpack
		end
	end
end

function Combat:Equip(player: Player, name: string)
	local st = ctxRef.State(player)
	if not st or not st.Weapons[name] then return { ok = false, err = "You don't own that weapon." } end
	st.Equipped = name
	Combat:SyncTools(player)
	return { ok = true, data = { weapon = name, ammo = st.Weapons[name].ammo } }
end

function Combat:Reload(player: Player)
	local st = ctxRef.State(player)
	if not st then return { ok = false } end
	local wname = st.Equipped
	local cfg = Config.WEAPONS[wname]
	if not cfg or cfg.ammo <= 0 then return { ok = false, err = "This weapon doesn't use ammo." } end
	local inv = st.Inventory
	if (inv.Ammo or 0) <= 0 then return { ok = false, err = "No ammo left. Buy ammo at a gun dealer." } end
	local need = cfg.ammo - (st.Weapons[wname].ammo or 0)
	if need <= 0 then return { ok = true, data = { text = "Already loaded" } } end
	local take = math.min(need, inv.Ammo)
	inv.Ammo -= take
	st.Weapons[wname].ammo = (st.Weapons[wname].ammo or 0) + take
	return { ok = true, data = { text = "Reloaded " .. wname } }
end

function Combat:GetHealth(player: Player): number
	local hum = Utils.humanoidOf(player.Character)
	return hum and hum.Health or 100
end

function Combat:Heal(player: Player, amount: number?)
	local hum = Utils.humanoidOf(player.Character)
	if hum then hum.Health = math.min(hum.MaxHealth, hum.Health + (amount or 40)) end
	ctxRef.Emit(player, "health", { health = hum and hum.Health or 100, max = hum and hum.MaxHealth or 100 })
	return { ok = true }
end

function Combat:DamagePlayer(player: Player, amount: number, attackerName: string?, weapon: string?, attackerPlayer: Player?)
	if amount <= 0 then return end
	local hum = Utils.humanoidOf(player.Character)
	if not hum or hum.Health <= 0 then return end
	local st = ctxRef.State(player)
	local reduced = amount
	if st and st.Armor > 0 then
		reduced = amount * 0.65
		st.Armor = math.max(0, st.Armor - amount * 0.15)
	end
	hum:TakeDamage(reduced)
	ctxRef.Emit(player, "health", { health = hum.Health, max = hum.MaxHealth })
	if attackerPlayer and attackerPlayer ~= player then
		ctxRef.AddHeat(attackerPlayer, 1, "assault")
	end
	if hum.Health <= 0 then
		Combat:OnPlayerDeath(player, attackerPlayer, attackerName or weapon or "Unknown")
	end
end

function Combat:OnPlayerDeath(player: Player, killer: Player?, cause: string)
	local st = ctxRef.State(player)
	if not st then return end
	st.Deaths += 1
	local root = Utils.rootOf(player.Character)
	if root then
		local dropped = math.clamp(math.floor(st.Money * 0.12), 60, 2500)
		st.Money -= dropped
		ctxRef.System("Effects").DropMoney(root.Position, dropped, player.Name .. "'s cash")
	end
	if killer and killer ~= player then
		local kst = ctxRef.State(killer)
		if kst then kst.Kills += 1 end
		ctxRef.GiveMoney(killer, 350, "kill")
		ctxRef.AddHeat(killer, Config.WANTED.HEAT_PER_KILL, "murder")
		ctxRef.System("Government"):CheckBounty(killer, player)
		ctxRef.Notify(killer, "Eliminated " .. player.Name .. " (+$350)", "money")
	end
	ctxRef.Notify(player, "You were downed by " .. cause .. ". Ambulance to St. Lumina...", "danger")
	-- hospital respawn
	task.delay(3.2, function()
		if not player.Parent then return end
		local charge = math.min(150, math.floor(st.Money))
		if charge > 0 then ctxRef.Charge(player, charge, "medical") end
		player:LoadCharacter()
		task.wait(0.5)
		local newRoot = Utils.rootOf(player.Character)
		if newRoot then
			newRoot.CFrame = CFrame.new(330, 4, -140)
		end
		ctxRef.System("Combat"):Heal(player, 100)
	end)
end

function Combat:OnNPCDied(npc: any, killer: Player?)
	if npc.IsPM then
		ctxRef.System("Government"):OnPMKilled(killer)
	end
	ctxRef.System("NPC").OnNPCKilled(npc, killer)
	if npc.Root then
		local base = if npc.Role == "cop" or npc.Role == "swat" then 220
			elseif npc.Role == "criminal" or npc.Role == "gang" then 260
			elseif npc.Role == "prime_minister" then 5000
			elseif npc.Role == "dealer" then 400 else 75
		ctxRef.System("Effects").DropMoney(npc.Root.Position, base + ctxRef.rng:NextInteger(0, 90), npc.Name .. "'s wallet")
		if ctxRef.rng:NextNumber() < 0.18 then
			-- dropped contraband note
			ctxRef.System("Effects").Spark(npc.Root.Position, C.NeonGreen, 8)
		end
	end
	if killer then
		local st = ctxRef.State(killer)
		if st then st.Kills += 1 end
		ctxRef.GiveMoney(killer, 120 + (if npc.Role == "cop" then 180 else 0), "kill")
		ctxRef.AddHeat(killer, if npc.Role == "cop" or npc.Role == "swat" or npc.Role == "military" or npc.IsPM then 3 else Config.WANTED.HEAT_PER_KILL, "murder")
		if npc.Role == "criminal" or npc.Role == "gang" then ctxRef.Track(killer, "criminal_kill", 1) end
		ctxRef.System("Government"):CheckBounty(killer, { Name = npc.Name, UserId = nil })
	end
end

function Combat:HandleFire(player: Player, weaponName: string, origin: Vector3, direction: Vector3, targetPos: Vector3?)
	local st = ctxRef.State(player)
	if not st then return end
	local cfg = Config.WEAPONS[weaponName]
	if not cfg or not st.Weapons[weaponName] then return end
	local now = os.clock()
	if (cooldowns[player.UserId] or 0) > now then return end
	if cfg.ammo > 0 then
		local w = st.Weapons[weaponName]
		if (w.ammo or 0) <= 0 then
			ctxRef.Notify(player, "Out of ammo! Press R to reload.", "warn")
			return
		end
		w.ammo -= 1
	end
	cooldowns[player.UserId] = now + cfg.rate
	st.Equipped = weaponName

	local char = player.Character
	local root = Utils.rootOf(char)
	local head = char and char:FindFirstChild("Head")
	if not root then return end
	local muzzle = (head and head.Position or root.Position) + Vector3.new(0, 0.4, 0)
	if typeof(direction) ~= "Vector3" or direction.Magnitude < 0.1 then
		direction = root.CFrame.LookVector
	end
	direction = direction.Unit
	-- server sanity check: direction should be roughly where character faces
	local look = root.CFrame.LookVector
	if direction:Dot(look) < -0.3 then direction = look end
	-- keep fire mostly horizontal
	direction = Vector3.new(direction.X, math.clamp(direction.Y, -0.6, 0.6), direction.Z).Unit

	if cfg.kind == "fire" then
		Combat:ThrowMolotov(player, muzzle, direction)
	elseif cfg.kind == "explosive" and weaponName == "C4" then
		Combat:PlaceC4(player)
		return
	elseif cfg.kind == "explosive" then
		Combat:FireRPG(player, muzzle, direction, cfg)
		return
	end

	local pellets = cfg.pellets or 1
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local anyHit = false
	for i = 1, pellets do
		local spread = if pellets > 1 then Vector3.new(ctxRef.rng:NextNumber(-0.09, 0.09), ctxRef.rng:NextNumber(-0.05, 0.05), ctxRef.rng:NextNumber(-0.09, 0.09)) else Vector3.zero
		local dir = (direction + spread).Unit
		local result = Workspace:Raycast(muzzle, dir * cfg.range, params)
		local dest = result and result.Position or (muzzle + dir * cfg.range)
		ctxRef.System("Effects"):SpawnTracer(muzzle, dest, cfg.stun and C.NeonCyan or C.NeonYellow)
		if result and result.Instance then
			anyHit = true
			Combat:ResolveHit(player, result.Instance, dest, cfg, weaponName)
		end
	end
	if cfg.heat > 0 then ctxRef.AddHeat(player, cfg.heat, "firing") end
	if anyHit or cfg.heat >= 2 then
		ctxRef.System("NPC").Provoke(player, muzzle, 0)
	end
	ctxRef.Emit(player, "ammo", { weapon = weaponName, ammo = st.Weapons[weaponName].ammo })
end

function Combat:ResolveHit(shooter: Player, hitPart: BasePart, pos: Vector3, cfg: any, weaponName: string)
	local hitModel = hitPart:FindFirstAncestorOfClass("Model")
	if not hitModel then
		ctxRef.System("Effects").Spark(pos, C.NeonYellow, 4)
		return
	end
	-- NPC hit
	for _, npc in pairs(ctxRef.System("NPC").GetAll()) do
		if npc.Model == hitModel and npc.Humanoid and npc.Humanoid.Health > 0 then
			if cfg.kind == "melee" and (npc.Role == "cop" or npc.Role == "swat") then
				ctxRef.System("NPC"):Shove(shooter, npc.Id)
				ctxRef.Notify(shooter, "You shoved the officer off your back!", "info")
				return
			end
			npc.LastAttacker = shooter
			npc.Aggro[shooter.UserId] = true
			if npc.State ~= "drive" then
				npc.State = "fight"
				npc.StateUntil = os.clock() + 14
			end
			ctxRef.System("Effects").Spark(pos, C.NeonRed, 5)
			ctxRef.System("NPC").Say(npc, "OW! You're gonna pay for that!")
			npc.Humanoid:TakeDamage(cfg.damage)
			return
		end
	end
	-- PvP hit
	local victim = game:GetService("Players"):GetPlayerFromCharacter(hitModel)
	if victim and victim ~= shooter then
		if cfg.stun then
			local hum = Utils.humanoidOf(victim.Character)
			if hum then hum:ChangeState(Enum.HumanoidStateType.Physics) task.delay(2, function() if hum.Parent then hum:ChangeState(Enum.HumanoidStateType.GettingUp) end end) end
		end
		Combat:DamagePlayer(victim, cfg.damage, shooter.Name, weaponName, shooter)
		ctxRef.System("Effects").Spark(pos, C.NeonPink, 5)
		ctxRef.Notify(victim, "Shot by " .. shooter.Name .. " (" .. weaponName .. ")", "danger")
		return
	end
	-- vehicle hit: can blow up cars
	local vId = hitPart:GetAttribute("VehicleId")
	if vId then
		local v = ctxRef.System("Vehicle").Get(vId)
		if v then
			v.Health = v.Health - cfg.damage
			ctxRef.System("Effects").Spark(pos, C.NeonOrange, 6)
			if v.Health <= 0 then
				ctxRef.System("Effects").Explosion(v.Root.Position, 30, 110, C.NeonOrange, shooter)
				ctxRef.System("Vehicle").Remove(v.Id)
				ctxRef.AddHeat(shooter, Config.WANTED.HEAT_PER_EXPLOSION, "blow up car")
			end
		end
	end
end

function Combat:ThrowMolotov(player: Player, origin: Vector3, dir: Vector3)
	local p = Instance.new("Part")
	p.Name = "Molotov"
	p.Size = Vector3.new(1, 1.6, 1)
	p.CFrame = CFrame.new(origin)
	p.Color = C.NeonOrange
	p.Material = Enum.Material.Neon
	p.CanCollide = true
	p.Parent = ctxRef.System("World"):GetFolder("Drops")
	local bv = Instance.new("BodyVelocity")
	bv.Velocity = dir * 68 + Vector3.new(0, 24, 0)
	bv.MaxForce = Vector3.new(3000, 3000, 3000)
	bv.Parent = p
	local landed = false
	local function ignite()
		if landed then return end
		landed = true
		local pos = p.Position
		p:Destroy()
		ctxRef.System("Effects").Explosion(pos, 14, 35, C.NeonOrange, player)
		ctxRef.System("Effects").Fire(pos, 12, 9)
		ctxRef.System("NPC").Panic(pos, 85, player)
		ctxRef.AddHeat(player, 2, "arson")
	end
	p.Touched:Connect(function(hit)
		if hit.Parent ~= p and hit.Name ~= "HumanoidRootPart" then ignite() end
	end)
	task.delay(2.4, ignite)
end

function Combat:FireRPG(player: Player, origin: Vector3, dir: Vector3, cfg: any)
	local rocket = Instance.new("Part")
	rocket.Name = "Rocket"
	rocket.Size = Vector3.new(0.7, 0.7, 2.5)
	rocket.CFrame = CFrame.lookAt(origin, origin + dir * 10)
	rocket.Color = C.NeonRed
	rocket.Material = Enum.Material.Neon
	rocket.CanCollide = false
	rocket.Parent = ctxRef.System("World"):GetFolder("Drops")
	local bv = Instance.new("BodyVelocity")
	bv.Velocity = dir * 150
	bv.MaxForce = Vector3.new(5000, 5000, 5000)
	bv.Parent = rocket
	task.spawn(function()
		for i = 1, 70 do
			task.wait(0.02)
			if rocket.Parent == nil then return end
			ctxRef.System("Effects"):SpawnTracer(rocket.Position, rocket.Position - dir * 6, C.NeonOrange)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { rocket, player.Character }
			local res = Workspace:Raycast(rocket.Position, dir * 5, params)
			if res then
				local pos = res.Position
				rocket:Destroy()
				ctxRef.System("Effects").Explosion(pos, 32, 125, C.NeonRed, player)
				ctxRef.AddHeat(player, Config.WANTED.HEAT_PER_EXPLOSION, "rpg")
				return
			end
		end
		if rocket.Parent then
			local pos = rocket.Position
			rocket:Destroy()
			ctxRef.System("Effects").Explosion(pos, 32, 125, C.NeonRed, player)
		end
	end)
end

function Combat:PlaceC4(player: Player)
	bombCounter += 1
	local root = Utils.rootOf(player.Character)
	if not root then return end
	local bomb = Instance.new("Part")
	bomb.Name = "C4_" .. bombCounter
	bomb.Size = Vector3.new(2, 0.6, 1.6)
	bomb.CFrame = root.CFrame * CFrame.new(0, -2.5, -2)
	bomb.Color = C.NeonRed
	bomb.Material = Enum.Material.Neon
	bomb.Anchored = true
	bomb.CanCollide = false
	bomb:SetAttribute("BombOwner", player.UserId)
	bomb.Parent = ctxRef.System("World"):GetFolder("Drops")
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = "Detonate C4"
	pr.ObjectText = "EXPLOSIVE"
	pr.KeyCode = Enum.KeyCode.G
	pr.HoldDuration = 0.3
	pr.MaxActivationDistance = 12
	pr.Parent = bomb
	pr.Triggered:Connect(function(p: Player)
		if bomb.Parent == nil then return end
		local pos = bomb.Position
		bomb:Destroy()
		ctxRef.System("Effects").Explosion(pos, 42, 180, C.NeonOrange, p)
		ctxRef.AddHeat(p, Config.WANTED.HEAT_PER_EXPLOSION, "bombing")
	end)
	-- can also attach to a nearby vehicle to create a bomb car
	for _, id in ipairs(ctxRef.System("Vehicle").GetVehicles()) do
		local v = ctxRef.System("Vehicle").Get(id)
		if v and v.Root and (v.Root.Position - bomb.Position).Magnitude < 10 then
			v.Bomb = true
			ctxRef.Notify(player, "C4 armed on " .. v.Name .. " — any crash will detonate!", "danger")
			break
		end
	end
	Debris:AddItem(bomb, 45)
	ctxRef.Notify(player, "C4 placed. Press G to detonate, or crash a bomb car.", "warn")
end

function Combat:ClaimDrop(player: Player, id: string)
	-- drops are handled by ProximityPrompt in EffectsService; this is a fallback
	return { ok = false, err = "Walk up and press F" }
end

function Combat.Init(ctx)
	ctxRef = ctx
	for _, player in ipairs(Players:GetPlayers()) do
		Combat:SyncTools(player)
	end
end

function Combat.Update(dt: number, ctx)
	ctxRef = ctx
	-- passive armor decay / health sync
	for player, st in pairs(ctx.PlayerStates) do
		if st.Armor and st.Armor > 0 and ctx.rng:NextNumber() < dt * 0.02 then
			st.Armor = math.max(0, st.Armor - 1)
		end
	end
end

return Combat
