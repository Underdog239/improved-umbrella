--!strict
-- NEON VICE : Server-side visual effects (tracers, explosions, fire, drops)
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Utils = require(ReplicatedStorage.Shared.Utils)

local Effects = {}
local C = Config.COLORS
local ctxRef: any = nil
local dropCounter = 0

function Effects.Init(ctx)
	ctxRef = ctx
end

function Effects:SpawnTracer(origin: Vector3, dest: Vector3, color: Color3?)
	local dist = (dest - origin).Magnitude
	if dist < 0.5 then return end
	local beam = Instance.new("Part")
	beam.Name = "Tracer"
	beam.Anchored = true
	beam.CanCollide = false
	beam.Material = Enum.Material.Neon
	beam.Color = color or C.NeonYellow
	beam.Size = Vector3.new(0.16, 0.16, dist)
	beam.CFrame = CFrame.lookAt(origin, dest) * CFrame.new(0, 0, -dist / 2)
	beam.Parent = Workspace
	Debris:AddItem(beam, 0.09)
end

function Effects.Spark(pos: Vector3, color: Color3?, count: number?)
	for i = 1, (count or 7) do
		local p = Instance.new("Part")
		p.Name = "Spark"
		p.Size = Vector3.new(0.25, 0.25, 0.25)
		p.Anchored = true
		p.CanCollide = false
		p.Material = Enum.Material.Neon
		p.Color = color or C.NeonOrange
		p.CFrame = CFrame.new(pos)
		p.Parent = Workspace
		local dir = Vector3.new(math.random(-20, 20) / 10, math.random(5, 26) / 10, math.random(-20, 20) / 10)
		TweenService:Create(p, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(pos + dir * 6), Transparency = 1,
		}):Play()
		Debris:AddItem(p, 0.5)
	end
end

function Effects.Fire(pos: Vector3, duration: number?, radius: number?)
	local dur = duration or 5
	local holder = Instance.new("Part")
	holder.Name = "FireRoot"
	holder.Size = Vector3.new(2.5, 1, 2.5)
	holder.CFrame = CFrame.new(pos)
	holder.Anchored = true
	holder.CanCollide = false
	holder.Transparency = 1
	holder.Parent = Workspace
	local fire = Instance.new("Fire")
	fire.Color = Color3.fromRGB(255, 140, 30)
	fire.SecondaryColor = Color3.fromRGB(255, 40, 10)
	fire.Heat = 10
	fire.Size = radius or 7
	fire.Parent = holder
	local smoke = Instance.new("Smoke")
	smoke.Color = Color3.fromRGB(40, 36, 40)
	smoke.Opacity = 0.5
	smoke.RiseSpeed = 8
	smoke.Size = (radius or 7) * 0.9
	smoke.Parent = holder
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 120, 30)
	light.Brightness = 3
	light.Range = 45
	light.Parent = holder
	Debris:AddItem(holder, dur)
	return holder
end

function Effects.Explosion(pos: Vector3, radius: number?, damage: number?, color: Color3?, sourcePlayer: Player?)
	local rad = radius or 20
	local dmg = damage or 70
	local flash = Instance.new("Part")
	flash.Name = "BlastFlash"
	flash.Shape = Enum.PartType.Ball
	flash.Size = Vector3.new(2, 2, 2)
	flash.CFrame = CFrame.new(pos)
	flash.Anchored = true
	flash.CanCollide = false
	flash.Material = Enum.Material.Neon
	flash.Color = color or C.NeonOrange
	flash.Parent = Workspace
	TweenService:Create(flash, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(rad * 1.5, rad * 1.5, rad * 1.5), Transparency = 1,
	}):Play()
	Debris:AddItem(flash, 0.4)
	Effects.Spark(pos, color or C.NeonOrange, 16)
	Effects.Fire(pos + Vector3.new(0, 1, 0), 6, math.max(5, rad * 0.45))
	ctxRef.Broadcast("shake", { pos = pos, power = math.clamp(rad / 12, 0.4, 2.5) })
	-- damage players & NPCs in radius
	for _, p in ipairs(game:GetService("Players"):GetPlayers()) do
		local root = Utils.rootOf(p.Character)
		if root then
			local d = (root.Position - pos).Magnitude
			if d < rad then
				local scaled = dmg * (1 - d / rad)
				ctxRef.System("Combat"):DamagePlayer(p, scaled, sourcePlayer and ("Explosion by " .. sourcePlayer.Name) or "Explosion", "Explosion", sourcePlayer)
			end
		end
	end
	for _, npc in pairs(ctxRef.System("NPC").GetAll()) do
		if npc.Root and npc.Humanoid and npc.Humanoid.Health > 0 then
			local d = (npc.Root.Position - pos).Magnitude
			if d < rad then
				npc.LastAttacker = sourcePlayer
				npc.Humanoid:TakeDamage(dmg * (1 - d / rad))
			end
		end
	end
	-- shake nearby vehicles
	for _, v in ipairs(ctxRef.System("Vehicle").GetVehicles()) do
		if v.Root then
			local d = (v.Root.Position - pos).Magnitude
			if d < rad * 1.5 then
				v.Root.AssemblyLinearVelocity += (v.Root.Position - pos).Unit * (60 * (1 - d / (rad * 1.5)))
				v.Health = (v.Health or 100) - dmg * 0.5
			end
		end
	end
	ctxRef.System("NPC").Panic(pos, rad * 4, sourcePlayer)
end

function Effects.DropMoney(pos: Vector3, amount: number, label: string?)
	if amount < 5 then return end
	dropCounter += 1
	local id = "drop_" .. dropCounter
	local folder = ctxRef.System("World"):GetFolder("Drops")
	local p = Instance.new("Part")
	p.Name = id
	p.Size = Vector3.new(1.8, 0.6, 1.1)
	p.CFrame = CFrame.new(pos + Vector3.new(0, 1.2, 0)) * CFrame.Angles(0, math.random() * 6, 0)
	p.Color = C.NeonGreen
	p.Material = Enum.Material.Neon
	p.Anchored = true
	p.CanCollide = false
	p:SetAttribute("DropAmount", math.floor(amount))
	p:SetAttribute("DropId", id)
	p.Parent = folder
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = "Collect " .. Utils.formatMoney(amount)
	pr.ObjectText = label or "CASH"
	pr.KeyCode = Enum.KeyCode.F
	pr.HoldDuration = 0
	pr.MaxActivationDistance = 9
	pr.Parent = p
	pr.Triggered:Connect(function(player: Player)
		if p.Parent == nil then return end
		local amt = p:GetAttribute("DropAmount") or 0
		p:Destroy()
		ctxRef.GiveMoney(player, amt, "drop")
		ctxRef.Notify(player, "Picked up " .. Utils.formatMoney(amt), "money")
	end)
	game:GetService("Debris"):AddItem(p, 90)
	return id
end

return Effects
