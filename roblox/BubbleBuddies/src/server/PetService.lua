--[[
	Bubble Buddies - PetService
	Builds cute round pets out of simple parts and makes them follow players.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local PetService = {}

local petsFolder = workspace:FindFirstChild("Pets") or Instance.new("Folder")
petsFolder.Name = "Pets"
petsFolder.Parent = workspace

local active = {} -- [player] = { Model }

local BLACK = Color3.fromRGB(25, 25, 35)

local function addPart(model, body, props, offset)
	local p = Instance.new("Part")
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for prop, value in pairs(props) do
		p[prop] = value
	end
	p.CFrame = body.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = body
	weld.Part1 = p
	weld.Parent = p
	p.Parent = model
	return p
end

function PetService.BuildModel(petId, cframe)
	local cfg = Config.Pets[petId]
	local model = Instance.new("Model")
	model.Name = cfg.name

	local body = Instance.new("Part")
	body.Name = "Body"
	body.Shape = Enum.PartType.Ball
	body.Size = Vector3.new(2.4, 2.4, 2.4)
	body.Color = cfg.color
	body.Material = Enum.Material.SmoothPlastic
	body.TopSurface = Enum.SurfaceType.Smooth
	body.BottomSurface = Enum.SurfaceType.Smooth
	body.CanCollide = false
	body.CanQuery = false
	body.CanTouch = false
	body.CFrame = cframe
	body.Parent = model
	model.PrimaryPart = body

	-- Eyes and a little smile (front of a part is -Z)
	for _, side in ipairs({ -1, 1 }) do
		addPart(model, body, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.55, 0.55, 0.55), Color = BLACK }, CFrame.new(side * 0.45, 0.25, -1.0))
		addPart(model, body, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.2, 0.2, 0.2), Color = Color3.new(1, 1, 1) }, CFrame.new(side * 0.4, 0.35, -1.22))
		addPart(model, body, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.35, 0.35, 0.35), Color = Color3.fromRGB(255, 150, 170), Transparency = 0.3 }, CFrame.new(side * 0.75, -0.2, -0.85))
	end

	-- Ears / horns / wings
	local ears = cfg.ears or "none"
	if ears == "cat" then
		for _, side in ipairs({ -1, 1 }) do
			addPart(model, body, { Size = Vector3.new(0.6, 0.8, 0.4), Color = cfg.color }, CFrame.new(side * 0.6, 1.2, -0.1) * CFrame.Angles(0, 0, math.rad(-side * 20)))
		end
	elseif ears == "dog" then
		for _, side in ipairs({ -1, 1 }) do
			addPart(model, body, { Size = Vector3.new(0.4, 1.1, 0.8), Color = cfg.color:Lerp(BLACK, 0.3) }, CFrame.new(side * 1.2, 0.3, 0) * CFrame.Angles(0, 0, math.rad(side * 15)))
		end
	elseif ears == "bunny" then
		for _, side in ipairs({ -1, 1 }) do
			addPart(model, body, { Size = Vector3.new(0.4, 1.7, 0.3), Color = cfg.color }, CFrame.new(side * 0.4, 1.8, 0) * CFrame.Angles(0, 0, math.rad(-side * 8)))
		end
	elseif ears == "horn" then
		addPart(model, body, { Size = Vector3.new(0.35, 1.3, 0.35), Color = Color3.fromRGB(255, 240, 150), Material = Enum.Material.Neon }, CFrame.new(0, 1.5, -0.55) * CFrame.Angles(math.rad(-25), 0, 0))
	elseif ears == "antenna" then
		for _, side in ipairs({ -1, 1 }) do
			addPart(model, body, { Size = Vector3.new(0.15, 1, 0.15), Color = BLACK }, CFrame.new(side * 0.4, 1.5, 0))
			addPart(model, body, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.4, 0.4, 0.4), Color = Color3.fromRGB(255, 80, 80), Material = Enum.Material.Neon }, CFrame.new(side * 0.4, 2.05, 0))
		end
	elseif ears == "wings" then
		for _, side in ipairs({ -1, 1 }) do
			addPart(model, body, { Size = Vector3.new(0.2, 1.1, 1.7), Color = Color3.new(1, 1, 1), Transparency = 0.2 }, CFrame.new(side * 1.35, 0.4, 0.3) * CFrame.Angles(0, 0, math.rad(side * 30)))
		end
	end

	if cfg.sparkle then
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = Config.Rarities[cfg.rarity].color
		sparkles.Parent = body
	end
	if cfg.rainbow then
		body:SetAttribute("Rainbow", true) -- the client animates the colors
	end

	local tag = Instance.new("BillboardGui")
	tag.Size = UDim2.fromScale(4, 0.8)
	tag.StudsOffset = Vector3.new(0, 2.2, 0)
	tag.MaxDistance = 45
	tag.LightInfluence = 0
	tag.Parent = body
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = cfg.name
	label.TextColor3 = Config.Rarities[cfg.rarity].color
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.Parent = tag
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Parent = label

	return model
end

local function clear(player)
	local list = active[player]
	if list then
		for _, model in ipairs(list) do
			model:Destroy()
		end
	end
	active[player] = nil
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		for _, child in ipairs(root:GetChildren()) do
			if child.Name == "PetSlot" then
				child:Destroy()
			end
		end
	end
end

function PetService.Refresh(player, data)
	clear(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not data then
		return
	end

	local petIds = {}
	for _, uid in ipairs(data.equipped) do
		for _, pet in ipairs(data.pets) do
			if pet.uid == uid then
				table.insert(petIds, pet.id)
			end
		end
	end

	local models = {}
	local perRow = 3
	for index, petId in ipairs(petIds) do
		local row = math.floor((index - 1) / perRow)
		local inRow = (index - 1) % perRow
		local countInRow = math.min(perRow, #petIds - row * perRow)
		local offset = Vector3.new((inRow - (countInRow - 1) / 2) * 3.4, -0.5, 5 + row * 3.4)

		local slot = Instance.new("Attachment")
		slot.Name = "PetSlot"
		slot.Position = offset
		slot.Parent = root

		local model = PetService.BuildModel(petId, root.CFrame * CFrame.new(offset))
		local body = model.PrimaryPart
		local attachment = Instance.new("Attachment")
		attachment.Parent = body

		local alignPosition = Instance.new("AlignPosition")
		alignPosition.Attachment0 = attachment
		alignPosition.Attachment1 = slot
		alignPosition.MaxForce = 100000
		alignPosition.Responsiveness = 25
		alignPosition.Parent = body

		local alignOrientation = Instance.new("AlignOrientation")
		alignOrientation.Attachment0 = attachment
		alignOrientation.Attachment1 = slot
		alignOrientation.MaxTorque = 100000
		alignOrientation.Responsiveness = 25
		alignOrientation.Parent = body

		model.Parent = petsFolder
		pcall(function()
			body:SetNetworkOwner(player)
		end)
		table.insert(models, model)
	end
	active[player] = models
end

function PetService.Remove(player)
	clear(player)
end

return PetService
