--!strict
-- NEON VICE : Wanted levels, police pursuit, jail, bail, lawyers
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(ReplicatedStorage.Shared.Config)
local Utils = require(ReplicatedStorage.Shared.Utils)

local Wanted = {}
local C = Config.COLORS
local ctxRef: any = nil
local THRESHOLDS = { 0, 3, 8, 15, 24, 34 }

local function starsForHeat(heat: number): number
	local stars = 0
	for i = 2, 6 do
		if heat >= THRESHOLDS[i] then stars = i - 1 end
	end
	return math.clamp(stars, 0, Config.WANTED.MAX)
end

function Wanted.Init(ctx)
	ctxRef = ctx
	-- Visible jail cell cage at the correctional facility
	local folder = ctx.System("World"):GetFolder("Landmarks")
	local cx, cz = -330, 395
	for _, dx in ipairs({ -14, 14 }) do
		local wall = Instance.new("Part")
		wall.Name = "JailWall"
		wall.Size = Vector3.new(0.8, 14, 30)
		wall.CFrame = CFrame.new(cx + dx, 7, cz)
		wall.Color = Color3.fromRGB(90, 95, 110)
		wall.Material = Enum.Material.Metal
		wall.Anchored = true
		wall.Parent = folder
	end
	for _, dz in ipairs({ -15, 15 }) do
		local wall = Instance.new("Part")
		wall.Name = "JailWall"
		wall.Size = Vector3.new(28, 14, 0.8)
		wall.CFrame = CFrame.new(cx, 7, cz + dz)
		wall.Color = Color3.fromRGB(90, 95, 110)
		wall.Material = Enum.Material.Metal
		wall.Anchored = true
		wall.Parent = folder
		for i = -12, 12, 3 do
			local bar = Instance.new("Part")
			bar.Name = "JailBar"
			bar.Size = Vector3.new(0.35, 14, 0.35)
			bar.CFrame = CFrame.new(cx + i, 7, cz + dz)
			bar.Color = Color3.fromRGB(160, 165, 180)
			bar.Material = Enum.Material.Metal
			bar.Anchored = true
			bar.Parent = folder
		end
	end
	local roof = Instance.new("Part")
	roof.Name = "JailRoof"
	roof.Size = Vector3.new(28, 0.6, 30)
	roof.CFrame = CFrame.new(cx, 14.2, cz)
	roof.Color = C.NeonRed
	roof.Material = Enum.Material.Neon
	roof.Anchored = true
	roof.Parent = folder
end

function Wanted:AddHeat(player: Player, amount: number, reason: string)
	local st = ctxRef.State(player)
	if not st or st.Jailed then return end
	local oldStars = st.Wanted or 0
	st.Heat = Utils.clamp((st.Heat or 0) + amount, 0, 40)
	st.LastCrime = os.clock()
	st.Wanted = starsForHeat(st.Heat)
	if st.Wanted > oldStars then
		ctxRef.Notify(player, "WANTED LEVEL " .. st.Wanted .. " ★  (" .. reason .. ")", "danger")
		ctxRef.Broadcast("scanner", { name = player.Name, stars = st.Wanted, reason = reason, zone = ctxRef.System("World"):GetSettlementAt(Utils.rootOf(player.Character) and Utils.rootOf(player.Character).Position or Vector3.zero).name })
	end
	ctxRef.Emit(player, "wanted", { stars = st.Wanted, heat = st.Heat, bail = st.Bail })
end

function Wanted:ClearForBribe(player: Player)
	local st = ctxRef.State(player)
	if not st then return end
	st.Wanted = 0
	st.Heat = 0
	st.LastCrime = 0
	ctxRef.Emit(player, "wanted", { stars = 0, heat = 0 })
	ctxRef.Notify(player, "Bribe accepted. Your record is... misplaced.", "info")
end

function Wanted:Bribe(player: Player)
	return self:ClearForBribe(player)
end

function Wanted:TryArrest(player: Player, copNpc: any)
	local st = ctxRef.State(player)
	if not st or st.Jailed or st.Wanted <= 0 then return false end
	-- high wanted stars: SWAT shoots instead of arresting
	if st.Wanted >= 4 and ctxRef.rng:NextNumber() < 0.6 then return false end
	if ctxRef.rng:NextNumber() > (0.75 - st.Wanted * 0.06) then return false end

	local bail = Config.WANTED.BAIL[math.max(1, st.Wanted)] or 250
	local time = Config.WANTED.JAIL_TIME[math.max(1, st.Wanted)] or 25
	st.Jailed = true
	st.Bail = bail
	st.JailUntil = os.clock() + time
	st.Wanted = 0
	st.Heat = 0
	st.LastCrime = 0
	st.CriminalRecord = (st.CriminalRecord or 0) + 1
	st.Arrests = (st.Arrests or 0) + 1
	st.ArrestedBy = copNpc and copNpc.Name or "Police"
	ctxRef.Emit(player, "wanted", { stars = 0, heat = 0, jailed = true, bail = bail, jailTime = time })
	ctxRef.Notify(player, "ARRESTED by " .. (copNpc and copNpc.Name or "Police") .. "! Bail: $" .. bail .. ". Pay at the desk or call a lawyer.", "danger")

	local root = Utils.rootOf(player.Character)
	if root then
		root.CFrame = CFrame.new(-330, 4, 395)
		root.AssemblyLinearVelocity = Vector3.zero
	end
	if copNpc then
		ctxRef.System("NPC").Say(copNpc, "You're under arrest. Rights read, cell awaits.")
	end
	return true
end

function Wanted:PayBail(player: Player)
	local st = ctxRef.State(player)
	if not st or not st.Jailed then return { ok = false, err = "You're not in jail." } end
	if not ctxRef.Charge(player, st.Bail, "bail") then
		return { ok = false, err = "You need $" .. tostring(st.Bail) .. " for bail. Call a lawyer or wait it out." }
	end
	st.Jailed = false
	st.Bail = 0
	st.JailUntil = 0
	ctxRef.System("World"):TeleportTo(player, "capital")
	ctxRef.Notify(player, "Bail posted. Try to stay out of trouble.", "info")
	ctxRef.Emit(player, "wanted", { stars = 0, heat = 0, jailed = false })
	return { ok = true, data = { text = "Bail paid!" } }
end

function Wanted:Lawyer(player: Player)
	local st = ctxRef.State(player)
	if not st then return { ok = false } end
	if st.Jailed then
		if not ctxRef.Charge(player, 500, "legal") then return { ok = false, err = "Lawyer costs $500." } end
		st.Jailed = false
		st.JailUntil = 0
		st.Bail = 0
		ctxRef.System("World"):TeleportTo(player, "capital")
		ctxRef.Emit(player, "wanted", { stars = 0, heat = 0, jailed = false })
		ctxRef.Notify(player, "Your lawyer got the charges dropped. $500 well spent.", "info")
		return { ok = true, data = { text = "Released!" } }
	elseif st.Wanted > 0 then
		if not ctxRef.Charge(player, 650, "legal") then return { ok = false, err = "Lawyer costs $650." } end
		st.Wanted = math.max(0, st.Wanted - 2)
		st.Heat = math.max(0, st.Heat - 9)
		ctxRef.Emit(player, "wanted", { stars = st.Wanted, heat = st.Heat })
		ctxRef.Notify(player, "Lawyer negotiated your wanted level down.", "info")
		return { ok = true, data = { text = "Wanted reduced" } }
	end
	return { ok = false, err = "Nothing to defend yet." }
end

function Wanted.Update(dt: number, ctx)
	ctxRef = ctx
	local now = os.clock()
	for player, st in pairs(ctx.PlayerStates) do
		if st.Jailed then
			if now >= st.JailUntil then
				st.Jailed = false
				st.Bail = 0
				ctxRef.System("World"):TeleportTo(player, "capital")
				ctxRef.Emit(player, "wanted", { stars = 0, heat = 0, jailed = false })
				ctxRef.Notify(player, "Time served. You're free.", "info")
			else
				-- keep them in the cell
				local root = Utils.rootOf(player.Character)
				if root and (root.Position - Vector3.new(-330, 0, 395)).Magnitude > 20 then
					root.CFrame = CFrame.new(-330, 4, 395)
					root.AssemblyLinearVelocity = Vector3.zero
				end
			end
		elseif st.Wanted > 0 then
			if now - (st.LastCrime or 0) > Config.WANTED.DECAY_TIME then
				st.Heat = math.max(0, st.Heat - dt * 0.55)
				local newStars = starsForHeat(st.Heat)
				if newStars ~= st.Wanted then
					st.Wanted = newStars
					ctxRef.Emit(player, "wanted", { stars = st.Wanted, heat = st.Heat })
				end
			end
		end
	end
end

return Wanted
