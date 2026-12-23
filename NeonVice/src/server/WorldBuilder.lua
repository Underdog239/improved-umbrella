--!strict
-- NEON VICE : Procedural open-world generator
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Utils = require(ReplicatedStorage.Shared.Utils)

local World = {}
local C = Config.COLORS
local rng: Random
local root: Folder
local folders: { [string]: Folder } = {}

local shotCount = 0
local function part(name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, parent: Instance?, neon: boolean?): Part
	local p = Utils.makePart(parent or folders.Props, name, size, cf, color, mat, neon)
	shotCount += 1
	return p
end

local function anchor(kind: string, id: string, label: string, pos: Vector3, data: any?, key: Enum.KeyCode?): Part
	local a = Instance.new("Part")
	a.Name = "Anchor_" .. kind .. "_" .. id
	a.Size = Vector3.new(1, 1, 1)
	a.CFrame = CFrame.new(pos)
	a.Anchored = true
	a.CanCollide = false
	a.Transparency = 1
	a:SetAttribute("Kind", kind)
	a:SetAttribute("Id", id)
	a:SetAttribute("Label", label)
	a:SetAttribute("Data", if data then game:GetService("HttpService"):JSONEncode(data) else "")
	a:SetAttribute("Key", if key then key.Name else "E")
	a.Parent = folders.Interactables
	return a
end

local function neonSign(text: string, pos: Vector3, rotY: number, color: Color3, width: number, height: number, parent: Instance?)
	local holder = part("Sign", Vector3.new(width, height, 0.4), CFrame.new(pos) * CFrame.Angles(0, math.rad(rotY), 0), Color3.fromRGB(12, 12, 20), Enum.Material.SmoothPlastic, parent or folders.Props)
	local frame = part("SignGlow", Vector3.new(width + 1, height + 1, 0.25), CFrame.new(pos) * CFrame.Angles(0, math.rad(rotY), 0) * CFrame.new(0, 0, -0.15), color, Enum.Material.Neon, holder, true)
	frame.CanCollide = false

	local sg = Instance.new("SurfaceGui")
	sg.Name = "Text"
	sg.Face = Enum.NormalId.Front
	sg.CanvasSize = Vector2.new(math.max(200, width * 12), math.max(60, height * 12))
	sg.LightInfluence = 0
	sg.Parent = holder
	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.fromScale(1, 1)
	tl.BackgroundTransparency = 1
	tl.Text = text
	tl.TextColor3 = color
	tl.TextScaled = true
	tl.Font = Enum.Font.GothamBlack
	tl.TextStrokeTransparency = 0.2
	tl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	tl.Parent = sg
	return holder
end

local function streetLamp(x: number, z: number, color: Color3, tall: boolean)
	local h = if tall then 22 else 14
	part("LampPole", Vector3.new(0.6, h, 0.6), CFrame.new(x, h / 2, z), Color3.fromRGB(40, 42, 52), Enum.Material.Metal, folders.Props)
	local head = part("LampHead", Vector3.new(2.4, 0.5, 2.4), CFrame.new(x, h + 0.4, z), color, Enum.Material.Neon, folders.Props, true)
	if shotCount % 19 == 0 then
		local l = Instance.new("PointLight")
		l.Color = color
		l.Brightness = 1.1
		l.Range = 34
		l.Parent = head
	end
end

local function trafficLight(x: number, z: number, rotY: number)
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(rotY), 0)
	part("TrafficPole", Vector3.new(0.5, 14, 0.5), cf * CFrame.new(0, 7, 0), Color3.fromRGB(45, 48, 58), Enum.Material.Metal, folders.Props)
	part("TrafficBox", Vector3.new(1.6, 4.5, 1.2), cf * CFrame.new(0, 14, 0), Color3.fromRGB(20, 22, 28), Enum.Material.SmoothPlastic, folders.Props)
	part("TrafficRed", Vector3.new(1.1, 1.1, 0.2), cf * CFrame.new(0, 15.3, 0.7), C.NeonRed, Enum.Material.Neon, folders.Props, true)
	part("TrafficAmber", Vector3.new(1.1, 1.1, 0.2), cf * CFrame.new(0, 14, 0.7), C.NeonYellow, Enum.Material.Neon, folders.Props, true)
	part("TrafficGreen", Vector3.new(1.1, 1.1, 0.2), cf * CFrame.new(0, 12.7, 0.7), C.NeonGreen, Enum.Material.Neon, folders.Props, true)
end

local function tree(x: number, z: number, scale: number?)
	local s = scale or 1
	part("TreeTrunk", Vector3.new(1.4 * s, 7 * s, 1.4 * s), CFrame.new(x, 3.5 * s, z), Color3.fromRGB(74, 52, 38), Enum.Material.Wood, folders.Props)
	local leafColor = Utils.pick(rng, {
		Color3.fromRGB(22, 88, 58), Color3.fromRGB(30, 110, 70), Color3.fromRGB(26, 68, 74),
		Color3.fromRGB(46, 120, 78), Color3.fromRGB(20, 74, 92),
	})
	part("TreeLeaves", Vector3.new(9 * s, 10 * s, 9 * s), CFrame.new(x, 10.5 * s, z), leafColor, Enum.Material.Grass, folders.Props)
end

local function dumpster(x: number, z: number, rotY: number, id: string)
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(rotY), 0)
	part("Dumpster", Vector3.new(6, 4.2, 3.6), cf * CFrame.new(0, 2.1, 0), Color3.fromRGB(38, 62, 58), Enum.Material.Metal, folders.Props)
	part("DumpsterLid", Vector3.new(6.3, 0.4, 3.9), cf * CFrame.new(0, 4.4, 0), Color3.fromRGB(24, 40, 38), Enum.Material.Metal, folders.Props)
	anchor("dumpster", id, "Search Dumpster", Vector3.new(x, 2, z + 3), { id = id })
end

local function crate(x: number, z: number, color: Color3?)
	part("Crate", Vector3.new(3.5, 3.5, 3.5), CFrame.new(x, 1.75, z), color or Color3.fromRGB(84, 62, 44), Enum.Material.Wood, folders.Props)
end

local function atm(x: number, z: number, rotY: number, id: string)
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(rotY), 0)
	part("ATM", Vector3.new(3.2, 6, 2.2), cf * CFrame.new(0, 3, 0), Color3.fromRGB(45, 50, 62), Enum.Material.Metal, folders.Props)
	part("ATMScreen", Vector3.new(2.2, 1.6, 0.2), cf * CFrame.new(0, 4.2, 1.2), C.NeonCyan, Enum.Material.Neon, folders.Props, true)
	anchor("atm", id, "Use ATM / Bank", Vector3.new(x, 2, z + 2), { id = id })
end

local function vending(x: number, z: number, rotY: number, color: Color3)
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(rotY), 0)
	part("Vending", Vector3.new(3, 5.5, 2), cf * CFrame.new(0, 2.75, 0), Color3.fromRGB(30, 34, 48), Enum.Material.SmoothPlastic, folders.Props)
	part("VendingGlow", Vector3.new(2.1, 3.2, 0.2), cf * CFrame.new(0, 3.2, 1.1), color, Enum.Material.Neon, folders.Props, true)
end

local function bench(x: number, z: number, rotY: number)
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(rotY), 0)
	part("BenchSeat", Vector3.new(6, 0.5, 2), cf * CFrame.new(0, 1.8, 0), Color3.fromRGB(92, 66, 48), Enum.Material.Wood, folders.Props)
	part("BenchBack", Vector3.new(6, 2, 0.4), cf * CFrame.new(0, 2.8, -0.9), Color3.fromRGB(92, 66, 48), Enum.Material.Wood, folders.Props)
end

local function hydrant(x: number, z: number)
	part("Hydrant", Vector3.new(1.2, 2.8, 1.2), CFrame.new(x, 1.4, z), Color3.fromRGB(220, 50, 50), Enum.Material.Metal, folders.Props)
end

local function roadStrip(x: number, z: number, sx: number, sz: number, elevated: boolean?)
	local y = if elevated then 3 else 0
	part("Road", Vector3.new(sx, 0.5, sz), CFrame.new(x, y - 0.25, z), C.Asphalt, Enum.Material.Concrete, folders.Roads)
	-- lane dashes along longer axis
	local dashColor = Color3.fromRGB(205, 190, 90)
	if sx >= sz then
		for dx = -sx / 2 + 10, sx / 2 - 10, 26 do
			part("Dash", Vector3.new(7, 0.08, 0.6), CFrame.new(x + dx, y + 0.03, z), dashColor, Enum.Material.SmoothPlastic, folders.Roads)
		end
	else
		for dz = -sz / 2 + 10, sz / 2 - 10, 26 do
			part("Dash", Vector3.new(0.6, 0.08, 7), CFrame.new(x, y + 0.03, z + dz), dashColor, Enum.Material.SmoothPlastic, folders.Roads)
		end
	end
	-- sidewalks
	if sx >= sz then
		part("Sidewalk", Vector3.new(sx, 0.7, 6), CFrame.new(x, y + 0.1, z - sz / 2 - 3), C.Sidewalk, Enum.Material.Concrete, folders.Roads)
		part("Sidewalk", Vector3.new(sx, 0.7, 6), CFrame.new(x, y + 0.1, z + sz / 2 + 3), C.Sidewalk, Enum.Material.Concrete, folders.Roads)
	else
		part("Sidewalk", Vector3.new(6, 0.7, sz), CFrame.new(x - sx / 2 - 3, y + 0.1, z), C.Sidewalk, Enum.Material.Concrete, folders.Roads)
		part("Sidewalk", Vector3.new(6, 0.7, sz), CFrame.new(x + sx / 2 + 3, y + 0.1, z), C.Sidewalk, Enum.Material.Concrete, folders.Roads)
	end
end

-- ======================= BUILDINGS =======================
local neonColors = { C.NeonPink, C.NeonCyan, C.NeonPurple, C.NeonYellow, C.NeonGreen, C.NeonOrange }
local shopNames = {
	"RAMEN 24", "AVOCADO EXPRESS", "NEON MART", "CYBER PHARMACY", "MIDNIGHT DINER",
	"PIXEL ARCADE", "LUXE BOUTIQUE", "GUNS & GEAR", "PAWN & LOAN", "SLUSH BAR",
	"NOODLE HOUSE", "SUNSET COFFEE", "VINYL VAULT", "CYBER TATTOO", "HOTEL NOVA",
}
local companyNames = {
	"ARASAKA DYNAMICS", "VOSS INDUSTRIES", "HELIOS BANK", "NEON CABLE", "KIRA BIOTECH",
	"OMNI MEDIA", "SABLE ENERGY", "NOVA MOTORS", "VELVET RECORDS", "AURELIA SHIPPING",
}

local function building(x: number, z: number, w: number, d: number, h: number, style: string, id: string, settlementId: string)
	local cf = CFrame.new(x, 0, z)
	local accent = Utils.pick(rng, neonColors)
	local baseColor = if style == "skyscraper" then Utils.pick(rng, { C.Glass, C.Building, C.BuildingAlt })
		elseif style == "shop" then Utils.pick(rng, { C.BuildingAlt, Color3.fromRGB(52, 44, 64), Color3.fromRGB(38, 46, 62) })
		elseif style == "house" then Utils.pick(rng, { Color3.fromRGB(120, 92, 76), Color3.fromRGB(96, 84, 108), Color3.fromRGB(112, 110, 96) })
		else Utils.pick(rng, { C.Building, C.BuildingAlt })

	local b = part("Building", Vector3.new(w, h, d), cf * CFrame.new(0, h / 2, 0), baseColor, Enum.Material.SmoothPlastic, folders.Buildings)

	-- Neon corner trim / bands
	if style == "skyscraper" then
		local bands = math.clamp(math.floor(h / 22), 2, 8)
		for i = 1, bands do
			local by = (h / (bands + 1)) * i
			part("WindowBand", Vector3.new(w + 0.4, 2.6, d + 0.4), cf * CFrame.new(0, by, 0), Utils.pick(rng, {
				Color3.fromRGB(60, 110, 150), Color3.fromRGB(90, 130, 170), Color3.fromRGB(45, 90, 130),
			}), Enum.Material.Glass, b)
			if i % 2 == 0 then
				part("NeonBand", Vector3.new(w + 0.8, 0.35, d + 0.8), cf * CFrame.new(0, by + 1.6, 0), accent, Enum.Material.Neon, b, true)
			end
		end
		part("Crown", Vector3.new(w + 1.2, 1.4, d + 1.2), cf * CFrame.new(0, h + 0.7, 0), accent, Enum.Material.Neon, b, true)
		if h > 100 then
			part("Spire", Vector3.new(1.2, 26, 1.2), cf * CFrame.new(0, h + 14, 0), accent, Enum.Material.Neon, b, true)
		end
		if rng:NextNumber() < 0.45 then
			neonSign(Utils.pick(rng, companyNames), Vector3.new(x, h - 8, z + d / 2 + 0.6), 0, accent, math.min(w - 6, 26), 5, b)
		end
	elseif style == "shop" then
		part("Awning", Vector3.new(w + 1, 1.2, 4), cf * CFrame.new(0, 11, d / 2 + 2), accent, Enum.Material.Neon, b, true)
		part("ShopWindow", Vector3.new(w - 4, 7, 0.3), cf * CFrame.new(0, 5.5, d / 2 + 0.2), Color3.fromRGB(70, 150, 190), Enum.Material.Glass, b)
		neonSign(Utils.pick(rng, shopNames), Vector3.new(x, 14.5, z + d / 2 + 0.6), 0, accent, math.min(w - 4, 24), 4, b)
		anchor("shop", id, "Enter Shop", Vector3.new(x, 2, z + d / 2 + 5), { id = id, name = "Neon Store", settlement = settlementId })
	elseif style == "house" then
		local roof = part("Roof", Vector3.new(w + 2, 3, d + 2), cf * CFrame.new(0, h + 1.5, 0), Color3.fromRGB(64, 44, 52), Enum.Material.Slate, b)
		roof.CFrame = cf * CFrame.new(0, h + 1.5, 0) * CFrame.Angles(0, 0, math.rad(Utils.pick(rng, { 8, -8, 0 })))
		part("Window1", Vector3.new(3, 3, 0.3), cf * CFrame.new(-w / 4, 6, d / 2 + 0.2), Color3.fromRGB(230, 190, 110), Enum.Material.Neon, b, true)
		part("Window2", Vector3.new(3, 3, 0.3), cf * CFrame.new(w / 4, 6, d / 2 + 0.2), Color3.fromRGB(230, 190, 110), Enum.Material.Neon, b, true)
		anchor("house", id, "Knock on Door", Vector3.new(x, 2, z + d / 2 + 4), { id = id, settlement = settlementId })
	else
		local bands = math.clamp(math.floor(h / 14), 1, 5)
		for i = 1, bands do
			part("WindowRow", Vector3.new(w + 0.3, 2, 0.2), cf * CFrame.new(0, h / (bands + 1) * i, d / 2 + 0.1), Utils.pick(rng, {
				Color3.fromRGB(210, 175, 110), Color3.fromRGB(90, 190, 210), Color3.fromRGB(240, 120, 170),
			}), Enum.Material.Neon, b, true)
		end
		part("RoofTrim", Vector3.new(w + 0.6, 0.5, d + 0.6), cf * CFrame.new(0, h + 0.2, 0), accent, Enum.Material.Neon, b, true)
	end

	return b
end

local function generateSettlement(s)
	local cx, cz, half, grid, block = s.x, s.z, s.half, s.grid, s.block
	local span = grid * block
	local x0, z0 = cx - span / 2, cz - span / 2

	-- district ground pad
	part("DistrictPad", Vector3.new(span + 60, 0.6, span + 60), CFrame.new(cx, -0.3, cz),
		if s.kind == "village" or s.kind == "town" then C.Grass else C.Land, Enum.Material.Concrete, folders.Ground)

	-- grid roads
	for i = 0, grid do
		local x = x0 + i * block
		local z = z0 + i * block
		roadStrip(x, cz, 24, span + 24)
		roadStrip(cx, z, span + 24, 24)
	end

	-- streetlamps + traffic lights + nav nodes along roads
	for i = 0, grid do
		local x = x0 + i * block
		local z = z0 + i * block
		if i % 2 == 0 then
			streetLamp(x + 18, z + 18, Utils.pick(rng, neonColors), s.kind == "capital")
			bench(x - 18, z - 18, 0)
		end
		if s.kind == "capital" or s.kind == "city" then
			trafficLight(x + 15, z + 15, 0)
			if rng:NextNumber() < 0.25 then vending(x - 19, z + 17, 180, Utils.pick(rng, neonColors)) end
			if rng:NextNumber() < 0.2 then atm(x + 19, z - 17, 90, s.id .. "_atm_" .. i) end
		end
		-- nav nodes & car spawn points along roads
		for k = 1, 4 do
			local t = (k - 0.5) / 4
			local nx = Utils.lerp(x0, x0 + span, t)
			local nz = Utils.lerp(z0, z0 + span, t)
			local node = Instance.new("Part")
			node.Name = "NavNode"
			node.Size = Vector3.new(2, 1, 2)
			node.CFrame = CFrame.new(x, 0.5, nz)
			node.Anchored = true
			node.CanCollide = false
			node.Transparency = 1
			node:SetAttribute("Settlement", s.id)
			node.Parent = folders.NavNodes
			local node2 = node:Clone()
			node2.CFrame = CFrame.new(nx, 0.5, z)
			node2.Parent = folders.NavNodes
		end
		for k = 1, 3 do
			local t = (k - 0.5) / 3
			local cp = Instance.new("Part")
			cp.Name = "CarSpawn"
			cp.Size = Vector3.new(2, 1, 2)
			cp.CFrame = CFrame.new(x, 0.5, Utils.lerp(z0, z0 + span, t)) * CFrame.Angles(0, if rng:NextNumber() < 0.5 then 0 else math.rad(180), 0)
			cp.Anchored = true
			cp.CanCollide = false
			cp.Transparency = 1
			cp:SetAttribute("Settlement", s.id)
			cp.Parent = folders.CarSpawns
			local cp2 = cp:Clone()
			cp2.CFrame = CFrame.new(Utils.lerp(x0, x0 + span, t), 0.5, z) * CFrame.Angles(0, math.rad(90), 0)
			cp2.Parent = folders.CarSpawns
		end
	end

	-- fill city blocks
	for gx = 0, grid - 1 do
		for gz = 0, grid - 1 do
			local bx = x0 + gx * block + block / 2
			local bz = z0 + gz * block + block / 2
			local inner = block - 36
			local id = s.id .. "_" .. gx .. "_" .. gz

			-- sidewalks around block
			part("BlockBase", Vector3.new(inner + 8, 0.5, inner + 8), CFrame.new(bx, 0.05, bz), C.Sidewalk, Enum.Material.Concrete, folders.Ground)

			if s.kind == "village" then
				if rng:NextNumber() < 0.18 then
					-- farm plot
					part("Farmland", Vector3.new(inner, 0.6, inner), CFrame.new(bx, 0.3, bz), Color3.fromRGB(82, 58, 38), Enum.Material.Ground, folders.Ground)
					for row = -2, 2 do
						part("CropRow", Vector3.new(inner - 10, 2.4, 4), CFrame.new(bx, 1.5, bz + row * 12), Color3.fromRGB(60, 140, 62), Enum.Material.Grass, folders.Props)
					end
				else
					building(bx, bz, inner - 14, inner - 18, rng:NextInteger(10, 15), "house", id, s.id)
					tree(bx - inner / 2 + 8, bz + inner / 2 - 8, 0.9)
					if rng:NextNumber() < 0.4 then dumpster(bx + inner / 2 - 10, bz - inner / 2 + 8, 0, id .. "_d") end
				end
			else
				-- subdivide block into 1-4 buildings with alleyway gaps
				local splitX = if rng:NextNumber() < 0.55 then 2 else 1
				local splitZ = if rng:NextNumber() < 0.55 then 2 else 1
				local gap = if s.kind == "capital" then 8 else 6
				local cellW = (inner - gap * (splitX - 1)) / splitX
				local cellD = (inner - gap * (splitZ - 1)) / splitZ
				for ix = 0, splitX - 1 do
					for iz = 0, splitZ - 1 do
						local px = bx - inner / 2 + cellW / 2 + ix * (cellW + gap)
						local pz = bz - inner / 2 + cellD / 2 + iz * (cellD + gap)
						local w, d = cellW - 6, cellD - 6
						local style, h
						local roll = rng:NextNumber()
						if s.kind == "capital" then
							if roll < 0.52 then style, h = "skyscraper", rng:NextInteger(65, 210)
							elseif roll < 0.78 then style, h = "midrise", rng:NextInteger(30, 65)
							else style, h = "shop", rng:NextInteger(14, 24) end
						elseif s.kind == "city" then
							if roll < 0.35 then style, h = "skyscraper", rng:NextInteger(42, 95)
							elseif roll < 0.72 then style, h = "midrise", rng:NextInteger(22, 44)
							else style, h = "shop", rng:NextInteger(12, 20) end
						else
							if roll < 0.55 then style, h = "shop", rng:NextInteger(12, 18)
							else style, h = "midrise", rng:NextInteger(16, 30) end
						end
						building(px, pz, w, d, h, style, id .. "_" .. ix .. "_" .. iz, s.id)
					end
				end
				-- alleyway details
				if rng:NextNumber() < 0.65 then
					dumpster(bx + inner / 2 - 6, bz, 90, id .. "_dump")
					crate(bx - inner / 2 + 6, bz + 8)
				end
				if rng:NextNumber() < 0.35 then hydrant(bx - inner / 2 - 5, bz + inner / 2 + 5) end
			end
		end
	end

	-- settlement spawn anchor
	local spawn = Instance.new("Part")
	spawn.Name = "SettlementSpawn"
	spawn.Size = Vector3.new(6, 1, 6)
	spawn.CFrame = CFrame.new(cx + block / 2, 1, cz + block / 2)
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.Transparency = 1
	spawn:SetAttribute("Settlement", s.id)
	spawn.Parent = folders.Spawns

	anchor("district", s.id, "Welcome to " .. s.name, Vector3.new(cx + block / 2, 3, cz + block / 2), { name = s.name, kind = s.kind })
end

-- ======================= HIGHWAYS & WATER =======================
local function buildHighways()
	local order = { "capital", "port", "sunset", "pine", "dust", "bayview", "little", "moss" }
	local byId = {}
	for _, s in ipairs(Config.SETTLEMENTS) do byId[s.id] = s end

	for i = 1, #order - 1 do
		local a, b = byId[order[i]], byId[order[i + 1]]
		-- L-shaped highway with bridge over river/sea
		local midX, midZ = a.x, b.z
		local lenZ = math.abs(a.z - midZ)
		local lenX = math.abs(midX - b.x)
		roadStrip(a.x, (a.z + midZ) / 2, 32, lenZ + 40, false)
		roadStrip((midX + b.x) / 2, b.z, lenX + 40, 32, false)
		-- bridge sections where road crosses river (x = 900) or into sea
		if (a.x < 900 and b.x > 900) or (a.x > 900 and b.x < 900) then
			for bx = 810, 990, 30 do
				part("BridgeDeck", Vector3.new(31, 1.5, 34), CFrame.new(bx, 3.5, b.z), Color3.fromRGB(60, 64, 76), Enum.Material.Concrete, folders.Roads)
				part("BridgeRail", Vector3.new(31, 2, 1), CFrame.new(bx, 5, b.z - 17), C.NeonCyan, Enum.Material.Neon, folders.Roads, true)
				part("BridgeRail", Vector3.new(31, 2, 1), CFrame.new(bx, 5, b.z + 17), C.NeonPink, Enum.Material.Neon, folders.Roads, true)
			end
		end
		for t = 0.15, 0.85, 0.2 do
			local px = Utils.lerp(a.x, b.x, t)
			local pz = Utils.lerp(a.z, b.z, t)
			streetLamp(px + 20, pz + 20, Utils.pick(rng, neonColors), false)
		end
	end
end

local function buildWater()
	-- seabed / whole-map base floor
	part("BaseFloor", Vector3.new(7000, 4, 7000), CFrame.new(0, -10, 0), Color3.fromRGB(14, 22, 30), Enum.Material.Slate, folders.Ground)
	-- whole-world land surface (water sits above with transparency; vehicles detect water zones)
	part("LandSurface", Vector3.new(6800, 2, 6800), CFrame.new(0, -1, 0), Color3.fromRGB(30, 40, 42), Enum.Material.Grass, folders.Ground)

	local function waterRect(x0, z0, x1, z1)
		local w, d = x1 - x0, z1 - z0
		local wpart = part("Water", Vector3.new(w, 0.4, d), CFrame.new((x0 + x1) / 2, 0.35, (z0 + z1) / 2), C.Water, Enum.Material.Glass, folders.Water)
		wpart.CanCollide = false
		wpart.Transparency = 0.28
		wpart.Reflectance = 0.65
		-- neon shoreline
		part("Shore", Vector3.new(w, 0.6, 2), CFrame.new((x0 + x1) / 2, 0.55, z0), C.NeonCyan, Enum.Material.Neon, folders.Water, true)
		return wpart
	end

	local sea = Config.WATER.sea
	waterRect(sea.x0, sea.z0, sea.x1, sea.z1)
	waterRect(Config.WATER.seaEast.x0, Config.WATER.seaEast.z0, Config.WATER.seaEast.x1, Config.WATER.seaEast.z1)
	local river = Config.WATER.river
	waterRect(river.x - river.width / 2, river.z0, river.x + river.width / 2, river.z1)
	for _, lk in ipairs(Config.WATER.lakes) do
		local lake = part("Lake", Vector3.new(lk.rx * 2, 0.4, lk.rz * 2), CFrame.new(lk.x, 0.35, lk.z), Color3.fromRGB(10, 66, 105), Enum.Material.Glass, folders.Water)
		lake.CanCollide = false
		lake.Transparency = 0.3
		lake.Reflectance = 0.6
		part("LakeRim", Vector3.new(lk.rx * 2 + 4, 0.6, lk.rz * 2 + 4), CFrame.new(lk.x, 0.18, lk.z), Color3.fromRGB(65, 78, 76), Enum.Material.Concrete, folders.Water)
	end
	-- river bridges in capital & towns
	for _, bz in ipairs({ -1100, -220, 220, 1250, 1650 }) do
		for bx = 810, 990, 30 do
			part("Bridge", Vector3.new(31, 1.2, 34), CFrame.new(bx, 3.5, bz), Color3.fromRGB(58, 62, 74), Enum.Material.Concrete, folders.Roads)
			part("BridgeGlowL", Vector3.new(31, 1, 0.8), CFrame.new(bx, 4.8, bz - 17), C.NeonPink, Enum.Material.Neon, folders.Roads, true)
			part("BridgeGlowR", Vector3.new(31, 1, 0.8), CFrame.new(bx, 4.8, bz + 17), C.NeonCyan, Enum.Material.Neon, folders.Roads, true)
		end
	end
end

-- ======================= LANDMARKS =======================
local function landmarkBox(id: string, name: string, x: number, z: number, w: number, d: number, h: number, accent: Color3, label: string, data: any?)
	local cf = CFrame.new(x, 0, z)
	part("Landmark_" .. id, Vector3.new(w, h, d), cf * CFrame.new(0, h / 2, 0), Color3.fromRGB(30, 34, 48), Enum.Material.SmoothPlastic, folders.Landmarks)
	part("LandmarkTrim", Vector3.new(w + 1, 1.2, d + 1), cf * CFrame.new(0, h + 0.6, 0), accent, Enum.Material.Neon, folders.Landmarks, true)
	part("LandmarkDoor", Vector3.new(8, 10, 0.5), cf * CFrame.new(0, 5, d / 2 + 0.3), Color3.fromRGB(60, 130, 170), Enum.Material.Glass, folders.Landmarks)
	neonSign(name, Vector3.new(x, h - 4, z + d / 2 + 0.8), 0, accent, math.min(w - 4, 34), 5, folders.Landmarks)
	if label ~= "" then
		anchor("landmark", id, label, Vector3.new(x, 2, z + d / 2 + 5), data or { id = id, name = name })
	end
end

local function buildLandmarks()
	for _, lm in ipairs(Config.LANDMARKS) do
		local accent = Utils.pick(rng, neonColors)
		if lm.kind == "parliament" then
			landmarkBox(lm.id, "PARLIAMENT", lm.x, lm.z, 90, 70, 46, C.NeonYellow, "Parliament / Vote / Prime Minister", lm)
			for col = -2, 2 do
				part("Column", Vector3.new(3, 38, 3), CFrame.new(lm.x + col * 16, 19, lm.z + 38), Color3.fromRGB(200, 195, 185), Enum.Material.Marble, folders.Landmarks)
			end
			part("Dome", Vector3.new(30, 14, 30), CFrame.new(lm.x, 53, lm.z), C.NeonYellow, Enum.Material.Neon, folders.Landmarks, true)
		elseif lm.kind == "police" then
			landmarkBox(lm.id, "POLICE HQ", lm.x, lm.z, 70, 60, 34, C.NeonCyan, "Police Station / Join Police", lm)
			anchor("job", "police_hq", "Apply: Police / SWAT", Vector3.new(lm.x + 42, 2, lm.z + 32), { jobs = { "Police", "SWAT" } })
		elseif lm.kind == "jail" then
			landmarkBox(lm.id, "CORRECTIONAL FACILITY", lm.x, lm.z, 90, 70, 26, C.NeonRed, "Jail: Pay Bail / Visit", lm)
			for i = -3, 3 do
				part("JailBar", Vector3.new(0.5, 18, 0.5), CFrame.new(lm.x + i * 4, 9, lm.z + 36), Color3.fromRGB(170, 175, 185), Enum.Material.Metal, folders.Landmarks)
			end
			anchor("bail", "jail_desk", "Bail Desk / Lawyer", Vector3.new(lm.x + 8, 2, 390), {})
		elseif lm.kind == "hospital" then
			landmarkBox(lm.id, "ST. LUMINA HOSPITAL", lm.x, lm.z, 80, 65, 42, C.NeonGreen, "Hospital / Heal / Paramedic", lm)
			part("CrossV", Vector3.new(3, 14, 1), CFrame.new(lm.x, 24, lm.z + 33), C.NeonGreen, Enum.Material.Neon, folders.Landmarks, true)
			part("CrossH", Vector3.new(14, 3, 1), CFrame.new(lm.x, 24, lm.z + 33), C.NeonGreen, Enum.Material.Neon, folders.Landmarks, true)
			anchor("job", "hospital", "Apply: Paramedic", Vector3.new(lm.x - 44, 2, lm.z + 34), { jobs = { "Paramedic" } })
		elseif lm.kind == "airport" then
			part("Runway", Vector3.new(420, 0.6, 48), CFrame.new(lm.x, 0.1, lm.z), Color3.fromRGB(36, 38, 46), Enum.Material.Asphalt, folders.Landmarks)
			for i = -180, 180, 30 do
				part("RunwayDash", Vector3.new(10, 0.1, 1.5), CFrame.new(lm.x + i, 0.45, lm.z), Color3.fromRGB(240, 230, 140), Enum.Material.SmoothPlastic, folders.Landmarks)
			end
			landmarkBox(lm.id, "AIRPORT TERMINAL", lm.x - 120, lm.z - 70, 100, 60, 28, C.NeonCyan, "Airport / Fly to City", lm)
			anchor("airport", "airport", "Flight Desk (Travel)", Vector3.new(lm.x - 120, 2, lm.z - 36), {})
			part("Helipad", Vector3.new(32, 0.6, 32), CFrame.new(lm.x + 130, 0.2, lm.z - 70), Color3.fromRGB(45, 48, 58), Enum.Material.Concrete, folders.Landmarks)
			neonSign("H", Vector3.new(lm.x + 130, 0.8, lm.z - 70), 0, C.NeonYellow, 10, 10, folders.Landmarks)
		elseif lm.kind == "bank" then
			landmarkBox(lm.id, "CENTRAL RESERVE BANK", lm.x, lm.z, 70, 55, 56, C.NeonYellow, "Bank / Vault (Robbery)", lm)
			anchor("bank", "bank_vault", "Bank / Heist", Vector3.new(lm.x, 2, lm.z + 32), {})
		elseif lm.kind == "school" then
			landmarkBox(lm.id, "VICE CITY ACADEMY", lm.x, lm.z, 80, 55, 22, C.NeonPurple, "School / Classes / Job", lm)
			anchor("job", "school", "Apply: Teacher / Study", Vector3.new(lm.x + 44, 2, lm.z + 30), { jobs = { "Teacher", "Journalist" } })
		elseif lm.kind == "docks" then
			part("DockPier", Vector3.new(120, 2, 80), CFrame.new(lm.x, 0.5, lm.z + 60), Color3.fromRGB(70, 60, 50), Enum.Material.Wood, folders.Landmarks)
			landmarkBox(lm.id, "SMUGGLER'S DOCKS", lm.x, lm.z - 20, 70, 45, 20, C.NeonOrange, "Dock Market / Smuggling", lm)
			for i = -2, 2 do
				part("Container", Vector3.new(24, 10, 10), CFrame.new(lm.x + i * 26, 5, lm.z + 55), Utils.pick(rng, neonColors), Enum.Material.Metal, folders.Landmarks)
			end
			anchor("smuggler", "docks", "Buy Smuggled Goods", Vector3.new(lm.x, 2, lm.z + 8), {})
		elseif lm.kind == "gunshop" then
			landmarkBox(lm.id, "IRON & NEON ARMORY", lm.x, lm.z, 48, 40, 18, C.NeonRed, "Gun Dealer / Buy Weapons", lm)
			anchor("gunshop", "armory", "Weapon Dealer", Vector3.new(lm.x, 2, lm.z + 25), {})
		elseif lm.kind == "courthouse" then
			landmarkBox(lm.id, "SUPREME COURT", lm.x, lm.z, 64, 50, 34, C.NeonPurple, "Court / Lawsuit / Judge", lm)
		elseif lm.kind == "club" then
			landmarkBox(lm.id, "THE VELVET CIRCUIT", lm.x, lm.z, 55, 45, 26, C.NeonPink, "Nightclub / VIP", lm)
			for i = 1, 4 do
				local l = Instance.new("PointLight")
				l.Color = Utils.pick(rng, neonColors)
				l.Brightness = 2
				l.Range = 45
				l.Parent = folders.Landmarks
			end
		elseif lm.kind == "printer" then
			landmarkBox(lm.id, "BACK ALLEY PRINT SHOP", lm.x, lm.z, 30, 26, 14, C.NeonGreen, "Illegal Printer Supply", lm)
			anchor("printershop", "printershop", "Buy Money Printer", Vector3.new(lm.x, 2, lm.z + 18), {})
		end
	end

	-- Customs checkpoint at western city border
	local cx, cz = -800, -1150
	part("CustomsArch", Vector3.new(10, 22, 80), CFrame.new(cx, 11, cz), Color3.fromRGB(42, 48, 60), Enum.Material.Metal, folders.Landmarks)
	neonSign("CUSTOMS CHECKPOINT // DECLARE ALL AVOCADOS", Vector3.new(cx, 17, cz + 41), 0, C.NeonYellow, 44, 5, folders.Landmarks)
	anchor("customs", "customs", " Customs Inspection", Vector3.new(cx + 8, 2, cz), {})
end

local function buildAmbientProps()
	-- parks, trees, dumpsters, neon billboards across open ground
	for i = 1, 140 do
		local x = rng:NextInteger(-2100, 2100)
		local z = rng:NextInteger(-2100, 1900)
		local inSettlement = false
		for _, s in ipairs(Config.SETTLEMENTS) do
			if math.abs(x - s.x) < s.half + 40 and math.abs(z - s.z) < s.half + 40 then
				inSettlement = true break
			end
		end
		if not inSettlement and not World:IsWater(Vector3.new(x, 0, z)) then
			tree(x, z, rng:NextNumber(0.8, 1.5))
		end
	end
	-- big skyline billboards along capital ring road
	local slogans = {
		"NEON VICE // THE CITY NEVER SLEEPS", "VOTE FOR CHANGE", "AVOCADOS ARE FREEDOM",
		"ARASAKA: TOMORROW TODAY", "CENTRAL BANK: YOUR MONEY, OUR RULES",
		"JOIN THE POLICE ACADEMY", "MIDNIGHT RAMEN - OPEN 24H",
	}
	for i, txt in ipairs(slogans) do
		local ang = (i - 1) * (math.pi * 2 / #slogans)
		local x = math.cos(ang) * 820
		local z = math.sin(ang) * 820
		part("BillboardPost", Vector3.new(2, 40, 2), CFrame.new(x, 20, z), Color3.fromRGB(35, 38, 48), Enum.Material.Metal, folders.Props)
		neonSign(txt, Vector3.new(x, 38, z), math.deg(ang) + 90, Utils.pick(rng, neonColors), 46, 8, folders.Props)
	end
end

-- ======================= PUBLIC API =======================
function World.Init(ctx)
	rng = ctx.rng
	root = Instance.new("Folder")
	root.Name = "NeonViceWorld"
	root.Parent = Workspace
	local names = { "Ground", "Roads", "Buildings", "Landmarks", "Props", "Water", "Interactables", "NavNodes", "CarSpawns", "Spawns", "Vehicles", "NPCs", "Drops" }
	for _, n in ipairs(names) do
		local f = Instance.new("Folder")
		f.Name = n
		f.Parent = root
		folders[n] = f
	end
	World.folders = folders
	World.root = root

	-- configure night lighting
	Lighting.ClockTime = 0
	Lighting.Brightness = 2.2
	Lighting.Ambient = Color3.fromRGB(38, 32, 62)
	Lighting.OutdoorAmbient = Color3.fromRGB(24, 22, 46)
	Lighting.FogColor = Color3.fromRGB(18, 12, 38)
	Lighting.FogStart = 180
	Lighting.FogEnd = 1700
	Lighting.GlobalShadows = true
	pcall(function()
		Lighting.Technology = Enum.Technology.Future
		local bloom = Instance.new("BloomEffect")
		bloom.Name = "NeonBloom"
		bloom.Intensity = 0.55
		bloom.Size = 24
		bloom.Threshold = 0.7
		bloom.Parent = Lighting
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "NightGrade"
		cc.Brightness = 0.05
		cc.Contrast = 0.12
		cc.Saturation = 0.18
		cc.TintColor = Color3.fromRGB(220, 210, 255)
		cc.Parent = Lighting
		local atm = Instance.new("Atmosphere")
		atm.Name = "NightHaze"
		atm.Density = 0.28
		atm.Offset = 0.25
		atm.Color = Color3.fromRGB(48, 26, 78)
		atm.Decay = Color3.fromRGB(24, 18, 48)
		atm.Glare = 0.25
		atm.Haze = 2.2
		atm.Parent = Lighting
	end)

	buildWater()
	for _, s in ipairs(Config.SETTLEMENTS) do
		generateSettlement(s)
	end
	buildHighways()
	buildLandmarks()
	buildAmbientProps()

	-- spawn beacons for player start & travel
	local starts = {}
	for _, s in ipairs(Config.SETTLEMENTS) do
		table.insert(starts, { id = s.id, x = s.x + s.block / 2, z = s.z + s.block / 2 })
	end
	table.insert(starts, { id = "start", x = Config.SETTLEMENTS[1].x + Config.SETTLEMENTS[1].block / 2, z = Config.SETTLEMENTS[1].z + Config.SETTLEMENTS[1].block / 2 })
	for _, extra in ipairs({
		{ id = "parliament", x = 0, z = -150 },
		{ id = "hospital", x = 330, z = -140 },
		{ id = "jail", x = -330, z = 395 },
		{ id = "airport", x = 540, z = 550 },
		{ id = "docks", x = -660, z = 570 },
	}) do table.insert(starts, extra) end
	for _, st in ipairs(starts) do
		local p = Instance.new("Part")
		p.Name = "Spawn_" .. st.id
		p.Size = Vector3.new(6, 1, 6)
		p.CFrame = CFrame.new(st.x, 1.2, st.z)
		p.Anchored = true
		p.CanCollide = false
		p.Transparency = 1
		p.Parent = folders.Spawns
	end
	print("[NeonVice] World built: " .. tostring(shotCount) .. " parts, " .. tostring(#folders.Interactables:GetChildren()) .. " interactables")
end

function World:GetSettlementAt(pos: Vector3)
	local best, bestDist = Config.SETTLEMENTS[1], math.huge
	for _, s in ipairs(Config.SETTLEMENTS) do
		local d = math.sqrt((pos.X - s.x) ^ 2 + (pos.Z - s.z) ^ 2)
		if d < bestDist then best, bestDist = s, d end
	end
	if bestDist <= best.half + 140 then return best end
	return { id = "highway", name = "INTERSTATE", kind = "highway", x = best.x, z = best.z }
end

function World:IsWater(pos: Vector3): boolean
	local w = Config.WATER
	if pos.Z > w.sea.z0 or pos.X > w.seaEast.x0 then return true end
	if math.abs(pos.X - w.river.x) < w.river.width / 2 and pos.Z > w.river.z0 and pos.Z < w.river.z1 then return true end
	for _, lk in ipairs(w.lakes) do
		local dx = (pos.X - lk.x) / lk.rx
		local dz = (pos.Z - lk.z) / lk.rz
		if dx * dx + dz * dz < 1 then return true end
	end
	return false
end

function World:GetSpawnPosition(id: string): Vector3
	local p = folders.Spawns:FindFirstChild("Spawn_" .. id)
	if p then return p.Position + Vector3.new(0, 3, 0) end
	return Vector3.new(0, 5, 120)
end

function World:TeleportTo(player: Player, id: string)
	local target = folders.Spawns:FindFirstChild("Spawn_" .. id)
	if not target then return { ok = false, err = "Unknown destination" } end
	local char = player.Character
	local root = Utils.rootOf(char)
	if root then
		root.CFrame = CFrame.new(target.Position + Vector3.new(0, 4, 0))
		root.AssemblyLinearVelocity = Vector3.zero
	end
	player:SetAttribute("Zone", id)
	return { ok = true, data = { dest = id, pos = target.Position } }
end

function World:GetNavNodes(): { BasePart }
	return folders.NavNodes:GetChildren()
end

function World:GetCarSpawns(): { BasePart }
	return folders.CarSpawns:GetChildren()
end

function World:GetInteractables(): { BasePart }
	return folders.Interactables:GetChildren()
end

function World:GetFolder(name: string): Folder
	return folders[name]
end

return World
