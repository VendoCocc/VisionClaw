--[[
	Bubble Buddies - Leaderboard
	A global "Top 10" board (OrderedDataStore) + in-game leaderstats.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)

local Leaderboard = {}

local ordered = nil
pcall(function()
	ordered = DataStoreService:GetOrderedDataStore(Config.LEADERBOARD_STORE)
end)

local nameCache = {}

local function nameOf(userId)
	if nameCache[userId] then
		return nameCache[userId]
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	if ok and name then
		nameCache[userId] = name
		return name
	end
	return "???"
end

function Leaderboard.SetupStats(player, data)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local bubbles = Instance.new("StringValue")
	bubbles.Name = "🫧 Bubbles"
	bubbles.Value = Util.Short(data.totalBubbles)
	bubbles.Parent = stats
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "🌀 Rebirths"
	rebirths.Value = data.rebirths
	rebirths.Parent = stats
	stats.Parent = player
end

function Leaderboard.UpdateStats(player, data)
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		return
	end
	local bubbles = stats:FindFirstChild("🫧 Bubbles")
	local rebirths = stats:FindFirstChild("🌀 Rebirths")
	if bubbles then
		bubbles.Value = Util.Short(data.totalBubbles)
	end
	if rebirths then
		rebirths.Value = data.rebirths
	end
end

function Leaderboard.Submit(player, data)
	if not ordered then
		return
	end
	-- OrderedDataStore only stores integers: store a compact log-scale score
	-- so huge numbers still sort correctly.
	local score = math.floor(math.log10(math.max(1, data.totalBubbles)) * 1000000)
	pcall(function()
		ordered:SetAsync("u" .. player.UserId, score)
	end)
end

local function scoreToBubbles(score)
	return 10 ^ (score / 1000000)
end

function Leaderboard.Refresh(rows)
	if not ordered or #rows == 0 then
		return
	end
	local ok, page = pcall(function()
		return ordered:GetSortedAsync(false, 10):GetCurrentPage()
	end)
	if not ok then
		return
	end
	for i = 1, 10 do
		local row = rows[i]
		if row then
			local entry = page[i]
			if entry then
				local userId = tonumber(string.sub(entry.key, 2))
				row.Text = string.format("%d.  %s  —  🫧 %s", i, nameOf(userId), Util.Short(scoreToBubbles(entry.value)))
			else
				row.Text = i .. ".  ..."
			end
		end
	end
end

return Leaderboard
