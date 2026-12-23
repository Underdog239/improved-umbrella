--!strict
-- NEON VICE : Client orchestrator
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayerScripts = game:GetService("StarterPlayerScripts")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.Config)

local player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local RE_Event = Remotes:WaitForChild("RE_Event")
local RE_Camera = Remotes:WaitForChild("RE_Camera")
local RE_Weapon = Remotes:WaitForChild("RE_Weapon")
local RE_Prompt = Remotes:WaitForChild("RE_Prompt")
local RE_Dialogue = Remotes:WaitForChild("RE_Dialogue")
local RF_API = Remotes:WaitForChild("RF_API")

local function load(name: string)
	return require(StarterPlayerScripts:WaitForChild(name))
end

local client = {
	player = player,
	RE_Event = RE_Event,
	RE_Camera = RE_Camera,
	RE_Weapon = RE_Weapon,
	RE_Prompt = RE_Prompt,
	RE_Dialogue = RE_Dialogue,
	API = RF_API,
	HUD = nil,
	Phone = nil,
	Dialogue = nil,
	Cutscene = nil,
	Effects = nil,
}

client.HUD = load("HUD")
client.Effects = load("Effects")
client.Cutscene = load("Cutscene")
client.Dialogue = load("Dialogue")
client.Phone = load("Phone")

client.HUD.Init(client)
client.Effects.Init(client)
client.Cutscene.Init(client)
client.Dialogue.Init(client)
client.Phone.Init(client)

-- Server event router
RE_Event.OnClientEvent:Connect(function(msg: any)
	if type(msg) ~= "table" then return end
	local kind = msg.kind
	local data = msg.data
	if kind == "hud" then client.HUD:Update(data)
	elseif kind == "money" then client.HUD:Money(data)
	elseif kind == "wanted" then client.HUD:Wanted(data)
	elseif kind == "health" then client.HUD:Health(data)
	elseif kind == "ammo" then client.HUD:Ammo(data)
	elseif kind == "notify" then client.HUD:Notify(data.text, data.kind)
	elseif kind == "dialogue" then client.Dialogue:Open(data)
	elseif kind == "cutscene" then client.Cutscene:Play(data.shots)
	elseif kind == "openPhone" then client.Phone:Open(data.tab)
	elseif kind == "mission" then client.HUD:Mission(data)
	elseif kind == "missionProgress" then client.HUD:MissionProgress(data)
	elseif kind == "shake" then client.Effects:Shake(data.power)
	elseif kind == "scanner" then client.HUD:Scanner(data)
	elseif kind == "horn" then client.HUD:Notify(data.by .. " honked nearby", "info")
	end
end)

function client.APIRequest(action: string, payload: any?)
	local req = { action = action }
	if type(payload) == "table" then
		for k, v in pairs(payload) do req[k] = v end
	end
	local ok, res = pcall(function()
		return RF_API:InvokeServer(req)
	end)
	if not ok then
		client.HUD:Notify("Request failed: " .. tostring(res), "warn")
		return { ok = false, err = tostring(res) }
	end
	return res
end
client.Request = client.APIRequest

-- Send camera CFrame so NPCs never spawn in view
local camTimer = 0
RunService.RenderStepped:Connect(function(dt: number)
	camTimer += dt
	if camTimer >= 0.22 then
		camTimer = 0
		local cam = workspace.CurrentCamera
		if cam then RE_Camera:FireServer(cam.CFrame) end
	end
	client.HUD:Tick(dt)
	client.Effects:Tick(dt)
end)

-- Weapon activation (client aim -> server validation)
local function hookTool(tool: Instance)
	if not tool:IsA("Tool") or not Config.WEAPONS[tool.Name] then return end
	tool.Activated:Connect(function()
		if client.Cutscene.IsPlaying() then return end
		local cam = workspace.CurrentCamera
		local mouse = player:GetMouse()
		if not cam then return end
		local origin = cam.CFrame.Position
		local dir = cam.CFrame.LookVector
		if mouse and mouse.Hit then
			local d = mouse.Hit.Position - origin
			if d.Magnitude > 3 then dir = d.Unit end
		end
		RE_Weapon:FireServer(tool.Name, origin, dir, mouse and mouse.Hit.Position or nil)
		client.Effects:MuzzleFlash(tool.Name)
	end)
	tool.Equipped:Connect(function()
		client.APIRequest("equip", { weapon = tool.Name })
	end)
end

local function hookCharacter(char: Model?)
	if not char then return end
	local hum = char:WaitForChild("Humanoid", 5)
	if hum then
		hum.Equipped:Connect(hookTool)
		for _, t in ipairs(player.Backpack:GetChildren()) do hookTool(t) end
	end
end
hookCharacter(player.Character)
player.CharacterAdded:Connect(hookCharacter)
player.Backpack.ChildAdded:Connect(hookTool)

-- Hotkeys
UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.P or input.KeyCode == Enum.KeyCode.Tab then
		client.Phone:Toggle()
	elseif input.KeyCode == Enum.KeyCode.R then
		client.APIRequest("reload")
	elseif input.KeyCode == Enum.KeyCode.H then
		RE_Prompt:FireServer("horn")
	elseif input.KeyCode == Enum.KeyCode.Space then
		RE_Prompt:FireServer("flyUp", true)
	elseif input.KeyCode == Enum.KeyCode.LeftShift then
		RE_Prompt:FireServer("flyDown", true)
	elseif input.KeyCode == Enum.KeyCode.Escape then
		client.Dialogue:Close()
		client.Phone:Close()
	end
end)
UserInputService.InputEnded:Connect(function(input: InputObject)
	if input.KeyCode == Enum.KeyCode.Space then RE_Prompt:FireServer("flyUp", false)
	elseif input.KeyCode == Enum.KeyCode.LeftShift then RE_Prompt:FireServer("flyDown", false) end
end)

print("[NeonVice] Client ready")
