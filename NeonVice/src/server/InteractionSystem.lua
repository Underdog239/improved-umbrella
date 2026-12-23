--!strict
-- NEON VICE : World interactions & proximity prompts
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local Config = require(ReplicatedStorage.Shared.Config)
local Utils = require(ReplicatedStorage.Shared.Utils)

local Interaction = {}
local C = Config.COLORS
local ctxRef: any = nil
local cooldowns: { [string]: number } = {}
local heistCooldown = 0

local LOOT = {
	{ item = "cash", min = 25, max = 220, weight = 50 },
	{ item = "ammo", min = 1, max = 2,  weight = 20 },
	{ item = "food", min = 1, max = 2,  weight = 15 },
	{ item = "contraband", min = 1, max = 1, weight = 10 },
	{ item = "weapon", min = 1, max = 1, weight = 5 },
}

local function rollLoot(rng: Random)
	local total = 0
	for _, l in ipairs(LOOT) do total += l.weight end
	local r = rng:NextNumber() * total
	for _, l in ipairs(LOOT) do
		r -= l.weight
		if r <= 0 then return l end
	end
	return LOOT[1]
end

local function totalContraband(st: any): number
	local total = 0
	for name, qty in pairs(st.Inventory or {}) do
		local info = Config.ITEMS[name]
		if info and info.tag == "contraband" then total += qty end
	end
	return total
end

local function getAnchor(id: any): BasePart?
	for _, a in ipairs(ctxRef.System("World"):GetInteractables()) do
		if a:GetAttribute("Id") == id then return a end
	end
	return nil
end

local function setupPrompts()
	local anchors = ctxRef.System("World"):GetInteractables()
	for _, a in ipairs(anchors) do
		local kind = a:GetAttribute("Kind") or "shop"
		local id = a:GetAttribute("Id") or a.Name
		local label = a:GetAttribute("Label") or "Interact"
		local keyName = a:GetAttribute("Key") or "E"
		local key = Enum.KeyCode[keyName] or Enum.KeyCode.E
		local hold = if kind == "bank" then 1.5 elseif kind == "customs" then 0.5 else 0
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "ActPrompt"
		prompt.ActionText = label
		prompt.ObjectText = kind:upper()
		prompt.KeyCode = key
		prompt.HoldDuration = hold
		prompt.MaxActivationDistance = if kind == "district" then 26 else 12
		prompt.RequiresLineOfSight = false
		prompt.Parent = a
		prompt.Triggered:Connect(function(player: Player)
			Interaction:Handle(player, kind, id, nil)
		end)
	end
end

function Interaction.Init(ctx)
	ctxRef = ctx
	setupPrompts()
end

function Interaction:Handle(player: Player, kind: string, id: any, payload: any)
	local st = ctxRef.State(player)
	if not st then return end
	local now = os.clock()
	local cdKey = kind .. ":" .. tostring(id)
	if (cooldowns[cdKey] or 0) > now then
		ctxRef.Notify(player, "Not ready yet...", "warn")
		return
	end

	if kind == "dumpster" then
		cooldowns[cdKey] = now + 35
		local loot = rollLoot(ctxRef.rng)
		if loot.item == "cash" then
			local amt = ctxRef.rng:NextInteger(loot.min, loot.max)
			ctxRef.GiveMoney(player, amt, "dumpster")
			ctxRef.Notify(player, "Dumpster diving: found $" .. amt .. " in a soggy envelope!", "money")
		elseif loot.item == "ammo" then
			st.Inventory.Ammo = (st.Inventory.Ammo or 0) + loot.max
			ctxRef.Notify(player, "Found " .. loot.max .. " boxes of ammo!", "info")
		elseif loot.item == "food" then
			st.Inventory.Burger = (st.Inventory.Burger or 0) + 1
			ctxRef.Notify(player, "Found an (almost) edible burger.", "info")
		elseif loot.item == "contraband" then
			local item = Utils.pick(ctxRef.rng, { "Avocado", "CoffeeBean", "PhoneCharger", "MysteryFruit" })
			st.Inventory[item] = (st.Inventory[item] or 0) + 1
			ctxRef.Notify(player, "Found a smuggled " .. item .. "! Sell it in the capital.", "money")
		else
			local weapon = Utils.pick(ctxRef.rng, { "Bat", "Knife", "Molotov", "Pistol" })
			st.Weapons[weapon] = { ammo = Config.WEAPONS[weapon].ammo }
			ctxRef.System("Combat"):SyncTools(player)
			ctxRef.Notify(player, "Jackpot! Found a " .. weapon .. " in the alley.", "money")
		end
		ctxRef.Track(player, "dumpster", 1)
		if ctxRef.rng:NextNumber() < 0.12 then
			local root = Utils.rootOf(player.Character)
			if root then
				local crim = ctxRef.System("NPC").Spawn("criminal", Config.SETTLEMENTS[1], root.Position + Vector3.new(8, 2, 8))
				crim.Aggro[player.UserId] = true
				crim.State = "fight"
				ctxRef.System("NPC").Say(crim, "That's MY dumpster! Hand it over!")
			end
		end

	elseif kind == "atm" then
		if st.Money >= 500 then
			ctxRef.Charge(player, 500, "transfer")
			st.Bank = (st.Bank or 0) + 500
			ctxRef.Notify(player, "Deposited $500 into your bank account.", "money")
		elseif (st.Bank or 0) > 0 then
			local take = math.min(500, st.Bank)
			st.Bank -= take
			st.Money += take
			ctxRef.Notify(player, "Withdrew $" .. take .. ".", "money")
		else
			ctxRef.Notify(player, "No cash or savings.", "warn")
		end
		ctxRef.Emit(player, "money", { money = math.floor(st.Money), bank = math.floor(st.Bank) })

	elseif kind == "shop" then
		ctxRef.Emit(player, "openPhone", { tab = "Shop" })
		ctxRef.Notify(player, "Shop menu opened on your phone.", "info")

	elseif kind == "house" then
		if ctxRef.rng:NextNumber() < 0.25 then
			local root = Utils.rootOf(player.Character)
			if root then
				local n = ctxRef.System("NPC").Spawn(Utils.pick(ctxRef.rng, { "dealer", "criminal", "civilian" }), Config.SETTLEMENTS[1], root.Position + Vector3.new(5, 2, 5))
				ctxRef.System("NPC").Say(n, "Yeah? What do you want?")
			end
		else
			ctxRef.Notify(player, "Nobody answers. The neon hum echoes down the street.", "info")
		end

	elseif kind == "district" then
		local anch = getAnchor(id)
		local data = anch and ctxRef.HttpService:JSONDecode(anch:GetAttribute("Data") or "{}") or { name = tostring(id) }
		ctxRef.Notify(player, "Entering " .. (data.name or tostring(id)) .. " — " .. ctxRef.System("NPC").GetCount() .. " locals on the grid.", "info")

	elseif kind == "bail" then
		if st.Jailed then
			Interaction:Handle(player, "payBail", "jail")
		else
			ctxRef.Notify(player, "Bail desk: Wanted " .. st.Wanted .. "★. Lawyer: $500 via Phone → Legal.", "info")
		end

	elseif kind == "payBail" then
		local res = ctxRef.System("Wanted"):PayBail(player)
		if not res.ok then
			local lawyer = ctxRef.System("Wanted"):Lawyer(player)
			ctxRef.Notify(player, lawyer.ok and "Lawyer bailed you out!" or res.err, lawyer.ok and "info" or "warn")
		end

	elseif kind == "job" then
		ctxRef.Emit(player, "openPhone", { tab = "Jobs" })
		ctxRef.Notify(player, "Job board opened.", "info")

	elseif kind == "bank" then
		if now < heistCooldown then
			ctxRef.Notify(player, "The vault is locked down. Come back later.", "warn")
			return
		end
		ctxRef.Track(player, "bank_heist", 1)
		heistCooldown = now + 120
		local amt = 3200
		ctxRef.GiveMoney(player, amt, "heist")
		ctxRef.AddHeat(player, 5, "bank robbery")
		ctxRef.System("Effects").Spark(Vector3.new(220, 4, -220 + 32), C.NeonYellow, 18)
		ctxRef.System("Vehicle"):DispatchPolice(player, 5)
		ctxRef.Notify(player, "VAULT CRACKED! +$3,200 — all units responding!", "danger")

	elseif kind == "airport" then
		ctxRef.Emit(player, "openPhone", { tab = "Map" })
		ctxRef.Notify(player, "Choose a flight destination on your phone.", "info")

	elseif kind == "smuggler" then
		if not ctxRef.Charge(player, 150, "shop") then
			ctxRef.Notify(player, "Need $150 for a contraband bundle.", "warn")
			return
		end
		local item = Utils.pick(ctxRef.rng, { "Avocado", "CoffeeBean", "Cacao", "RareSneakers", "MysteryFruit" })
		st.Inventory[item] = (st.Inventory[item] or 0) + 1
		ctxRef.Notify(player, "Bought 1x " .. item .. " off the dock. Sneak it past customs!", "money")

	elseif kind == "customs" then
		if totalContraband(st) > 0 then
			if ctxRef.Charge(player, 200, "bribe") then
				ctxRef.Notify(player, "Customs officer pocketed $200. Wave on through.", "info")
			else
				ctxRef.Notify(player, "Customs: declare your goods or pay the $200 'processing fee'.", "warn")
			end
		else
			ctxRef.Notify(player, "Nothing to declare. Drive safely!", "info")
		end

	elseif kind == "gunshop" then
		ctxRef.Emit(player, "openPhone", { tab = "Weapons" })
		ctxRef.Notify(player, "Armory catalog opened.", "info")

	elseif kind == "printershop" then
		if not ctxRef.Charge(player, 3500, "purchase") then
			ctxRef.Notify(player, "Money printer costs $3,500.", "warn")
			return
		end
		st.Inventory.Printer = (st.Inventory.Printer or 0) + 1
		ctxRef.Notify(player, "Printer bought! Use it from Phone → Items to place it.", "money")

	elseif kind == "landmark" then
		local anch = getAnchor(id)
		local data = anch and ctxRef.HttpService:JSONDecode(anch:GetAttribute("Data") or "{}") or { id = id }
		local lid = data.id or id
		if lid == "parliament" or lid == "courthouse" then
			ctxRef.Emit(player, "openPhone", { tab = "Vote" })
		elseif lid == "police_hq" then
			ctxRef.Emit(player, "openPhone", { tab = "Jobs" })
		elseif lid == "hospital" then
			if ctxRef.Charge(player, 90, "medical") then
				ctxRef.System("Combat"):Heal(player, 100)
				ctxRef.Notify(player, "Treated at St. Lumina. Full health!", "info")
			else
				ctxRef.Notify(player, "Treatment costs $90.", "warn")
			end
		elseif lid == "school" then
			st.Education = math.min(5, (st.Education or 0) + 1)
			ctxRef.GiveMoney(player, 80, "study")
			ctxRef.Notify(player, "Attended class! Education level " .. st.Education .. " (+8% job pay).", "info")
		elseif lid == "club" then
			cooldowns[cdKey] = now + 60
			if ctxRef.Charge(player, 75, "club") then
				ctxRef.System("Combat"):Heal(player, 40)
				ctxRef.System("Effects").Spark(a.Position, C.NeonPink, 14)
				ctxRef.Notify(player, "VIP access! Neon lights, good vibes, +40 HP.", "info")
			else
				ctxRef.Notify(player, "VIP cover is $75.", "warn")
			end
		elseif lid == "docks" then
			Interaction:Handle(player, "smuggler", id)
		elseif lid == "gunshop" then
			Interaction:Handle(player, "gunshop", id)
		elseif lid == "airport" then
			Interaction:Handle(player, "airport", id)
		else
			ctxRef.Notify(player, "Welcome to " .. (data.name or lid) .. ".", "info")
		end

	elseif kind == "horn" then
		ctxRef.Broadcast("horn", { by = player.Name, pos = Utils.rootOf(player.Character) and Utils.rootOf(player.Character).Position or Vector3.zero })

	elseif kind == "flyUp" or kind == "flyDown" then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local seat = hum and hum.SeatPart
		if seat and seat:IsA("VehicleSeat") then
			local v = ctxRef.System("Vehicle").Get(seat.Parent:GetAttribute("VehicleId"))
			if v then v[kind == "flyUp" and "FlyUp" or "FlyDown"] = (payload == true) end
		end
	end
end

return Interaction
