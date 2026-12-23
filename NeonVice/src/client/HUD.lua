--!strict
-- NEON VICE : HUD, minimap, wanted stars, notifications
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Utils = require(ReplicatedStorage.Shared.Utils)

local HUD = {}
local C = Config.COLORS
local client: any = nil
local state: any = {}
local gui: ScreenGui? = nil
local moneyLbl, bankLbl, jobLbl, zoneLbl, starLbl, healthBar, healthTxt, weaponLbl, ammoLbl, armorLbl
local missionFrame, missionTitle, missionDesc, missionBar, notifyFrame, jailFrame, jailText, speedLbl
local mapDots: { [string]: Frame } = {}
local mapContainer: Frame? = nil
local notifyTimer = 0
local scanTimer = 0
local shakeOverlay: Frame? = nil

local function label(parent: Instance, name: string, size: UDim2, pos: UDim2, text: string, color: Color3, textSize: number, font: Enum.Font?): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.Size = size
	l.Position = pos
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextColor3 = color
	l.TextSize = textSize
	l.Font = font or Enum.Font.GothamBold
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextStrokeTransparency = 0.35
	l.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	l.Parent = parent
	return l
end

local function panel(name: string, size: UDim2, pos: UDim2, anchor: Vector2): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = pos
	f.AnchorPoint = anchor
	f.BackgroundColor3 = Color3.fromRGB(12, 10, 28)
	f.BackgroundTransparency = 0.22
	f.BorderSizePixel = 1
	f.BorderColor3 = Color3.fromRGB(80, 60, 140)
	f.Parent = gui
	return f
end

function HUD.Init(c: any)
	client = c
	gui = Instance.new("ScreenGui")
	gui.Name = "NeonViceHUD"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 10
	gui.Parent = c.player:WaitForChild("PlayerGui")

	-- Top-left: money & job
	local topLeft = panel("TopLeft", UDim2.new(0, 290, 0, 100), UDim2.new(0, 16, 0, 14), Vector2.new(0, 0))
	moneyLbl = label(topLeft, "Money", UDim2.new(1, -20, 0, 40), UDim2.new(0, 12, 0, 4), "$1,500", C.NeonGreen, 30, Enum.Font.GothamBlack)
	bankLbl = label(topLeft, "Bank", UDim2.new(1, -20, 0, 20), UDim2.new(0, 12, 0, 46), "BANK $0", C.NeonCyan, 13)
	jobLbl = label(topLeft, "Job", UDim2.new(1, -20, 0, 20), UDim2.new(0, 12, 0, 68), "JOB: Unemployed", C.NeonYellow, 13)

	-- Top-center: zone & clock
	local topMid = panel("TopMid", UDim2.new(0, 320, 0, 54), UDim2.new(0.5, 0, 0, 14), Vector2.new(0.5, 0))
	zoneLbl = label(topMid, "Zone", UDim2.new(1, 0, 0, 26), UDim2.new(0, 0, 0, 4), "NEON VICE CITY", C.NeonPink, 17, Enum.Font.GothamBlack)
	zoneLbl.TextXAlignment = Enum.TextXAlignment.Center
	local infoLbl = label(topMid, "Info", UDim2.new(1, 0, 0, 18), UDim2.new(0, 0, 0, 32), "0 PLAYERS  •  0 LOCALS  •  00:00", Color3.fromRGB(180, 190, 220), 11)
	infoLbl.TextXAlignment = Enum.TextXAlignment.Center
	HUD.InfoLbl = infoLbl

	-- Top-right: wanted stars
	local topRight = panel("TopRight", UDim2.new(0, 210, 0, 54), UDim2.new(1, -16, 0, 14), Vector2.new(1, 0))
	starLbl = label(topRight, "Stars", UDim2.new(1, 0, 0, 44), UDim2.new(0, 0, 0, 4), "☆☆☆☆☆", C.NeonYellow, 32, Enum.Font.GothamBlack)
	starLbl.TextXAlignment = Enum.TextXAlignment.Center

	-- Bottom-left: health, armor, weapon
	local botLeft = panel("BotLeft", UDim2.new(0, 280, 0, 108), UDim2.new(0, 16, 1, -16), Vector2.new(0, 1))
	healthTxt = label(botLeft, "HealthTxt", UDim2.new(1, -20, 0, 22), UDim2.new(0, 12, 0, 6), "HP 100 / 100", Color3.fromRGB(255, 255, 255), 14)
	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.new(1, -24, 0, 10)
	barBg.Position = UDim2.new(0, 12, 0, 30)
	barBg.BackgroundColor3 = Color3.fromRGB(40, 24, 44)
	barBg.BorderSizePixel = 0
	barBg.Parent = botLeft
	healthBar = Instance.new("Frame")
	healthBar.Size = UDim2.new(1, 0, 1, 0)
	healthBar.BackgroundColor3 = C.NeonGreen
	healthBar.BorderSizePixel = 0
	healthBar.Parent = barBg
	armorLbl = label(botLeft, "Armor", UDim2.new(0.5, 0, 0, 18), UDim2.new(0, 12, 0, 44), "ARMOR: 0", C.NeonCyan, 12)
	weaponLbl = label(botLeft, "Weapon", UDim2.new(0.6, 0, 0, 24), UDim2.new(0, 12, 0, 68), "FISTS", C.NeonPink, 16, Enum.Font.GothamBlack)
	ammoLbl = label(botLeft, "Ammo", UDim2.new(0.35, 0, 0, 24), UDim2.new(0.62, 0, 0, 68), "∞", C.NeonYellow, 18, Enum.Font.GothamBlack)
	ammoLbl.TextXAlignment = Enum.TextXAlignment.Right

	-- Bottom-right: minimap & phone button
	local mapFrame = panel("Minimap", UDim2.new(0, 168, 0, 168), UDim2.new(1, -16, 1, -16), Vector2.new(1, 1))
	mapContainer = Instance.new("Frame")
	mapContainer.Name = "Dots"
	mapContainer.Size = UDim2.fromScale(1, 1)
	mapContainer.BackgroundTransparency = 1
	mapContainer.ClipsDescendants = true
	mapContainer.Parent = mapFrame
	mapFrame.BackgroundTransparency = 0.35
	mapFrame.BorderColor3 = C.NeonCyan
	local mapTitle = label(mapFrame, "MapTitle", UDim2.new(1, 0, 0, 18), UDim2.new(0, 0, 0, 2), "NEON GPS", C.NeonCyan, 10)
	mapTitle.TextXAlignment = Enum.TextXAlignment.Center
	local phoneBtn = Instance.new("TextButton")
	phoneBtn.Name = "PhoneButton"
	phoneBtn.Size = UDim2.new(0, 110, 0, 34)
	phoneBtn.Position = UDim2.new(1, -16, 1, -198)
	phoneBtn.AnchorPoint = Vector2.new(1, 1)
	phoneBtn.BackgroundColor3 = C.NeonPink
	phoneBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	phoneBtn.Text = "📱 PHONE [P]"
	phoneBtn.Font = Enum.Font.GothamBlack
	phoneBtn.TextSize = 13
	phoneBtn.Parent = gui
	phoneBtn.MouseButton1Click:Connect(function() client.Phone:Toggle() end)
	speedLbl = label(gui, "Speed", UDim2.new(0, 160, 0, 24), UDim2.new(0.5, 0, 1, -54), "", C.NeonYellow, 16, Enum.Font.GothamBlack)
	speedLbl.TextXAlignment = Enum.TextXAlignment.Center
	speedLbl.Visible = false

	-- Mission tracker (right middle)
	missionFrame = panel("Mission", UDim2.new(0, 250, 0, 88), UDim2.new(1, -16, 0.5, -140), Vector2.new(1, 0.5))
	missionFrame.Visible = false
	missionTitle = label(missionFrame, "MT", UDim2.new(1, -16, 0, 22), UDim2.new(0, 8, 0, 6), "MISSION", C.NeonYellow, 14)
	missionDesc = label(missionFrame, "MD", UDim2.new(1, -16, 0, 34), UDim2.new(0, 8, 0, 30), "", Color3.fromRGB(220, 225, 245), 12)
	missionDesc.TextWrapped = true
	local mBg = Instance.new("Frame")
	mBg.Size = UDim2.new(1, -16, 0, 8)
	mBg.Position = UDim2.new(0, 8, 1, -16)
	mBg.BackgroundColor3 = Color3.fromRGB(40, 34, 62)
	mBg.BorderSizePixel = 0
	mBg.Parent = missionFrame
	missionBar = Instance.new("Frame")
	missionBar.Size = UDim2.new(0, 0, 1, 0)
	missionBar.BackgroundColor3 = C.NeonPink
	missionBar.BorderSizePixel = 0
	missionBar.Parent = mBg

	-- Notifications (left middle)
	notifyFrame = Instance.new("Frame")
	notifyFrame.Name = "Notifications"
	notifyFrame.Size = UDim2.new(0, 340, 0, 200)
	notifyFrame.Position = UDim2.new(0, 16, 0.5, -100)
	notifyFrame.BackgroundTransparency = 1
	notifyFrame.Parent = gui

	-- Jail overlay
	jailFrame = panel("Jail", UDim2.new(0, 420, 0, 110), UDim2.new(0.5, 0, 0.16, 0), Vector2.new(0.5, 0))
	jailFrame.BorderColor3 = C.NeonRed
	jailFrame.Visible = false
	label(jailFrame, "JH", UDim2.new(1, 0, 0, 28), UDim2.new(0, 0, 0, 8), "INCARCERATED // NEON VICE CORRECTIONAL", C.NeonRed, 16, Enum.Font.GothamBlack).TextXAlignment = Enum.TextXAlignment.Center
	jailText = label(jailFrame, "JT", UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 0, 42), "", C.NeonYellow, 15)
	jailText.TextXAlignment = Enum.TextXAlignment.Center
end

function HUD:Update(data: any)
	state = data or state
	if not moneyLbl then return end
	moneyLbl.Text = Utils.formatMoney(state.money or 0)
	bankLbl.Text = "BANK " .. Utils.formatMoney(state.bank or 0)
	jobLbl.Text = "JOB: " .. tostring(state.job or "Unemployed"):upper()
	if state.job == "PrimeMinister" then jobLbl.TextColor3 = C.NeonYellow else jobLbl.TextColor3 = C.NeonYellow end
	zoneLbl.Text = tostring(state.zone or "NEON VICE CITY"):upper()
	if HUD.InfoLbl then
		HUD.InfoLbl.Text = tostring(state.playerCount or 0) .. " PLAYERS  •  " .. tostring(state.npcCount or 0) .. " LOCALS  •  " .. tostring(state.time or "00:00")
	end
	healthTxt.Text = "HP " .. tostring(state.health or 100) .. " / " .. tostring(state.maxHealth or 100)
	healthBar.Size = UDim2.new(math.clamp((state.health or 100) / (state.maxHealth or 100), 0, 1), 0, 1, 0)
	healthBar.BackgroundColor3 = if (state.health or 100) > 50 then C.NeonGreen elseif (state.health or 100) > 25 then C.NeonYellow else C.NeonRed
	armorLbl.Text = "ARMOR: " .. tostring(state.armor or 0)
	weaponLbl.Text = tostring(state.weapon or "Fists"):upper()
	ammoLbl.Text = if (state.weapon == "Fists" or state.weapon == "Bat" or state.weapon == "Knife") then "MELEE" else tostring(state.ammo or 0)
	local stars = state.wanted or 0
	starLbl.Text = string.rep("★", stars) .. string.rep("☆", 5 - stars)
	starLbl.TextColor3 = if stars >= 4 then C.NeonRed elseif stars > 0 then C.NeonYellow else Color3.fromRGB(140, 150, 180)
	jailFrame.Visible = state.jailed == true
	if state.jailed then
		jailText.Text = "Bail: $" .. tostring(state.bail or 0) .. "  •  Release in " .. tostring(state.jailLeft or 0) .. "s\nPay at Bail Desk or Phone → Legal"
	end
end

function HUD:Money(data: any)
	state.money = data.money
	if moneyLbl then moneyLbl.Text = Utils.formatMoney(data.money or 0) end
	if data.bank then
		state.bank = data.bank
		if bankLbl then bankLbl.Text = "BANK " .. Utils.formatMoney(data.bank) end
	end
	if data.delta and data.delta ~= 0 and data.reason ~= "work" then
		local sign = if data.delta > 0 then "+" else ""
		HUD:Notify(sign .. Utils.formatMoney(data.delta) .. (data.reason ~= "" and "  (" .. data.reason .. ")" or ""), if data.delta > 0 then "money" else "warn")
	end
end

function HUD:Wanted(data: any)
	state.wanted = data.stars
	if starLbl then
		starLbl.Text = string.rep("★", data.stars or 0) .. string.rep("☆", 5 - (data.stars or 0))
		starLbl.TextColor3 = if (data.stars or 0) >= 4 then C.NeonRed else C.NeonYellow
	end
end

function HUD:Health(data: any)
	state.health = data.health
	if healthTxt then healthTxt.Text = "HP " .. tostring(math.ceil(data.health)) .. " / " .. tostring(data.max or 100) end
	if healthBar then healthBar.Size = UDim2.new(math.clamp(data.health / (data.max or 100), 0, 1), 0, 1, 0) end
end

function HUD:Ammo(data: any)
	state.weapon = data.weapon
	state.ammo = data.ammo
	if weaponLbl then weaponLbl.Text = tostring(data.weapon):upper() end
	if ammoLbl then ammoLbl.Text = tostring(data.ammo) end
end

function HUD:Mission(data: any)
	if not missionFrame then return end
	if data.complete then
		HUD:Notify("MISSION COMPLETE: " .. data.complete .. "  +$" .. data.reward, "money")
		missionFrame.Visible = false
		return
	end
	if data.active then
		missionFrame.Visible = true
		missionTitle.Text = "MISSION: " .. tostring(data.title):upper()
		missionDesc.Text = tostring(data.desc or "")
		missionBar.Size = UDim2.new(math.clamp((data.progress or 0) / math.max(1, data.target or 1), 0, 1), 0, 1, 0)
	else
		missionFrame.Visible = false
	end
end

function HUD:MissionProgress(data: any)
	if not missionFrame or not missionFrame.Visible then return end
	missionTitle.Text = "MISSION: " .. tostring(data.title):upper()
	missionDesc.Text = tostring(data.desc or "") .. "  [" .. tostring(data.progress) .. "/" .. tostring(data.target) .. "]"
	missionBar.Size = UDim2.new(math.clamp((data.progress or 0) / math.max(1, data.target or 1), 0, 1), 0, 1, 0)
end

function HUD:Notify(text: string, kind: string?)
	if not notifyFrame then return end
	local color = if kind == "danger" then C.NeonRed
		elseif kind == "money" then C.NeonGreen
		elseif kind == "warn" then C.NeonYellow
		else C.NeonCyan
	local msg = Instance.new("TextLabel")
	msg.Size = UDim2.new(1, 0, 0, 34)
	msg.BackgroundColor3 = Color3.fromRGB(12, 10, 28)
	msg.BackgroundTransparency = 0.25
	msg.BorderSizePixel = 1
	msg.BorderColor3 = color
	msg.TextColor3 = color
	msg.Text = text
	msg.TextScaled = true
	msg.Font = Enum.Font.GothamSemibold
	msg.TextWrapped = true
	msg.Parent = notifyFrame
	for _, child in ipairs(notifyFrame:GetChildren()) do
		if child ~= msg then child:Destroy() end
	end
	task.delay(4.5, function()
		if msg.Parent then
			TweenService:Create(msg, TweenInfo.new(0.4), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
			task.wait(0.4)
			msg:Destroy()
		end
	end)
end

function HUD:Scanner(data: any)
	HUD:Notify("SCANNER: " .. (data.name or "?") .. " — " .. tostring(data.stars) .. "★ (" .. tostring(data.reason) .. ") in " .. tostring(data.zone), "warn")
end

local function updateMap()
	if not mapContainer then return end
	local cam = workspace.CurrentCamera
	local myRoot = Utils.rootOf(client.player.Character)
	if not myRoot or not cam then return end
	local yaw = math.atan2(-cam.CFrame.LookVector.X, -cam.CFrame.LookVector.Z)
	local cosY, sinY = math.cos(yaw), math.sin(yaw)
	local scale = 0.19 -- studs -> pixels
	local center = Vector2.new(mapContainer.AbsoluteSize.X / 2, mapContainer.AbsoluteSize.Y / 2)

	local function dot(key: string, worldPos: Vector3, color: Color3, size: number)
		local d = Vector3.new(worldPos.X - myRoot.Position.X, 0, worldPos.Z - myRoot.Position.Z)
		local rx = d.X * cosY - d.Z * sinY
		local rz = d.X * sinY + d.Z * cosY
		local px = center.X + rx * scale
		local py = center.Y + rz * scale
		if px < -4 or py < -4 or px > mapContainer.AbsoluteSize.X + 4 or py > mapContainer.AbsoluteSize.Y + 4 then
			if mapDots[key] then mapDots[key].Visible = false end
			return
		end
		local f = mapDots[key]
		if not f then
			f = Instance.new("Frame")
			f.BorderSizePixel = 0
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Parent = mapContainer
			mapDots[key] = f
		end
		f.Visible = true
		f.Size = UDim2.new(0, size, 0, size)
		f.Position = UDim2.new(0, px, 0, py)
		f.BackgroundColor3 = color
	end

	for _, s in ipairs(Config.SETTLEMENTS) do
		dot("s_" .. s.id, Vector3.new(s.x, 0, s.z), if s.kind == "capital" then C.NeonPink else C.NeonCyan, if s.kind == "capital" then 10 else 6)
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= client.player then
			local r = Utils.rootOf(p.Character)
			if r then dot("p_" .. p.UserId, r.Position, C.NeonYellow, 6) end
		end
	end
	local npcFolder = Workspace:FindFirstChild("NeonViceWorld")
	if npcFolder then
		local npcs = npcFolder:FindFirstChild("NPCs")
		if npcs then
			local idx = 0
			for _, m in ipairs(npcs:GetChildren()) do
				local r = m:FindFirstChild("HumanoidRootPart")
				if r then
					local d = (r.Position - myRoot.Position).Magnitude
					if d < 140 then
						local roleColor = if m.Name:find("cop") or m.Name:find("swat") then C.NeonCyan
							elseif m.Name:find("criminal") or m.Name:find("gang") then C.NeonRed else Color3.fromRGB(180, 190, 220)
						dot("n_" .. idx, r.Position, roleColor, 3)
					end
				end
				idx += 1
			end
		end
	end
	-- player center arrow
	dot("me", myRoot.Position, C.NeonGreen, 7)
end

function HUD:Tick(dt: number)
	scanTimer += dt
	if scanTimer >= 0.35 then
		scanTimer = 0
		updateMap()
		local hum = client.player.Character and client.player.Character:FindFirstChildOfClass("Humanoid")
		if speedLbl and hum then
			local seat = hum.SeatPart
			if seat then
				speedLbl.Visible = true
				local vehModel = seat:FindFirstAncestorOfClass("Model")
				local vp = vehModel and vehModel:FindFirstChild("Root")
				local spd = if vp and vp:IsA("BasePart") then math.floor(vp.AssemblyLinearVelocity.Magnitude * 2) else 0
				speedLbl.Text = "SPEED " .. spd .. " KM/H  •  [E] EXIT"
			else
				speedLbl.Visible = false
			end
		end
	end
end

return HUD
