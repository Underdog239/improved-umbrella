--!strict
-- NEON VICE : Opening cinematic orchestration (server side)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Utils = require(ReplicatedStorage.Shared.Utils)

local Cutscene = {}
local ctxRef: any = nil
local active: { [number]: boolean } = {}

local SHOTS = {
	{ pos = Vector3.new(-650, 220, 650),  look = Vector3.new(0, 60, 0), dur = 3.2, title = "NEON VICE", sub = "THE CITY NEVER SLEEPS" },
	{ pos = Vector3.new(0, 280, -650),    look = Vector3.new(0, 40, -220), dur = 3.0, title = "PARLIAMENT", sub = "VOTE. TAX. PLACE HITS." },
	{ pos = Vector3.new(780, 130, 420),   look = Vector3.new(500, 20, 400), dur = 2.8, title = "EIGHT SETTLEMENTS", sub = "ONE OPEN WORLD" },
	{ pos = Vector3.new(-400, 60, 420),   look = Vector3.new(60, 5, 60), dur = 2.6, title = "YOUR STORY STARTS NOW", sub = "PRESS [P] FOR PHONE  •  [E] TO INTERACT" },
}

function Cutscene.Init(ctx)
	ctxRef = ctx
end

function Cutscene:Start(player: Player)
	local st = ctxRef.State(player)
	if st and st.CutsceneDone then
		task.delay(1.5, function()
			local root = Utils.rootOf(player.Character)
			if root then root.CFrame = CFrame.new(ctxRef.System("World"):GetSpawnPosition("start")) end
		end)
		return
	end
	active[player.UserId] = true
	ctxRef.Emit(player, "cutscene", { shots = SHOTS })
end

function Cutscene:Finish(player: Player)
	if not active[player.UserId] then return end
	active[player.UserId] = nil
	local root = Utils.rootOf(player.Character)
	if root then
		root.CFrame = CFrame.new(ctxRef.System("World"):GetSpawnPosition("start"))
		root.AssemblyLinearVelocity = Vector3.zero
	end
	local hum = Utils.humanoidOf(player.Character)
	if hum then hum.WalkSpeed = 17; hum.Health = hum.MaxHealth end
	ctxRef.Notify(player, "Welcome to " .. Config.GAME_NAME .. ". Press P for your phone, E to interact, G for special actions.", "info")
	ctxRef.System("HUD"):SendFull(player)
end

function Cutscene.OnPlayerRemoving(player: Player)
	active[player.UserId] = nil
end

return Cutscene
