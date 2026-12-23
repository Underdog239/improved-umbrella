--!strict
-- NEON VICE : Server -> client HUD state sync
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(ReplicatedStorage.Shared.Config)
local Utils = require(ReplicatedStorage.Shared.Utils)

local HUD = {}
local ctxRef: any = nil
local timer = 0

local function snapshot(player: Player, st: any)
	local root = Utils.rootOf(player.Character)
	local hum = Utils.humanoidOf(player.Character)
	local zone = root and ctxRef.System("World"):GetSettlementAt(root.Position).name or "NEON VICE CITY"
	local weapon = st.Equipped or "Fists"
	return {
		money = math.floor(st.Money or 0),
		bank = math.floor(st.Bank or 0),
		job = st.Job or "Unemployed",
		wanted = st.Wanted or 0,
		heat = st.Heat or 0,
		jailed = st.Jailed or false,
		bail = st.Bail or 0,
		jailLeft = st.Jailed and math.max(0, math.ceil((st.JailUntil or 0) - os.clock())) or 0,
		health = hum and math.ceil(hum.Health) or 100,
		maxHealth = hum and hum.MaxHealth or 100,
		armor = math.floor(st.Armor or 0),
		zone = zone,
		pos = root and { root.Position.X, root.Position.Y, root.Position.Z } or { 0, 0, 0 },
		weapon = weapon,
		ammo = st.Weapons and st.Weapons[weapon] and st.Weapons[weapon].ammo or 0,
		inventory = st.Inventory or {},
		weapons = st.Weapons or {},
		education = st.Education or 0,
		properties = st.Properties or {},
		businesses = st.Businesses or {},
		activeMission = st.ActiveMission,
		killCount = st.Kills or 0,
		taxesPaid = math.floor(st.TaxesPaid or 0),
		playerCount = #Players:GetPlayers(),
		npcCount = ctxRef.System("NPC").GetCount(),
		version = Config.VERSION,
		time = os.date("!%H:%M"),
	}
end

function HUD.Init(ctx)
	ctxRef = ctx
end

function HUD:SendFull(player: Player)
	local st = ctxRef.State(player)
	if not st then return end
	ctxRef.Emit(player, "hud", snapshot(player, st))
end

function HUD.Update(dt: number, ctx)
	ctxRef = ctx
	timer += dt
	if timer < 0.33 then return end
	timer = 0
	for player, st in pairs(ctx.PlayerStates) do
		ctx.Emit(player, "hud", snapshot(player, st))
	end
end

return HUD
