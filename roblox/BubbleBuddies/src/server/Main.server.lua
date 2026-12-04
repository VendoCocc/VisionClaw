--[[
	Bubble Buddies - Server
	All game rules run here: the client only asks, the server decides.
]]

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)

local DataService = require(script.Parent.DataService)
local Leaderboard = require(script.Parent.Leaderboard)
local PetService = require(script.Parent.PetService)
local WorldBuilder = require(script.Parent.WorldBuilder)

------------------------------------------------------------------------
-- Remotes
------------------------------------------------------------------------

local remotesFolder = Instance.new("Folder")
remotesFolder.Name = "Remotes"

local function remoteEvent(name)
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotesFolder
	return r
end

local Remotes = {
	Blow = remoteEvent("Blow"),
	BuyWand = remoteEvent("BuyWand"),
	BuyBottle = remoteEvent("BuyBottle"),
	EquipPet = remoteEvent("EquipPet"),
	UnequipPet = remoteEvent("UnequipPet"),
	EquipBest = remoteEvent("EquipBest"),
	DeletePet = remoteEvent("DeletePet"),
	Rebirth = remoteEvent("Rebirth"),
	Teleport = remoteEvent("Teleport"),
	UnlockZone = remoteEvent("UnlockZone"),
	ClaimGift = remoteEvent("ClaimGift"),
	-- server -> client
	Data = remoteEvent("Data"),
	Stats = remoteEvent("Stats"),
	Notify = remoteEvent("Notify"),
	Announce = remoteEvent("Announce"),
	HatchResult = remoteEvent("HatchResult"),
}
local RedeemCode = Instance.new("RemoteFunction")
RedeemCode.Name = "RedeemCode"
RedeemCode.Parent = remotesFolder

------------------------------------------------------------------------
-- World
------------------------------------------------------------------------

local world = WorldBuilder.Build()
remotesFolder.Parent = ReplicatedStorage -- clients wait for this: the world is ready

------------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------------

local session = {} -- [player] = { joined, giftsClaimed, lastBlow, lastFullNotice }

local function now()
	return os.time()
end

local function rootOf(player)
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function currentZone(player, data)
	local root = rootOf(player)
	return Formulas.EffectiveZone(data, root and root.Position)
end

local function notify(player, key, params, kind)
	Remotes.Notify:FireClient(player, key, params, kind or "info")
end

local function pushData(player)
	local data = DataService.Get(player)
	local s = session[player]
	if not data or not s then
		return
	end
	Remotes.Data:FireClient(player, data, {
		giftReadyAt = s.joined + (s.giftsClaimed + 1) * Config.GIFT_INTERVAL,
		serverTime = now(),
	})
	Leaderboard.UpdateStats(player, data)
end

local function pushStats(player)
	local data = DataService.Get(player)
	if not data then
		return
	end
	Remotes.Stats:FireClient(player, data.coins, data.bubbles, data.totalBubbles)
end

local function spend(player, data, price)
	if data.coins < price then
		notify(player, "notEnough", { n = price }, "error")
		return false
	end
	data.coins = data.coins - price
	return true
end

-- A reward that grows with the player so it always feels good
local function scaledReward(player, data, blows, minimum)
	return math.max(minimum, math.floor(Formulas.BlowAmount(data, currentZone(player, data)) * blows))
end

local function equipBest(data)
	local slots = Formulas.EquipSlots(data)
	local sorted = Formulas.SortPets(data.pets)
	data.equipped = {}
	for i = 1, math.min(slots, #sorted) do
		table.insert(data.equipped, sorted[i].uid)
	end
end

local function givePet(player, data, petId)
	local uid = data.nextUid
	data.nextUid = data.nextUid + 1
	table.insert(data.pets, { uid = uid, id = petId })
	-- Kids should not have to manage pets: auto-equip if it's an upgrade
	local before = Formulas.PetBoost(data)
	local previous = data.equipped
	equipBest(data)
	if Formulas.PetBoost(data) < before then
		data.equipped = previous
	end
	PetService.Refresh(player, data)
	return uid
end

------------------------------------------------------------------------
-- Actions
------------------------------------------------------------------------

local function sell(player)
	local data = DataService.Get(player)
	if not data or data.bubbles <= 0 then
		return
	end
	local earned = data.bubbles
	data.coins = data.coins + earned
	data.bubbles = 0
	notify(player, "sold", { n = earned }, "coins")
	pushStats(player)
end

local function hatch(player, zoneIndex)
	local data = DataService.Get(player)
	local egg = nil
	for _, e in ipairs(Config.Eggs) do
		if e.zone == zoneIndex then
			egg = e
		end
	end
	if not data or not egg then
		return
	end
	if data.maxZone < egg.zone then
		notify(player, "zoneLocked", nil, "error")
		return
	end
	if #data.pets >= Config.MAX_PETS then
		notify(player, "invFull", nil, "error")
		return
	end
	if not spend(player, data, egg.price) then
		return
	end

	local total = 0
	for _, entry in ipairs(egg.pets) do
		total = total + entry[2]
	end
	local roll = Random.new():NextNumber(0, total)
	local petId = egg.pets[1][1]
	for _, entry in ipairs(egg.pets) do
		roll = roll - entry[2]
		if roll <= 0 then
			petId = entry[1]
			break
		end
	end

	givePet(player, data, petId)
	Remotes.HatchResult:FireClient(player, petId, egg.zone)
	pushData(player)

	local rarity = Config.Pets[petId].rarity
	if Config.Rarities[rarity].order >= Config.Rarities.Legendary.order then
		Remotes.Announce:FireAllClients("announceHatch", {
			player = player.DisplayName,
			pet = Config.Pets[petId].name,
			rarity = rarity,
		})
	end
end

local function unlockZone(player, zoneIndex)
	local data = DataService.Get(player)
	local zone = Config.Zones[zoneIndex]
	if not data or not zone or zoneIndex <= data.maxZone then
		return
	end
	if zoneIndex > data.maxZone + 1 then
		notify(player, "unlockPrev", { zone = Config.Zones[data.maxZone + 1].name }, "error")
		return
	end
	if not spend(player, data, zone.price) then
		return
	end
	data.maxZone = zoneIndex
	notify(player, "zoneUnlocked", { zone = zone.name }, "success")
	pushData(player)
end

local function openChest(player)
	local data = DataService.Get(player)
	if not data then
		return
	end
	local waitLeft = data.lastChest + Config.CHEST_COOLDOWN - now()
	if waitLeft > 0 then
		notify(player, "chestWait", { t = string.format("%d:%02d", math.floor(waitLeft / 60), waitLeft % 60) }, "error")
		return
	end
	local reward = scaledReward(player, data, 150, 500)
	data.coins = data.coins + reward
	data.lastChest = now()
	notify(player, "chestGot", { n = reward }, "success")
	pushData(player)
end

ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
	local action = prompt:GetAttribute("Action")
	local arg = prompt:GetAttribute("Arg")
	if action == "Hatch" then
		hatch(player, arg)
	elseif action == "Unlock" then
		unlockZone(player, arg)
	elseif action == "Chest" then
		openChest(player)
	end
	-- "Shop" and "Rebirth" just open windows: handled by the client
end)

------------------------------------------------------------------------
-- Remote handlers (never trust the client: check every argument)
------------------------------------------------------------------------

Remotes.Blow.OnServerEvent:Connect(function(player)
	local data = DataService.Get(player)
	local s = session[player]
	if not data or not s then
		return
	end
	local t = os.clock()
	if t - s.lastBlow < Config.BLOW_COOLDOWN * 0.8 then
		return
	end
	s.lastBlow = t

	local capacity = Formulas.Capacity(data)
	if data.bubbles >= capacity then
		if t - s.lastFullNotice > 4 then
			s.lastFullNotice = t
			notify(player, "full", nil, "full")
		end
		return
	end
	local amount = math.min(capacity - data.bubbles, Formulas.BlowAmount(data, currentZone(player, data)))
	data.bubbles = data.bubbles + amount
	data.totalBubbles = data.totalBubbles + amount
	pushStats(player)
end)

Remotes.BuyWand.OnServerEvent:Connect(function(player, index)
	local data = DataService.Get(player)
	if not data or type(index) ~= "number" then
		return
	end
	local wand = Config.Wands[index]
	if not wand or index ~= data.wand + 1 then
		return
	end
	if spend(player, data, wand.price) then
		data.wand = index
		notify(player, "bought", { item = wand.name }, "success")
		pushData(player)
	end
end)

Remotes.BuyBottle.OnServerEvent:Connect(function(player, index)
	local data = DataService.Get(player)
	if not data or type(index) ~= "number" then
		return
	end
	local bottle = Config.Bottles[index]
	if not bottle or index ~= data.bottle + 1 then
		return
	end
	if spend(player, data, bottle.price) then
		data.bottle = index
		notify(player, "bought", { item = bottle.name }, "success")
		pushData(player)
	end
end)

Remotes.EquipPet.OnServerEvent:Connect(function(player, uid)
	local data = DataService.Get(player)
	if not data or type(uid) ~= "number" or not Formulas.FindPet(data, uid) or Formulas.IsEquipped(data, uid) then
		return
	end
	local slots = Formulas.EquipSlots(data)
	if #data.equipped >= slots then
		notify(player, "slotsFull", { n = slots }, "error")
		return
	end
	table.insert(data.equipped, uid)
	PetService.Refresh(player, data)
	pushData(player)
end)

Remotes.UnequipPet.OnServerEvent:Connect(function(player, uid)
	local data = DataService.Get(player)
	if not data or type(uid) ~= "number" then
		return
	end
	for i, equippedUid in ipairs(data.equipped) do
		if equippedUid == uid then
			table.remove(data.equipped, i)
			break
		end
	end
	PetService.Refresh(player, data)
	pushData(player)
end)

Remotes.EquipBest.OnServerEvent:Connect(function(player)
	local data = DataService.Get(player)
	if not data then
		return
	end
	equipBest(data)
	PetService.Refresh(player, data)
	pushData(player)
end)

Remotes.DeletePet.OnServerEvent:Connect(function(player, uid)
	local data = DataService.Get(player)
	if not data or type(uid) ~= "number" then
		return
	end
	local _, index = Formulas.FindPet(data, uid)
	if not index or #data.pets <= 1 then
		return -- always keep at least one buddy
	end
	table.remove(data.pets, index)
	for i, equippedUid in ipairs(data.equipped) do
		if equippedUid == uid then
			table.remove(data.equipped, i)
			break
		end
	end
	PetService.Refresh(player, data)
	notify(player, "deleted", nil, "info")
	pushData(player)
end)

Remotes.Rebirth.OnServerEvent:Connect(function(player)
	local data = DataService.Get(player)
	if not data then
		return
	end
	if spend(player, data, Formulas.RebirthPrice(data.rebirths)) then
		data.rebirths = data.rebirths + 1
		data.coins = 0
		data.bubbles = 0
		data.wand = 1
		data.bottle = 1
		notify(player, "rebirthDone", { n = Formulas.RebirthMult(data.rebirths) }, "success")
		equipBest(data) -- more slots may be available now
		PetService.Refresh(player, data)
		pushData(player)
		Remotes.Announce:FireAllClients("announceRebirth", { player = player.DisplayName, n = Formulas.RebirthMult(data.rebirths) })
	end
end)

Remotes.Teleport.OnServerEvent:Connect(function(player, zoneIndex)
	local data = DataService.Get(player)
	if not data or type(zoneIndex) ~= "number" then
		return
	end
	if zoneIndex > data.maxZone or not world.zoneSpawns[zoneIndex] then
		notify(player, "zoneLocked", nil, "error")
		return
	end
	local character = player.Character
	if character then
		character:PivotTo(world.zoneSpawns[zoneIndex].CFrame + Vector3.new(0, 4, 0))
	end
end)

Remotes.UnlockZone.OnServerEvent:Connect(function(player, zoneIndex)
	if type(zoneIndex) == "number" then
		unlockZone(player, zoneIndex)
	end
end)

Remotes.ClaimGift.OnServerEvent:Connect(function(player)
	local data = DataService.Get(player)
	local s = session[player]
	if not data or not s then
		return
	end
	if now() < s.joined + (s.giftsClaimed + 1) * Config.GIFT_INTERVAL then
		return
	end
	s.giftsClaimed = s.giftsClaimed + 1
	local reward = scaledReward(player, data, 60, 100)
	data.coins = data.coins + reward
	notify(player, "giftGot", { n = reward }, "success")
	pushData(player)
end)

RedeemCode.OnServerInvoke = function(player, code)
	local data = DataService.Get(player)
	if not data or type(code) ~= "string" or #code > 30 then
		return false, "codeBad"
	end
	code = string.upper((code:gsub("%s", "")))
	local reward = Config.Codes[code]
	if not reward then
		return false, "codeBad"
	end
	if data.codes[code] then
		return false, "codeUsed"
	end
	if reward.pet and #data.pets >= Config.MAX_PETS then
		return false, "invFull"
	end
	data.codes[code] = true
	if reward.coins then
		data.coins = data.coins + reward.coins
	end
	if reward.pet and Config.Pets[reward.pet] then
		givePet(player, data, reward.pet)
		Remotes.HatchResult:FireClient(player, reward.pet, 0)
	end
	pushData(player)
	return true, "codeOk"
end

------------------------------------------------------------------------
-- Sell pads and floating coins (touch)
------------------------------------------------------------------------

local function playerFromHit(hit)
	local character = hit:FindFirstAncestorOfClass("Model")
	return character and Players:GetPlayerFromCharacter(character)
end

for _, pad in ipairs(world.sellPads) do
	pad.Touched:Connect(function(hit)
		local player = playerFromHit(hit)
		if player then
			sell(player)
		end
	end)
end

for _, coin in ipairs(world.coins) do
	coin.Touched:Connect(function(hit)
		if coin.Transparency > 0.5 then
			return
		end
		local player = playerFromHit(hit)
		local data = player and DataService.Get(player)
		if not data or data.maxZone < (coin:GetAttribute("Zone") or 1) then
			return
		end
		coin.Transparency = 1
		local reward = scaledReward(player, data, 8, 10)
		data.coins = data.coins + reward
		notify(player, "coinPick", { n = reward }, "coins")
		pushStats(player)
		task.delay(Config.COIN_RESPAWN, function()
			coin.Transparency = 0
		end)
	end)
end

------------------------------------------------------------------------
-- Players
------------------------------------------------------------------------

local function dailyReward(player, data)
	local today = math.floor(now() / 86400)
	if today <= data.lastDaily then
		return
	end
	if today == data.lastDaily + 1 then
		data.dailyStreak = data.dailyStreak + 1
	else
		data.dailyStreak = 1
	end
	data.lastDaily = today
	local day = math.min(data.dailyStreak, 7)
	local reward = Config.DAILY_BASE * day * (1 + data.rebirths)
	data.coins = data.coins + reward
	task.delay(4, function()
		if player.Parent then
			notify(player, "daily", { d = data.dailyStreak, n = reward }, "success")
		end
	end)
end

local function onPlayerAdded(player)
	local data, isNew, noSave = DataService.Load(player)
	if not player.Parent then
		DataService.Release(player)
		return
	end
	session[player] = { joined = now(), giftsClaimed = 0, lastBlow = 0, lastFullNotice = 0 }
	Leaderboard.SetupStats(player, data)
	dailyReward(player, data)

	local function onCharacter(character)
		character:WaitForChild("HumanoidRootPart", 10)
		task.wait(0.5)
		PetService.Refresh(player, DataService.Get(player))
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end

	pushData(player)
	notify(player, isNew and "welcome" or "welcomeBack", nil, "success")
	if noSave then
		notify(player, "noSave", nil, "error")
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	local data = DataService.Get(player)
	if data then
		Leaderboard.Submit(player, data)
	end
	PetService.Remove(player)
	DataService.Release(player)
	session[player] = nil
end)

game:BindToClose(function()
	DataService.SaveAll()
end)

-- The client asks for its data once its UI is ready
local Ready = Instance.new("RemoteEvent")
Ready.Name = "Ready"
Ready.Parent = remotesFolder
Ready.OnServerEvent:Connect(function(player)
	pushData(player)
end)

-- Autosave + leaderboard refresh
task.spawn(function()
	while true do
		task.wait(90)
		for _, player in ipairs(DataService.AllPlayers()) do
			local data = DataService.Get(player)
			if data then
				DataService.Save(player)
				Leaderboard.Submit(player, data)
			end
		end
		Leaderboard.Refresh(world.leaderboardRows)
	end
end)
task.delay(5, function()
	Leaderboard.Refresh(world.leaderboardRows)
end)
