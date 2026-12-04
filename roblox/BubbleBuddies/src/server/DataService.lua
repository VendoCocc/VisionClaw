--[[
	Bubble Buddies - DataService
	Loads and saves each player's progress with DataStores.
	If a load fails we never overwrite the saved data (noSave mode).
]]

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local DataService = {}

local profiles = {} -- [player] = { data = table, noSave = bool }

local store = nil
do
	local ok, err = pcall(function()
		store = DataStoreService:GetDataStore(Config.DATASTORE_NAME)
	end)
	if not ok then
		warn("[BubbleBuddies] DataStore not available: " .. tostring(err))
	end
end

local function defaultData()
	return {
		coins = 0,
		bubbles = 0,
		totalBubbles = 0,
		wand = 1,
		bottle = 1,
		rebirths = 0,
		maxZone = 1,
		pets = { { uid = 1, id = "Kitty" } }, -- a free starter pet
		equipped = { 1 },
		nextUid = 2,
		codes = {},
		lastDaily = 0,
		dailyStreak = 0,
		lastChest = 0,
	}
end

local function reconcile(data)
	local defaults = defaultData()
	for key, value in pairs(defaults) do
		if data[key] == nil then
			data[key] = value
		end
	end
	-- Remove pets that no longer exist in Config
	local cleaned = {}
	for _, pet in ipairs(data.pets) do
		if Config.Pets[pet.id] then
			table.insert(cleaned, pet)
		end
	end
	data.pets = cleaned
	local owned = {}
	for _, pet in ipairs(cleaned) do
		owned[pet.uid] = true
	end
	local equipped = {}
	for _, uid in ipairs(data.equipped) do
		if owned[uid] then
			table.insert(equipped, uid)
		end
	end
	data.equipped = equipped
	return data
end

local function key(player)
	return "player_" .. player.UserId
end

function DataService.Load(player)
	local data, noSave = nil, false
	if store then
		local success = false
		for attempt = 1, 3 do
			local ok, result = pcall(function()
				return store:GetAsync(key(player))
			end)
			if ok then
				success = true
				data = result
				break
			end
			warn("[BubbleBuddies] Load attempt " .. attempt .. " failed: " .. tostring(result))
			task.wait(1.5)
		end
		if not success then
			noSave = true
		end
	else
		noSave = true
	end

	local isNew = data == nil
	if type(data) ~= "table" then
		data = defaultData()
	end
	data = reconcile(data)

	profiles[player] = { data = data, noSave = noSave }
	return data, isNew, noSave
end

function DataService.Get(player)
	local profile = profiles[player]
	return profile and profile.data
end

function DataService.Save(player)
	local profile = profiles[player]
	if not profile or profile.noSave or not store then
		return
	end
	for attempt = 1, 3 do
		local ok, err = pcall(function()
			store:UpdateAsync(key(player), function()
				return profile.data
			end)
		end)
		if ok then
			return
		end
		warn("[BubbleBuddies] Save attempt " .. attempt .. " failed: " .. tostring(err))
		task.wait(1)
	end
end

function DataService.Release(player)
	DataService.Save(player)
	profiles[player] = nil
end

function DataService.SaveAll()
	local pending = 0
	for player in pairs(profiles) do
		pending = pending + 1
		task.spawn(function()
			DataService.Save(player)
			pending = pending - 1
		end)
	end
	local started = os.clock()
	while pending > 0 and os.clock() - started < 25 do
		task.wait(0.1)
	end
end

function DataService.AllPlayers()
	local list = {}
	for player in pairs(profiles) do
		table.insert(list, player)
	end
	return list
end

return DataService
