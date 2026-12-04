--[[
	Bubble Buddies - WorldBuilder
	Builds the whole map with code when the server starts, so the game works
	right away in an empty place. If a folder called "World" already exists in
	Workspace (for example a map you built yourself), it uses that one instead.
]]

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Util = require(ReplicatedStorage.Shared.Util)

local WorldBuilder = {}

local FONT = Enum.Font.FredokaOne

local function make(className, props, parent)
	local inst = Instance.new(className)
	for prop, value in pairs(props) do
		inst[prop] = value
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function part(props, parent)
	if props.Anchored == nil then
		props.Anchored = true
	end
	props.TopSurface = Enum.SurfaceType.Smooth
	props.BottomSurface = Enum.SurfaceType.Smooth
	if props.Material == nil then
		props.Material = Enum.Material.SmoothPlastic
	end
	return make("Part", props, parent)
end

-- A vertical cylinder (Roblox cylinders point along X, so we rotate them)
local function cylinder(props, height, diameter, position, parent)
	props.Shape = Enum.PartType.Cylinder
	props.Size = Vector3.new(height, diameter, diameter)
	props.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	return part(props, parent)
end

local function ball(props, diameter, position, parent)
	props.Shape = Enum.PartType.Ball
	props.Size = Vector3.new(diameter, diameter, diameter)
	props.Position = position
	return part(props, parent)
end

local function billboard(adornee, text, color, size, offsetY)
	local gui = make("BillboardGui", {
		Name = "Label",
		Size = size or UDim2.fromScale(8, 3),
		StudsOffset = Vector3.new(0, offsetY or 5, 0),
		AlwaysOnTop = false,
		MaxDistance = 150,
		LightInfluence = 0,
	}, adornee)
	local label = make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = color or Color3.new(1, 1, 1),
		TextScaled = true,
		Font = FONT,
		RichText = true,
	}, gui)
	make("UIStroke", { Thickness = 3, Color = Color3.fromRGB(30, 30, 50) }, label)
	return label
end

local function prompt(parentPart, action, arg, actionKey, actionText, objectText)
	local p = make("ProximityPrompt", {
		ActionText = actionText,
		ObjectText = objectText or "",
		HoldDuration = 0,
		MaxActivationDistance = 14,
		RequiresLineOfSight = false,
		KeyboardKeyCode = Enum.KeyCode.E,
	}, parentPart)
	p:SetAttribute("Action", action)
	p:SetAttribute("Arg", arg or 0)
	p:SetAttribute("ActionKey", actionKey)
	return p
end

------------------------------------------------------------------------
-- Decorations
------------------------------------------------------------------------

local function tree(position, rng, parent)
	local height = rng:NextNumber(8, 14)
	cylinder({ Color = Color3.fromRGB(120, 80, 45), Material = Enum.Material.Wood }, height, 2.4,
		position + Vector3.new(0, height / 2, 0), parent)
	ball({ Color = Color3.fromRGB(60, rng:NextInteger(150, 200), 60), Material = Enum.Material.Grass },
		rng:NextNumber(9, 13), position + Vector3.new(0, height + 3, 0), parent)
end

local function flower(position, rng, parent)
	cylinder({ Color = Color3.fromRGB(70, 160, 60), CanCollide = false }, 2, 0.3, position + Vector3.new(0, 1, 0), parent)
	local colors = {
		Color3.fromRGB(255, 90, 120), Color3.fromRGB(255, 220, 60),
		Color3.fromRGB(160, 120, 255), Color3.fromRGB(255, 255, 255),
	}
	ball({ Color = colors[rng:NextInteger(1, #colors)], CanCollide = false }, 1.2, position + Vector3.new(0, 2.2, 0), parent)
end

local function lollipop(position, rng, parent)
	local height = rng:NextNumber(8, 14)
	cylinder({ Color = Color3.new(1, 1, 1) }, height, 0.8, position + Vector3.new(0, height / 2, 0), parent)
	local colors = {
		Color3.fromRGB(255, 80, 140), Color3.fromRGB(120, 220, 255),
		Color3.fromRGB(255, 200, 60), Color3.fromRGB(170, 120, 255),
	}
	part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.2, 9, 9),
		CFrame = CFrame.new(position + Vector3.new(0, height + 3.5, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
		Color = colors[rng:NextInteger(1, #colors)],
	}, parent)
end

local function gumdrop(position, rng, parent)
	local colors = {
		Color3.fromRGB(255, 70, 70), Color3.fromRGB(70, 200, 90),
		Color3.fromRGB(255, 160, 40), Color3.fromRGB(120, 120, 255),
	}
	ball({ Color = colors[rng:NextInteger(1, #colors)], Material = Enum.Material.Glass, Transparency = 0.15 },
		rng:NextNumber(4, 7), position, parent)
end

local function cloud(position, rng, parent)
	for _ = 1, rng:NextInteger(3, 5) do
		ball({ Color = Color3.fromRGB(255, 255, 255) }, rng:NextNumber(5, 10),
			position + Vector3.new(rng:NextNumber(-5, 5), rng:NextNumber(0, 3), rng:NextNumber(-5, 5)), parent)
	end
end

local function planet(position, rng, parent)
	local colors = {
		Color3.fromRGB(255, 120, 80), Color3.fromRGB(80, 200, 255),
		Color3.fromRGB(200, 120, 255), Color3.fromRGB(255, 220, 100),
	}
	local size = rng:NextNumber(8, 18)
	local center = position + Vector3.new(0, rng:NextNumber(25, 55), 0)
	ball({ Color = colors[rng:NextInteger(1, #colors)], CanCollide = false }, size, center, parent)
	part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, size * 1.8, size * 1.8),
		CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(math.rad(20), 0, 0),
		Color = Color3.fromRGB(230, 230, 255),
		Transparency = 0.4,
		CanCollide = false,
	}, parent)
end

local function crystal(position, rng, parent)
	local height = rng:NextNumber(3, 7)
	part({
		Size = Vector3.new(1.5, height, 1.5),
		CFrame = CFrame.new(position + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), math.rad(rng:NextNumber(-15, 15))),
		Color = Color3.fromRGB(80, 255, 230),
		Material = Enum.Material.Neon,
	}, parent)
end

local DECOR = {
	{ tree, flower, flower },
	{ lollipop, gumdrop },
	{ cloud },
	{ crystal, planet },
}

------------------------------------------------------------------------
-- Build
------------------------------------------------------------------------

function WorldBuilder.Build()
	local refs = {
		sellPads = {},
		coins = {},
		zoneSpawns = {},
		leaderboardRows = {},
	}

	-- Lighting: bright and happy
	Lighting.ClockTime = 14
	Lighting.Brightness = 2.5
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 170)
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		make("Atmosphere", { Density = 0.25, Color = Color3.fromRGB(200, 225, 255), Decay = Color3.fromRGB(180, 200, 255) }, Lighting)
	end
	workspace.FallenPartsDestroyHeight = -60

	local world = workspace:FindFirstChild("World")
	if world then
		-- A custom map already exists: just collect references by tag.
		for _, pad in ipairs(CollectionService:GetTagged("SellPad")) do
			table.insert(refs.sellPads, pad)
		end
		for _, coin in ipairs(CollectionService:GetTagged("Coin")) do
			table.insert(refs.coins, coin)
		end
		for _, spawnPart in ipairs(CollectionService:GetTagged("ZoneSpawn")) do
			refs.zoneSpawns[spawnPart:GetAttribute("Zone")] = spawnPart
		end
		local board = world:FindFirstChild("Leaderboard", true)
		if board then
			for i = 1, 10 do
				refs.leaderboardRows[i] = board:FindFirstChild("Row" .. i, true)
			end
		end
		return refs
	end

	world = make("Folder", { Name = "World" }, workspace)
	local coinsFolder = make("Folder", { Name = "Coins" }, world)
	local gatesFolder = make("Folder", { Name = "Gates" }, world)

	for zoneIndex, zone in ipairs(Config.Zones) do
		local center = Formulas.ZoneCenter(zoneIndex)
		local folder = make("Folder", { Name = "Zone" .. zoneIndex }, world)
		local rng = Random.new(zoneIndex * 1000)

		local reserved = {
			{ center + Vector3.new(0, 0, 80), 18 },    -- spawn
			{ center + Vector3.new(-30, 0, 55), 14 },  -- sell pad
			{ center + Vector3.new(30, 0, 45), 14 },   -- egg
			{ center + Vector3.new(0, 0, 0), 22 },     -- open middle
			{ center + Vector3.new(0, 0, -100), 20 },  -- exit bridge
			{ center + Vector3.new(0, 0, 105), 20 },   -- entry bridge
		}
		if zoneIndex == 1 then
			table.insert(reserved, { center + Vector3.new(-35, 0, 20), 16 })  -- shop
			table.insert(reserved, { center + Vector3.new(35, 0, -25), 12 })  -- rebirth
			table.insert(reserved, { center + Vector3.new(70, 0, -10), 34 })   -- obby
			table.insert(reserved, { center + Vector3.new(-60, 0, 50), 14 })   -- leaderboard
		end

		local function isFree(position, margin)
			local localPos = position - center
			local half = Config.ZONE_SIZE / 2 - 6
			if math.abs(localPos.X) > half or math.abs(localPos.Z) > half then
				return false
			end
			for _, r in ipairs(reserved) do
				local flat = Vector3.new(position.X - r[1].X, 0, position.Z - r[1].Z)
				if flat.Magnitude < r[2] + (margin or 0) then
					return false
				end
			end
			return true
		end

		local function randomFree(margin)
			for _ = 1, 60 do
				local half = Config.ZONE_SIZE / 2 - 8
				local position = center + Vector3.new(rng:NextNumber(-half, half), 0, rng:NextNumber(-half, half))
				if isFree(position, margin) then
					return position
				end
			end
			return nil
		end

		-- Ground
		local groundMaterial = ({ Enum.Material.Grass, Enum.Material.SmoothPlastic, Enum.Material.SmoothPlastic, Enum.Material.Slate })[zoneIndex]
		part({
			Name = "Ground",
			Size = Vector3.new(Config.ZONE_SIZE, 4, Config.ZONE_SIZE),
			Position = center + Vector3.new(0, -2, 0),
			Color = zone.ground,
			Material = groundMaterial or Enum.Material.SmoothPlastic,
		}, folder)

		-- Zone title floating in the sky
		local titleAnchor = part({
			Name = "Title",
			Size = Vector3.new(1, 1, 1),
			Position = center + Vector3.new(0, 30, 10),
			Transparency = 1,
			CanCollide = false,
		}, folder)
		local title = billboard(titleAnchor, zone.name .. "  🫧 x" .. zone.mult, zone.accent, UDim2.fromScale(40, 8), 0)
		title.Parent.MaxDistance = 400

		-- Spawn / teleport pad
		local spawnPosition = center + Vector3.new(0, 0.5, 80)
		local spawnPart
		if zoneIndex == 1 then
			spawnPart = make("SpawnLocation", {
				Name = "Spawn",
				Size = Vector3.new(12, 1, 12),
				Position = spawnPosition,
				Anchored = true,
				Neutral = true,
				Duration = 0,
				Color = zone.accent,
				Material = Enum.Material.SmoothPlastic,
				TopSurface = Enum.SurfaceType.Smooth,
			}, folder)
		else
			spawnPart = part({
				Name = "Spawn",
				Size = Vector3.new(12, 1, 12),
				Position = spawnPosition,
				Color = zone.accent,
			}, folder)
		end
		spawnPart:SetAttribute("Zone", zoneIndex)
		CollectionService:AddTag(spawnPart, "ZoneSpawn")
		refs.zoneSpawns[zoneIndex] = spawnPart

		-- Sell pad
		local sellPad = cylinder({
			Name = "SellPad",
			Color = Color3.fromRGB(60, 220, 100),
			Material = Enum.Material.Neon,
		}, 1, 16, center + Vector3.new(-30, 0.5, 55), folder)
		sellPad:SetAttribute("Zone", zoneIndex)
		CollectionService:AddTag(sellPad, "SellPad")
		make("Attachment", { Name = "BeamTarget", Position = Vector3.new(1, 0, 0) }, sellPad)
		billboard(sellPad, "💰 SELL 💰", Color3.fromRGB(120, 255, 140), UDim2.fromScale(12, 4), 6)
		table.insert(refs.sellPads, sellPad)

		-- Egg stand
		local eggConfig = nil
		for _, egg in ipairs(Config.Eggs) do
			if egg.zone == zoneIndex then
				eggConfig = egg
			end
		end
		if eggConfig then
			local eggBase = center + Vector3.new(30, 0, 45)
			cylinder({ Name = "EggPedestal", Color = Color3.fromRGB(250, 250, 250) }, 3, 11, eggBase + Vector3.new(0, 1.5, 0), folder)
			local egg = part({
				Name = "Egg",
				Size = Vector3.new(7, 9, 7),
				Position = eggBase + Vector3.new(0, 7.5, 0),
				Color = eggConfig.color,
			}, folder)
			make("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, egg)
			prompt(egg, "Hatch", zoneIndex, "promptHatch", "Hatch", eggConfig.name .. "  🪙" .. Util.Short(eggConfig.price))

			local lines = { "<b>" .. eggConfig.name .. "</b>  🪙" .. Util.Short(eggConfig.price) }
			for _, entry in ipairs(eggConfig.pets) do
				local pet = Config.Pets[entry[1]]
				local color = Config.Rarities[pet.rarity].color
				table.insert(lines, string.format('<font color="#%s">%s</font>  %s%%', color:ToHex(), pet.name, tostring(entry[2])))
			end
			billboard(egg, table.concat(lines, "\n"), Color3.new(1, 1, 1), UDim2.fromScale(12, 14), 13)
		end

		-- Bridge + gate towards the next zone
		if zoneIndex < #Config.Zones then
			local nextZone = Config.Zones[zoneIndex + 1]
			local bridgeCenter = center + Vector3.new(0, -2, -Config.ZONE_SPACING / 2)
			part({
				Name = "Bridge",
				Size = Vector3.new(30, 4, Config.ZONE_SPACING - Config.ZONE_SIZE + 4),
				Position = bridgeCenter,
				Color = Color3.fromRGB(200, 170, 120),
				Material = Enum.Material.WoodPlanks,
			}, folder)
			local gate = part({
				Name = "Gate" .. (zoneIndex + 1),
				Size = Vector3.new(30, 26, 2),
				Position = bridgeCenter + Vector3.new(0, 15, 0),
				Color = nextZone.accent,
				Material = Enum.Material.ForceField,
				Transparency = 0.2,
			}, gatesFolder)
			gate:SetAttribute("Zone", zoneIndex + 1)
			CollectionService:AddTag(gate, "Gate")
			billboard(gate, "🔒 " .. nextZone.name .. "\n🪙 " .. Util.Short(nextZone.price), Color3.new(1, 1, 1), UDim2.fromScale(16, 6), 2)
			prompt(gate, "Unlock", zoneIndex + 1, "promptUnlock", "Unlock", nextZone.name .. "  🪙" .. Util.Short(nextZone.price))
		end

		-- Zone 1 only: shop, rebirth, obby with chest, leaderboard, welcome sign
		if zoneIndex == 1 then
			local shopPos = center + Vector3.new(-35, 0, 20)
			part({ Name = "ShopFloor", Size = Vector3.new(16, 1, 12), Position = shopPos + Vector3.new(0, 0.5, 0), Color = Color3.fromRGB(255, 240, 200) }, folder)
			local counter = part({ Name = "ShopCounter", Size = Vector3.new(14, 4, 3), Position = shopPos + Vector3.new(0, 3, 3), Color = Color3.fromRGB(255, 150, 60) }, folder)
			for _, offset in ipairs({ Vector3.new(-7, 0, -5), Vector3.new(7, 0, -5), Vector3.new(-7, 0, 5), Vector3.new(7, 0, 5) }) do
				cylinder({ Color = Color3.new(1, 1, 1) }, 10, 0.8, shopPos + offset + Vector3.new(0, 5, 0), folder)
			end
			for i = 0, 3 do
				part({
					Size = Vector3.new(4, 1, 13),
					Position = shopPos + Vector3.new(-6 + i * 4, 10.5, 0),
					Color = (i % 2 == 0) and Color3.fromRGB(255, 80, 80) or Color3.new(1, 1, 1),
				}, folder)
			end
			prompt(counter, "Shop", 0, "promptShop", "Open Shop", "🪄 🫙")
			billboard(counter, "🛒 SHOP", Color3.fromRGB(255, 220, 90), UDim2.fromScale(10, 4), 10)

			local rebirthPos = center + Vector3.new(35, 0, -25)
			cylinder({ Name = "RebirthBase", Color = Color3.fromRGB(90, 60, 160) }, 4, 9, rebirthPos + Vector3.new(0, 2, 0), folder)
			local orb = ball({ Name = "RebirthOrb", Color = Color3.fromRGB(190, 120, 255), Material = Enum.Material.Neon }, 6, rebirthPos + Vector3.new(0, 8, 0), folder)
			make("Sparkles", { SparkleColor = Color3.fromRGB(220, 180, 255) }, orb)
			prompt(orb, "Rebirth", 0, "promptRebirth", "Rebirth", "🌀")
			billboard(orb, "🌀 REBIRTH", Color3.fromRGB(220, 180, 255), UDim2.fromScale(10, 4), 6)

			-- Easy obby: a rainbow spiral up to a treasure chest (no kill bricks!)
			local obbyCenter = center + Vector3.new(70, 0, -10)
			local steps = 20
			local angleStep = 0.55
			local radius = 22
			for i = 1, steps do
				local angle = i * angleStep
				part({
					Name = "ObbyStep" .. i,
					Size = Vector3.new(7, 1, 7),
					Position = obbyCenter + Vector3.new(math.cos(angle) * radius, i * 3 + 1, math.sin(angle) * radius),
					Color = Color3.fromHSV((i / steps) % 1, 0.6, 1),
				}, folder)
			end
			local topAngle = (steps + 1) * angleStep
			local topPos = obbyCenter + Vector3.new(math.cos(topAngle) * radius, (steps + 1) * 3 + 1, math.sin(topAngle) * radius)
			part({ Name = "SkyIsland", Size = Vector3.new(16, 1, 16), Position = topPos, Color = Color3.fromRGB(255, 230, 120) }, folder)
			local chest = part({ Name = "Chest", Size = Vector3.new(5, 3.5, 3.5), Position = topPos + Vector3.new(0, 2.25, 0), Color = Color3.fromRGB(150, 90, 40), Material = Enum.Material.Wood }, folder)
			part({ Name = "ChestLid", Size = Vector3.new(5.2, 1, 3.7), Position = topPos + Vector3.new(0, 4.5, 0), Color = Color3.fromRGB(255, 200, 40), CanCollide = false }, folder)
			make("Sparkles", { SparkleColor = Color3.fromRGB(255, 220, 80) }, chest)
			prompt(chest, "Chest", 0, "promptChest", "Open Chest", "🏆")
			billboard(chest, "🏆 TREASURE 🏆", Color3.fromRGB(255, 220, 80), UDim2.fromScale(12, 4), 6)
			local firstStep = obbyCenter + Vector3.new(math.cos(angleStep) * radius, 0, math.sin(angleStep) * radius)
			local sign = part({ Name = "ObbySign", Size = Vector3.new(1, 1, 1), Position = firstStep + Vector3.new(0, 7, 0), Transparency = 1, CanCollide = false }, folder)
			billboard(sign, "⬆️ OBBY ➜ 🏆", Color3.fromRGB(255, 255, 255), UDim2.fromScale(10, 3), 0)

			-- Global leaderboard
			local boardPos = center + Vector3.new(-60, 9, 50)
			local board = part({
				Name = "Leaderboard",
				Size = Vector3.new(18, 14, 1),
				CFrame = CFrame.lookAt(boardPos, boardPos + Vector3.new(1, 0, 0)),
				Color = Color3.fromRGB(40, 40, 70),
			}, folder)
			cylinder({ Color = Color3.fromRGB(40, 40, 70) }, 3, 1, boardPos + Vector3.new(0, -8, 0), folder)
			local surface = make("SurfaceGui", {
				Face = Enum.NormalId.Front,
				SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
				PixelsPerStud = 40,
				LightInfluence = 0,
			}, board)
			make("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center }, surface)
			make("TextLabel", {
				Name = "Title",
				Size = UDim2.new(1, 0, 0, 80),
				BackgroundTransparency = 1,
				Text = "🏆 TOP BUBBLES 🏆",
				TextColor3 = Color3.fromRGB(255, 220, 80),
				TextScaled = true,
				Font = FONT,
				LayoutOrder = 0,
			}, surface)
			for i = 1, 10 do
				refs.leaderboardRows[i] = make("TextLabel", {
					Name = "Row" .. i,
					Size = UDim2.new(0.95, 0, 0, 44),
					BackgroundTransparency = 1,
					Text = i .. ".  ...",
					TextColor3 = (i == 1 and Color3.fromRGB(255, 215, 0)) or (i == 2 and Color3.fromRGB(210, 210, 230)) or (i == 3 and Color3.fromRGB(230, 150, 90)) or Color3.new(1, 1, 1),
					TextScaled = true,
					TextXAlignment = Enum.TextXAlignment.Left,
					Font = FONT,
					LayoutOrder = i,
				}, surface)
			end
		end

		-- Decorations
		local decorList = DECOR[zoneIndex] or DECOR[1]
		local decorFolder = make("Folder", { Name = "Decor" }, folder)
		for _ = 1, 45 do
			local position = randomFree(4)
			if position then
				decorList[rng:NextInteger(1, #decorList)](position, rng, decorFolder)
			end
		end

		-- Floating coins
		for _ = 1, Config.COINS_PER_ZONE do
			local position = randomFree(0)
			if position then
				local coin = part({
					Name = "Coin",
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(0.6, 3.5, 3.5),
					CFrame = CFrame.new(position + Vector3.new(0, 3, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
					Color = Color3.fromRGB(255, 200, 40),
					Reflectance = 0.25,
					CanCollide = false,
				}, coinsFolder)
				coin:SetAttribute("Zone", zoneIndex)
				CollectionService:AddTag(coin, "Coin")
				table.insert(refs.coins, coin)
			end
		end
	end

	return refs
end

return WorldBuilder
