--!strict
-- NEON VICE : Cinematic opening cutscene
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Cutscene = {}
local client: any = nil
local playing = false
local overlay: Frame? = nil
local titleLbl: TextLabel? = nil
local subLbl: TextLabel? = nil
local skipBtn: TextButton? = nil

function Cutscene.IsPlaying(): boolean
	return playing
end

function Cutscene.Init(c: any)
	client = c
	local gui = Instance.new("ScreenGui")
	gui.Name = "NeonViceIntro"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 100
	gui.Parent = c.player:WaitForChild("PlayerGui")

	overlay = Instance.new("Frame")
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Color3.fromRGB(6, 4, 16)
	overlay.BackgroundTransparency = 0.65
	overlay.BorderSizePixel = 0
	overlay.Visible = false
	overlay.Parent = gui

	local titleFrame = Instance.new("Frame")
	titleFrame.Size = UDim2.new(0.9, 0, 0.24, 0)
	titleFrame.Position = UDim2.new(0.05, 0, 0.62, 0)
	titleFrame.BackgroundTransparency = 1
	titleFrame.Parent = overlay

	titleLbl = Instance.new("TextLabel")
	titleLbl.Size = UDim2.fromScale(1, 0.65)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text = "NEON VICE"
	titleLbl.TextColor3 = Color3.fromRGB(255, 45, 149)
	titleLbl.Font = Enum.Font.GothamBlack
	titleLbl.TextScaled = true
	titleLbl.TextStrokeTransparency = 0
	titleLbl.TextStrokeColor3 = Color3.fromRGB(20, 4, 40)
	titleLbl.Parent = titleFrame

	subLbl = Instance.new("TextLabel")
	subLbl.Size = UDim2.fromScale(1, 0.32)
	subLbl.Position = UDim2.fromScale(0, 0.68)
	subLbl.BackgroundTransparency = 1
	subLbl.Text = "THE CITY NEVER SLEEPS"
	subLbl.TextColor3 = Color3.fromRGB(0, 240, 255)
	subLbl.Font = Enum.Font.GothamBold
	subLbl.TextScaled = true
	subLbl.Parent = titleFrame

	skipBtn = Instance.new("TextButton")
	skipBtn.Size = UDim2.new(0, 180, 0, 44)
	skipBtn.Position = UDim2.new(1, -200, 1, -64)
	skipBtn.BackgroundColor3 = Color3.fromRGB(20, 14, 38)
	skipBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	skipBtn.Text = "SKIP INTRO →"
	skipBtn.Font = Enum.Font.GothamBold
	skipBtn.TextSize = 16
	skipBtn.Visible = false
	skipBtn.Parent = gui
	skipBtn.MouseButton1Click:Connect(function() Cutscene:Finish() end)

	UserInputService.InputBegan:Connect(function(input)
		if playing and (input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.Space) then
			Cutscene:Finish()
		end
	end)
end

local function finishLocal()
	playing = false
	if overlay then overlay.Visible = false end
	if skipBtn then skipBtn.Visible = false end
	local cam = workspace.CurrentCamera
	if cam then cam.CameraType = Enum.CameraType.Custom end
	client.APIRequest("cutsceneDone")
end
Cutscene.Finish = finishLocal

function Cutscene:Play(shots: any)
	if playing or not shots or #shots == 0 then return end
	playing = true
	if overlay then overlay.Visible = true end
	if skipBtn then skipBtn.Visible = true end
	local cam = workspace.CurrentCamera
	if not cam then playing = false return end
	cam.CameraType = Enum.CameraType.Scriptable

	task.spawn(function()
		for _, shot in ipairs(shots) do
			if not playing then break end
			cam.CFrame = CFrame.new(shot.pos, shot.look)
			if titleLbl then titleLbl.Text = shot.title or "NEON VICE" end
			if subLbl then subLbl.Text = shot.sub or "" end
			local t = 0
			local dur = shot.dur or 3
			while t < dur and playing do
				task.wait(0.03)
				t += 0.03
				cam.CFrame = CFrame.new(shot.pos + Vector3.new(math.sin(t) * 4, math.cos(t * 0.7) * 2, 0), shot.look)
			end
		end
		if playing then finishLocal() end
	end)
end

return Cutscene
