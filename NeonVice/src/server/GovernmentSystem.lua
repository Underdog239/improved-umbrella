--!strict
-- NEON VICE : Prime Minister, elections, taxes, laws, hit contracts
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(ReplicatedStorage.Shared.Config)
local Utils = require(ReplicatedStorage.Shared.Utils)

local Gov = {}
local C = Config.COLORS
local ctxRef: any = nil
local taxRate = Config.TAX_DEFAULT
local treasury = 25000
local pmUserId = 0 -- 0 = NPC Prime Minister Victor Vale
local pmName = "Victor Vale (NPC)"
local candidates: { [number]: string } = {} -- userId or 0 -> display name
local votes: { [number]: number } = {} -- voter userId -> candidate key
local bounties: { [number]: any } = {}
local bountyCounter = 0
local laws: { [string]: any } = {}
local electionsAt = 0
local taxHolidayUntil = 0
local hitmanTimer = 0
local martialUntil = 0

function Gov.Init(ctx)
	ctxRef = ctx
	electionsAt = os.clock() + Config.ELECTION_INTERVAL
	candidates[0] = "Victor Vale (NPC)"
end

function Gov:GetSummary(player: Player)
	return {
		pmUserId = pmUserId,
		pmName = pmName,
		taxRate = taxRate,
		isTaxHoliday = os.clock() < taxHolidayUntil,
		treasury = math.floor(treasury),
		electionIn = math.max(0, math.floor(electionsAt - os.clock())),
		candidates = candidates,
		votes = votes,
		laws = laws,
		voted = votes[player.UserId] ~= nil,
		isPM = pmUserId ~= 0 and pmUserId == player.UserId,
		martialLaw = os.clock() < martialUntil,
		myVotes = votes[player.UserId],
	}
end
Gov.GetSummary = Gov.GetSummary

function Gov:CollectTax(amount: number, player: Player?, reason: string?)
	if amount > 0 then treasury += amount end
end
Gov.CollectTax = Gov.CollectTax

function Gov:Nominate(player: Player, candidate: any)
	if not ctxRef.Charge(player, 500, "nomination") then
		return { ok = false, err = "Nomination costs $500." }
	end
	local key = if candidate == "self" or candidate == nil then player.UserId else tonumber(candidate)
	if not key then return { ok = false, err = "Invalid candidate" } end
	local target = game:GetService("Players"):GetPlayerByUserId(key)
	candidates[key] = target and target.Name or "Victor Vale (NPC)"
	ctxRef.Notify(player, "Nomination registered.", "info")
	return { ok = true, data = { text = "Nominated " .. candidates[key] } }
end

function Gov:Vote(player: Player, candidate: any)
	local key = if candidate == "self" then player.UserId else tonumber(candidate)
	if key == nil then key = 0 end
	if candidates[key] == nil then
		if key == 0 then candidates[0] = "Victor Vale (NPC)"
		elseif key == player.UserId then candidates[key] = player.Name
		else return { ok = false, err = "Candidate not nominated. Nominate them first ($500)." } end
	end
	votes[player.UserId] = key
	ctxRef.Notify(player, "Ballot cast for " .. candidates[key] .. ".", "info")
	return { ok = true, data = { text = "Voted: " .. candidates[key] } }
end

local function holdElection()
	local tallies: { [number]: number } = {}
	for _, choice in pairs(votes) do
		tallies[choice] = (tallies[choice] or 0) + 1
	end
	local bestKey, bestVotes = pmUserId, -1
	for key, count in pairs(tallies) do
		if count > bestVotes then bestKey, bestVotes = key, count end
	end
	if bestVotes <= 0 then bestKey = pmUserId end
	local oldPM = pmUserId
	pmUserId = bestKey
	if pmUserId == 0 then
		pmName = "Victor Vale (NPC)"
	else
		local p = game:GetService("Players"):GetPlayerByUserId(pmUserId)
		pmName = p and p.Name or candidates[pmUserId] or "Unknown"
		local st = p and ctxRef.State(p)
		if st then st.Job = "PrimeMinister" end
		if p then ctxRef.Notify(p, "You have been elected PRIME MINISTER! Set taxes, pass laws, place hits.", "money") end
	end
	if oldPM ~= 0 and oldPM ~= pmUserId then
		local oldPlayer = game:GetService("Players"):GetPlayerByUserId(oldPM)
		local st = oldPlayer and ctxRef.State(oldPlayer)
		if st and st.Job == "PrimeMinister" then st.Job = "Unemployed" end
	end
	votes = {}
	candidates = { [0] = "Victor Vale (NPC)" }
	if pmUserId ~= 0 then candidates[pmUserId] = pmName end
	electionsAt = os.clock() + Config.ELECTION_INTERVAL
	ctxRef.Broadcast("notify", { text = "ELECTION RESULT: " .. pmName .. " is Prime Minister!", kind = "info" })
end

function Gov:IsPM(player: Player): boolean
	return pmUserId ~= 0 and pmUserId == player.UserId
end

function Gov:SetTax(player: Player, rate: number)
	if not self:IsPM(player) then return { ok = false, err = "Only the Prime Minister can set taxes." } end
	taxRate = Utils.clamp(math.floor(tonumber(rate) or taxRate), 0, 35)
	ctxRef.Broadcast("notify", { text = pmName .. " set the income tax to " .. taxRate .. "%", kind = "warn" })
	return { ok = true, data = { taxRate = taxRate } }
end

function Gov:PassLaw(player: Player, law: string)
	if not self:IsPM(player) then return { ok = false, err = "Only the Prime Minister can pass laws." } end
	local cost = 3000
	if treasury < cost then return { ok = false, err = "Treasury needs $3,000." } end
	treasury -= cost
	laws[law] = { passedBy = pmName, at = os.time() }
	if law == "Tax Holiday" then
		taxHolidayUntil = os.clock() + 180
		ctxRef.Broadcast("notify", { text = "LAW PASSED: 2-minute Tax Holiday!", kind = "money" })
	elseif law == "Avocado Amnesty" then
		Config.ITEMS.Avocado.tag = "food"
		ctxRef.Broadcast("notify", { text = "LAW PASSED: Avocado legalized in Neon Vice!", kind = "info" })
	elseif law == "Avocado Ban" then
		Config.ITEMS.Avocado.tag = "contraband"
		ctxRef.Broadcast("notify", { text = "LAW PASSED: Avocado contraband again!", kind = "warn" })
	elseif law == "Martial Law" then
		martialUntil = os.clock() + 180
		ctxRef.Broadcast("notify", { text = "LAW PASSED: Martial Law — SWAT everywhere!", kind = "danger" })
	else
		ctxRef.Broadcast("notify", { text = "LAW PASSED: " .. law, kind = "info" })
	end
	return { ok = true, data = { text = "Law passed: " .. law } }
end

local impeachVotes: { [number]: boolean } = {}

function Gov:Impeach(player: Player)
	if pmUserId == 0 then return { ok = false, err = "The NPC PM can only be removed by election or assassination." } end
	impeachVotes[player.UserId] = true
	local total = #Players:GetPlayers()
	local yes = 0
	for _ in pairs(impeachVotes) do yes += 1 end
	if yes / math.max(1, total) >= 0.6 or total == 1 then
		impeachVotes = {}
		local old = pmUserId
		pmUserId = 0
		pmName = "Victor Vale (NPC)"
		local oldP = game:GetService("Players"):GetPlayerByUserId(old)
		local st = oldP and ctxRef.State(oldP)
		if st and st.Job == "PrimeMinister" then st.Job = "Unemployed" end
		electionsAt = os.clock() + 60
		ctxRef.Broadcast("notify", { text = "PM impeached! Emergency election in 60 seconds.", kind = "danger" })
		return { ok = true, data = { text = "Impeached" } }
	end
	return { ok = false, err = "Vote failed" }
end

function Gov:GetBounties()
	local out = {}
	for _, b in pairs(bounties) do
		if not b.done then
			table.insert(out, {
				id = b.id, targetName = b.targetName, targetUserId = b.targetUserId,
				amount = b.amount, issuer = b.issuer,
			})
		end
	end
	return out
end
Gov.GetBounties = Gov.GetBounties

function Gov:PlaceHit(player: Player, target: string, amount: number?)
	if not self:IsPM(player) then return { ok = false, err = "Only the Prime Minister can place hits on people." } end
	if type(target) ~= "string" or #target < 2 or #target > 40 then return { ok = false, err = "Enter a target name." } end
	local reward = Utils.clamp(math.floor(tonumber(amount) or 2500), 500, 8000)
	if treasury < reward then return { ok = false, err = "Treasury has insufficient funds." } end
	treasury -= reward
	bountyCounter += 1
	local targetPlayer = nil
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Name:lower() == target:lower() then targetPlayer = p break end
	end
	bounties[bountyCounter] = {
		id = bountyCounter, targetName = targetPlayer and targetPlayer.Name or target,
		targetUserId = targetPlayer and targetPlayer.UserId or nil,
		amount = reward, issuer = pmName, done = false,
	}
	ctxRef.Broadcast("notify", { text = "CONTRACT ISSUED: " .. bountyCounter .. " — " .. target .. " ($" .. reward .. ")", kind = "danger" })
	return { ok = true, data = { text = "Hit placed on " .. target } }
end

function Gov:CancelHit(player: Player, id: number)
	if not self:IsPM(player) then return { ok = false, err = "PM only" } end
	local b = bounties[id]
	if not b or b.done then return { ok = false, err = "Contract not active" } end
	b.done = true
	treasury += math.floor(b.amount * 0.5)
	return { ok = true, data = { text = "Contract cancelled" } }
end

function Gov:CheckBounty(killer: Player, victim: any)
	if not victim or not victim.Name then return end
	for _, b in pairs(bounties) do
		if not b.done and (b.targetUserId == victim.UserId or b.targetName:lower() == victim.Name:lower()) then
			b.done = true
			ctxRef.GiveMoney(killer, b.amount, "bounty")
			ctxRef.Track(killer, "bounty_claimed", 1)
			ctxRef.Notify(killer, "BOUNTY CLAIMED: " .. Utils.formatMoney(b.amount) .. " for " .. b.targetName, "money")
		end
	end
end

function Gov:OnPMKilled(killer: Player?)
	ctxRef.Broadcast("notify", { text = "PRIME MINISTER ASSASSINATED! MARTIAL LAW DECLARED!", kind = "danger" })
	martialUntil = os.clock() + 180
	if pmUserId ~= 0 then
		local p = game:GetService("Players"):GetPlayerByUserId(pmUserId)
		local st = p and ctxRef.State(p)
		if st and st.Job == "PrimeMinister" then st.Job = "Unemployed" end
	end
	pmUserId = 0
	pmName = "Victor Vale (NPC)"
	candidates = { [0] = "Victor Vale (NPC)" }
	votes = {}
	electionsAt = os.clock() + 45
	if killer then
		ctxRef.Track(killer, "pm_killed", 1)
		ctxRef.GiveMoney(killer, 5000, "assassination")
		ctxRef.AddHeat(killer, 5, "assassination")
		self:PlaceHit(killer, killer.Name, 3000) -- NPC PM retaliates with a contract
	end
end

function Gov:AssassinatePM(player: Player, npcId: string)
	local npc = ctxRef.System("NPC").Get(npcId)
	if not npc or not npc.IsPM then return { ok = false, err = "Not the Prime Minister" } end
	npc.LastAttacker = player
	npc.Humanoid:TakeDamage(9999)
	return { ok = true, data = { text = "Prime Minister eliminated!" } }
end

function Gov.Update(dt: number, ctx)
	ctxRef = ctx
	local now = os.clock()
	if now >= electionsAt then holdElection() end
	if now < taxHolidayUntil then taxRate = 0 end

	-- NPC Prime Minister occasionally places a hit on a random online player
	if pmUserId == 0 and math.random() < dt * 0.012 and #Players:GetPlayers() > 0 then
		local p = Utils.pick(ctx.rng, Players:GetPlayers())
		if p then self:PlaceHit(p, p.Name, 2000) end
	end

	-- dispatch NPC hitmen for active player bounties
	hitmanTimer += dt
	if hitmanTimer >= 18 then
		hitmanTimer = 0
		for _, b in pairs(bounties) do
			if not b.done and b.targetUserId then
				local target = game:GetService("Players"):GetPlayerByUserId(b.targetUserId)
				local root = target and Utils.rootOf(target.Character)
				if root then
					local pos = root.Position + Vector3.new(ctx.rng:NextNumber(-95, 95), 2, ctx.rng:NextNumber(-95, 95))
					if not ctx.System("World"):IsWater(pos) then
						local hitman = ctx.System("NPC").Spawn("gang", Config.SETTLEMENTS[1], pos)
						hitman.Aggro[b.targetUserId] = true
						hitman.State = "fight"
						hitman.StateUntil = now + 45
						ctx.System("NPC").Say(hitman, "Contract out on " .. target.Name .. ". Nothing personal.")
					end
				end
			end
		end
	end
end

return Gov
