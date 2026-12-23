--!strict
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Utils = require(ReplicatedStorage.Shared.Utils)

local PD = {}
local store = nil
pcall(function()
	store = DataStoreService:GetDataStore("NeonVice_Save_v1")
end)
local cache: { [number]: any } = {}

local function defaultState(player: Player)
	return {
		UserId = player.UserId,
		Name = player.Name,
		Money = Config.STARTING_MONEY,
		Bank = 0,
		Job = "Unemployed",
		Weapons = { Fists = { ammo = 0 }, Pistol = { ammo = 24 } },
		Equipped = "Fists",
		Inventory = { Burger = 2 },
		Wanted = 0,
		Heat = 0,
		LastCrime = 0,
		Bail = 0,
		Jailed = false,
		JailUntil = 0,
		CriminalRecord = 0,
		CutsceneDone = false,
		Properties = {},
		Businesses = {},
		Vehicles = { Sedan = true },
		Printers = {},
		ActiveMission = nil,
		MissionDone = {},
		Education = 0,
		TaxesPaid = 0,
		TotalEarned = 0,
		HitsPlaced = {},
		HitTarget = nil,
		Kills = 0,
		Arrests = 0,
		Deaths = 0,
		Armor = 0,
		Radio = false,
		PlayTime = 0,
		SpawnPoint = "start",
	}
end

local function merge(defaults: any, saved: any): any
	if type(saved) ~= "table" then return defaults end
	local out = Utils.deepCopy(defaults)
	for k, v in pairs(saved) do
		if type(v) == "table" and type(out[k]) == "table" then
			for k2, v2 in pairs(v) do out[k][k2] = v2 end
		else
			out[k] = v
		end
	end
	return out
end

function PD:Load(player: Player)
	local st = defaultState(player)
	if store then
		local ok, data = pcall(function()
			return store:GetAsync("player_" .. player.UserId)
		end)
		if ok and type(data) == "table" then
			st = merge(st, data)
			st.Name = player.Name
			st.Jailed = false -- never start a session in jail
		end
	end
	cache[player.UserId] = st
	player:SetAttribute("Money", st.Money)
	player:SetAttribute("Job", st.Job)
	player:SetAttribute("Wanted", st.Wanted)
	return st
end

function PD:Save(player: Player)
	local st = cache[player.UserId]
	if not st or not store then return end
	st.Money = math.floor(st.Money)
	pcall(function()
		store:SetAsync("player_" .. player.UserId, st)
	end)
end

function PD.Init(ctx)
	game:BindToClose(function()
		for _, p in ipairs(Players:GetPlayers()) do
			PD:Save(p)
		end
	end)
end

function PD.Start(ctx)
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function(char)
			task.wait(0.4)
			local hum = Utils.humanoidOf(char)
			if hum then
				hum.MaxHealth = 100
				hum.Health = 100
				hum.WalkSpeed = 17
				hum.JumpPower = 50
			end
			local st = ctx.State(player)
			if st and st.Armor > 0 then
				local billboard = Instance.new("BillboardGui")
				billboard.Name = "ArmorTag"
				billboard.Size = UDim2.new(0, 60, 0, 14)
				billboard.StudsOffset = Vector3.new(0, 3.2, 0)
				billboard.AlwaysOnTop = true
				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.fromScale(1, 1)
				lbl.BackgroundTransparency = 1
				lbl.Text = "ARMOR"
				lbl.TextColor3 = Config.COLORS.NeonCyan
				lbl.TextScaled = true
				lbl.Font = Enum.Font.GothamBold
				lbl.Parent = billboard
				billboard.Parent = char
			end
		end)
	end)
end

function PD.Update(dt: number, ctx)
	for player, st in pairs(ctx.PlayerStates) do
		st.PlayTime = (st.PlayTime or 0) + dt
		player:SetAttribute("Money", math.floor(st.Money))
		player:SetAttribute("Job", st.Job)
		player:SetAttribute("Wanted", st.Wanted)
	end
end

return PD
