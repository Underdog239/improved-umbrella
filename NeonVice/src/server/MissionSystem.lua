--!strict
-- NEON VICE : Quest / mission system
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(ReplicatedStorage.Shared.Config)
local Utils = require(ReplicatedStorage.Shared.Utils)

local Mission = {}
local ctxRef: any = nil
local emitTimer = 0

local DEFS = {
	{ id = "first_night", title = "FIRST NIGHT", desc = "Talk to 3 locals and learn the streets.", key = "talk", target = 3, reward = 400 },
	{ id = "alley_hustle", title = "ALLEY HUSTLE", desc = "Search 2 alley dumpsters for loose cash & gear.", key = "dumpster", target = 2, reward = 550 },
	{ id = "avocado_run", title = "THE AVOCADO RUN", desc = "Sell 2 smuggled Avocados inside Neon Vice City.", key = "avocado_sold", target = 2, reward = 1200 },
	{ id = "neon_fare", title = "NEON FARE", desc = "Call or ride a taxi across town once.", key = "taxi", target = 1, reward = 700 },
	{ id = "heat_wave", title = "SHAKE THE HEAT", desc = "Reach 2 wanted stars, then lose the cops.", key = "escaped", target = 1, reward = 1500 },
	{ id = "street_sweep", title = "STREET SWEEP", desc = "Eliminate 3 criminals or gang members.", key = "criminal_kill", target = 3, reward = 1200 },
	{ id = "vault_job", title = "THE BIG VAULT", desc = "Crack the Central Reserve Bank vault (hold E).", key = "bank_heist", target = 1, reward = 2000 },
	{ id = "print_money", title = "INK & FIRE", desc = "Collect $500 total from a money printer.", key = "printer_cash", target = 500, reward = 1600 },
	{ id = "business_boom", title = "BE YOUR OWN BOSS", desc = "Open any shop, diner, warehouse, garage or club.", key = "business_bought", target = 1, reward = 2200 },
	{ id = "city_tour", title = "EIGHT DISTRICTS", desc = "Visit 4 different settlements.", key = "zones_visited", target = 4, reward = 950 },
	{ id = "the_contract", title = "THE CONTRACT", desc = "Claim a government hit contract bounty.", key = "bounty_claimed", target = 1, reward = 2400 },
	{ id = "regicide", title = "REGICIDE", desc = "Assassinate the Prime Minister at Parliament (G).", key = "pm_killed", target = 1, reward = 6000 },
}
local byId = {}
for _, d in ipairs(DEFS) do byId[d.id] = d end

function Mission.Init(ctx)
	ctxRef = ctx
end

function Mission:GetMissions(player: Player)
	local st = ctxRef.State(player)
	local out = {}
	for _, d in ipairs(DEFS) do
		local copy = Utils.deepCopy(d)
		copy.done = st and st.MissionDone and st.MissionDone[d.id] == true or false
		copy.active = st and st.ActiveMission == d.id or false
		copy.progress = st and st.MissionCounters and st.MissionCounters[d.key] or 0
		table.insert(out, copy)
	end
	return out
end

function Mission:Start(player: Player, id: string)
	local st = ctxRef.State(player)
	local def = byId[id]
	if not st or not def then return { ok = false, err = "Unknown mission" } end
	if st.MissionDone[id] then return { ok = false, err = "Mission already completed" } end
	st.ActiveMission = id
	st.MissionCounters = st.MissionCounters or {}
	st.MissionCounters[def.key] = 0
	st.Wanted2Reached = false
	st.ZonesVisited = st.ZonesVisited or {}
	ctxRef.Notify(player, "MISSION STARTED: " .. def.title .. " — " .. def.desc, "info")
	ctxRef.Emit(player, "mission", { active = id, title = def.title, desc = def.desc, progress = 0, target = def.target })
	return { ok = true, data = { id = id } }
end

function Mission:Abandon(player: Player)
	local st = ctxRef.State(player)
	if not st then return { ok = false } end
	st.ActiveMission = nil
	ctxRef.Notify(player, "Mission abandoned.", "warn")
	return { ok = true }
end

function Mission.Track(player: Player, key: string, amount: number?)
	local st = ctxRef.State(player)
	if not st or not st.ActiveMission then return end
	local def = byId[st.ActiveMission]
	if not def or def.key ~= key then return end
	st.MissionCounters = st.MissionCounters or {}
	st.MissionCounters[key] = (st.MissionCounters[key] or 0) + (amount or 1)
	if st.MissionCounters[key] >= def.target then
		st.MissionDone[def.id] = true
		st.ActiveMission = nil
		ctxRef.GiveMoney(player, def.reward, "mission")
		ctxRef.Notify(player, "MISSION COMPLETE: " .. def.title .. "  +$" .. def.reward, "money")
		ctxRef.Emit(player, "mission", { complete = def.title, reward = def.reward })
	end
end

function Mission.Update(dt: number, ctx)
	ctxRef = ctx
	emitTimer += dt
	local shouldEmit = emitTimer >= 0.5
	if shouldEmit then emitTimer = 0 end
	for player, st in pairs(ctx.PlayerStates) do
		local root = Utils.rootOf(player.Character)
		if root then
			st.ZonesVisited = st.ZonesVisited or {}
			local settlement = ctx.System("World"):GetSettlementAt(root.Position)
			if settlement and settlement.id then st.ZonesVisited[settlement.id] = true end
			local count = 0
			for _ in pairs(st.ZonesVisited) do count += 1 end
			if st.ActiveMission == "city_tour" then
				st.MissionCounters = st.MissionCounters or {}
				st.MissionCounters.zones_visited = math.max(st.MissionCounters.zones_visited or 0, count)
			end
		end
		if st.ActiveMission == "heat_wave" then
			if (st.Wanted or 0) >= 2 then st.Wanted2Reached = true end
			if st.Wanted2Reached and (st.Wanted or 0) == 0 and not st.Jailed then
				Mission.Track(player, "escaped", 1)
			end
		end
		if st.ActiveMission and shouldEmit then
			local def = byId[st.ActiveMission]
			if def then
				ctx.Emit(player, "missionProgress", {
					id = def.id, title = def.title, desc = def.desc,
					progress = st.MissionCounters and st.MissionCounters[def.key] or 0,
					target = def.target,
				})
			end
		end
	end
end

return Mission
