--!strict
-- NEON VICE : Server orchestrator
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage.Shared.Config)
local Utils = require(ReplicatedStorage.Shared.Utils)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local RE_Event = Remotes:WaitForChild("RE_Event")
local RE_Camera = Remotes:WaitForChild("RE_Camera")
local RE_Weapon = Remotes:WaitForChild("RE_Weapon")
local RE_Prompt = Remotes:WaitForChild("RE_Prompt")
local RE_Dialogue = Remotes:WaitForChild("RE_Dialogue")
local RF_API = Remotes:WaitForChild("RF_API")

local S = ServerScriptService
local function load(name: string)
	return require(S:WaitForChild(name))
end

local rng = Random.new(Config.SEED)

local ctx = {
	rng = rng,
	Config = Config,
	Utils = Utils,
	HttpService = HttpService,
	Remotes = {
		Event = RE_Event,
		Camera = RE_Camera,
		Weapon = RE_Weapon,
		Prompt = RE_Prompt,
		Dialogue = RE_Dialogue,
		API = RF_API,
	},
	Systems = {},
	PlayerStates = {}, -- Player -> state table (owned by PlayerData)
	World = nil,
	StartClock = os.clock(),
}

function ctx.Emit(player: Player?, kind: string, data: any?)
	if not player then return end
	RE_Event:FireClient(player, { kind = kind, data = data })
end

function ctx.Broadcast(kind: string, data: any?, except: Player?)
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= except then
			RE_Event:FireClient(p, { kind = kind, data = data })
		end
	end
end

function ctx.State(player: Player)
	return ctx.PlayerStates[player]
end

function ctx.GiveMoney(player: Player, amount: number, reason: string?)
	local st = ctx.State(player)
	if not st or amount == 0 then return end
	local taxRate = ctx.System("Government").TaxRate or 0
	-- Income tax on positive earnings (not on transfers/bail refunds)
	local net = amount
	if amount > 0 and reason ~= "transfer" and reason ~= "refund" and reason ~= "bail_return" then
		local tax = math.floor(amount * taxRate / 100)
		if tax > 0 then
			st.Money = st.Money + (amount - tax)
			ctx.System("Government"):CollectTax(tax, player, reason or "income")
			net = amount - tax
		else
			st.Money = st.Money + amount
		end
		st.TotalEarned = (st.TotalEarned or 0) + amount
		st.TaxesPaid = (st.TaxesPaid or 0) + (amount - net)
	else
		st.Money = st.Money + amount
	end
	ctx.Emit(player, "money", { money = math.floor(st.Money), delta = amount, reason = reason or "" })
end

function ctx.Charge(player: Player, amount: number, reason: string?): boolean
	local st = ctx.State(player)
	if not st or st.Money < amount then return false end
	st.Money = st.Money - amount
	if reason == "purchase" or reason == "shop" then
		ctx.System("Government"):CollectTax(math.floor(amount * (ctx.System("Government").TaxRate or 0) / 100), player, "sales")
	end
	ctx.Emit(player, "money", { money = math.floor(st.Money), delta = -amount, reason = reason or "" })
	return true
end

function ctx.AddHeat(player: Player, amount: number, reason: string?)
	local wanted = ctx.System("Wanted")
	if wanted then wanted:AddHeat(player, amount, reason or "crime") end
end

function ctx.Track(player: Player?, key: string, amount: number?)
	if not player then return end
	local mission = ctx.Systems["Mission"]
	if mission then mission:Track(player, key, amount) end
end

function ctx.System(name: string)
	return ctx.Systems[name]
end

function ctx.Notify(player: Player?, text: string, kind: string?)
	if not player then return end
	ctx.Emit(player, "notify", { text = text, kind = kind or "info" })
end

-- Track camera CFrames from clients so NPC spawning avoids player view
ctx.CameraFrames = {}
RE_Camera.OnServerEvent:Connect(function(player: Player, cf: CFrame)
	if typeof(cf) == "CFrame" then
		local pos = cf.Position
		if pos.Magnitude < 10000 then
			ctx.CameraFrames[player] = cf
		end
	end
end)

RE_Prompt.OnServerEvent:Connect(function(player: Player, kind: string, id: any, payload: any)
	local interaction = ctx.System("Interaction")
	if interaction then interaction:Handle(player, kind, id, payload) end
end)

RE_Dialogue.OnServerEvent:Connect(function(player: Player, npcId: string, text: string)
	local npcs = ctx.System("NPC")
	if npcs then npcs:ReplyToPlayer(player, npcId, text) end
end)

RE_Weapon.OnServerEvent:Connect(function(player: Player, weaponName: string, origin: Vector3, direction: Vector3, targetPos: Vector3?)
	local combat = ctx.System("Combat")
	if combat then combat:HandleFire(player, weaponName, origin, direction, targetPos) end
end)

RF_API.OnServerInvoke = function(player: Player, req: any)
	if type(req) ~= "table" or type(req.action) ~= "string" then return { ok = false, err = "bad request" } end
	local ok, result = pcall(function()
		return ctx:DispatchAPI(player, req.action, req)
	end)
	if not ok then
		warn("[NeonVice] API " .. req.action .. " error: " .. tostring(result))
		return { ok = false, err = tostring(result) }
	end
	if type(result) ~= "table" then return { ok = true, data = result } end
	return result
end

function ctx:DispatchAPI(player: Player, action: string, req: any)
	local st = ctx.State(player)
	if action == "ping" then
		return { ok = true, data = { time = os.clock() - ctx.StartClock, version = Config.VERSION } }
	end

	if action == "getPhone" then
		return {
			ok = true,
			data = {
				state = st,
				leaders = ctx.System("Government"):GetSummary(player),
				missions = ctx.System("Mission"):GetMissions(player),
				properties = ctx.System("Economy"):GetPropertyList(player),
				businesses = ctx.System("Economy"):GetBusinessList(player),
				vehicles = ctx.System("Vehicle"):GetOwnedVehicles(player),
				bounties = ctx.System("Government"):GetBounties(),
				playerCount = #Players:GetPlayers(),
				npcCount = ctx.System("NPC"):GetCount(),
				serverTime = os.date("!%H:%M"),
				cutsceneDone = st and st.CutsceneDone or false,
			},
		}
	end

	if action == "cutsceneDone" then
		if st then st.CutsceneDone = true end
		ctx.System("Cutscene"):Finish(player)
		return { ok = true }
	end

	local handlers = {
		buyWeapon      = function() return ctx.System("Economy"):BuyWeapon(player, req.item, req.qty) end,
		buyItem        = function() return ctx.System("Economy"):BuyItem(player, req.item, req.qty) end,
		sellItem       = function() return ctx.System("Economy"):SellItem(player, req.item, req.qty) end,
		useItem        = function() return ctx.System("Economy"):UseItem(player, req.item) end,
		setJob         = function() return ctx.System("Economy"):SetJob(player, req.job) end,
		work           = function() return ctx.System("Economy"):Work(player, req.kind) end,
		buyProperty    = function() return ctx.System("Economy"):BuyProperty(player, req.id) end,
		sellProperty   = function() return ctx.System("Economy"):SellProperty(player, req.id) end,
		buyBusiness    = function() return ctx.System("Economy"):BuyBusiness(player, req.id, req.zone) end,
		manageBusiness = function() return ctx.System("Economy"):ManageBusiness(player, req.id, req.data) end,
		placePrinter   = function() return ctx.System("Economy"):PlacePrinter(player) end,
		collectPrinter = function() return ctx.System("Economy"):CollectPrinter(player, req.id) end,
		spawnVehicle   = function() return ctx.System("Vehicle"):SpawnOwned(player, req.name) end,
		buyVehicle     = function() return ctx.System("Vehicle"):BuyVehicle(player, req.name) end,
		sellVehicle    = function() return ctx.System("Vehicle"):SellVehicle(player, req.name) end,
		callTaxi       = function() return ctx.System("Vehicle"):CallTaxi(player, req.dest) end,
		callAmbulance  = function() return ctx.System("Vehicle"):CallAmbulance(player) end,
		flyTo          = function() return ctx.System("Vehicle"):FlyTo(player, req.dest) end,
		payBail        = function() return ctx.System("Wanted"):PayBail(player) end,
		bribe          = function() return ctx.System("Wanted"):Bribe(player) end,
		vote           = function() return ctx.System("Government"):Vote(player, req.candidate) end,
		nominate       = function() return ctx.System("Government"):Nominate(player, req.candidate) end,
		placeHit       = function() return ctx.System("Government"):PlaceHit(player, req.target, req.amount) end,
		cancelHit      = function() return ctx.System("Government"):CancelHit(player, req.id) end,
		setTax         = function() return ctx.System("Government"):SetTax(player, req.rate) end,
		passLaw        = function() return ctx.System("Government"):PassLaw(player, req.law) end,
		impeach        = function() return ctx.System("Government"):Impeach(player) end,
		missionStart   = function() return ctx.System("Mission"):Start(player, req.id) end,
		missionAbandon = function() return ctx.System("Mission"):Abandon(player) end,
		teleport       = function() return ctx.System("World"):TeleportTo(player, req.dest) end,
		sendMessage    = function() return ctx.System("NPC"):SendMessage(player, req.text) end,
		heal           = function() return ctx.System("Combat"):Heal(player, req.amount) end,
		equip          = function() return ctx.System("Combat"):Equip(player, req.weapon) end,
		reload         = function() return ctx.System("Combat"):Reload(player) end,
		radio          = function() return ctx.System("NPC"):PoliceScanner(player) end,
		claimDrop      = function() return ctx.System("Combat"):ClaimDrop(player, req.id) end,
		lawyer         = function() return ctx.System("Wanted"):Lawyer(player) end,
	}

	local handler = handlers[action]
	if not handler then return { ok = false, err = "unknown action: " .. action } end
	local ok, res = pcall(handler)
	if not ok then return { ok = false, err = tostring(res) } end
	return res
end

-- Track player cameras / view cones for spawn safety
local function isInView(player: Player, pos: Vector3): boolean
	local cf = ctx.CameraFrames[player]
	local char = player.Character
	if not cf and char then
		local root = Utils.rootOf(char)
		if root then
			local look = char:GetAttribute("Look") or Vector3.new(0, 0, -1)
			cf = CFrame.lookAt(root.Position, root.Position + look)
		end
	end
	if not cf then return false end
	local d = pos - cf.Position
	if d.Magnitude > 280 then return false end
	if d.Magnitude < Config.NPC_SPAWN_MIN_DIST then return true end
	local unit = d.Unit
	local look = -cf.LookVector -- CFrame.LookVector points -Z; camera forward is -LookVector in Roblox? Actually camera CFrame look is -Z
	-- In Roblox, CFrame.LookVector is the -Z axis (forward). Camera's CFrame is orientation of camera, so forward = cf.LookVector
	look = cf.LookVector
	return unit:Dot(look) > Config.NPC_VIEW_DOT
end
ctx.IsInView = isInView

Players.PlayerAdded:Connect(function(player: Player)
	task.spawn(function()
		local st = ctx.System("PlayerData"):Load(player)
		ctx.PlayerStates[player] = st
		ctx.System("Cutscene"):Start(player)
		ctx.System("NPC"):OnPlayerAdded(player)
		ctx.System("HUD"):SendFull(player)
	end)
end)

Players.PlayerRemoving:Connect(function(player: Player)
	ctx.CameraFrames[player] = nil
	for _, sys in pairs(ctx.Systems) do
		if type(sys.OnPlayerRemoving) == "function" then
			pcall(sys.OnPlayerRemoving, sys, player)
		end
	end
	ctx.System("PlayerData"):Save(player)
	ctx.PlayerStates[player] = nil
end)

-- Boot all systems
local modules = {
	"WorldBuilder", "PlayerData", "EffectsService", "NPCSystem", "VehicleSystem",
	"CombatSystem", "WantedSystem", "EconomySystem", "GovernmentSystem",
	"InteractionSystem", "MissionSystem", "CutsceneService", "HUDService",
}
local aliases = {
	WorldBuilder = "World", PlayerData = "PlayerData", EffectsService = "Effects",
	NPCSystem = "NPC", VehicleSystem = "Vehicle", CombatSystem = "Combat",
	WantedSystem = "Wanted", EconomySystem = "Economy", GovernmentSystem = "Government",
	InteractionSystem = "Interaction", MissionSystem = "Mission",
	CutsceneService = "Cutscene", HUDService = "HUD",
}

for _, mod in ipairs(modules) do
	local ok, m = pcall(load, mod)
	if ok then
		ctx.Systems[aliases[mod]] = m
		print("[NeonVice] loaded " .. mod)
	else
		warn("[NeonVice] could not load " .. mod .. ": " .. tostring(m))
	end
end

for name, sys in pairs(ctx.Systems) do
	if type(sys.Init) == "function" then
		local ok, err = pcall(sys.Init, sys, ctx)
		if not ok then warn("[NeonVice] Init " .. name .. ": " .. tostring(err)) end
	end
end

for name, sys in pairs(ctx.Systems) do
	if type(sys.Start) == "function" then
		local ok, err = pcall(sys.Start, sys, ctx)
		if not ok then warn("[NeonVice] Start " .. name .. ": " .. tostring(err)) end
	end
end

-- Late joiners already in game (Studio test)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(function()
		ctx.PlayerStates[p] = ctx.System("PlayerData"):Load(p)
		ctx.System("Cutscene"):Start(p)
		ctx.System("NPC"):OnPlayerAdded(p)
		ctx.System("HUD"):SendFull(p)
	end)
end

RunService.Heartbeat:Connect(function(dt)
	for name, sys in pairs(ctx.Systems) do
		if type(sys.Update) == "function" then
			pcall(sys.Update, sys, dt, ctx)
		end
	end
end)

print("[NeonVice] " .. Config.GAME_NAME .. " v" .. Config.VERSION .. " online")
