--!strict
-- NEON VICE : In-game smartphone UI
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Utils = require(ReplicatedStorage.Shared.Utils)

local Phone = {}
local C = Config.COLORS
local client: any = nil
local gui: ScreenGui? = nil
local frame: Frame? = nil
local header: TextLabel? = nil
local scroll: ScrollingFrame? = nil
local open = false
local page = "Home"
local snapshot: any = {}
local hitBox: TextBox? = nil
local listLayout: UIListLayout? = nil

local APPS = {
	{ id = "Home",     icon = "[#]", color = C.NeonPink },
	{ id = "Bank",     icon = "[$]", color = C.NeonGreen },
	{ id = "Jobs",     icon = "[J]", color = C.NeonYellow },
	{ id = "Weapons",  icon = "[W]", color = C.NeonRed },
	{ id = "Shop",     icon = "[S]", color = C.NeonCyan },
	{ id = "Items",    icon = "[I]", color = C.NeonPurple },
	{ id = "Cars",     icon = "[C]", color = C.NeonOrange },
	{ id = "Map",      icon = "[M]", color = C.NeonCyan },
	{ id = "Scanner",  icon = "[R]", color = C.NeonRed },
	{ id = "Vote",     icon = "[V]", color = C.NeonYellow },
	{ id = "Contracts",icon = "[T]", color = C.NeonRed },
	{ id = "Business", icon = "[B]", color = C.NeonPurple },
	{ id = "Property", icon = "[H]", color = C.NeonGreen },
	{ id = "Missions", icon = "[*]", color = C.NeonPink },
	{ id = "Legal",    icon = "[L]", color = C.NeonYellow },
	{ id = "Help",     icon = "[?]", color = C.NeonCyan },
}

local function clear()
	if scroll then
		for _, ch in ipairs(scroll:GetChildren()) do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
	end
end

local function txt(text: string, size: number, color: Color3, bold: boolean?): TextLabel
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, -14, 0, size + 8)
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextColor3 = color
	l.TextSize = size
	l.Font = if bold then Enum.Font.GothamBlack else Enum.Font.GothamMedium
	l.TextWrapped = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Top
	l.Parent = scroll
	return l
end

local function section(title: string)
	return txt("━━ " .. title:upper() .. " ━━", 16, C.NeonPink, true)
end

local function btn(labelText: string, color: Color3, callback: () -> (), height: number?)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, -8, 0, height or 34)
	b.BackgroundColor3 = Color3.fromRGB(28, 24, 52)
	b.BorderSizePixel = 1
	b.BorderColor3 = color
	b.TextColor3 = color
	b.Text = labelText
	b.TextSize = 13
	b.Font = Enum.Font.GothamBold
	b.TextWrapped = true
	b.Parent = scroll
	b.MouseButton1Click:Connect(function()
		callback()
		task.delay(0.25, function() Phone:Refresh() end)
	end)
	return b
end

local function row(titleText: string, subText: string, color: Color3?)
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, -8, 0, 48)
	f.BackgroundColor3 = Color3.fromRGB(22, 20, 42)
	f.BorderSizePixel = 1
	f.BorderColor3 = color or Color3.fromRGB(60, 54, 96)
	f.Parent = scroll
	local a = Instance.new("TextLabel")
	a.Size = UDim2.new(1, -12, 0, 22)
	a.Position = UDim2.new(0, 8, 0, 3)
	a.BackgroundTransparency = 1
	a.Text = titleText
	a.TextColor3 = color or Color3.fromRGB(235, 240, 255)
	a.TextSize = 14
	a.Font = Enum.Font.GothamBold
	a.TextXAlignment = Enum.TextXAlignment.Left
	a.TextWrapped = true
	a.Parent = f
	local s = Instance.new("TextLabel")
	s.Size = UDim2.new(1, -12, 0, 20)
	s.Position = UDim2.new(0, 8, 0, 25)
	s.BackgroundTransparency = 1
	s.Text = subText
	s.TextColor3 = Color3.fromRGB(165, 175, 205)
	s.TextSize = 11
	s.Font = Enum.Font.Gotham
	s.TextXAlignment = Enum.TextXAlignment.Left
	s.TextWrapped = true
	s.Parent = f
	return f
end

local function action(actionName: string, payload: any?, successMsg: string?)
	local res = client.Request(actionName, payload)
	if res.ok then
		if successMsg then client.HUD:Notify(successMsg, "money") end
	elseif res.err then
		client.HUD:Notify(res.err, "warn")
	end
	Phone:Refresh()
	return res
end

local function navButton(labelText: string, target: string, color: Color3)
	btn("← " .. labelText, color, function() page = target; Phone:Render() end, 30)
end

-- ======================= PAGES =======================
local function renderHome()
	local h = section("NEON VICE OS v" .. Config.VERSION)
	h.Position = UDim2.new(0, 0, 0, 4)
	local info = txt("Cash " .. Utils.formatMoney(snapshot.state and snapshot.state.Money or 0) .. "  •  Job: " .. (snapshot.state and snapshot.state.Job or "Unemployed"), 13, C.NeonGreen)
	info.Position = UDim2.new(0, 0, 0, 42)
	local cols = 3
	local tileW = 104
	local tileH = 78
	for i, app in ipairs(APPS) do
		if app.id ~= "Home" then
			local col = (i - 1) % cols
			local r = math.floor((i - 1) / cols)
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(0, tileW, 0, tileH)
			b.Position = UDim2.new(0, 6 + col * (tileW + 6), 0, 86 + r * (tileH + 6))
			b.BackgroundColor3 = Color3.fromRGB(24, 20, 46)
			b.BorderSizePixel = 1
			b.BorderColor3 = app.color
			b.TextColor3 = app.color
			b.Text = app.icon .. "\n" .. app.id:upper()
			b.TextScaled = true
			b.Font = Enum.Font.GothamBlack
			b.Parent = scroll
			b.MouseButton1Click:Connect(function()
				page = app.id
				Phone:Refresh()
			end)
		end
	end
	-- spacer for layout
	local spacer = Instance.new("Frame")
	spacer.Size = UDim2.new(1, 0, 0, math.ceil((#APPS - 1) / cols) * (tileH + 6) + 92)
	spacer.BackgroundTransparency = 1
	spacer.Parent = scroll
end

local function renderBank()
	navButton("Home", "Home", C.NeonPink)
	section("BANK & TAXES")
	local st = snapshot.state or {}
	row("Cash on hand", Utils.formatMoney(st.Money or 0), C.NeonGreen)
	row("Bank savings", Utils.formatMoney(st.Bank or 0), C.NeonCyan)
	row("Tax rate", tostring(snapshot.leaders and snapshot.leaders.taxRate or 0) .. "%", C.NeonYellow)
	row("Taxes paid", Utils.formatMoney(st.TaxesPaid or 0), C.NeonOrange)
	row("Treasury", Utils.formatMoney(snapshot.leaders and snapshot.leaders.treasury or 0), C.NeonPurple)
	txt("Deposit or withdraw $500 at any ATM (green screen) in the streets.", 12, Color3.fromRGB(180, 190, 220))
	btn("⚖ Call Lawyer ($500)", C.NeonYellow, function() action("lawyer", nil, "Lawyer contacted") end)
end

local function renderJobs()
	navButton("Home", "Home", C.NeonPink)
	section("JOB CENTER")
	local st = snapshot.state or {}
	row("Current job", tostring(st.Job):upper() .. "  •  Education Lv." .. tostring(st.Education or 0), C.NeonYellow)
	btn("▶ Work / Clock Shift", C.NeonGreen, function() action("work", { kind = "shift" }) end)
	for name, info in pairs(Config.JOBS) do
		if name ~= "PrimeMinister" then
			local cur = st.Job == name
			row(name .. (info.gov and "  [GOV]" or "") .. (cur and "  ✓" or ""), "$" .. info.pay .. "/shift  •  " .. info.desc, cur and C.NeonGreen or nil)
			if not cur then
				btn("Apply: " .. name, C.NeonCyan, function() action("setJob", { job = name }, "Hired as " .. name) end, 26)
			end
		end
	end
end

local function renderWeapons()
	navButton("Home", "Home", C.NeonPink)
	section("IRON & NEON ARMORY")
	local st = snapshot.state or {}
	btn("↻ Reload Equipped Weapon [R]", C.NeonCyan, function() action("reload") end)
	btn("+ Buy Ammo Box ($60)", C.NeonYellow, function() action("buyItem", { item = "Ammo" }, "Ammo bought") end)
	for name, info in pairs(Config.WEAPONS) do
		local owned = st.Weapons and st.Weapons[name]
		local line = "DMG " .. info.damage .. "  •  " .. (info.ammo > 0 and (info.ammo .. " rounds") or "melee/throw") .. "  •  Heat " .. info.heat
		row(name .. (owned and "  [OWNED]" or ""), line, owned and C.NeonGreen or nil)
		if owned then
			btn("Equip " .. name, C.NeonPink, function() action("equip", { weapon = name }) end, 26)
		elseif info.price > 0 then
			btn("Buy " .. name .. " — $" .. info.price, C.NeonCyan, function() action("buyWeapon", { item = name }, "Bought " .. name) end, 26)
		end
	end
end

local function renderShop()
	navButton("Home", "Home", C.NeonPink)
	section("SHOP & SMUGGLING MARKET")
	txt("Contraband sells for 8x more inside Neon Vice City. Avoid customs at x=-800!", 12, C.NeonYellow)
	for name, info in pairs(Config.ITEMS) do
		row(name .. "  [" .. info.tag .. "]", "Buy $" .. info.buy .. (info.sell > 0 and ("  •  Sell up to $" .. info.sell) or "") .. "  •  " .. info.desc,
			if info.tag == "contraband" then C.NeonRed else C.NeonCyan)
		btn("Buy 1x " .. name .. " ($" .. info.buy .. ")", C.NeonGreen, function() action("buyItem", { item = name }) end, 26)
		if info.sell > 0 then
			btn("Sell 1x " .. name .. " ($" .. info.sell .. ")", C.NeonYellow, function() action("sellItem", { item = name }) end, 26)
		end
	end
end

local function renderItems()
	navButton("Home", "Home", C.NeonPink)
	section("INVENTORY")
	local inv = (snapshot.state or {}).Inventory or {}
	local count = 0
	for name, qty in pairs(inv) do
		if qty > 0 then
			count += 1
			local info = Config.ITEMS[name]
			row(name .. " x" .. qty, info and info.desc or "", info and info.tag == "contraband" and C.NeonRed or nil)
			btn("Use / Equip " .. name, C.NeonCyan, function() action("useItem", { item = name }) end, 26)
			if info and info.sell > 0 then
				btn("Sell 1x " .. name, C.NeonYellow, function() action("sellItem", { item = name }) end, 26)
			end
		end
	end
	if count == 0 then txt("Inventory empty.", 13, Color3.fromRGB(160, 170, 200)) end
end

local function renderCars()
	navButton("Home", "Home", C.NeonPink)
	section("GARAGE & TRANSPORT")
	local st = snapshot.state or {}
	local owned = st.Vehicles or {}
	for name, cfg in pairs(Config.VEHICLES) do
		if cfg.price > 0 then
			local has = owned[name]
			row(name .. (has and "  [OWNED]" or ""), "Top speed " .. cfg.speed .. "  •  " .. cfg.seats .. " seats", has and C.NeonGreen or C.NeonCyan)
			if has then
				btn("🚗 Spawn " .. name, C.NeonPink, function() action("spawnVehicle", { name = name }, name .. " spawned!") end, 26)
			else
				btn("Buy " .. name .. " — $" .. cfg.price, C.NeonYellow, function() action("buyVehicle", { name = name }, "Vehicle purchased") end, 26)
			end
		end
	end
	section("SERVICES")
	btn("🚕 Call Taxi ($65)", C.NeonYellow, function() action("callTaxi", { dest = "capital" }, "Taxi dispatched") end)
	btn("🚑 Call Ambulance ($120)", C.NeonGreen, function() action("callAmbulance", nil, "Ambulance dispatched") end)
	txt("TIP: Plant C4 on a car from your weapon wheel — any crash makes a huge explosion & fire!", 12, C.NeonOrange)
end

local function renderMap()
	navButton("Home", "Home", C.NeonPink)
	section("CITY MAP & TRAVEL")
	for _, s in ipairs(Config.SETTLEMENTS) do
		row(s.name .. "  [" .. s.kind .. "]", "Settlement • " .. s.population .. " locals", if s.kind == "capital" then C.NeonPink else C.NeonCyan)
		btn("📍 Drive / Teleport to " .. s.name, C.NeonCyan, function() action("teleport", { dest = s.id }, "Arrived at " .. s.name) end, 26)
		btn("✈ Fly from Airport ($180) → " .. s.name, C.NeonYellow, function() action("flyTo", { dest = s.id }) end, 26)
	end
	section("LANDMARKS")
	for _, lm in ipairs(Config.LANDMARKS) do
		btn("➤ " .. lm.name, C.NeonPurple, function() action("teleport", { dest = lm.id }) end, 28)
	end
end

local function renderScanner()
	navButton("Home", "Home", C.NeonPink)
	section("POLICE SCANNER")
	local res = client.Request("radio")
	if res.ok and res.data and res.data.calls then
		if #res.data.calls == 0 then txt("All clear. No active warrants or contracts.", 13, C.NeonGreen)
		else
			for _, call in ipairs(res.data.calls) do row("📻 " .. call, "Live dispatch", C.NeonRed) end
		end
	else
		txt(res.err or "Scanner unavailable", 13, C.NeonYellow)
		btn("Buy Radio ($350)", C.NeonCyan, function() action("buyItem", { item = "Radio" }) end)
	end
end

local function renderVote()
	navButton("Home", "Home", C.NeonPink)
	section("PARLIAMENT & ELECTIONS")
	local gov = snapshot.leaders or {}
	row("PRIME MINISTER", tostring(gov.pmName or "Victor Vale (NPC)"), C.NeonYellow)
	row("Tax rate", tostring(gov.taxRate or 0) .. "%" .. (gov.isTaxHoliday and " [HOLIDAY]" or ""), C.NeonGreen)
	row("Next election", tostring(gov.electionIn or 0) .. "s", C.NeonCyan)
	row("Treasury", Utils.formatMoney(gov.treasury or 0), C.NeonPurple)
	row("Martial law", gov.martialLaw and "ACTIVE — SWAT DEPLOYED" or "No", gov.martialLaw and C.NeonRed or C.NeonGreen)
	btn("🗳 Vote for YOURSELF", C.NeonGreen, function() action("vote", { candidate = "self" }, "Ballot cast") end)
	btn("🗳 Vote for NPC Victor Vale", C.NeonCyan, function() action("vote", { candidate = 0 }, "Ballot cast") end)
	btn("Nominate Candidate ($500)", C.NeonPurple, function() action("nominate", { candidate = "self" }) end)
	if gov.isPM then
		section("PM POWERS")
		btn("Set Tax 5%", C.NeonGreen, function() action("setTax", { rate = 5 }) end, 28)
		btn("Set Tax 12%", C.NeonYellow, function() action("setTax", { rate = 12 }) end, 28)
		btn("Set Tax 30% (Maximum Greed)", C.NeonRed, function() action("setTax", { rate = 30 }) end, 28)
		btn("Pass: Tax Holiday ($3k)", C.NeonGreen, function() action("passLaw", { law = "Tax Holiday" }) end, 28)
		btn("Pass: Avocado Amnesty ($3k)", C.NeonGreen, function() action("passLaw", { law = "Avocado Amnesty" }) end, 28)
		btn("Pass: Avocado Ban ($3k)", C.NeonRed, function() action("passLaw", { law = "Avocado Ban" }) end, 28)
		btn("Pass: Martial Law ($3k)", C.NeonRed, function() action("passLaw", { law = "Martial Law" }) end, 28)
		btn("🎯 PLACE A HIT (enter name below)", C.NeonRed, function()
			local name = hitBox and hitBox.Text or ""
			if name ~= "" then action("placeHit", { target = name, amount = 2500 }, "Contract issued on " .. name) end
		end, 30)
		hitBox = Instance.new("TextBox")
		hitBox.Size = UDim2.new(1, -8, 0, 32)
		hitBox.BackgroundColor3 = Color3.fromRGB(26, 22, 48)
		hitBox.BorderColor3 = C.NeonRed
		hitBox.TextColor3 = Color3.fromRGB(255, 255, 255)
		hitBox.PlaceholderText = "Target player name..."
		hitBox.Font = Enum.Font.Gotham
		hitBox.TextSize = 14
		hitBox.Parent = scroll
	else
		btn("Vote No Confidence / Impeach PM", C.NeonRed, function() action("impeach") end, 28)
	end
end

local function renderContracts()
	navButton("Home", "Home", C.NeonPink)
	section("ACTIVE HIT CONTRACTS")
	local list = snapshot.bounties or {}
	if #list == 0 then txt("No active contracts. The PM is feeling generous... for now.", 13, C.NeonGreen) end
	for _, b in ipairs(list) do
		row("🎯 " .. b.targetName, "Reward $" .. b.amount .. "  •  Issued by " .. tostring(b.issuer), C.NeonRed)
		if snapshot.leaders and snapshot.leaders.isPM then
			btn("Cancel Contract #" .. b.id, C.NeonYellow, function() action("cancelHit", { id = b.id }) end, 26)
		end
	end
	txt("Eliminate a marked player to collect the treasury bounty.", 12, Color3.fromRGB(180, 190, 220))
end

local function renderBusiness()
	navButton("Home", "Home", C.NeonPink)
	section("YOUR BUSINESSES")
	local list = snapshot.businesses or {}
	for _, b in ipairs(list) do
		if b.owned then
			row(b.name .. "  [" .. b.zone .. "]", "Earned: $" .. math.floor(b.earned or 0) .. "  •  Stock: " .. tostring(b.stock or 0), C.NeonGreen)
			btn("💰 Collect Revenue", C.NeonGreen, function() action("manageBusiness", { id = b.id, data = { action = "collect" } }) end, 26)
			btn("📦 Restock ($180)", C.NeonCyan, function() action("manageBusiness", { id = b.id, data = { action = "restock" } }) end, 26)
		else
			row(b.name, "$" .. b.price .. "  •  ~$" .. b.income .. "/cycle  •  " .. b.desc, C.NeonPurple)
			btn("Buy " .. b.name .. " ($" .. b.price .. ")", C.NeonYellow, function() action("buyBusiness", { id = b.id }) end, 26)
		end
	end
end

local function renderProperty()
	navButton("Home", "Home", C.NeonPink)
	section("APARTMENTS & HOUSES")
	for _, p in ipairs(snapshot.properties or {}) do
		row(p.name .. (p.owned and "  ✓ OWNED" or ""), "Price $" .. p.price .. "  •  Upkeep $" .. p.rent .. "/5min", p.owned and C.NeonGreen or C.NeonCyan)
		if p.owned then
			btn("🏠 Travel to " .. p.name, C.NeonCyan, function() action("teleport", { dest = p.area }) end, 26)
			btn("Sell Property (+$1,200)", C.NeonYellow, function() action("sellProperty", { id = p.id }) end, 26)
		else
			btn("Buy " .. p.name .. " ($" .. p.price .. ")", C.NeonGreen, function() action("buyProperty", { id = p.id }) end, 26)
		end
	end
end

local function renderMissions()
	navButton("Home", "Home", C.NeonPink)
	section("MISSION BOARD")
	for _, m in ipairs(snapshot.missions or {}) do
		row((m.done and "✓ " or "") .. m.title, m.desc .. "  •  +$" .. m.reward .. "  [" .. tostring(m.progress or 0) .. "/" .. m.target .. "]",
			if m.done then C.NeonGreen elseif m.active then C.NeonYellow else C.NeonPink)
		if m.active then
			btn("Abandon " .. m.title, C.NeonRed, function() action("missionAbandon", { id = m.id }) end, 24)
		elseif not m.done then
			btn("▶ Start: " .. m.title, C.NeonPink, function() action("missionStart", { id = m.id }) end, 26)
		end
	end
end

local function renderLegal()
	navButton("Home", "Home", C.NeonPink)
	section("LEGAL & WANTED")
	local st = snapshot.state or {}
	row("Wanted level", string.rep("★", st.Wanted or 0) .. string.rep("☆", 5 - (st.Wanted or 0)), (st.Wanted or 0) > 0 and C.NeonRed or C.NeonGreen)
	row("Jail status", st.Jailed and ("JAILED — Bail $" .. tostring(st.Bail)) or "Free", st.Jailed and C.NeonRed or C.NeonGreen)
	row("Arrests / Kills / Deaths", (st.Arrests or 0) .. " / " .. (st.Kills or 0) .. " / " .. (st.Deaths or 0), C.NeonCyan)
	btn("Pay Bail", C.NeonYellow, function() action("payBail") end)
	btn("Hire Lawyer ($500 / $650)", C.NeonCyan, function() action("lawyer") end)
	txt("Cops can be shoved off your back: hit them with Fists/Bat or use the cop's shove interaction.", 12, Color3.fromRGB(180, 190, 220))
end

local function renderHelp()
	navButton("Home", "Home", C.NeonPink)
	section("CONTROLS")
	local controls = {
		"WASD / Move — Walk & sprint",
		"E — Interact with everything (buildings, dumpsters, ATMs, NPCs, vehicles)",
		"P / TAB — Toggle this phone",
		"Left Click — Fire equipped weapon  •  R — Reload",
		"G — Special actions (C4 detonation, Prime Minister assassination)",
		"F — Pick up dropped cash  •  H — Horn",
		"SPACE / SHIFT — Helicopter up / down",
		"ESC — Close phone or dialogue",
		"Talk to NPCs and type back — they respond to jobs, guns, avocado, the PM...",
		"Smuggle avocado from Little Farm / Docks into the capital for big profit!",
		"Crash a car at high speed for explosions and fire. Plant C4 for bomb cars.",
	}
	for _, line in ipairs(controls) do txt("• " .. line, 12, Color3.fromRGB(210, 220, 245)) end
	section("SERVER")
	txt("Players: " .. tostring(snapshot.playerCount or 0) .. "  •  Active NPCs: " .. tostring(snapshot.npcCount or 0), 13, C.NeonCyan)
	txt("NPC density adapts to player count and spawns outside your view.", 12, Color3.fromRGB(170, 180, 210))
end

local PAGES = {
	Home = renderHome, Bank = renderBank, Jobs = renderJobs, Weapons = renderWeapons,
	Shop = renderShop, Items = renderItems, Cars = renderCars, Map = renderMap,
	Scanner = renderScanner, Vote = renderVote, Contracts = renderContracts,
	Business = renderBusiness, Property = renderProperty, Missions = renderMissions,
	Legal = renderLegal, Help = renderHelp,
}

function Phone:Render()
	clear()
	if listLayout then listLayout.Enabled = (page ~= "Home") end
	if header then header.Text = "NEON VICE OS  //  " .. page:upper() end
	local fn = PAGES[page] or renderHome
	pcall(fn)
end

function Phone:Refresh()
	local res = client.Request("getPhone")
	if res.ok and res.data then snapshot = res.data end
	Phone:Render()
end

function Phone:Open(tab: string?)
	if tab and PAGES[tab] then page = tab end
	open = true
	if frame then
		frame.Visible = true
		frame.Position = UDim2.new(1, -24, 1, -24)
		TweenService:Create(frame, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Position = UDim2.new(1, -392, 1, -640),
		}):Play()
	end
	Phone:Refresh()
end

function Phone:Close()
	open = false
	if frame then
		TweenService:Create(frame, TweenInfo.new(0.2), { Position = UDim2.new(1, 20, 1, -24) }):Play()
		task.delay(0.22, function()
			if not open then frame.Visible = false end
		end)
	end
end

function Phone:Toggle()
	if open then Phone:Close() else Phone:Open() end
end

function Phone.Init(c: any)
	client = c
	gui = Instance.new("ScreenGui")
	gui.Name = "NeonVicePhone"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 30
	gui.Parent = c.player:WaitForChild("PlayerGui")

	frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 360, 0, 600)
	frame.Position = UDim2.new(1, 20, 1, -24)
	frame.AnchorPoint = Vector2.new(0, 1)
	frame.BackgroundColor3 = Color3.fromRGB(10, 8, 24)
	frame.BackgroundTransparency = 0.04
	frame.BorderSizePixel = 3
	frame.BorderColor3 = C.NeonPink
	frame.Visible = false
	frame.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 18)
	corner.Parent = frame

	header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, -20, 0, 36)
	header.Position = UDim2.new(0, 10, 0, 8)
	header.BackgroundTransparency = 1
	header.Text = "NEON VICE OS"
	header.TextColor3 = C.NeonCyan
	header.Font = Enum.Font.GothamBlack
	header.TextSize = 16
	header.TextXAlignment = Enum.TextXAlignment.Center
	header.Parent = frame

	local close = Instance.new("TextButton")
	close.Size = UDim2.new(0, 34, 0, 26)
	close.Position = UDim2.new(1, -40, 0, 10)
	close.BackgroundColor3 = Color3.fromRGB(60, 20, 48)
	close.TextColor3 = Color3.fromRGB(255, 255, 255)
	close.Text = "✕"
	close.Font = Enum.Font.GothamBold
	close.TextSize = 14
	close.Parent = frame
	close.MouseButton1Click:Connect(function() Phone:Close() end)

	scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -16, 1, -60)
	scroll.Position = UDim2.new(0, 8, 0, 46)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 5
	scroll.ScrollBarImageColor3 = C.NeonPink
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.Parent = frame
	listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 4)
	listLayout.Parent = scroll
end

return Phone
