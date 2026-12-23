--!strict
-- NEON VICE : Jobs, shops, smuggling, property, businesses, money printers
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(ReplicatedStorage.Shared.Config)
local Utils = require(ReplicatedStorage.Shared.Utils)

local Economy = {}
local C = Config.COLORS
local ctxRef: any = nil
local workCooldown: { [number]: number } = {}
local printers: { [string]: any } = {}
local printerCounter = 0
local customsCooldown: { [number]: number } = {}
local paycheckTimer = 0
local bizTimer = 0

local function isContraband(name: string): boolean
	local item = Config.ITEMS[name]
	return item ~= nil and item.tag == "contraband"
end

local function totalContraband(st: any): number
	local total = 0
	for name, qty in pairs(st.Inventory or {}) do
		if isContraband(name) then total += qty end
	end
	return total
end

function Economy.Init(ctx)
	ctxRef = ctx
end

function Economy:SetJob(player: Player, job: string)
	local st = ctxRef.State(player)
	local cfg = Config.JOBS[job]
	if not st or not cfg then return { ok = false, err = "Unknown job" } end
	if job == "PrimeMinister" then
		return { ok = false, err = "The Prime Minister is chosen by election at Parliament." }
	end
	st.Job = job
	ctxRef.Notify(player, "Job changed to " .. job .. ". " .. cfg.desc, "info")
	-- job starter kit
	if job == "Police" or job == "SWAT" then
		st.Weapons.Pistol = st.Weapons.Pistol or { ammo = 24 }
		st.Weapons.Taser = st.Weapons.Taser or { ammo = 6 }
	elseif job == "Paramedic" then
		st.Inventory.Medkit = (st.Inventory.Medkit or 0) + 2
	elseif job == "Military" then
		st.Weapons.Rifle = st.Weapons.Rifle or { ammo = 30 }
	end
	ctxRef.System("Combat"):SyncTools(player)
	return { ok = true, data = { job = job } }
end

function Economy:Work(player: Player, kind: string?)
	local st = ctxRef.State(player)
	if not st then return { ok = false } end
	local now = os.clock()
	if (workCooldown[player.UserId] or 0) > now then
		return { ok = false, err = "On cooldown. Try again in a few seconds." }
	end
	workCooldown[player.UserId] = now + 12
	local job = st.Job
	local base = Config.JOBS[job] and Config.JOBS[job].pay or 0
	local bonus = 0
	if kind == "patrol" and (job == "Police" or job == "SWAT") then bonus = 45
	elseif kind == "heal" and job == "Paramedic" then bonus = 60
	elseif kind == "teach" and job == "Teacher" then
		st.Education = math.min(5, (st.Education or 0) + 1)
		bonus = 35
	elseif kind == "fare" and (job == "TaxiDriver" or job == "BusDriver") then bonus = 55
	elseif kind == "hustle" then base, bonus = 35, ctxRef.rng:NextInteger(0, 45)
	end
	local pay = math.floor((base + bonus) * (1 + (st.Education or 0) * 0.08))
	if pay <= 0 then return { ok = false, err = "Get a job first (Phone → Jobs)." } end
	ctxRef.GiveMoney(player, pay, "work")
	ctxRef.Notify(player, "Shift complete: +$" .. pay .. " (tax withheld)", "money")
	return { ok = true, data = { pay = pay } }
end

function Economy:BuyWeapon(player: Player, item: string, qty: number?)
	local cfg = Config.WEAPONS[item]
	local st = ctxRef.State(player)
	if not cfg or not st or cfg.price <= 0 then return { ok = false, err = "Invalid weapon" } end
	local count = math.clamp(math.floor(qty or 1), 1, 10)
	local cost = cfg.price * count
	if not ctxRef.Charge(player, cost, "purchase") then
		return { ok = false, err = "Need " .. Utils.formatMoney(cost) }
	end
	if cfg.ammo > 0 then
		st.Weapons[item] = { ammo = cfg.ammo * math.min(count, 3) }
		st.Inventory.Ammo = (st.Inventory.Ammo or 0) + cfg.ammo * count
	else
		st.Weapons[item] = { ammo = 0 }
	end
	ctxRef.System("Combat"):SyncTools(player)
	ctxRef.Notify(player, "Bought " .. count .. "x " .. item .. ". Equip from your phone.", "money")
	return { ok = true, data = { text = "Purchased " .. item } }
end

function Economy:BuyItem(player: Player, item: string, qty: number?)
	local cfg = Config.ITEMS[item]
	local st = ctxRef.State(player)
	if not cfg or not st then return { ok = false, err = "Invalid item" } end
	local count = math.clamp(math.floor(qty or 1), 1, 20)
	local cost = cfg.buy * count
	if not ctxRef.Charge(player, cost, "shop") then return { ok = false, err = "Need " .. Utils.formatMoney(cost) } end
	st.Inventory[item] = (st.Inventory[item] or 0) + count
	ctxRef.Notify(player, "Bought " .. count .. "x " .. item, "money")
	return { ok = true, data = { text = "Bought " .. item } }
end

function Economy:SellItem(player: Player, item: string, qty: number?)
	local cfg = Config.ITEMS[item]
	local st = ctxRef.State(player)
	if not cfg or not st or cfg.sell <= 0 then return { ok = false, err = "Can't sell that here" } end
	local have = st.Inventory[item] or 0
	local count = math.clamp(math.floor(qty or 1), 1, have)
	if count <= 0 then return { ok = false, err = "You don't have any " .. item } end
	local root = Utils.rootOf(player.Character)
	local zone = root and ctxRef.System("World"):GetSettlementAt(root.Position) or { id = "highway" }
	local mult = if isContraband(item) then (if zone.id == "capital" then 1 else 0.42) else 1
	local pay = math.floor(cfg.sell * count * mult)
	st.Inventory[item] = have - count
	ctxRef.GiveMoney(player, pay, "sale")
	if item == "Avocado" and zone.id == "capital" then ctxRef.Track(player, "avocado_sold", count) end
	ctxRef.Notify(player, "Sold " .. count .. "x " .. item .. " for $" .. pay .. (mult < 1 and " (local market)" or ""), "money")
	return { ok = true, data = { pay = pay } }
end

function Economy:UseItem(player: Player, item: string)
	local st = ctxRef.State(player)
	if not st or (st.Inventory[item] or 0) <= 0 then return { ok = false, err = "None in inventory" } end
	local cfg = Config.ITEMS[item]
	if not cfg then return { ok = false } end
	if cfg.tag == "food" then
		st.Inventory[item] -= 1
		local heal = if item == "Burger" then 35 elseif item == "Ramen" then 55 else 100
		ctxRef.System("Combat"):Heal(player, heal)
		ctxRef.Notify(player, "Ate " .. item .. " (+" .. heal .. " HP)", "info")
		return { ok = true, data = { text = "+" .. heal .. " HP" } }
	elseif item == "Ammo" then
		st.Inventory[item] -= 1
		for wname, w in pairs(st.Weapons) do
			local wc = Config.WEAPONS[wname]
			if wc and wc.ammo > 0 then w.ammo = wc.ammo end
		end
		ctxRef.Notify(player, "All weapons reloaded.", "info")
		return { ok = true, data = { text = "Ammo refilled" } }
	elseif item == "Armor" then
		st.Inventory[item] -= 1
		st.Armor = (st.Armor or 0) + 100
		ctxRef.Notify(player, "Body armor equipped (35% damage reduction).", "info")
		return { ok = true, data = { text = "Armor on" } }
	elseif item == "Radio" then
		st.Inventory[item] -= 1
		st.Radio = true
		ctxRef.Notify(player, "Police scanner activated. Check Phone → Scanner.", "info")
		return { ok = true, data = { text = "Scanner on" } }
	elseif item == "Printer" then
		st.Inventory[item] -= 1
		return Economy:PlacePrinter(player)
	end
	return { ok = false, err = "Can't use that directly" }
end

-- ======================= PROPERTIES =======================
function Economy:GetPropertyList(player: Player)
	local st = ctxRef.State(player)
	local owned = st and st.Properties or {}
	local out = {}
	for _, p in ipairs(Config.PROPERTIES) do
		local copy = Utils.deepCopy(p)
		copy.owned = owned[p.id] ~= nil
		table.insert(out, copy)
	end
	return out
end

function Economy:BuyProperty(player: Player, id: string)
	local st = ctxRef.State(player)
	local prop = nil
	for _, p in ipairs(Config.PROPERTIES) do if p.id == id then prop = p break end end
	if not prop or not st then return { ok = false, err = "Unknown property" } end
	if st.Properties[id] then return { ok = false, err = "Already owned" } end
	if not ctxRef.Charge(player, prop.price, "purchase") then return { ok = false, err = "Not enough cash" } end
	st.Properties[id] = { bought = os.clock(), rentPaidUntil = os.clock() + 300 }
	ctxRef.Notify(player, "You now own " .. prop.name .. "! Travel there from Phone → Map.", "money")
	return { ok = true, data = { text = "Property bought" } }
end

function Economy:SellProperty(player: Player, id: string)
	local st = ctxRef.State(player)
	if not st or not st.Properties[id] then return { ok = false, err = "Not owned" } end
	st.Properties[id] = nil
	ctxRef.GiveMoney(player, 1200, "sale")
	return { ok = true, data = { text = "Property sold" } }
end

-- ======================= BUSINESSES =======================
function Economy:GetBusinessList(player: Player)
	local st = ctxRef.State(player)
	local out = {}
	for _, b in ipairs(Config.BUSINESSES) do
		local copy = Utils.deepCopy(b)
		copy.owned = false
		copy.earned = 0
		if st then
			for _, ob in ipairs(st.Businesses) do
				if ob.id == b.id then
					copy.owned = true
					copy.earned = math.floor(ob.earned or 0)
					copy.zone = ob.zone
					copy.item = ob.item
					copy.price = ob.salePrice
					copy.stock = ob.stock
					break
				end
			end
		end
		table.insert(out, copy)
	end
	return out
end

function Economy:BuyBusiness(player: Player, id: string, zone: string?)
	local st = ctxRef.State(player)
	local def = nil
	for _, b in ipairs(Config.BUSINESSES) do if b.id == id then def = b break end end
	if not def or not st then return { ok = false, err = "Unknown business" } end
	for _, b in ipairs(st.Businesses) do if b.id == id then return { ok = false, err = "You already own this business type" } end end
	if not ctxRef.Charge(player, def.price, "purchase") then return { ok = false, err = "Need " .. Utils.formatMoney(def.price) } end
	local root = Utils.rootOf(player.Character)
	local settlement = root and ctxRef.System("World"):GetSettlementAt(root.Position) or Config.SETTLEMENTS[1]
	local z = zone or settlement.id
	local entry = {
		id = def.id, zone = z, earned = 0, salePrice = 25, stock = 20,
		item = if def.id == "restaurant" then "Burger" elseif def.id == "shop" then "Burger" else "Avocado",
		pos = { root and root.Position.X or 0, root and root.Position.Y or 0, root and root.Position.Z or 0 },
	}
	table.insert(st.Businesses, entry)
	ctxRef.Track(player, "business_bought", 1)
	Economy:CreateBusinessSign(player, entry, def.name)
	ctxRef.Notify(player, "Opened " .. def.name .. " in " .. z .. "! Collect revenue from your phone.", "money")
	return { ok = true, data = { text = "Business opened" } }
end

function Economy:CreateBusinessSign(player: Player, entry: any, name: string)
	local pos = Vector3.new(entry.pos[1] + 12, 0, entry.pos[3] + 12)
	local folder = ctxRef.System("World"):GetFolder("Props")
	local pad = Utils.makePart(folder, "Business_" .. player.Name .. "_" .. entry.id, Vector3.new(10, 0.6, 10), CFrame.new(pos.x, 0.3, pos.z), C.NeonPurple, Enum.Material.Concrete, false)
	pad:SetAttribute("BusinessOwner", player.UserId)
	local sign = Utils.makePart(folder, "BusinessSign", Vector3.new(14, 3, 0.5), CFrame.new(pos.x, 10, pos.z + 5), C.NeonYellow, Enum.Material.Neon, true)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.CanvasSize = Vector2.new(400, 90)
	sg.Parent = sign
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = name .. " // " .. player.Name:upper()
	lbl.TextColor3 = C.NeonYellow
	lbl.TextScaled = true
	lbl.Font = Enum.Font.GothamBlack
	lbl.Parent = sg
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = "Collect Business Revenue"
	pr.ObjectText = name
	pr.KeyCode = Enum.KeyCode.E
	pr.HoldDuration = 0
	pr.MaxActivationDistance = 11
	pr.Parent = pad
	pr.Triggered:Connect(function(p: Player)
		if p ~= player then return end
		local amt = math.floor(entry.earned or 0)
		if amt <= 0 then ctxRef.Notify(p, "No revenue yet. Check back in a moment.", "info") return end
		entry.earned = 0
		ctxRef.GiveMoney(p, amt, "business")
		ctxRef.Notify(p, "Collected " .. Utils.formatMoney(amt) .. " from " .. name .. ".", "money")
	end)
end

function Economy:ManageBusiness(player: Player, id: string, data: any)
	local st = ctxRef.State(player)
	if not st or type(data) ~= "table" then return { ok = false } end
	for _, b in ipairs(st.Businesses) do
		if b.id == id then
			if data.action == "collect" then
				local amt = math.floor(b.earned or 0)
				if amt <= 0 then return { ok = false, err = "Nothing to collect yet" } end
				b.earned = 0
				ctxRef.GiveMoney(player, amt, "business")
				return { ok = true, data = { text = "Collected $" .. amt } }
			elseif data.action == "restock" then
				if not ctxRef.Charge(player, 180, "restock") then return { ok = false, err = "Restock costs $180" } end
				b.stock = (b.stock or 0) + 25
				return { ok = true, data = { text = "Restocked" } }
			elseif data.action == "price" then
				b.salePrice = math.clamp(math.floor(tonumber(data.price) or 25), 5, 500)
				return { ok = true, data = { text = "Price set" } }
			end
		end
	end
	return { ok = false, err = "Business not found" }
end

-- ======================= MONEY PRINTERS =======================
function Economy:PlacePrinter(player: Player)
	local root = Utils.rootOf(player.Character)
	if not root then return { ok = false } end
	printerCounter += 1
	local id = "printer_" .. printerCounter
	local pos = root.Position + root.CFrame.LookVector * 5
	local folder = ctxRef.System("World"):GetFolder("Props")
	local p = Utils.makePart(folder, id, Vector3.new(4, 3, 3), CFrame.new(pos.x, 1.5, pos.z), Color3.fromRGB(40, 44, 54), Enum.Material.Metal, false)
	p:SetAttribute("PrinterId", id)
	p:SetAttribute("PrinterOwner", player.UserId)
	local led = Utils.makePart(folder, "PrinterLED", Vector3.new(0.5, 0.5, 0.2), CFrame.new(pos.x, 2.4, pos.z + 1.6), C.NeonGreen, Enum.Material.Neon, true)
	local w = Instance.new("WeldConstraint"); w.Part0 = p; w.Part1 = led; w.Parent = led
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = "Collect Printed Cash"
	pr.ObjectText = "MONEY PRINTER"
	pr.KeyCode = Enum.KeyCode.E
	pr.HoldDuration = 0
	pr.MaxActivationDistance = 10
	pr.Parent = p
	pr.Triggered:Connect(function(p2: Player)
		local inf = printers[id]
		if not inf then return end
		if p2 ~= player then
			-- raid another player's printer
			local take = math.floor(inf.cash * 0.6)
			inf.cash -= take
			ctxRef.GiveMoney(p2, take, "raid")
			ctxRef.AddHeat(p2, 3, "raid")
			ctxRef.Notify(player, "Someone raided your money printer for $" .. take .. "!", "danger")
			return
		end
		local amt = math.floor(inf.cash)
		if amt < 10 then ctxRef.Notify(p2, "Still printing...", "info") return end
		inf.cash = 0
		ctxRef.GiveMoney(p2, amt, "printer")
		ctxRef.Track(p2, "printer_cash", amt)
		ctxRef.Notify(p2, "Collected " .. Utils.formatMoney(amt) .. " from printer.", "money")
	end)
	printers[id] = { id = id, part = p, owner = player, cash = 0, lastHeat = os.clock(), overheatAt = os.clock() + 110 }
	ctxRef.Notify(player, "Money printer placed. It runs hot — watch for cops and fire.", "warn")
	return { ok = true, data = { id = id } }
end

function Economy:CollectPrinter(player: Player, id: string)
	local inf = printers[id]
	if not inf or inf.owner ~= player then return { ok = false } end
	local amt = math.floor(inf.cash)
	inf.cash = 0
	if amt > 0 then ctxRef.GiveMoney(player, amt, "printer") end
	return { ok = true, data = { amount = amt } }
end

function Economy.Update(dt: number, ctx)
	ctxRef = ctx
	paycheckTimer += dt
	bizTimer += dt
	local now = os.clock()

	if paycheckTimer >= 30 then
		paycheckTimer = 0
		for player, st in pairs(ctx.PlayerStates) do
			if st.Job and st.Job ~= "Unemployed" and not st.Jailed then
				local pay = math.floor((Config.JOBS[st.Job].pay or 0) * 1.5)
				if pay > 0 then ctxRef.GiveMoney(player, pay, "paycheck") end
			end
			-- property upkeep / rent (tax)
			for pid, prop in pairs(st.Properties) do
				if prop.rentPaidUntil and now > prop.rentPaidUntil then
					local def = nil
					for _, p in ipairs(Config.PROPERTIES) do if p.id == pid then def = p break end end
					if def then
						ctxRef.Charge(player, def.rent, "rent")
						prop.rentPaidUntil = now + 300
						ctxRef.Notify(player, "Property upkeep: -$" .. def.rent, "warn")
					end
				end
			end
		end
	end

	if bizTimer >= 12 then
		bizTimer = 0
		for player, st in pairs(ctx.PlayerStates) do
			for _, b in ipairs(st.Businesses) do
				local def = nil
				for _, d in ipairs(Config.BUSINESSES) do if d.id == b.id then def = d break end end
				local settlement = nil
				for _, s in ipairs(Config.SETTLEMENTS) do if s.id == b.zone then settlement = s break end end
				local popBonus = settlement and (0.6 + settlement.population / 110) or 1
				local stockFactor = if (b.stock or 0) > 0 then 1 else 0.25
				local earned = math.floor((def and def.income or 50) * popBonus * stockFactor * (0.7 + ctxRef.rng:NextNumber() * 0.6))
				b.earned = (b.earned or 0) + earned
				b.stock = math.max(0, (b.stock or 0) - 1)
			end
		end
	end

	-- printers generate money, overheat, alert police
	for id, inf in pairs(printers) do
		if not inf.part or inf.part.Parent == nil then
			printers[id] = nil
			continue
		end
		inf.cash = math.min(1800, inf.cash + dt * 14)
		if now - inf.lastHeat > 28 and inf.cash > 100 then
			inf.lastHeat = now
			if ctxRef.rng:NextNumber() < 0.22 then
				ctxRef.AddHeat(inf.owner, 2, "illegal printer")
				ctxRef.Notify(inf.owner, "Your money printer is smoking! Police alerted!", "danger")
				ctxRef.System("Effects").Fire(inf.part.Position, 3, 4)
			end
		end
		if now > inf.overheatAt then
			local pos = inf.part.Position
			inf.part:Destroy()
			printers[id] = nil
			ctxRef.System("Effects").Explosion(pos, 16, 40, C.NeonOrange, inf.owner)
			ctxRef.AddHeat(inf.owner, 3, "printer overheat")
			ctxRef.Notify(inf.owner, "Money printer overheated and exploded!", "danger")
		end
	end

	-- customs inspection for smugglers
	for _, player in ipairs(Players:GetPlayers()) do
		local st = ctx.PlayerStates[player]
		local root = Utils.rootOf(player.Character)
		if st and root and totalContraband(st) > 0 then
			local d = Vector3.new(root.Position.X - (-800), 0, root.Position.Z - (-1150)).Magnitude
			if d < 32 and (customsCooldown[player.UserId] or 0) < now then
				customsCooldown[player.UserId] = now + 15
				if ctxRef.rng:NextNumber() < 0.55 then
					local seized = math.min(totalContraband(st), ctxRef.rng:NextInteger(1, 3))
					for _ = 1, seized do
						for name, qty in pairs(st.Inventory) do
							if isContraband(name) and qty > 0 then st.Inventory[name] -= 1 break end
						end
					end
					ctxRef.Charge(player, 250, "fine")
					ctxRef.AddHeat(player, 2, "smuggling")
					ctxRef.Notify(player, "CUSTOMS: " .. seized .. " contraband item(s) seized + $250 fine!", "danger")
				else
					ctxRef.Notify(player, "Customs waved you through. Keep moving.", "info")
				end
			end
		end
	end
end

return Economy
