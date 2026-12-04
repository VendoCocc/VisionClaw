--[[
	Bubble Buddies - Client
	HUD, windows, hatch animation and visual effects.
	The client never changes progress by itself: it only asks the server.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Lang = require(Shared:WaitForChild("Lang"))
local Util = require(Shared:WaitForChild("Util"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))
local Effects = require(script.Parent:WaitForChild("Effects"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local t = Lang.For(player.LocaleId)
local make, label, button = UIKit.make, UIKit.label, UIKit.button

local state = {
	data = nil,
	giftReadyClock = math.huge,
	auto = false,
	lastBlow = 0,
	selectedPet = nil,
	openWindow = nil,
	zone = 1,
}

local function fmtParams(params)
	if not params then
		return nil
	end
	local out = {}
	for key, value in pairs(params) do
		if type(value) == "number" and key ~= "d" then
			out[key] = Util.Short(value)
		else
			out[key] = value
		end
	end
	return out
end

------------------------------------------------------------------------
-- Screen
------------------------------------------------------------------------

local gui = make("ScreenGui", {
	Name = "BubbleBuddiesHUD",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, player:WaitForChild("PlayerGui"))

------------------------------------------------------------------------
-- Toasts (notifications)
------------------------------------------------------------------------

local toastHolder = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.new(0, 560, 0, 220),
	BackgroundTransparency = 1,
	ZIndex = 50,
}, gui)
make("UIListLayout", {
	Padding = UDim.new(0, 6),
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
}, toastHolder)
UIKit.autoScale(toastHolder)

local TOAST_COLORS = {
	info = Color3.fromRGB(90, 170, 255),
	success = Color3.fromRGB(80, 200, 110),
	error = Color3.fromRGB(255, 90, 90),
	coins = Color3.fromRGB(255, 190, 40),
	full = Color3.fromRGB(255, 120, 60),
	announce = Color3.fromRGB(190, 90, 255),
}
local toastCount = 0

local function toast(text, kind)
	toastCount = toastCount + 1
	local frames = {}
	for _, child in ipairs(toastHolder:GetChildren()) do
		if child:IsA("Frame") then
			table.insert(frames, child)
		end
	end
	if #frames >= 4 then
		table.sort(frames, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		frames[1]:Destroy()
	end
	local frame = make("Frame", {
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundColor3 = TOAST_COLORS[kind] or TOAST_COLORS.info,
		LayoutOrder = toastCount,
		ZIndex = 50,
	}, toastHolder)
	UIKit.corner(frame, UDim.new(0, 12))
	UIKit.stroke(frame, 3)
	local text_ = label({
		Size = UDim2.new(1, -16, 1, -8),
		Position = UDim2.fromOffset(8, 4),
		Text = text,
		ZIndex = 51,
	}, frame)
	local scale = make("UIScale", { Scale = 0.6 }, frame)
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(kind == "announce" and 5 or 3, function()
		if frame.Parent then
			TweenService:Create(frame, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(text_, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
			task.wait(0.3)
			frame:Destroy()
		end
	end)
end

------------------------------------------------------------------------
-- Stats panel (top left)
------------------------------------------------------------------------

local statsPanel = make("Frame", {
	Position = UDim2.fromOffset(10, 10),
	Size = UDim2.fromOffset(260, 130),
	BackgroundColor3 = Color3.fromRGB(255, 255, 255),
	BackgroundTransparency = 0.15,
}, gui)
UIKit.corner(statsPanel, UDim.new(0, 18))
UIKit.stroke(statsPanel, 3)
UIKit.autoScale(statsPanel)

local coinsLabel = label({
	Position = UDim2.fromOffset(12, 6),
	Size = UDim2.new(1, -24, 0, 40),
	Text = "🪙 0",
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.fromRGB(255, 200, 40),
}, statsPanel)

local barBack = make("Frame", {
	Position = UDim2.fromOffset(12, 50),
	Size = UDim2.new(1, -24, 0, 36),
	BackgroundColor3 = Color3.fromRGB(60, 60, 90),
}, statsPanel)
UIKit.corner(barBack, UDim.new(0, 12))
UIKit.stroke(barBack, 2)
local barFill = make("Frame", {
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = Color3.fromRGB(90, 200, 255),
}, barBack)
UIKit.corner(barFill, UDim.new(0, 12))
local barText = label({
	Size = UDim2.fromScale(1, 1),
	Text = "🫧 0 / 25",
	ZIndex = 3,
}, barBack)

local multLabel = label({
	Position = UDim2.fromOffset(12, 92),
	Size = UDim2.new(1, -24, 0, 30),
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.fromRGB(150, 120, 255),
}, statsPanel)

local function refreshStats()
	local data = state.data
	if not data then
		return
	end
	coinsLabel.Text = "🪙 " .. Util.Short(data.coins)
	local capacity = Formulas.Capacity(data)
	local ratio = math.clamp(data.bubbles / capacity, 0, 1)
	TweenService:Create(barFill, TweenInfo.new(0.15), { Size = UDim2.fromScale(ratio, 1) }):Play()
	barFill.BackgroundColor3 = ratio >= 1 and Color3.fromRGB(255, 110, 80) or Color3.fromRGB(90, 200, 255)
	barText.Text = "🫧 " .. Util.Short(data.bubbles) .. " / " .. Util.Short(capacity)
	local mult = Formulas.Multiplier(data, state.zone)
	multLabel.Text = t("multiplier", { n = Util.Short(math.floor(mult * 10) / 10) }) .. "  📍" .. Config.Zones[state.zone].name
	Effects.SetFull(ratio >= 1)
end

------------------------------------------------------------------------
-- Blow button (bottom center)
------------------------------------------------------------------------

local blowHolder = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -16),
	Size = UDim2.fromOffset(330, 100),
	BackgroundTransparency = 1,
}, gui)
UIKit.autoScale(blowHolder)

local function blow()
	local now = os.clock()
	if now - state.lastBlow < Config.BLOW_COOLDOWN then
		return
	end
	state.lastBlow = now
	Remotes.Blow:FireServer()
	local data = state.data
	if data and data.bubbles < Formulas.Capacity(data) then
		Effects.BlowBubbles()
		UIKit.play("Blow")
		Effects.FloatText(blowHolder, "+" .. Util.Short(Formulas.BlowAmount(data, state.zone)) .. " 🫧")
	end
end

local blowButton = button({
	Size = UDim2.fromOffset(220, 100),
	Text = "🫧 " .. t("blow"),
	BackgroundColor3 = Color3.fromRGB(70, 200, 255),
}, blowHolder, blow)

local autoButton
autoButton = button({
	Position = UDim2.fromOffset(232, 25),
	Size = UDim2.fromOffset(98, 60),
	Text = "▶ " .. t("auto"),
	BackgroundColor3 = Color3.fromRGB(150, 150, 170),
}, blowHolder, function()
	state.auto = not state.auto
	autoButton.Text = (state.auto and "⏸ " or "▶ ") .. t("auto")
	autoButton.BackgroundColor3 = state.auto and Color3.fromRGB(90, 220, 110) or Color3.fromRGB(150, 150, 170)
end)

-- Gentle pulse so kids know where to tap
task.spawn(function()
	local scale = blowButton:FindFirstChildOfClass("UIScale")
	while blowButton.Parent do
		if state.data and state.data.totalBubbles < 50 then
			TweenService:Create(scale, TweenInfo.new(0.4), { Scale = 1.08 }):Play()
			task.wait(0.4)
			TweenService:Create(scale, TweenInfo.new(0.4), { Scale = 1 }):Play()
		end
		task.wait(0.5)
	end
end)

task.spawn(function()
	while true do
		task.wait(Config.AUTO_BLOW_INTERVAL)
		if state.auto then
			blow()
		end
	end
end)

------------------------------------------------------------------------
-- Windows
------------------------------------------------------------------------

local windows = {}

local function closeWindows()
	for _, window in pairs(windows) do
		window.frame.Visible = false
	end
	state.openWindow = nil
end

local function createWindow(name, titleText, color)
	local frame = make("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(600, 420),
		BackgroundColor3 = Color3.fromRGB(250, 248, 255),
		Visible = false,
		ZIndex = 10,
	}, gui)
	UIKit.corner(frame, UDim.new(0, 22))
	UIKit.stroke(frame, 4)
	UIKit.autoScale(frame)

	local header = make("Frame", {
		Size = UDim2.new(1, 0, 0, 56),
		BackgroundColor3 = color,
		ZIndex = 10,
	}, frame)
	UIKit.corner(header, UDim.new(0, 22))
	label({
		Position = UDim2.fromOffset(16, 6),
		Size = UDim2.new(1, -90, 1, -12),
		Text = titleText,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 11,
	}, header)
	button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 6),
		Size = UDim2.fromOffset(56, 44),
		Text = "✖",
		BackgroundColor3 = Color3.fromRGB(255, 90, 90),
		ZIndex = 11,
	}, header, closeWindows)

	local content = make("Frame", {
		Position = UDim2.fromOffset(12, 66),
		Size = UDim2.new(1, -24, 1, -78),
		BackgroundTransparency = 1,
		ZIndex = 10,
	}, frame)

	local window = { frame = frame, content = content }
	windows[name] = window
	return window
end

local renderers = {}

local function openWindow(name)
	local window = windows[name]
	if not window then
		return
	end
	if state.openWindow == name then
		closeWindows()
		return
	end
	closeWindows()
	window.frame.Visible = true
	state.openWindow = name
	local scale = window.frame:FindFirstChildOfClass("UIScale")
	local target = scale.Scale
	scale.Scale = target * 0.7
	TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = target }):Play()
	if renderers[name] then
		renderers[name]()
	end
end

local function scrollList(parent, props)
	local scroll = make("ScrollingFrame", {
		Size = props.Size,
		Position = props.Position or UDim2.new(),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 10,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 10,
	}, parent)
	return scroll
end

local function clearChildren(parent, keepClass)
	for _, child in ipairs(parent:GetChildren()) do
		if not child:IsA(keepClass or "UIListLayout") and not child:IsA("UIGridLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
end

------------------------------------------------------------------------
-- Shop window
------------------------------------------------------------------------

local shop = createWindow("Shop", t("shopTitle"), Color3.fromRGB(255, 170, 60))
local shopColumns = {}
for i, key in ipairs({ "wands", "jars" }) do
	label({
		Position = UDim2.new((i - 1) * 0.5, 4, 0, 0),
		Size = UDim2.new(0.5, -8, 0, 34),
		Text = t(key),
		TextColor3 = Color3.fromRGB(255, 255, 255),
		ZIndex = 11,
	}, shop.content)
	local scroll = scrollList(shop.content, {
		Position = UDim2.new((i - 1) * 0.5, 4, 0, 40),
		Size = UDim2.new(0.5, -8, 1, -40),
	})
	make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
	make("UIPadding", { PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4) }, scroll)
	shopColumns[key] = scroll
end

local function shopRow(parent, order, name, statText, price, status, onBuy)
	local row = make("Frame", {
		Size = UDim2.new(1, 0, 0, 62),
		BackgroundColor3 = status == "owned" and Color3.fromRGB(210, 245, 215) or Color3.fromRGB(235, 235, 250),
		LayoutOrder = order,
		ZIndex = 11,
	}, parent)
	UIKit.corner(row, UDim.new(0, 12))
	UIKit.stroke(row, 2)
	label({
		Position = UDim2.fromOffset(8, 4),
		Size = UDim2.new(1, -110, 0, 30),
		Text = name,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 12,
	}, row)
	label({
		Position = UDim2.fromOffset(8, 34),
		Size = UDim2.new(1, -110, 0, 22),
		Text = statText,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(120, 220, 255),
		ZIndex = 12,
	}, row)
	if status == "owned" then
		label({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.fromOffset(92, 44),
			Text = t("owned"),
			TextColor3 = Color3.fromRGB(80, 200, 110),
			ZIndex = 12,
		}, row)
	elseif status == "next" then
		button({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.fromOffset(96, 46),
			Text = "🪙" .. Util.Short(price),
			BackgroundColor3 = (state.data.coins >= price) and Color3.fromRGB(80, 210, 110) or Color3.fromRGB(170, 170, 190),
			ZIndex = 12,
		}, row, onBuy)
	else
		label({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.fromOffset(92, 40),
			Text = "🔒 " .. Util.Short(price),
			TextColor3 = Color3.fromRGB(200, 200, 210),
			ZIndex = 12,
		}, row)
	end
end

renderers.Shop = function()
	local data = state.data
	if not data then
		return
	end
	clearChildren(shopColumns.wands)
	clearChildren(shopColumns.jars)
	for i, wand in ipairs(Config.Wands) do
		local status = (i <= data.wand) and "owned" or ((i == data.wand + 1) and "next" or "locked")
		shopRow(shopColumns.wands, i, "🪄 " .. wand.name, t("power", { n = Util.Short(wand.power) }), wand.price, status, function()
			Remotes.BuyWand:FireServer(i)
		end)
	end
	for i, bottle in ipairs(Config.Bottles) do
		local status = (i <= data.bottle) and "owned" or ((i == data.bottle + 1) and "next" or "locked")
		shopRow(shopColumns.jars, i, "🫙 " .. bottle.name, t("capacity", { n = Util.Short(bottle.capacity) }), bottle.price, status, function()
			Remotes.BuyBottle:FireServer(i)
		end)
	end
end

------------------------------------------------------------------------
-- Pets window
------------------------------------------------------------------------

local petsWin = createWindow("Pets", t("petsTitle"), Color3.fromRGB(120, 200, 120))
local petsInfo = label({
	Size = UDim2.new(0.6, 0, 0, 34),
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 11,
}, petsWin.content)
button({
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, 0),
	Size = UDim2.fromOffset(190, 40),
	Text = t("equipBest"),
	BackgroundColor3 = Color3.fromRGB(255, 190, 40),
	ZIndex = 11,
}, petsWin.content, function()
	Remotes.EquipBest:FireServer()
end)

local petGrid = scrollList(petsWin.content, {
	Position = UDim2.fromOffset(0, 46),
	Size = UDim2.new(1, -190, 1, -46),
})
make("UIGridLayout", {
	CellSize = UDim2.fromOffset(84, 100),
	CellPadding = UDim2.fromOffset(6, 6),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, petGrid)
make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4) }, petGrid)

local petDetail = make("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, 46),
	Size = UDim2.new(0, 180, 1, -46),
	BackgroundColor3 = Color3.fromRGB(235, 235, 250),
	ZIndex = 11,
}, petsWin.content)
UIKit.corner(petDetail, UDim.new(0, 14))
UIKit.stroke(petDetail, 2)

local function renderPetDetail()
	clearChildren(petDetail, "UICorner")
	if not petDetail:FindFirstChildOfClass("UIStroke") then
		UIKit.stroke(petDetail, 2)
	end
	local data = state.data
	local pet = data and state.selectedPet and Formulas.FindPet(data, state.selectedPet)
	if not pet then
		label({
			Position = UDim2.fromOffset(10, 10),
			Size = UDim2.new(1, -20, 0, 80),
			Text = "👈 🐾",
			ZIndex = 12,
		}, petDetail)
		return
	end
	local cfg = Config.Pets[pet.id]
	local rarityColor = Config.Rarities[cfg.rarity].color
	local holder = make("Frame", {
		Position = UDim2.fromOffset(0, 10),
		Size = UDim2.new(1, 0, 0, 90),
		BackgroundTransparency = 1,
		ZIndex = 12,
	}, petDetail)
	local icon = UIKit.petIcon(cfg, rarityColor, holder, UDim2.fromOffset(84, 84))
	icon.AnchorPoint = Vector2.new(0.5, 0)
	icon.Position = UDim2.fromScale(0.5, 0)
	icon.ZIndex = 12
	label({ Position = UDim2.fromOffset(6, 104), Size = UDim2.new(1, -12, 0, 30), Text = cfg.name, ZIndex = 12 }, petDetail)
	label({ Position = UDim2.fromOffset(6, 134), Size = UDim2.new(1, -12, 0, 24), Text = cfg.rarity, TextColor3 = rarityColor, ZIndex = 12 }, petDetail)
	label({ Position = UDim2.fromOffset(6, 160), Size = UDim2.new(1, -12, 0, 26), Text = "🫧 " .. t("boost", { n = Util.Short(cfg.boost) }), TextColor3 = Color3.fromRGB(120, 220, 255), ZIndex = 12 }, petDetail)
	local equipped = Formulas.IsEquipped(data, pet.uid)
	button({
		Position = UDim2.fromOffset(10, 194),
		Size = UDim2.new(1, -20, 0, 44),
		Text = equipped and t("unequip") or t("equip"),
		BackgroundColor3 = equipped and Color3.fromRGB(255, 160, 60) or Color3.fromRGB(80, 210, 110),
		ZIndex = 12,
	}, petDetail, function()
		if equipped then
			Remotes.UnequipPet:FireServer(pet.uid)
		else
			Remotes.EquipPet:FireServer(pet.uid)
		end
	end)
	button({
		Position = UDim2.fromOffset(10, 246),
		Size = UDim2.new(1, -20, 0, 36),
		Text = "🗑 " .. t("delete"),
		BackgroundColor3 = Color3.fromRGB(255, 90, 90),
		ZIndex = 12,
	}, petDetail, function()
		Remotes.DeletePet:FireServer(pet.uid)
		state.selectedPet = nil
	end)
end

renderers.Pets = function()
	local data = state.data
	if not data then
		return
	end
	petsInfo.Text = "🐾 " .. t("petsCount", { n = #data.pets, max = Config.MAX_PETS })
		.. "   ✔ " .. t("slots", { n = #data.equipped, max = Formulas.EquipSlots(data) })
	clearChildren(petGrid)
	for order, pet in ipairs(Formulas.SortPets(data.pets)) do
		local cfg = Config.Pets[pet.id]
		local rarityColor = Config.Rarities[cfg.rarity].color
		local equipped = Formulas.IsEquipped(data, pet.uid)
		local card = make("TextButton", {
			Text = "",
			AutoButtonColor = true,
			BackgroundColor3 = (state.selectedPet == pet.uid) and Color3.fromRGB(255, 240, 180) or Color3.fromRGB(240, 240, 255),
			LayoutOrder = (equipped and 0 or 1000) + order,
			ZIndex = 11,
		}, petGrid)
		UIKit.corner(card, UDim.new(0, 12))
		UIKit.stroke(card, 3, rarityColor)
		local icon = UIKit.petIcon(cfg, rarityColor, card, UDim2.fromOffset(52, 52))
		icon.AnchorPoint = Vector2.new(0.5, 0)
		icon.Position = UDim2.new(0.5, 0, 0, 6)
		icon.ZIndex = 12
		label({ Position = UDim2.new(0, 2, 0, 62), Size = UDim2.new(1, -4, 0, 16), Text = cfg.name, ZIndex = 12 }, card)
		label({ Position = UDim2.new(0, 2, 0, 79), Size = UDim2.new(1, -4, 0, 16), Text = t("boost", { n = Util.Short(cfg.boost) }), TextColor3 = Color3.fromRGB(120, 220, 255), ZIndex = 12 }, card)
		if equipped then
			label({ Position = UDim2.fromOffset(2, 2), Size = UDim2.fromOffset(24, 24), Text = "✔", TextColor3 = Color3.fromRGB(80, 230, 110), ZIndex = 13 }, card)
		end
		card.Activated:Connect(function()
			UIKit.play("Click")
			state.selectedPet = pet.uid
			renderers.Pets()
		end)
	end
	renderPetDetail()
end

------------------------------------------------------------------------
-- Rebirth window
------------------------------------------------------------------------

local rebirthWin = createWindow("Rebirth", t("rebirthTitle"), Color3.fromRGB(170, 110, 255))
local rebirthDesc = label({ Size = UDim2.new(1, 0, 0, 90), Text = "", TextColor3 = Color3.fromRGB(255, 255, 255), ZIndex = 11 }, rebirthWin.content)
local rebirthMultText = label({ Position = UDim2.fromOffset(0, 100), Size = UDim2.new(1, 0, 0, 60), Text = "", TextColor3 = Color3.fromRGB(190, 140, 255), ZIndex = 11 }, rebirthWin.content)
local rebirthBarBack = make("Frame", { Position = UDim2.new(0.1, 0, 0, 176), Size = UDim2.new(0.8, 0, 0, 40), BackgroundColor3 = Color3.fromRGB(60, 60, 90), ZIndex = 11 }, rebirthWin.content)
UIKit.corner(rebirthBarBack, UDim.new(0, 12))
UIKit.stroke(rebirthBarBack, 2)
local rebirthBarFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(190, 120, 255), ZIndex = 12 }, rebirthBarBack)
UIKit.corner(rebirthBarFill, UDim.new(0, 12))
local rebirthPriceText = label({ Size = UDim2.fromScale(1, 1), Text = "", ZIndex = 13 }, rebirthBarBack)
button({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 236),
	Size = UDim2.fromOffset(260, 70),
	Text = "🌀 " .. t("rebirthBtn"),
	BackgroundColor3 = Color3.fromRGB(170, 110, 255),
	ZIndex = 11,
}, rebirthWin.content, function()
	Remotes.Rebirth:FireServer()
end)

renderers.Rebirth = function()
	local data = state.data
	if not data then
		return
	end
	local nextMult = Formulas.RebirthMult(data.rebirths + 1)
	local price = Formulas.RebirthPrice(data.rebirths)
	rebirthDesc.Text = t("rebirthDesc", { n = nextMult })
	rebirthMultText.Text = "x" .. Formulas.RebirthMult(data.rebirths) .. "  ➜  x" .. nextMult
	rebirthBarFill.Size = UDim2.fromScale(math.clamp(data.coins / price, 0, 1), 1)
	rebirthPriceText.Text = "🪙 " .. Util.Short(data.coins) .. " / " .. Util.Short(price)
end

------------------------------------------------------------------------
-- Codes window
------------------------------------------------------------------------

local codesWin = createWindow("Codes", t("codesTitle"), Color3.fromRGB(255, 110, 170))
local codeBox = make("TextBox", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 30),
	Size = UDim2.new(0.8, 0, 0, 64),
	PlaceholderText = t("codesHint"),
	Text = "",
	ClearTextOnFocus = false,
	Font = UIKit.FONT,
	TextScaled = true,
	TextColor3 = UIKit.DARK,
	BackgroundColor3 = Color3.new(1, 1, 1),
	ZIndex = 11,
}, codesWin.content)
UIKit.corner(codeBox, UDim.new(0, 14))
UIKit.stroke(codeBox, 3)
local codeResult = label({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 200),
	Size = UDim2.new(0.9, 0, 0, 44),
	Text = "",
	ZIndex = 11,
}, codesWin.content)
local redeeming = false
button({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 112),
	Size = UDim2.fromOffset(220, 66),
	Text = "🎟️ " .. t("redeem"),
	BackgroundColor3 = Color3.fromRGB(255, 110, 170),
	ZIndex = 11,
}, codesWin.content, function()
	if redeeming or codeBox.Text == "" then
		return
	end
	redeeming = true
	local ok, success, key = pcall(function()
		return Remotes.RedeemCode:InvokeServer(codeBox.Text)
	end)
	redeeming = false
	if ok then
		codeResult.Text = t(key)
		codeResult.TextColor3 = success and Color3.fromRGB(80, 220, 110) or Color3.fromRGB(255, 90, 90)
		if success then
			codeBox.Text = ""
			Effects.Confetti(gui)
		end
	end
end)

------------------------------------------------------------------------
-- Zones window
------------------------------------------------------------------------

local zonesWin = createWindow("Zones", t("zonesTitle"), Color3.fromRGB(80, 170, 255))
local zoneList = scrollList(zonesWin.content, { Size = UDim2.fromScale(1, 1) })
make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, zoneList)
make("UIPadding", { PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4) }, zoneList)

renderers.Zones = function()
	local data = state.data
	if not data then
		return
	end
	clearChildren(zoneList)
	for i, zone in ipairs(Config.Zones) do
		local row = make("Frame", {
			Size = UDim2.new(1, 0, 0, 66),
			BackgroundColor3 = zone.ground,
			LayoutOrder = i,
			ZIndex = 11,
		}, zoneList)
		UIKit.corner(row, UDim.new(0, 14))
		UIKit.stroke(row, 3)
		label({
			Position = UDim2.fromOffset(12, 6),
			Size = UDim2.new(1, -150, 1, -12),
			Text = zone.name .. "   🫧 x" .. zone.mult,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 12,
		}, row)
		local unlocked = i <= data.maxZone
		local isNext = i == data.maxZone + 1
		button({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.fromOffset(128, 50),
			Text = unlocked and ("🚀 " .. t("teleport")) or t("locked", { n = Util.Short(zone.price) }),
			BackgroundColor3 = unlocked and Color3.fromRGB(80, 210, 110) or (isNext and Color3.fromRGB(255, 190, 40) or Color3.fromRGB(160, 160, 180)),
			ZIndex = 12,
		}, row, function()
			if unlocked then
				Remotes.Teleport:FireServer(i)
				closeWindows()
			elseif isNext then
				Remotes.UnlockZone:FireServer(i)
			end
		end)
	end
end

------------------------------------------------------------------------
-- Menu buttons (left side)
------------------------------------------------------------------------

local menu = make("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 10, 0.5, 20),
	Size = UDim2.fromOffset(186, 286),
	BackgroundTransparency = 1,
}, gui)
make("UIGridLayout", {
	CellSize = UDim2.fromOffset(88, 88),
	CellPadding = UDim2.fromOffset(10, 10),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, menu)
UIKit.autoScale(menu)

local function menuButton(order, emoji, text, color, onClick)
	local b = button({
		Text = "",
		BackgroundColor3 = color,
		LayoutOrder = order,
	}, menu, onClick)
	local icon = label({ Size = UDim2.new(1, 0, 0.62, 0), Text = emoji }, b)
	local caption = label({ Position = UDim2.fromScale(0, 0.62), Size = UDim2.new(1, 0, 0.38, 0), Text = text }, b)
	return b, icon, caption
end

menuButton(1, "🛒", t("shop"), Color3.fromRGB(255, 170, 60), function() openWindow("Shop") end)
menuButton(2, "🐾", t("pets"), Color3.fromRGB(120, 200, 120), function() openWindow("Pets") end)
menuButton(3, "🌀", t("rebirth"), Color3.fromRGB(170, 110, 255), function() openWindow("Rebirth") end)
menuButton(4, "🗺️", t("zones"), Color3.fromRGB(80, 170, 255), function() openWindow("Zones") end)
menuButton(5, "🎟️", t("codes"), Color3.fromRGB(255, 110, 170), function() openWindow("Codes") end)
local giftButton, _, giftCaption = menuButton(6, "🎁", t("gift"), Color3.fromRGB(255, 90, 90), function()
	if os.clock() >= state.giftReadyClock then
		Remotes.ClaimGift:FireServer()
		state.giftReadyClock = math.huge
	end
end)

-- Gift countdown
task.spawn(function()
	local scale = giftButton:FindFirstChildOfClass("UIScale")
	while true do
		local left = state.giftReadyClock - os.clock()
		if left <= 0 then
			giftCaption.Text = t("giftReady")
			TweenService:Create(scale, TweenInfo.new(0.3), { Scale = 1.1 }):Play()
			task.wait(0.3)
			TweenService:Create(scale, TweenInfo.new(0.3), { Scale = 1 }):Play()
			task.wait(0.3)
		else
			giftCaption.Text = (left == math.huge) and t("gift") or Util.Time(left)
			task.wait(0.5)
		end
	end
end)

------------------------------------------------------------------------
-- World: gates, prompts, coins, rainbow pets, current zone
------------------------------------------------------------------------

local function refreshGates()
	local data = state.data
	if not data then
		return
	end
	for _, gate in ipairs(CollectionService:GetTagged("Gate")) do
		local open = (gate:GetAttribute("Zone") or 99) <= data.maxZone
		gate.CanCollide = not open
		gate.Transparency = open and 1 or 0.2
		for _, child in ipairs(gate:GetDescendants()) do
			if child:IsA("BillboardGui") or child:IsA("ProximityPrompt") then
				child.Enabled = not open
			end
		end
	end
end

local function localizePrompt(prompt)
	local key = prompt:GetAttribute("ActionKey")
	if key then
		prompt.ActionText = t(key)
	end
end

for _, descendant in ipairs(Workspace:GetDescendants()) do
	if descendant:IsA("ProximityPrompt") then
		localizePrompt(descendant)
	end
end
Workspace.DescendantAdded:Connect(function(descendant)
	if descendant:IsA("ProximityPrompt") then
		localizePrompt(descendant)
	end
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local action = prompt:GetAttribute("Action")
	if action == "Shop" then
		openWindow("Shop")
	elseif action == "Rebirth" then
		openWindow("Rebirth")
	end
end)

local rainbowParts = {}
local function trackRainbow(descendant)
	if descendant:IsA("BasePart") and descendant:GetAttribute("Rainbow") then
		rainbowParts[descendant] = true
	end
end
for _, descendant in ipairs(Workspace:GetDescendants()) do
	trackRainbow(descendant)
end
Workspace.DescendantAdded:Connect(trackRainbow)
Workspace.DescendantRemoving:Connect(function(descendant)
	rainbowParts[descendant] = nil
end)

-- Works with StreamingEnabled too: parts are tracked as they arrive
local coinBase = {}
local coinCount = 0
local function trackCoin(coin)
	if coin:IsA("BasePart") and not coinBase[coin] then
		coinCount = coinCount + 1
		coinBase[coin] = { position = coin.Position, phase = coinCount }
	end
end
for _, coin in ipairs(CollectionService:GetTagged("Coin")) do
	trackCoin(coin)
end
CollectionService:GetInstanceAddedSignal("Coin"):Connect(trackCoin)
CollectionService:GetInstanceRemovedSignal("Coin"):Connect(function(coin)
	coinBase[coin] = nil
end)
CollectionService:GetInstanceAddedSignal("Gate"):Connect(function()
	refreshGates()
end)

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	for coin, info in pairs(coinBase) do
		coin.CFrame = CFrame.new(info.position + Vector3.new(0, math.sin(now * 2 + info.phase) * 0.5, 0))
			* CFrame.Angles(0, now * 2 + info.phase, 0)
	end
	local hue = (now * 0.3) % 1
	for p in pairs(rainbowParts) do
		p.Color = Color3.fromHSV(hue, 0.6, 1)
	end
end)

task.spawn(function()
	while true do
		task.wait(0.5)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and state.data then
			local zone = Formulas.EffectiveZone(state.data, root.Position)
			if zone ~= state.zone then
				state.zone = zone
				refreshStats()
			end
		end
	end
end)

------------------------------------------------------------------------
-- Server events
------------------------------------------------------------------------

Remotes.Data.OnClientEvent:Connect(function(data, extra)
	state.data = data
	if extra and extra.giftReadyAt and extra.serverTime then
		state.giftReadyClock = os.clock() + (extra.giftReadyAt - extra.serverTime)
	end
	refreshStats()
	refreshGates()
	if state.openWindow and renderers[state.openWindow] then
		renderers[state.openWindow]()
	end
end)

Remotes.Stats.OnClientEvent:Connect(function(coinsValue, bubbles, totalBubbles)
	if not state.data then
		return
	end
	state.data.coins = coinsValue
	state.data.bubbles = bubbles
	state.data.totalBubbles = totalBubbles
	refreshStats()
	if state.openWindow == "Rebirth" or state.openWindow == "Shop" then
		renderers[state.openWindow]()
	end
end)

Remotes.Notify.OnClientEvent:Connect(function(key, params, kind)
	toast(t(key, fmtParams(params)), kind)
	if kind == "coins" then
		Effects.CoinBurst(statsPanel)
	end
end)

Remotes.Announce.OnClientEvent:Connect(function(key, params)
	toast(t(key, fmtParams(params)), "announce")
end)

Remotes.HatchResult.OnClientEvent:Connect(function(petId, zoneIndex)
	closeWindows()
	local egg = nil
	for _, e in ipairs(Config.Eggs) do
		if e.zone == zoneIndex then
			egg = e
		end
	end
	Effects.Hatch(gui, petId, egg and egg.color or Color3.fromRGB(255, 215, 0), t)
end)

Remotes:WaitForChild("Ready"):FireServer()
