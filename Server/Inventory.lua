-- Default inventory, which only has the held item
-- Note: always call it through Sandbox.Inventory so other packages can override it
Sandbox.Inventory = {}

-- Gives an item to the Character and equips it, destroying the current one
---@param character Character
---@param item Weapon|Melee|Grenade
function Sandbox.Inventory.Give(character, item)
	local held_item = character:GetPicked()
	if (held_item) then held_item:Destroy() end

	character:PickUp(item)
end

-- Checks if an entity is in the Character's inventory
---@param character Character
---@param item any
---@return boolean
function Sandbox.Inventory.HasItem(character, item)
	-- Note: not all Characters have GetPicked
	return character.GetPicked ~= nil and character:GetPicked() == item
end

-- Moves everything to the new Character, called before destroying the old one
---@param character Character
---@param new_character Character
function Sandbox.Inventory.Transfer(character, new_character)
	local held_item = character.GetPicked and character:GetPicked()
	if (not held_item) then return end

	character:Drop()
	if (new_character.PickUp) then new_character:PickUp(held_item) end
end
