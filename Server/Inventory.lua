-- Default inventory, which only has the held item
-- Note: always call it through Sandbox.Inventory so other packages can override it
Sandbox.Inventory = {}

-- Gives an item to the Character, destroying the current one
---@param character Character
---@param item Weapon|Melee|Grenade
---@param options? table		{ equip = true } to equip it (always equipped here)
function Sandbox.Inventory.Give(character, item, options)
	local held_item = character:GetPicked()
	if (held_item) then held_item:Destroy() end

	character:PickUp(item)
end

-- Removes an item from the Character and drops it
---@param character Character
---@param item Weapon|Melee|Grenade
function Sandbox.Inventory.Remove(character, item)
	if (character:GetPicked() == item) then character:Drop() end
end

-- Gets all items of the Character
---@param character Character
---@return table
function Sandbox.Inventory.GetItems(character)
	-- Note: not all Characters have GetPicked
	return { character.GetPicked and character:GetPicked() or nil }
end
