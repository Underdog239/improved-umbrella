--!strict
-- NEON VICE : Shared configuration. Loaded by both server and client.
local Config = {}

Config.GAME_NAME = "NEON VICE: AFTER DARK"
Config.VERSION = "1.0.0"
Config.SEED = 20261223
Config.WORLD_SIZE = 4600 -- studs across, centered at origin

-- Neon night palette
Config.COLORS = {
	NeonPink    = Color3.fromRGB(255, 45, 149),
	NeonCyan    = Color3.fromRGB(0, 240, 255),
	NeonPurple  = Color3.fromRGB(168, 85, 247),
	NeonYellow  = Color3.fromRGB(255, 214, 64),
	NeonGreen   = Color3.fromRGB(64, 255, 148),
	NeonOrange  = Color3.fromRGB(255, 126, 54),
	NeonRed     = Color3.fromRGB(255, 48, 68),
	Asphalt     = Color3.fromRGB(28, 30, 38),
	Sidewalk    = Color3.fromRGB(56, 58, 70),
	Building    = Color3.fromRGB(24, 26, 38),
	BuildingAlt = Color3.fromRGB(38, 34, 54),
	Water       = Color3.fromRGB(8, 48, 92),
	Land        = Color3.fromRGB(34, 42, 44),
	Grass       = Color3.fromRGB(32, 74, 52),
	Glass       = Color3.fromRGB(18, 36, 62),
	White       = Color3.fromRGB(235, 240, 255),
}

-- 1 very large capital, 2 bigger medium cities, 5 small towns / villages
Config.SETTLEMENTS = {
	{ id = "capital", name = "NEON VICE CITY", kind = "capital", x = 0, z = 0, half = 780, grid = 11, block = 120, population = 140 },
	{ id = "port",    name = "PORT AURELIA",   kind = "city",    x = -1600, z = -1150, half = 440, grid = 7, block = 115, population = 60 },
	{ id = "sunset",  name = "SUNSET HEIGHTS", kind = "city",    x = 1650, z = -1100, half = 440, grid = 7, block = 115, population = 55 },
	{ id = "pine",    name = "PINE HOLLOW",    kind = "town",    x = -1650, z = 1250, half = 280, grid = 5, block = 105, population = 26 },
	{ id = "dust",    name = "DUST CREEK",     kind = "town",    x = 0, z = 1650, half = 280, grid = 5, block = 105, population = 26 },
	{ id = "bayview", name = "BAYVIEW",        kind = "town",    x = 1650, z = 1250, half = 280, grid = 5, block = 105, population = 26 },
	{ id = "little",  name = "LITTLE FARM",    kind = "village", x = -1250, z = 220, half = 210, grid = 4, block = 100, population = 16 },
	{ id = "moss",    name = "MOSS VILLAGE",   kind = "village", x = 1250, z = 260, half = 210, grid = 4, block = 100, population = 16 },
}

Config.LANDMARKS = {
	{ id = "parliament", name = "Parliament & Prime Minister's Office", kind = "parliament", x = 0, z = -220 },
	{ id = "police_hq", name = "Police Headquarters", kind = "police", x = -330, z = -220 },
	{ id = "jail", name = "Neon Vice Correctional Facility", kind = "jail", x = -330, z = 330 },
	{ id = "hospital", name = "St. Lumina Hospital", kind = "hospital", x = 330, z = -220 },
	{ id = "airport", name = "Neon Vice International Airport", kind = "airport", x = 660, z = 550 },
	{ id = "bank", name = "Central Reserve Bank", kind = "bank", x = 220, z = -220 },
	{ id = "school", name = "Vice City Academy", kind = "school", x = 330, z = 220 },
	{ id = "docks", name = "Smuggler's Docks", kind = "docks", x = -660, z = 550 },
	{ id = "gunshop", name = "Iron & Neon Armory", kind = "gunshop", x = -220, z = 220 },
	{ id = "courthouse", name = "Supreme Court", kind = "courthouse", x = 110, z = -440 },
	{ id = "club", name = "THE VELVET CIRCUIT", kind = "club", x = -110, z = 110 },
	{ id = "printer_lair", name = "Back Alley Print Shop", kind = "printer", x = 440, z = 110 },
}

Config.WATER = {
	seaLevel = -3,
	-- Big sea on south and east, river across the map, lakes near villages
	sea = { x0 = -2400, x1 = 2400, z0 = 2050, z1 = 3200 },
	seaEast = { x0 = 2100, x1 = 3200, z0 = -2400, z1 = 3200 },
	river = { x = 900, width = 150, z0 = -2300, z1 = 2300 },
	lakes = {
		{ x = -1000, z = 700, rx = 220, rz = 150 },
		{ x = 820, z = -680, rx = 180, rz = 130 },
		{ x = -2050, z = -450, rx = 190, rz = 140 },
	},
}

Config.WEAPONS = {
	Fists     = { damage = 8,   rate = 0.45, range = 7,   price = 0,    heat = 0,   ammo = 0,   kind = "melee" },
	Bat       = { damage = 22,  rate = 0.55, range = 8,   price = 120,  heat = 1,   ammo = 0,   kind = "melee" },
	Knife     = { damage = 28,  rate = 0.4,  range = 7,   price = 180,  heat = 1,   ammo = 0,   kind = "melee" },
	Pistol    = { damage = 26,  rate = 0.32, range = 160, price = 450,  heat = 1,   ammo = 12,  kind = "gun" },
	SMG       = { damage = 18,  rate = 0.09, range = 120, price = 1400, heat = 2,   ammo = 32,  kind = "gun" },
	Shotgun   = { damage = 16,  rate = 0.85, range = 70,  pellets = 7, price = 1800, heat = 2, ammo = 8, kind = "gun" },
	Rifle     = { damage = 34,  rate = 0.14, range = 220, price = 3200, heat = 3,   ammo = 30,  kind = "gun" },
	Sniper    = { damage = 95,  rate = 1.5,  range = 420, price = 5500, heat = 4,   ammo = 6,   kind = "gun" },
	RPG       = { damage = 120, rate = 2.2,  range = 260, price = 12000, heat = 5,  ammo = 3,   kind = "explosive" },
	Molotov   = { damage = 45,  rate = 1.0,  range = 70,  price = 260,  heat = 2,   ammo = 3,   kind = "fire" },
	C4        = { damage = 160, rate = 1.5,  range = 30,  price = 2400, heat = 5,   ammo = 2,   kind = "explosive" },
	Taser     = { damage = 6,   rate = 0.7,  range = 40,  price = 900,  heat = 1,   ammo = 6,   kind = "gun", stun = true },
}

Config.VEHICLES = {
	Sedan      = { price = 1200,  speed = 68, color = Color3.fromRGB(40, 44, 64),  kind = "car",  seats = 4 },
	Sport      = { price = 8500,  speed = 105, color = Color3.fromRGB(255, 45, 149), kind = "car", seats = 2 },
	Muscle     = { price = 5200,  speed = 90, color = Color3.fromRGB(255, 126, 54), kind = "car", seats = 2 },
	Van        = { price = 2600,  speed = 55, color = Color3.fromRGB(70, 76, 92),  kind = "car", seats = 4 },
	Pickup     = { price = 3400,  speed = 70, color = Color3.fromRGB(62, 92, 74),  kind = "car", seats = 3 },
	Taxi       = { price = 3000,  speed = 72, color = Color3.fromRGB(255, 210, 50), kind = "taxi", seats = 4 },
	Bus        = { price = 9000,  speed = 48, color = Color3.fromRGB(40, 140, 190), kind = "bus", seats = 8, length = 20 },
	PoliceCar  = { price = 0,     speed = 92, color = Color3.fromRGB(240, 244, 255), kind = "police", seats = 4 },
	SWATVan    = { price = 0,     speed = 74, color = Color3.fromRGB(28, 32, 42),  kind = "swat", seats = 6, length = 15 },
	Ambulance  = { price = 0,     speed = 80, color = Color3.fromRGB(245, 245, 245), kind = "ambulance", seats = 4 },
	ArmyTruck  = { price = 0,     speed = 62, color = Color3.fromRGB(48, 64, 44),  kind = "military", seats = 6, length = 16 },
	Helicopter = { price = 45000, speed = 85, color = Color3.fromRGB(30, 34, 48),  kind = "air", seats = 4 },
	Boat       = { price = 6000,  speed = 70, color = Color3.fromRGB(230, 230, 240), kind = "boat", seats = 4 },
}

Config.JOBS = {
	Unemployed   = { pay = 0,    desc = "No job. Hustle, deal, or steal." },
	Police       = { pay = 28,   desc = "Enforce the law. Arrest criminals. Government job.", gov = true },
	SWAT         = { pay = 42,   desc = "Elite tactical unit. Government job.", gov = true },
	Military     = { pay = 38,   desc = "Defend the realm. Government job.", gov = true },
	Paramedic    = { pay = 26,   desc = "Heal the wounded and run ambulances. Government job.", gov = true },
	TaxiDriver   = { pay = 22,   desc = "Pick up fares and drive passengers across the city." },
	BusDriver    = { pay = 20,   desc = "Run city bus routes on schedule." },
	Mechanic     = { pay = 24,   desc = "Repair and refuel vehicles at garages." },
	ShopKeeper   = { pay = 20,   desc = "Own and run your own store, restaurant or warehouse." },
	Dealer       = { pay = 30,   desc = "Move product: guns, avocado, coffee, rare sneakers." },
	Smuggler     = { pay = 36,   desc = "Bring contraband from the villages past customs." },
	Teacher      = { pay = 25,   desc = "Educate the next generation. Government job.", gov = true },
	Journalist   = { pay = 18,   desc = "Report the news, interview the powerful." },
	PrimeMinister= { pay = 120,  desc = "Head of government. Set taxes, place hits, get assassinated.", gov = true },
}

Config.ITEMS = {
	Avocado       = { buy = 12,   sell = 95,  tag = "contraband", desc = "Illegal haute-cuisine fruit. Huge markup in the capital." },
	CoffeeBean    = { buy = 18,   sell = 110, tag = "contraband", desc = "Unlicensed artisanal beans." },
	Cacao         = { buy = 22,   sell = 130, tag = "contraband", desc = "Raw luxury chocolate." },
	RareSneakers  = { buy = 80,   sell = 340, tag = "contraband", desc = "Limited drops, untaxed." },
	PhoneCharger  = { buy = 6,    sell = 45,  tag = "contraband", desc = "A proprietary cable. Capital police hate it." },
	MysteryFruit  = { buy = 30,   sell = 210, tag = "contraband", desc = "Nobody knows what it is. Everybody wants it." },
	Burger        = { buy = 25,   sell = 0,   tag = "food", desc = "Restores 35 HP." },
	Ramen         = { buy = 30,   sell = 0,   tag = "food", desc = "Restores 55 HP." },
	Medkit        = { buy = 90,   sell = 0,   tag = "food", desc = "Restores 100 HP." },
	Ammo          = { buy = 60,   sell = 0,   tag = "ammo", desc = "Refills all weapons." },
	Printer       = { buy = 3500, sell = 0,   tag = "placeable", desc = "Generates cash. Overheats. Illegal." },
	Armor         = { buy = 600,  sell = 0,   tag = "gear", desc = "Reduces incoming damage by 35%." },
	Radio         = { buy = 350,  sell = 0,   tag = "gear", desc = "Police scanner in your pocket." },
}

Config.BUSINESSES = {
	{ id = "shop",       name = "Corner Shop",     price = 6000,  income = 90,  desc = "Sell snacks and essentials." },
	{ id = "restaurant", name = "Neon Diner",      price = 14000, income = 210, desc = "Burgers, ramen and late-night crowds." },
	{ id = "warehouse",  name = "Warehouse",       price = 22000, income = 300, desc = "Store contraband and run printers." },
	{ id = "garage",     name = "Garage",          price = 18000, income = 260, desc = "Repair and sell cars." },
	{ id = "club",       name = "Nightclub",       price = 35000, income = 520, desc = "Lights, music, VIP rooms." },
}

Config.PROPERTIES = {
	{ id = "apt_downtown", name = "Skyline Loft (Downtown)", price = 8000,  rent = 220, area = "capital" },
	{ id = "apt_neon",     name = "Neon Towers Apartment",   price = 14000, rent = 340, area = "capital" },
	{ id = "apt_harbor",   name = "Harbor View Flat",        price = 6500,  rent = 180, area = "port" },
	{ id = "apt_sunset",   name = "Sunset Boulevard Suite",  price = 7000,  rent = 190, area = "sunset" },
	{ id = "apt_pine",     name = "Pine Cabin",              price = 1800,  rent = 60,  area = "pine" },
}

Config.WANTED = {
	MAX = 5,
	HEAT_PER_KILL = 2,
	HEAT_PER_ASSAULT = 1,
	HEAT_PER_THEFT = 1,
	HEAT_PER_EXPLOSION = 3,
	DECAY_TIME = 22, -- seconds of no crime before heat drops
	BAIL = { 250, 600, 1500, 3500, 8000 },
	JAIL_TIME = { 25, 45, 75, 110, 160 },
}

Config.STARTING_MONEY = 1500
Config.TAX_DEFAULT = 12 -- percent
Config.ELECTION_INTERVAL = 420 -- 7 minutes
Config.NPC_BASE = 110
Config.NPC_PER_PLAYER = 55
Config.NPC_PER_PLAYER_DECAY = 0.68 -- per-player NPC count shrinks as server fills
Config.NPC_SPAWN_MIN_DIST = 85 -- never spawn inside this radius of a player
Config.NPC_DESPAWN_DIST = 420
Config.NPC_VIEW_DOT = 0.25 -- frustum check

return Config
