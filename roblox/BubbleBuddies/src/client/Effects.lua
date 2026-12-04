--[[
	Bubble Buddies - Effects
	Juice! Bubbles, confetti, floating numbers, the hatch animation and the
	arrow that guides kids to the sell pad when the jar is full.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Util = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Util"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))

local player = Players.LocalPlayer
local Effects = {}

local PASTELS = {
	Color3.fromRGB(150, 220, 255), Color3.fromRGB(255, 170, 220), Color3.fromRGB(190, 255, 190),
	Color3.fromRGB(255, 240, 150), Color3.fromRGB(210, 180, 255),
}

local function rootPart()
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

------------------------------------------------------------------------
-- Bubbles in the 3D world (only you see them, so they cost nothing)
------------------------------------------------------------------------

local bubbleFolder = Instance.new("Folder")
bubbleFolder.Name = "LocalBubbles"
bubbleFolder.Parent = Workspace
local activeBubbles = 0

function Effects.BlowBubbles()
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not head or activeBubbles > 40 then
		return
	end
	local rng = Random.new()
	for _ = 1, 3 do
		activeBubbles = activeBubbles + 1
		local size = rng:NextNumber(1, 2.4)
		local bubble = Instance.new("Part")
		bubble.Shape = Enum.PartType.Ball
		bubble.Size = Vector3.new(0.3, 0.3, 0.3)
		bubble.Material = Enum.Material.ForceField
		bubble.Color = PASTELS[rng:NextInteger(1, #PASTELS)]
		bubble.Anchored = true
		bubble.CanCollide = false
		bubble.CanQuery = false
		bubble.CanTouch = false
		bubble.CastShadow = false
		local start = head.CFrame * CFrame.new(rng:NextNumber(-0.6, 0.6), 0, -1.5)
		bubble.CFrame = start
		bubble.Parent = bubbleFolder
		local duration = rng:NextNumber(1.4, 2.4)
		local target = start.Position + Vector3.new(rng:NextNumber(-4, 4), rng:NextNumber(5, 10), rng:NextNumber(-4, 4))
		TweenService:Create(bubble, TweenInfo.new(duration, Enum.EasingStyle.Sine), {
			Position = target,
			Size = Vector3.new(size, size, size),
		}):Play()
		task.delay(duration, function()
			TweenService:Create(bubble, TweenInfo.new(0.1), { Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1 }):Play()
			task.wait(0.12)
			bubble:Destroy()
			activeBubbles = activeBubbles - 1
		end)
	end
end

------------------------------------------------------------------------
-- Arrow to the nearest sell pad when the jar is full
------------------------------------------------------------------------

local beam, beamAttachment

function Effects.SetFull(full)
	local root = rootPart()
	if full and root then
		if beam and beam.Parent and beamAttachment and beamAttachment.Parent == root then
			return
		end
		local best, bestDistance = nil, math.huge
		for _, pad in ipairs(CollectionService:GetTagged("SellPad")) do
			local target = pad:FindFirstChild("BeamTarget")
			local distance = (pad.Position - root.Position).Magnitude
			if target and distance < bestDistance then
				best, bestDistance = target, distance
			end
		end
		if not best then
			return
		end
		if beam then
			beam:Destroy()
		end
		if beamAttachment then
			beamAttachment:Destroy()
		end
		beamAttachment = Instance.new("Attachment")
		beamAttachment.Position = Vector3.new(0, -2.5, 0)
		beamAttachment.Parent = root
		beam = Instance.new("Beam")
		beam.Attachment0 = beamAttachment
		beam.Attachment1 = best
		beam.Width0 = 1.5
		beam.Width1 = 1.5
		beam.FaceCamera = true
		beam.LightEmission = 1
		beam.Color = ColorSequence.new(Color3.fromRGB(80, 255, 120))
		beam.Transparency = NumberSequence.new(0.25)
		beam.Segments = 1
		beam.Parent = root
	else
		if beam then
			beam:Destroy()
			beam = nil
		end
		if beamAttachment then
			beamAttachment:Destroy()
			beamAttachment = nil
		end
	end
end

------------------------------------------------------------------------
-- UI effects
------------------------------------------------------------------------

function Effects.FloatText(holder, text)
	local rng = Random.new()
	local label = UIKit.label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.33 + rng:NextNumber(-0.1, 0.1), 0, 0, 0),
		Size = UDim2.fromOffset(160, 40),
		Text = text,
		TextColor3 = Color3.fromRGB(150, 230, 255),
		ZIndex = 30,
	}, holder)
	local stroke = label:FindFirstChildOfClass("UIStroke")
	TweenService:Create(label, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = label.Position - UDim2.fromOffset(0, 70),
		TextTransparency = 1,
	}):Play()
	if stroke then
		TweenService:Create(stroke, TweenInfo.new(0.8), { Transparency = 1 }):Play()
	end
	task.delay(0.85, function()
		label:Destroy()
	end)
end

function Effects.CoinBurst(panel)
	local rng = Random.new()
	for _ = 1, 5 do
		local coin = UIKit.label({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(40, 26),
			Size = UDim2.fromOffset(28, 28),
			Text = "🪙",
			ZIndex = 30,
		}, panel)
		TweenService:Create(coin, TweenInfo.new(0.6, Enum.EasingStyle.Quad), {
			Position = UDim2.fromOffset(40 + rng:NextInteger(-50, 120), 26 + rng:NextInteger(-30, 60)),
			TextTransparency = 1,
			Rotation = rng:NextInteger(-90, 90),
		}):Play()
		task.delay(0.65, function()
			coin:Destroy()
		end)
	end
end

function Effects.Confetti(gui)
	local rng = Random.new()
	local colors = {
		Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 200, 40), Color3.fromRGB(90, 220, 110),
		Color3.fromRGB(80, 170, 255), Color3.fromRGB(200, 110, 255), Color3.fromRGB(255, 130, 200),
	}
	for _ = 1, 60 do
		local piece = UIKit.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(rng:NextNumber(0, 1), 0, -0.05, 0),
			Size = UDim2.fromOffset(rng:NextInteger(8, 14), rng:NextInteger(12, 20)),
			BackgroundColor3 = colors[rng:NextInteger(1, #colors)],
			BorderSizePixel = 0,
			Rotation = rng:NextInteger(0, 360),
			ZIndex = 200,
		}, gui)
		local duration = rng:NextNumber(1.4, 2.6)
		TweenService:Create(piece, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(piece.Position.X.Scale + rng:NextNumber(-0.15, 0.15), 0, 1.1, 0),
			Rotation = piece.Rotation + rng:NextInteger(-540, 540),
		}):Play()
		task.delay(duration, function()
			piece:Destroy()
		end)
	end
end

------------------------------------------------------------------------
-- Hatch animation
------------------------------------------------------------------------

local currentHatch = nil

function Effects.Hatch(gui, petId, eggColor, t)
	local cfg = Config.Pets[petId]
	if not cfg then
		return
	end
	if currentHatch then
		currentHatch:Destroy()
	end
	local rarity = Config.Rarities[cfg.rarity]

	local overlay = UIKit.make("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(10, 10, 30),
		BackgroundTransparency = 0.3,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 100,
	}, gui)
	currentHatch = overlay

	local stage = UIKit.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromOffset(400, 400),
		BackgroundTransparency = 1,
		ZIndex = 101,
	}, overlay)
	UIKit.autoScale(stage)

	local egg = UIKit.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(170, 215),
		BackgroundColor3 = eggColor,
		ZIndex = 102,
	}, stage)
	UIKit.corner(egg, UDim.new(0.5, 0))
	UIKit.stroke(egg, 5)
	for _, spot in ipairs({ { 0.3, 0.3, 30 }, { 0.68, 0.45, 22 }, { 0.4, 0.7, 26 } }) do
		local s = UIKit.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(spot[1], spot[2]),
			Size = UDim2.fromOffset(spot[3], spot[3]),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.4,
			ZIndex = 103,
		}, egg)
		UIKit.corner(s, UDim.new(1, 0))
	end

	local closed = false
	local function close()
		if closed then
			return
		end
		closed = true
		if currentHatch == overlay then
			currentHatch = nil
		end
		overlay:Destroy()
	end

	task.spawn(function()
		-- Shake, faster and faster
		local timings = { 0.18, 0.14, 0.1, 0.08, 0.06, 0.06 }
		for i, duration in ipairs(timings) do
			if closed then
				return
			end
			local angle = (i % 2 == 0) and -18 or 18
			TweenService:Create(egg, TweenInfo.new(duration), { Rotation = angle }):Play()
			UIKit.play("Click")
			task.wait(duration + 0.05)
		end
		if closed then
			return
		end
		-- Flash!
		local flash = UIKit.make("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 150,
		}, overlay)
		TweenService:Create(flash, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
		egg:Destroy()

		-- Spinning rays behind the pet
		local rays = UIKit.label({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.42),
			Size = UDim2.fromOffset(330, 330),
			Text = "✸",
			TextColor3 = rarity.color,
			TextTransparency = 0.3,
			ZIndex = 102,
		}, stage)
		TweenService:Create(rays, TweenInfo.new(6, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 }):Play()

		local holder = UIKit.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.42),
			Size = UDim2.fromOffset(180, 180),
			BackgroundTransparency = 1,
			ZIndex = 103,
		}, stage)
		local icon = UIKit.petIcon(cfg, rarity.color, holder, UDim2.fromScale(1, 1))
		icon.ZIndex = 104
		local pop = UIKit.make("UIScale", { Scale = 0.2 }, holder)
		TweenService:Create(pop, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Scale = 1 }):Play()

		UIKit.label({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0.68, 0),
			Size = UDim2.fromOffset(380, 50),
			Text = cfg.name,
			ZIndex = 105,
		}, stage)
		UIKit.label({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0.8, 0),
			Size = UDim2.fromOffset(380, 36),
			Text = cfg.rarity .. "   🫧 +" .. Util.Short(cfg.boost) .. "x",
			TextColor3 = rarity.color,
			ZIndex = 105,
		}, stage)
		UIKit.label({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0.92, 0),
			Size = UDim2.fromOffset(300, 26),
			Text = t("tapToClose"),
			TextColor3 = Color3.fromRGB(200, 200, 220),
			ZIndex = 105,
		}, stage)

		if rarity.order >= Config.Rarities.Rare.order then
			Effects.Confetti(gui)
		end
		overlay.Activated:Connect(close)
		task.wait(5)
		close()
	end)
end

return Effects
