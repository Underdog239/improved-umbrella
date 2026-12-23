--!strict
-- NEON VICE : Client visual juice (shake, muzzle flash, hit flash)
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Effects = {}
local client: any = nil
local shakeTime = 0
local shakePower = 0
local flash: Frame? = nil

function Effects.Init(c: any)
	client = c
	local gui = Instance.new("ScreenGui")
	gui.Name = "NeonViceFX"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 5
	gui.Parent = c.player:WaitForChild("PlayerGui")
	flash = Instance.new("Frame")
	flash.Name = "Flash"
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = Color3.fromRGB(255, 200, 120)
	flash.BackgroundTransparency = 1
	flash.BorderSizePixel = 0
	flash.Parent = gui
end

function Effects:Shake(power: number?)
	shakePower = math.max(shakePower, math.clamp(power or 0.5, 0.2, 2.2))
	shakeTime = 0.35
	if flash then
		flash.BackgroundColor3 = Color3.fromRGB(255, 160, 70)
		flash.BackgroundTransparency = 0.72
		TweenService:Create(flash, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
	end
end

function Effects:MuzzleFlash(weaponName: string)
	if flash then
		flash.BackgroundColor3 = if weaponName == "Taser" then Color3.fromRGB(80, 220, 255) else Color3.fromRGB(255, 225, 140)
		flash.BackgroundTransparency = 0.9
		TweenService:Create(flash, TweenInfo.new(0.08), { BackgroundTransparency = 1 }):Play()
	end
end

function Effects:Tick(dt: number)
	if shakeTime > 0 then
		shakeTime -= dt
		local cam = workspace.CurrentCamera
		if cam then
			local offset = Vector3.new(
				(math.random() - 0.5) * shakePower,
				(math.random() - 0.5) * shakePower,
				(math.random() - 0.5) * shakePower * 0.5
			)
			cam.CFrame = cam.CFrame * CFrame.new(offset)
		end
		if shakeTime <= 0 then shakePower = 0 end
	end
end

return Effects
