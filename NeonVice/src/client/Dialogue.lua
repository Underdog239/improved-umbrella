--!strict
-- NEON VICE : Interactive NPC dialogue (talk back)
local TweenService = game:GetService("TweenService")

local Dialogue = {}
local client: any = nil
local gui: ScreenGui? = nil
local panel: Frame? = nil
local nameLbl: TextLabel? = nil
local lineLbl: TextLabel? = nil
local repliesFrame: Frame? = nil
local textBox: TextBox? = nil
local currentId = ""

function Dialogue.Init(c: any)
	client = c
	gui = Instance.new("ScreenGui")
	gui.Name = "NeonViceDialogue"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 40
	gui.Parent = c.player:WaitForChild("PlayerGui")

	panel = Instance.new("Frame")
	panel.Size = UDim2.new(0, 560, 0, 260)
	panel.Position = UDim2.new(0.5, 0, 1, -300)
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.BackgroundColor3 = Color3.fromRGB(14, 12, 30)
	panel.BackgroundTransparency = 0.08
	panel.BorderSizePixel = 2
	panel.BorderColor3 = Color3.fromRGB(0, 240, 255)
	panel.Visible = false
	panel.Parent = gui

	nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, -60, 0, 34)
	nameLbl.Position = UDim2.new(0, 16, 0, 8)
	nameLbl.BackgroundTransparency = 1
	nameLbl.TextColor3 = Color3.fromRGB(255, 45, 149)
	nameLbl.Font = Enum.Font.GothamBlack
	nameLbl.TextSize = 20
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.Parent = panel

	local close = Instance.new("TextButton")
	close.Size = UDim2.new(0, 36, 0, 30)
	close.Position = UDim2.new(1, -44, 0, 10)
	close.BackgroundColor3 = Color3.fromRGB(50, 20, 44)
	close.TextColor3 = Color3.fromRGB(255, 255, 255)
	close.Text = "X"
	close.Font = Enum.Font.GothamBold
	close.TextSize = 16
	close.Parent = panel
	close.MouseButton1Click:Connect(function() Dialogue:Close() end)

	lineLbl = Instance.new("TextLabel")
	lineLbl.Size = UDim2.new(1, -32, 0, 62)
	lineLbl.Position = UDim2.new(0, 16, 0, 46)
	lineLbl.BackgroundTransparency = 1
	lineLbl.TextColor3 = Color3.fromRGB(235, 240, 255)
	lineLbl.Font = Enum.Font.Gotham
	lineLbl.TextSize = 17
	lineLbl.TextWrapped = true
	lineLbl.TextXAlignment = Enum.TextXAlignment.Left
	lineLbl.TextYAlignment = Enum.TextYAlignment.Top
	lineLbl.Parent = panel

	repliesFrame = Instance.new("Frame")
	repliesFrame.Size = UDim2.new(1, -32, 0, 92)
	repliesFrame.Position = UDim2.new(0, 16, 0, 114)
	repliesFrame.BackgroundTransparency = 1
	repliesFrame.Parent = panel

	textBox = Instance.new("TextBox")
	textBox.Size = UDim2.new(1, -110, 0, 36)
	textBox.Position = UDim2.new(0, 16, 1, -44)
	textBox.BackgroundColor3 = Color3.fromRGB(26, 24, 48)
	textBox.BorderSizePixel = 1
	textBox.BorderColor3 = Color3.fromRGB(0, 240, 255)
	textBox.TextColor3 = Color3.fromRGB(255, 255, 255)
	textBox.PlaceholderText = "Type your reply to the NPC..."
	textBox.Font = Enum.Font.Gotham
	textBox.TextSize = 15
	textBox.ClearTextOnFocus = true
	textBox.Parent = panel

	local send = Instance.new("TextButton")
	send.Size = UDim2.new(0, 84, 0, 36)
	send.Position = UDim2.new(1, -100, 1, -44)
	send.BackgroundColor3 = Color3.fromRGB(255, 45, 149)
	send.TextColor3 = Color3.fromRGB(255, 255, 255)
	send.Text = "SEND"
	send.Font = Enum.Font.GothamBold
	send.TextSize = 15
	send.Parent = panel

	local function submit(text: string)
		if text == "" or currentId == "" then return end
		client.RE_Dialogue:FireServer(currentId, text)
		textBox.Text = ""
	end
	send.MouseButton1Click:Connect(function() submit(textBox.Text) end)
	textBox.FocusLost:Connect(function(enterPressed)
		if enterPressed then submit(textBox.Text) end
	end)
end

function Dialogue:Open(data: any)
	if not panel then return end
	currentId = data.id or ""
	nameLbl.Text = (data.name or "Local") .. "  •  " .. tostring(data.role or ""):gsub("_", " "):upper()
	lineLbl.Text = "\"" .. (data.line or "...") .. "\""
	for _, child in ipairs(repliesFrame:GetChildren()) do child:Destroy() end
	local replies = data.replies or {}
	for i, r in ipairs(replies) do
		local col = (i - 1) % 2
		local row = math.floor((i - 1) / 2)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(0.48, 0, 0, 36)
		btn.Position = UDim2.new(col * 0.52, 0, row * 42, 0)
		btn.BackgroundColor3 = Color3.fromRGB(30, 28, 56)
		btn.BorderSizePixel = 1
		btn.BorderColor3 = Color3.fromRGB(0, 240, 255)
		btn.TextColor3 = Color3.fromRGB(225, 235, 255)
		btn.Text = r
		btn.TextScaled = true
		btn.Font = Enum.Font.GothamMedium
		btn.Parent = repliesFrame
		btn.MouseButton1Click:Connect(function()
			client.RE_Dialogue:FireServer(currentId, r)
		end)
	end
	panel.Visible = true
	panel.Position = UDim2.new(0.5, 0, 1, 10)
	TweenService:Create(panel, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 1, -300),
	}):Play()
end

function Dialogue:Close()
	if panel then panel.Visible = false end
	currentId = ""
end

return Dialogue
