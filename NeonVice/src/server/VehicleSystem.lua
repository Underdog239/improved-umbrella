--!strict
-- NEON VICE : Vehicles, traffic, public transit, emergency dispatch, explosive crashes
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(ReplicatedStorage.Shared.Config)
local Utils = require(ReplicatedStorage.Shared.Utils)

local Vehicle = {}
local C = Config.COLORS
local vehicles: { [string]: any } = {}
local vOrder: { string } = {}
local nextId = 1
local trafficTimer = 0
local dispatchTimer = 0
local ctxRef: any = nil

local function buildVehicle(name: string, colorOverride: Color3?, owner: Player?): (Model, BasePart, VehicleSeat)
	local cfg = Config.VEHICLES[name] or Config.VEHICLES.Sedan
	local isBig = cfg.kind == "bus" or cfg.kind == "swat" or cfg.kind == "military"
	local length = cfg.length or (cfg.kind == "air" and 14 or 10)
	local width = if cfg.kind == "bus" then 8.5 elseif cfg.kind == "air" then 8 else 6
	local height = if cfg.kind == "bus" then 7 elseif cfg.kind == "air" then 4 else 3.2
	local bodyColor = colorOverride or cfg.color

	local model = Instance.new("Model")
	model.Name = "Vehicle_" .. name

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(width, height, length)
	root.Color = bodyColor
	root.Material = Enum.Material.Metal
	root.TopSurface = Enum.SurfaceType.Smooth
	root.BottomSurface = Enum.SurfaceType.Smooth
	root.Anchored = false
	root.CanCollide = true
	root.CFrame = CFrame.new(0, 4, 0)
	root.Parent = model
	model.PrimaryPart = root

	-- cabin / windshield
	if cfg.kind ~= "air" and cfg.kind ~= "boat" then
		local cabin = Instance.new("Part")
		cabin.Name = "Cabin"
		cabin.Size = Vector3.new(width - 0.8, if cfg.kind == "bus" then 4 else 2.4, length * (if cfg.kind == "bus" then 0.85 else 0.55))
		cabin.CFrame = CFrame.new(0, height / 2 + (if cfg.kind == "bus" then 2.4 else 1.2), -length * 0.05)
		cabin.Color = Color3.fromRGB(20, 30, 48)
		cabin.Material = Enum.Material.Glass
		cabin.Transparency = 0.25
		cabin.CanCollide = false
		cabin.Parent = model
		local cw = Instance.new("WeldConstraint"); cw.Part0 = root; cw.Part1 = cabin; cw.Parent = cabin
	end

	-- wheels / rotors
	if cfg.kind == "air" then
		for side = -1, 1, 2 do
			local rotor = Instance.new("Part")
			rotor.Name = "Rotor"
			rotor.Size = Vector3.new(length * 1.5, 0.25, 0.9)
			rotor.CFrame = CFrame.new(0, height / 2 + 1.4, 0) * CFrame.Angles(0, math.rad(side * 90), 0)
			rotor.Color = C.NeonCyan
			rotor.Material = Enum.Material.Neon
			rotor.CanCollide = false
			rotor.Parent = model
			local w = Instance.new("WeldConstraint"); w.Part0 = root; w.Part1 = rotor; w.Parent = rotor
		end
		local tail = Instance.new("Part")
		tail.Name = "TailBoom"
		tail.Size = Vector3.new(1, 1.2, length * 1.5)
		tail.CFrame = CFrame.new(0, height / 2 + 0.4, -length * 0.7)
		tail.Color = bodyColor
		tail.Material = Enum.Material.Metal
		tail.CanCollide = false
		tail.Parent = model
		local tw = Instance.new("WeldConstraint"); tw.Part0 = root; tw.Part1 = tail; tw.Parent = tail
	elseif cfg.kind ~= "boat" then
		for _, sx in ipairs({ -width / 2 + 0.6, width / 2 - 0.6 }) do
			for _, sz in ipairs({ -length / 2 + 2.2, length / 2 - 2.2 }) do
				local wheel = Instance.new("Part")
				wheel.Name = "Wheel"
				wheel.Shape = Enum.PartType.Cylinder
				wheel.Size = Vector3.new(1.4, 2.2, 2.2)
				wheel.CFrame = CFrame.new(sx, -height / 2 + 0.9, sz) * CFrame.Angles(0, 0, math.rad(90))
				wheel.Color = Color3.fromRGB(18, 18, 22)
				wheel.Material = Enum.Material.Rubber
				wheel.CanCollide = false
				wheel.Parent = model
				local w = Instance.new("WeldConstraint"); w.Part0 = root; w.Part1 = wheel; w.Parent = wheel
			end
		end
	end

	-- neon underglow + headlights + taillights
	local glow = Instance.new("Part")
	glow.Name = "Underglow"
	glow.Size = Vector3.new(width + 0.6, 0.2, length + 0.6)
	glow.CFrame = CFrame.new(0, -height / 2 - 0.15, 0)
	glow.Color = (cfg.kind == "police" or cfg.kind == "swat") and C.NeonCyan or Utils.pick(ctxRef.rng, { C.NeonPink, C.NeonCyan, C.NeonPurple, C.NeonYellow, C.NeonGreen })
	glow.Material = Enum.Material.Neon
	glow.CanCollide = false
	glow.Parent = model
	local gw = Instance.new("WeldConstraint"); gw.Part0 = root; gw.Part1 = glow; gw.Parent = glow

	for _, sx in ipairs({ -width / 2 + 1, width / 2 - 1 }) do
		local hl = Instance.new("Part")
		hl.Name = "Headlight"
		hl.Size = Vector3.new(1.5, 0.8, 0.3)
		hl.CFrame = CFrame.new(sx, 0.2, -length / 2 - 0.2)
		hl.Color = Color3.fromRGB(255, 240, 190)
		hl.Material = Enum.Material.Neon
		hl.CanCollide = false
		hl.Parent = model
		local hw = Instance.new("WeldConstraint"); hw.Part0 = root; hw.Part1 = hl; hw.Parent = hl
		local tl = hl:Clone()
		tl.Name = "Taillight"
		tl.CFrame = CFrame.new(sx, 0.2, length / 2 + 0.2)
		tl.Color = C.NeonRed
		tl.Parent = model
		local tw = Instance.new("WeldConstraint"); tw.Part0 = root; tw.Part1 = tl; tw.Parent = tl
	end

	if cfg.kind == "police" or cfg.kind == "swat" or cfg.kind == "ambulance" or cfg.kind == "military" then
		local bar = Instance.new("Part")
		bar.Name = "SirenBar"
		bar.Size = Vector3.new(width - 1.5, 0.7, 1.6)
		bar.CFrame = CFrame.new(0, height / 2 + (if cfg.kind == "bus" then 4.6 else 2.7), -1)
		bar.Color = cfg.kind == "ambulance" and C.NeonRed or C.NeonCyan
		bar.Material = Enum.Material.Neon
		bar.CanCollide = false
		bar.Parent = model
		local bw = Instance.new("WeldConstraint"); bw.Part0 = root; bw.Part1 = bar; bw.Parent = bar
		local light = Instance.new("PointLight")
		light.Color = bar.Color
		light.Brightness = 2
		light.Range = 35
		light.Parent = bar
	end

	if cfg.kind == "taxi" then
		local sign = Instance.new("Part")
		sign.Name = "TaxiSign"
		sign.Size = Vector3.new(3, 0.9, 1.4)
		sign.CFrame = CFrame.new(0, height / 2 + 2.8, -1)
		sign.Color = C.NeonYellow
		sign.Material = Enum.Material.Neon
		sign.CanCollide = false
		sign.Parent = model
		local sw = Instance.new("WeldConstraint"); sw.Part0 = root; sw.Part1 = sign; sw.Parent = sign
	end

	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriverSeat"
	seat.Size = Vector3.new(2.6, 0.6, 2.6)
	seat.CFrame = CFrame.new(0, height / 2 + 0.35, -length * 0.08)
	seat.Color = Color3.fromRGB(30, 32, 42)
	seat.CanCollide = false
	seat.MaxSpeed = 0 -- controlled by script
	seat.Torque = 0
	seat.HipHeight = 0
	seat.Parent = model
	local seatW = Instance.new("WeldConstraint"); seatW.Part0 = root; seatW.Part1 = seat; seatW.Parent = seat

	-- passenger seats
	local passengerSeats = {}
	if cfg.seats > 2 then
		for i = 1, math.min(3, cfg.seats - 2) do
			local ps = Instance.new("Seat")
			ps.Name = "PassengerSeat" .. i
			ps.Size = Vector3.new(2.4, 0.6, 2.4)
			ps.CFrame = CFrame.new((i % 2 == 0 and 1 or -1) * (width / 2 - 1.4), height / 2 + 0.35, length * 0.16 + (i == 3 and 2.2 or 0))
			ps.Color = Color3.fromRGB(36, 38, 48)
			ps.CanCollide = false
			ps.Parent = model
			local pw = Instance.new("WeldConstraint"); pw.Part0 = root; pw.Part1 = ps; pw.Parent = ps
			table.insert(passengerSeats, ps)
		end
	end

	local bv = Instance.new("BodyVelocity")
	bv.Name = "DriveVelocity"
	bv.MaxForce = Vector3.new(90000, 90000, 90000)
	bv.Velocity = Vector3.zero
	bv.P0 = 7000
	bv.Parent = root
	local bg = Instance.new("BodyGyro")
	bg.Name = "DriveGyro"
	bg.MaxTorque = Vector3.new(90000, 90000, 90000)
	bg.P = 9000
	bg.D = 900
	bg.CFrame = root.CFrame
	bg.Parent = root

	return model, root, seat
end

local function createVehicle(name: string, pos: Vector3, yaw: number, owner: Player?, opts: any?)
	local id = "v" .. nextId
	nextId += 1
	local cfg = Config.VEHICLES[name] or Config.VEHICLES.Sedan
	local model, root, seat = buildVehicle(name, opts and opts.color or nil, owner)
	root.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad(yaw or 0), 0)
	model.Parent = ctxRef.System("World"):GetFolder("Vehicles")

	local v = {
		Id = id, Name = name, Model = model, Root = root, Seat = seat, Config = cfg,
		Owner = owner, Driver = nil, Passengers = {}, Yaw = math.rad(yaw or 0),
		Health = 100, LastCrash = 0, Speed = 0, Bomb = false, Siren = false,
		NPCDriver = false, Route = opts and opts.route or nil, RouteIndex = 1,
		Destination = opts and opts.dest or nil, FlyUp = false, FlyDown = false,
		Service = opts and opts.service or nil, TaxiFare = 0,
	}
	vehicles[id] = v
	table.insert(vOrder, id)

	root:SetAttribute("VehicleId", id)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BoardPrompt"
	prompt.ActionText = "Drive " .. name
	prompt.ObjectText = "VEHICLE"
	prompt.KeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.Parent = root
	prompt.Triggered:Connect(function(player: Player)
		Vehicle:OnBoardPrompt(player, id)
	end)
	seat.Changed:Connect(function(prop)
		if prop == "Occupant" then
			if seat.Occupant then
				local hum = seat.Occupant
				local chr = hum:FindFirstAncestorOfClass("Model")
				local p = chr and game:GetService("Players"):GetPlayerFromCharacter(chr)
				if p then
					v.Driver = p
					seat.Occupant = hum
				end
			else
				v.Driver = nil
			end
		end
	end)

	root.Touched:Connect(function(hit: BasePart)
		Vehicle:OnTouch(v, hit)
	end)
	return v
end
Vehicle.Create = createVehicle

function Vehicle.GetVehicles()
	return vOrder
end
Vehicle.GetVehicles = Vehicle.GetVehicles

function Vehicle.Get(id: string)
	return vehicles[id]
end
Vehicle.Get = Vehicle.Get

function Vehicle.Remove(id: string)
	local v = vehicles[id]
	if not v then return end
	vehicles[id] = nil
	for i, x in ipairs(vOrder) do
		if x == id then table.remove(vOrder, i) break end
	end
	if v.DriverNPC and v.DriverNPC.Humanoid then
		v.DriverNPC.Humanoid.Health = 0
	end
	if v.Model then v.Model:Destroy() end
end

function Vehicle:OnBoardPrompt(player: Player, id: string)
	local v = vehicles[id]
	if not v then return end
	local st = ctxRef.State(player)
	if v.Owner and v.Owner ~= player then
		if v.Config.kind == "police" or v.Config.kind == "swat" or v.Config.kind == "ambulance" then
			if not st or (st.Job ~= "Police" and st.Job ~= "SWAT" and st.Job ~= "Paramedic") then
				ctxRef.Notify(player, "Authorized personnel only.", "warn")
				return
			end
		else
			ctxRef.Notify(player, "This vehicle belongs to " .. v.Owner.Name .. ".", "warn")
			return
		end
	end
	if v.NPCDriver then
		-- board as passenger
		local hum = Utils.humanoidOf(player.Character)
		if not hum then return end
		for _, ps in ipairs(v.Model:GetChildren()) do
			if ps:IsA("Seat") and ps.Occupant == nil then
				ps:Sit(hum)
				v.Rider = player
				ctxRef.Notify(player, "Boarding " .. v.Name .. " — enjoy the ride!", "info")
				if v.Service == "taxi" then v.TaxiFare = 65 end
				return
			end
		end
		ctxRef.Notify(player, "No seats free.", "warn")
		return
	end
	-- enter driver seat
	local hum = Utils.humanoidOf(player.Character)
	if hum then
		v.Seat:Sit(hum)
	end
end

function Vehicle:OnTouch(v: any, hit: BasePart)
	local now = os.clock()
	if now - v.LastCrash < 0.55 then return end
	local speed = v.Root.AssemblyLinearVelocity.Magnitude
	if speed < 38 then return end
	local hitModel = hit:FindFirstAncestorOfClass("Model")
	if hitModel == v.Model then return end
	v.LastCrash = now

	local hitVehId = hit:GetAttribute("VehicleId")
	local hitPlayer = game:GetService("Players"):GetPlayerFromCharacter(hitModel)
	local hitNPC = nil
	for _, npc in pairs(ctxRef.System("NPC").GetAll()) do
		if npc.Model == hitModel then hitNPC = npc break end
	end

	local severity = (speed - 30) / 55
	v.Health = v.Health - severity * 55
	if hitVehId then
		local other = vehicles[hitVehId]
		if other then other.Health = other.Health - severity * 55 end
	end
	if hitNPC and hitNPC.Humanoid then
		hitNPC.Humanoid:TakeDamage(severity * 80)
		ctxRef.System("NPC").Panic(hit.Position, 90, v.Driver)
	end
	if hitPlayer and v.Driver then
		ctxRef.System("Combat"):DamagePlayer(hitPlayer, severity * 55, "Vehicle collision", "Car", v.Driver)
		ctxRef.AddHeat(v.Driver, 2, "vehicular assault")
	end

	if speed > 55 or v.Bomb or (hitVehId and speed > 45) then
		local rad = if v.Bomb then 42 else math.clamp(speed * 0.28, 16, 36)
		local dmg = if v.Bomb then 180 else math.clamp(severity * 95, 35, 120)
		v.Bomb = false
		ctxRef.System("Effects").Explosion(v.Root.Position + Vector3.new(0, 2, 0), rad, dmg, C.NeonOrange, v.Driver)
		if v.Driver or hitPlayer then
			local culprit = v.Driver or hitPlayer
			if culprit then ctxRef.AddHeat(culprit, Config.WANTED.HEAT_PER_EXPLOSION, "explosion") end
		end
		v.Health = 0
	end
	local shakeTarget = v.Driver or v.Rider or hitPlayer
	if shakeTarget then ctxRef.Emit(shakeTarget, "shake", { power = math.clamp(severity, 0.3, 1.8) }) end
end

-- ======================= PHYSICS / DRIVE =======================
local function updateVehicle(v: any, dt: number)
	if not v.Root or v.Root.Parent == nil then return end
	local root = v.Root
	local bv = root:FindFirstChild("DriveVelocity") :: BodyVelocity?
	local bg = root:FindFirstChild("DriveGyro") :: BodyGyro?
	if not bv or not bg then return end

	local cfg = v.Config
	local throttle, steer = 0, 0
	local driverHum = v.Seat.Occupant
	local playerDriver = nil

	if v.NPCDriver and v.Route then
		if v.Service == "police" and v.PatrolTarget then
			local pr = Utils.rootOf(v.PatrolTarget.Character)
			if pr then v.Route[1] = { Position = pr.Position, Raw = true } end
		end
		local wp = v.Route[v.RouteIndex]
		if not wp or (not wp.Parent and not wp.Raw) then
			v.RouteIndex = 1
			wp = v.Route[1]
		end
		if wp then
			local delta = wp.Position - root.Position
			delta = Vector3.new(delta.X, 0, delta.Z)
			if delta.Magnitude < 14 then
				v.RouteIndex = (v.RouteIndex % #v.Route) + 1
				if v.Destination and v.Service == "taxi" then
					-- taxi reached destination: let player out
					local d = Vector3.new(v.Destination.X, 0, v.Destination.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)
					if d.Magnitude < 22 then
						v.Destination = nil
						v.NPCDriver = false
						v.Siren = false
						if v.DriverNPC then ctxRef.System("NPC").Remove(v.DriverNPC.Id) end
						v.DriverNPC = nil
						if v.Rider then ctxRef.Notify(v.Rider, "You've arrived. Thanks for riding!", "info") end
					end
				end
			else
				local desiredYaw = math.atan2(-delta.X, -delta.Z)
				local diff = (desiredYaw - v.Yaw + math.pi) % (math.pi * 2) - math.pi
				steer = math.clamp(-diff * 2.2, -1, 1)
				throttle = 0.78
			end
		end
	elseif driverHum then
		local char = driverHum:FindFirstAncestorOfClass("Model")
		playerDriver = char and game:GetService("Players"):GetPlayerFromCharacter(char) or nil
		throttle = v.Seat.Throttle
		steer = v.Seat.Steer
	end

	-- steering
	local speedRatio = math.clamp(math.abs(v.Speed) / math.max(10, cfg.speed), 0, 1)
	if throttle < -0.1 then steer = -steer end
	v.Yaw += steer * (if cfg.kind == "air" then 1.4 else 2.4) * speedRatio * dt
	bg.CFrame = CFrame.Angles(0, v.Yaw, 0)

	local fwd = Vector3.new(-math.sin(v.Yaw), 0, -math.cos(v.Yaw))
	local targetSpeed = throttle * cfg.speed
	local inWater = ctxRef.System("World"):IsWater(root.Position)

	if cfg.kind == "air" then
		local lift = (if v.FlyUp then 1 elseif v.FlyDown then -1 else 0) * 55
		local hover = if root.Position.Y < 14 then 20 else 0
		local vel = fwd * targetSpeed + Vector3.new(0, lift + hover - root.AssemblyLinearVelocity.Y * 0.4, 0)
		bv.Velocity = vel
		v.Speed = targetSpeed
	elseif cfg.kind == "boat" then
		local targetY = 2.6
		bv.Velocity = fwd * targetSpeed * (inWater and 1 or 0.25) + Vector3.new(0, (targetY - root.Position.Y) * 9 - root.AssemblyLinearVelocity.Y * 0.6, 0)
		v.Speed = targetSpeed
	else
		local groundY = 2.3
		if inWater then
			groundY = 0.9
			targetSpeed *= 0.45
			v.Health -= dt * 18
			if v.Health <= 0 then
				ctxRef.System("Effects").Explosion(root.Position, 22, 60, C.NeonCyan, playerDriver)
				Vehicle.Remove(v.Id)
				return
			end
		end
		local cur = root.AssemblyLinearVelocity
		local desiredVel = fwd * targetSpeed
		local accel = if inWater then 3 else 9
		local newHoriz = Vector3.new(cur.X, 0, cur.Z):Lerp(Vector3.new(desiredVel.X, 0, desiredVel.Z), math.clamp(accel * dt, 0, 1))
		local vy = (groundY - root.Position.Y) * 24 - cur.Y * 1.2
		bv.Velocity = newHoriz + Vector3.new(0, vy, 0)
		v.Speed = newHoriz.Magnitude
	end

	-- flashing siren lights
	if v.Siren then
		local bar = v.Model:FindFirstChild("SirenBar", true)
		if bar and bar:IsA("BasePart") then
			local t = os.clock() * 7
			bar.Color = if math.floor(t) % 2 == 0 then C.NeonRed else C.NeonCyan
		end
	end

	if v.Health <= 0 then
		Vehicle.Remove(v.Id)
	end
end

-- ======================= TRAFFIC / DISPATCH =======================
local function spawnTraffic()
	local spawns = ctxRef.System("World"):GetCarSpawns()
	if #spawns == 0 then return end
	-- cap ambient traffic based on player count
	local maxTraffic = math.clamp(12 + #Players:GetPlayers() * 5, 14, 46)
	local count = 0
	for _, id in ipairs(vOrder) do
		if vehicles[id] and vehicles[id].Ambient then count += 1 end
	end
	if count >= maxTraffic then return end
	for tries = 1, 12 do
		local sp = Utils.pick(ctxRef.rng, spawns)
		local pos = sp.Position + Vector3.new(0, 2.2, 0)
		local tooClose = false
		for _, p in ipairs(Players:GetPlayers()) do
			local r = Utils.rootOf(p.Character)
			if r and (r.Position - pos).Magnitude < 70 then tooClose = true break end
		end
		if tooClose then continue end
		local name = Utils.pick(ctxRef.rng, { "Sedan", "Sedan", "Sport", "Muscle", "Van", "Pickup", "Taxi", "Bus" })
		local color = if name == "Taxi" or name == "Bus" then nil else Utils.pick(ctxRef.rng, {
			Color3.fromRGB(40, 44, 64), Color3.fromRGB(160, 45, 85), Color3.fromRGB(35, 100, 120),
			Color3.fromRGB(190, 130, 40), Color3.fromRGB(70, 70, 90), Color3.fromRGB(45, 110, 75),
			Color3.fromRGB(200, 200, 210), Color3.fromRGB(120, 60, 140),
		})
		local v = createVehicle(name, pos, 0, nil, { color = color })
		v.Ambient = true
		v.Rider = nil
		if name == "Bus" or name == "Taxi" then
			v.Service = if name == "Bus" then "bus" else "taxi"
			v.NPCDriver = true
			local nodes = ctxRef.System("World"):GetNavNodes()
			local settlement = sp:GetAttribute("Settlement")
			local route = {}
			for _, node in ipairs(nodes) do
				if not settlement or node:GetAttribute("Settlement") == settlement then
					table.insert(route, node)
				end
			end
			if #route < 3 then route = nodes end
			-- shuffle route slightly for variety
			for i = #route, 2, -1 do
				local j = ctxRef.rng:NextInteger(1, i)
				route[i], route[j] = route[j], route[i]
			end
			v.Route = route
			local driverRole = if name == "Bus" then "worker" else "taxi"
			local driver = ctxRef.System("NPC").Spawn(driverRole, Config.SETTLEMENTS[1], pos)
			driver.State = "drive"
			driver.Root.CFrame = v.Seat.CFrame + Vector3.new(0, 2, 0)
			v.DriverNPC = driver
			v.Seat:Sit(driver.Humanoid)
		end
		return
	end
end

function Vehicle:CallTaxi(player: Player, dest: string?)
	local root = Utils.rootOf(player.Character)
	if not root then return { ok = false, err = "Spawn first" } end
	local st = ctxRef.State(player)
	if st and not ctxRef.Charge(player, 65, "taxi") then
		return { ok = false, err = "You need $65 for the fare." }
	end
	local spawnPos = root.Position + Vector3.new(14, 2.5, 10)
	local v = createVehicle("Taxi", spawnPos, 0, nil, { service = "taxi" })
	v.NPCDriver = true
	local driver = ctxRef.System("NPC").Spawn("taxi", Config.SETTLEMENTS[1], spawnPos)
	driver.State = "drive"
	v.DriverNPC = driver
	v.Seat:Sit(driver.Humanoid)
	local target = ctxRef.System("World"):GetSpawnPosition(dest or "capital")
	v.Destination = target
	v.Rider = player
	v.Route = {
		{ Position = root.Position + Vector3.new(30, 0, 0), Raw = true },
		{ Position = Vector3.new(root.Position.X, 0, target.Z), Raw = true },
		{ Position = target, Raw = true },
	}
	v.RouteIndex = 1
	-- auto-board player
	for _, ps in ipairs(v.Model:GetChildren()) do
		if ps:IsA("Seat") then
			ps:Sit(Utils.humanoidOf(player.Character))
			break
		end
	end
	ctxRef.Track(player, "taxi", 1)
	ctxRef.Notify(player, "Taxi dispatched. Sit tight — enjoy the neon lights.", "info")
	return { ok = true, data = { text = "Taxi on the way!" } }
end

function Vehicle:CallAmbulance(player: Player)
	local root = Utils.rootOf(player.Character)
	if not root then return { ok = false, err = "Spawn first" } end
	local pos = root.Position + Vector3.new(12, 2.5, 12)
	local v = createVehicle("Ambulance", pos, 0, nil, { service = "ambulance" })
	v.Siren = true
	v.NPCDriver = true
	local driver = ctxRef.System("NPC").Spawn("paramedic", Config.SETTLEMENTS[1], pos)
	driver.State = "drive"
	v.DriverNPC = driver
	v.Seat:Sit(driver.Humanoid)
	v.Route = { { Position = root.Position + Vector3.new(4, 0, 4), Raw = true } }
	v.Destination = root.Position
	task.delay(4, function()
		ctxRef.System("Combat"):Heal(player, 65)
		ctxRef.Notify(player, "Paramedics patched you up. Hospital bill: $120.", "info")
		ctxRef.Charge(player, 120, "medical")
		task.delay(6, function() Vehicle.Remove(v.Id) end)
	end)
	return { ok = true, data = { text = "Ambulance dispatched!" } }
end

function Vehicle:DispatchPolice(player: Player, stars: number)
	local root = Utils.rootOf(player.Character)
	if not root then return end
	local pos = root.Position + Vector3.new(ctxRef.rng:NextNumber(-90, 90), 2.5, ctxRef.rng:NextNumber(-90, 90))
	local name = if stars >= 4 then "SWATVan" else "PoliceCar"
	local v = createVehicle(name, pos, 0, nil, { service = "police" })
	v.Siren = true
	v.NPCDriver = true
	local driver = ctxRef.System("NPC").Spawn(if stars >= 4 then "swat" else "cop", Config.SETTLEMENTS[1], pos)
	driver.State = "drive"
	v.DriverNPC = driver
	v.Seat:Sit(driver.Humanoid)
	v.Destination = root.Position
	v.Route = { { Position = root.Position, Raw = true } }
	v.PatrolTarget = player
	task.delay(38, function()
		if vehicles[v.Id] then Vehicle.Remove(v.Id) end
	end)
end

function Vehicle:BuyVehicle(player: Player, name: string)
	local cfg = Config.VEHICLES[name]
	if not cfg or cfg.price <= 0 then return { ok = false, err = "Not for sale" } end
	local st = ctxRef.State(player)
	if st.Vehicles[name] then return { ok = false, err = "You already own this vehicle." } end
	if not ctxRef.Charge(player, cfg.price, "purchase") then
		return { ok = false, err = "Not enough cash." }
	end
	st.Vehicles[name] = true
	ctxRef.Notify(player, "Purchased " .. name .. "! Spawn it from your phone → Cars.", "money")
	return { ok = true, data = { text = "Bought " .. name } }
end

function Vehicle:SpawnOwned(player: Player, name: string)
	local st = ctxRef.State(player)
	if not st or not st.Vehicles[name] then return { ok = false, err = "You don't own that vehicle." } end
	local root = Utils.rootOf(player.Character)
	if not root then return { ok = false, err = "Spawn first" } end
	-- despawn previous owned spawned car
	for _, id in ipairs(vOrder) do
		local v = vehicles[id]
		if v and v.Owner == player and not v.NPCDriver then Vehicle.Remove(id) end
	end
	local pos = root.Position + Vector3.new(9, 3, 9)
	local v = createVehicle(name, pos, 0, player)
	ctxRef.Notify(player, name .. " delivered. Press E to drive.", "info")
	return { ok = true, data = { id = v.Id } }
end

function Vehicle:SellVehicle(player: Player, name: string)
	local st = ctxRef.State(player)
	local cfg = Config.VEHICLES[name]
	if not st or not st.Vehicles[name] or not cfg then return { ok = false, err = "Not owned" } end
	st.Vehicles[name] = nil
	ctxRef.GiveMoney(player, math.floor(cfg.price * 0.55), "sale")
	return { ok = true, data = { text = "Sold " .. name } }
end

function Vehicle:GetOwnedVehicles(player: Player)
	local st = ctxRef.State(player)
	return st and st.Vehicles or {}
end

function Vehicle:FlyTo(player: Player, dest: string)
	local st = ctxRef.State(player)
	if not st then return { ok = false } end
	if not ctxRef.Charge(player, 180, "flight") then
		return { ok = false, err = "Flight costs $180." }
	end
	local ok = ctxRef.System("World"):TeleportTo(player, dest)
	if ok.ok then ctxRef.Notify(player, "Flight landed at " .. dest .. ".", "info") end
	return ok
end

function Vehicle.Update(dt: number, ctx)
	ctxRef = ctx
	trafficTimer += dt
	dispatchTimer += dt
	if trafficTimer >= 1.4 then
		trafficTimer = 0
		spawnTraffic()
	end
	if dispatchTimer >= 6 then
		dispatchTimer = 0
		for _, p in ipairs(Players:GetPlayers()) do
			local st = ctx.State(p)
			if st and st.Wanted >= 2 and not st.Jailed then
				local policeCars = 0
				for _, id in ipairs(vOrder) do
					local v = vehicles[id]
					if v and v.Service == "police" and v.PatrolTarget == p then policeCars += 1 end
				end
				if policeCars < math.min(3, st.Wanted - 1) then
					Vehicle:DispatchPolice(p, st.Wanted)
				end
			elseif st and ctx.System("Combat"):GetHealth(p) < 45 and math.random() < 0.3 then
				local hasAmb = false
				for _, id in ipairs(vOrder) do
					if vehicles[id] and vehicles[id].Service == "ambulance" then hasAmb = true break end
				end
				if not hasAmb then Vehicle:CallAmbulance(p) end
			end
		end
	end
	for _, id in ipairs(vOrder) do
		local v = vehicles[id]
		if v then pcall(updateVehicle, v, dt) end
	end
end

function Vehicle.Init(ctx)
	ctxRef = ctx
	-- initial parked cars in each settlement
	for _, s in ipairs(Config.SETTLEMENTS) do
		local spare = if s.kind == "capital" then 8 elseif s.kind == "city" then 4 else 2
		for i = 1, spare do
			local x = s.x + ctxRef.rng:NextNumber(-s.half * 0.7, s.half * 0.7)
			local z = s.z + ctxRef.rng:NextNumber(-s.half * 0.7, s.half * 0.7)
			local pos = Vector3.new(x, 2.4, z)
			if not ctxRef.System("World"):IsWater(pos) then
				local name = Utils.pick(ctxRef.rng, { "Sedan", "Muscle", "Van", "Pickup", "Sport" })
				local v = createVehicle(name, pos, ctxRef.rng:NextInteger(0, 3) * 90, nil, {
					color = Utils.pick(ctxRef.rng, {
						Color3.fromRGB(40, 44, 64), Color3.fromRGB(180, 45, 100), Color3.fromRGB(35, 95, 130),
						Color3.fromRGB(190, 130, 40), Color3.fromRGB(70, 70, 90),
					}),
				})
				v.Parked = true
			end
		end
	end
end

return Vehicle
