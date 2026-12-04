--[[
	Bubble Buddies - Formulas
	Shared by server (authoritative) and client (display only).
]]

local Config = require(script.Parent.Config)

local Formulas = {}

function Formulas.ZoneAt(position)
	local index = math.floor((-position.Z + Config.ZONE_SPACING / 2) / Config.ZONE_SPACING) + 1
	if index < 1 then
		index = 1
	elseif index > #Config.Zones then
		index = #Config.Zones
	end
	return index
end

function Formulas.ZoneCenter(index)
	return Vector3.new(0, 0, -(index - 1) * Config.ZONE_SPACING)
end

-- The zone that counts for the multiplier: where you stand, but only if unlocked
function Formulas.EffectiveZone(data, position)
	if not position then
		return 1
	end
	return math.min(Formulas.ZoneAt(position), data.maxZone or 1)
end

function Formulas.FindPet(data, uid)
	for i, pet in ipairs(data.pets) do
		if pet.uid == uid then
			return pet, i
		end
	end
	return nil
end

function Formulas.IsEquipped(data, uid)
	for _, equippedUid in ipairs(data.equipped) do
		if equippedUid == uid then
			return true
		end
	end
	return false
end

function Formulas.PetBoost(data)
	local total = 1
	for _, uid in ipairs(data.equipped) do
		local pet = Formulas.FindPet(data, uid)
		if pet and Config.Pets[pet.id] then
			total = total + Config.Pets[pet.id].boost
		end
	end
	return total
end

function Formulas.RebirthMult(rebirths)
	return 1 + rebirths
end

function Formulas.RebirthPrice(rebirths)
	return math.floor(Config.REBIRTH_BASE_PRICE * Config.REBIRTH_PRICE_GROWTH ^ rebirths)
end

function Formulas.EquipSlots(data)
	return math.min(Config.MAX_EQUIP, Config.BASE_EQUIP + math.floor(data.rebirths / 2))
end

function Formulas.Capacity(data)
	local bottle = Config.Bottles[data.bottle] or Config.Bottles[1]
	return bottle.capacity
end

function Formulas.Multiplier(data, zoneIndex)
	local zone = Config.Zones[zoneIndex] or Config.Zones[1]
	return Formulas.PetBoost(data) * zone.mult * Formulas.RebirthMult(data.rebirths)
end

function Formulas.BlowAmount(data, zoneIndex)
	local wand = Config.Wands[data.wand] or Config.Wands[1]
	return math.max(1, math.floor(wand.power * Formulas.Multiplier(data, zoneIndex)))
end

-- Sort helper: best pets first
function Formulas.SortPets(pets)
	local list = {}
	for _, pet in ipairs(pets) do
		table.insert(list, pet)
	end
	table.sort(list, function(a, b)
		local pa, pb = Config.Pets[a.id], Config.Pets[b.id]
		local ba = pa and pa.boost or 0
		local bb = pb and pb.boost or 0
		if ba == bb then
			return a.uid < b.uid
		end
		return ba > bb
	end)
	return list
end

return Formulas
