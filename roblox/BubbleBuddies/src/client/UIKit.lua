--[[
	Bubble Buddies - UIKit
	Tiny helpers to build big, round, colorful, touch-friendly UI.
]]

local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local UIKit = {}

UIKit.FONT = Enum.Font.FredokaOne
UIKit.DARK = Color3.fromRGB(35, 30, 60)

function UIKit.make(className, props, parent)
	local inst = Instance.new(className)
	for prop, value in pairs(props or {}) do
		inst[prop] = value
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

function UIKit.corner(parent, radius)
	return UIKit.make("UICorner", { CornerRadius = radius or UDim.new(0, 16) }, parent)
end

function UIKit.stroke(parent, thickness, color)
	return UIKit.make("UIStroke", {
		Thickness = thickness or 3,
		Color = color or UIKit.DARK,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

function UIKit.textStroke(parent, thickness)
	return UIKit.make("UIStroke", { Thickness = thickness or 2, Color = UIKit.DARK }, parent)
end

function UIKit.label(props, parent)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or UIKit.FONT
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	if props.TextScaled == nil then
		props.TextScaled = true
	end
	local label = UIKit.make("TextLabel", props, parent)
	UIKit.textStroke(label, 2)
	return label
end

-- Sounds
local sounds = {}
for name, id in pairs(Config.Sounds) do
	if id ~= "" then
		sounds[name] = UIKit.make("Sound", { SoundId = id, Volume = 0.4 }, SoundService)
	end
end

function UIKit.play(name)
	local sound = sounds[name]
	if sound then
		pcall(function()
			SoundService:PlayLocalSound(sound)
		end)
	end
end

-- A chunky button that squishes when pressed
function UIKit.button(props, parent, onClick)
	local color = props.BackgroundColor3 or Color3.fromRGB(90, 200, 255)
	props.BackgroundColor3 = color
	props.Font = props.Font or UIKit.FONT
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	props.AutoButtonColor = false
	if props.TextScaled == nil then
		props.TextScaled = true
	end
	local button = UIKit.make("TextButton", props, parent)
	UIKit.corner(button, UDim.new(0, 14))
	UIKit.stroke(button, 3)
	UIKit.textStroke(button, 2)
	UIKit.make("UIGradient", {
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200)),
		Rotation = 90,
	}, button)
	UIKit.make("UIPadding", {
		PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6),
		PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4),
	}, button)
	local scale = UIKit.make("UIScale", { Scale = 1 }, button)
	button.MouseButton1Down:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.06), { Scale = 0.92 }):Play()
	end)
	local function release()
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	button.MouseButton1Up:Connect(release)
	button.MouseLeave:Connect(release)
	if onClick then
		button.Activated:Connect(function()
			UIKit.play("Click")
			onClick()
		end)
	end
	return button
end

-- Scale a top-level frame with the screen size (phones, tablets, PCs)
local scaled = {}
local function updateScales()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local size = camera.ViewportSize
	local value = math.clamp(math.min(size.X / 1100, size.Y / 650), 0.55, 1.25)
	for _, uiScale in ipairs(scaled) do
		uiScale.Scale = value
	end
end

function UIKit.autoScale(frame)
	local uiScale = UIKit.make("UIScale", {}, frame)
	table.insert(scaled, uiScale)
	updateScales()
	return uiScale
end

task.spawn(function()
	while not Workspace.CurrentCamera do
		task.wait()
	end
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScales)
	updateScales()
end)

-- A round pet face for the UI
function UIKit.petIcon(petConfig, rarityColor, parent, size)
	local circle = UIKit.make("Frame", {
		Size = size or UDim2.fromScale(0.7, 0.7),
		BackgroundColor3 = petConfig.color,
		BorderSizePixel = 0,
	}, parent)
	UIKit.make("UIAspectRatioConstraint", { AspectRatio = 1 }, circle)
	UIKit.corner(circle, UDim.new(1, 0))
	UIKit.stroke(circle, 3, rarityColor)
	for _, x in ipairs({ 0.3, 0.7 }) do
		local eye = UIKit.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, 0.45),
			Size = UDim2.fromScale(0.16, 0.16),
			BackgroundColor3 = Color3.fromRGB(25, 25, 35),
			BorderSizePixel = 0,
		}, circle)
		UIKit.corner(eye, UDim.new(1, 0))
		local shine = UIKit.make("Frame", {
			Position = UDim2.fromScale(0.15, 0.15),
			Size = UDim2.fromScale(0.35, 0.35),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
		}, eye)
		UIKit.corner(shine, UDim.new(1, 0))
	end
	local mouth = UIKit.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.68),
		Size = UDim2.fromScale(0.2, 0.08),
		BackgroundColor3 = Color3.fromRGB(25, 25, 35),
		BorderSizePixel = 0,
	}, circle)
	UIKit.corner(mouth, UDim.new(1, 0))
	return circle
end

return UIKit
