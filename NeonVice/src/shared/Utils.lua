--!strict
local Utils = {}

function Utils.lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

function Utils.clamp(v: number, lo: number, hi: number): number
	return math.max(lo, math.min(hi, v))
end

function Utils.randInt(rng: Random, lo: number, hi: number): number
	return rng:NextInteger(lo, hi)
end

function Utils.pick(rng: Random, t: { any }): any
	return t[rng:NextInteger(1, #t)]
end

function Utils.chance(rng: Random, p: number): boolean
	return rng:NextNumber() < p
end

function Utils.formatMoney(n: number): string
	local abs = math.abs(math.floor(n))
	local s = tostring(abs)
	local formatted = s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	if n < 0 then formatted = "-" .. formatted end
	return "$" .. formatted
end

function Utils.getDistance(a: Vector3, b: Vector3): number
	return (a - b).Magnitude
end

function utilsRotY(deg: number): CFrame
	return CFrame.Angles(0, math.rad(deg), 0)
end
Utils.rotY = utilsRotY

function Utils.getCharacter(player: Player): Model?
	return player.Character
end

function Utils.humanoidOf(model: Model?): Humanoid?
	return model and model:FindFirstChildOfClass("Humanoid") or nil
end

function Utils.rootOf(model: Model?): BasePart?
	return model and (model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("PrimaryPart")) or nil
end

function Utils.deepCopy(t: any): any
	if type(t) ~= "table" then return t end
	local out = {}
	for k, v in pairs(t) do out[k] = Utils.deepCopy(v) end
	return out
end

function Utils.safeCall(fn: () -> (), label: string)
	local ok, err = pcall(fn)
	if not ok then
		warn("[NeonVice] " .. label .. " failed: " .. tostring(err))
	end
end

Utils.FIRST_NAMES = {
	"Alex", "Maya", "Dante", "Nova", "Kai", "Sofia", "Rico", "Luna", "Mateo", "Zara",
	"Juno", "Cole", "Ivy", "Rohan", "Elena", "Marcus", "Talia", "Vince", "Nina", "Otis",
	"Kira", "Leo", "Amara", "Felix", "Sable", "Theo", "Ruby", "Dex", "Cass", "Milo",
	"Yara", "Gabe", "Nadia", "Cruz", "Sasha", "Ezra", "Priya", "Damon", "Jade", "Enzo",
}
Utils.LAST_NAMES = {
	"Vega", "Kowalski", "Santos", "Chen", "Moretti", "Patel", "Reyes", "Novak", "Bauer", "Kim",
	"Silva", "Okafor", "Romanov", "Diaz", "Haddad", "Brooks", "Tanaka", "Mercer", "Voss", "Alvarez",
	"Frost", "Mendez", "Shah", "Carter", "Volkov", "Ito", "Kane", "Sato", "Rossi", "Rahman",
}
Utils.NPC_NAMES = {}
for _, f in ipairs(Utils.FIRST_NAMES) do
	for _, l in ipairs(Utils.LAST_NAMES) do
		table.insert(Utils.NPC_NAMES, f .. " " .. l)
	end
end

Utils.SHIRT_COLORS = {
	Color3.fromRGB(220, 60, 120), Color3.fromRGB(40, 190, 200), Color3.fromRGB(240, 200, 70),
	Color3.fromRGB(110, 80, 210), Color3.fromRGB(60, 190, 110), Color3.fromRGB(225, 120, 50),
	Color3.fromRGB(230, 230, 240), Color3.fromRGB(50, 55, 70), Color3.fromRGB(160, 60, 65),
	Color3.fromRGB(80, 130, 180), Color3.fromRGB(210, 160, 210), Color3.fromRGB(45, 150, 130),
}
Utils.SKIN_COLORS = {
	Color3.fromRGB(255, 219, 172), Color3.fromRGB(241, 194, 125), Color3.fromRGB(224, 172, 105),
	Color3.fromRGB(198, 134, 66),  Color3.fromRGB(141, 85, 36),   Color3.fromRGB(98, 64, 38),
	Color3.fromRGB(255, 232, 203), Color3.fromRGB(176, 120, 79),
}
Utils.PANTS_COLORS = {
	Color3.fromRGB(28, 32, 44), Color3.fromRGB(44, 48, 62), Color3.fromRGB(62, 50, 44),
	Color3.fromRGB(30, 48, 72), Color3.fromRGB(48, 40, 66), Color3.fromRGB(76, 78, 84),
}

function Utils.makePart(parent: Instance?, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material, neon: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if neon then
		p.Material = Enum.Material.Neon
	end
	if parent then p.Parent = parent end
	return p
end

return Utils
