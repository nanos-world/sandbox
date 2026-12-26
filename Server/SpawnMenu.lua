SpawnMenu = {
	-- List of items defined
	items = {
		props = {},
		entities = {},
		weapons = {},
		vehicles = {},
		tools = {},
		npcs = {},
	}
}

-- Exposes SpawnMenu to other packages
Sandbox.SpawnMenu = SpawnMenu

-- Handles a Spawn Item event called by client
---@param player Player				The player who triggered it
---@param tab string				The tab of the item
---@param id string					The id of the item
---@param spawn_location Vector		The spawn location passed by the client
---@param spawn_rotation Rotator	The spawn rotation passed by the client
SpawnMenu.SpawnItem = function(player, tab, id, spawn_location, spawn_rotation)

	-- Checks for limits (each entity has it own limit)
	local id_to_validate_limits = tab == "entities" and id or tab
	if (not Sandbox.ValidateSpawnLimits(player, id_to_validate_limits)) then return end

	local character = player:GetControlledCharacter()

	if (tab == "vehicles") then
		spawn_rotation.Yaw = spawn_rotation.Yaw - 90
	elseif (tab == "npcs") then
		spawn_rotation.Yaw = spawn_rotation.Yaw + 180
	elseif (character and (tab == "tools" or tab == "weapons")) then
		spawn_location = character:GetLocation()
	end

	local item = nil

	-- If spawning a Prop
	if (tab == "props") then
		-- Rotates the Prop 180 degrees to make it face the player and normalize it to be in range [0-360]
		spawn_rotation.Yaw = spawn_rotation.Yaw + 90
		spawn_rotation:Normalize()

		item = Prop(spawn_location + Vector(0, 0, 50), Rotator(0, spawn_rotation.Yaw, 0), id)

		-- Sets the same dimension as the player so it is visible for them
		item:SetDimension(player:GetDimension())
	else
		if (not SpawnMenu.items[tab] or not SpawnMenu.items[tab][id]) then
			Console.Error("Failed to find item to spawn: Tab '%s'. ID '%s'.", tab, id)
			return
		end

		-- Calls the spawn function
		item = SpawnMenu.items[tab][id].spawn_function(spawn_location, spawn_rotation, tab, id, player)

		-- Sets the same dimension as the player so it is visible for them
		item:SetDimension(player:GetDimension())

		-- Forces the Network Authority to the player who spawned it
		item:SetNetworkAuthority(player)

		if (character and character:IsA(Character)) then
			local is_weapon = item:IsA(Weapon)
			local is_melee = item:IsA(Melee)
			local is_grenade = item:IsA(Grenade)

			if (is_weapon or is_melee or is_grenade) then
				-- Stores the old Aim Mode
				local current_aiming_mode = character:GetWeaponAimMode()

				-- Destroys the same item if already in the inventory
				for _, other_item in ipairs(Sandbox.Inventory.GetItems(character)) do
					if (other_item:GetClass() == item:GetClass()) then other_item:Destroy() end
				end

				Sandbox.Inventory.Give(character, item, { equip = true })

				if (is_weapon) then
					-- If has previous Aim Mode, sets it again so the Character keeps aiming
					if (current_aiming_mode == AimMode.ADS or current_aiming_mode == AimMode.Zoomed or current_aiming_mode == AimMode.ZoomedZoom) then
						character:SetWeaponAimMode(current_aiming_mode)
					end
				end
			end
		end
	end

	-- Adds to player's history
	SpawnHistory.AddItemToHistory(player, item)
end

-- Handles a Destroy Item event called by client
---@param player Player				The player who triggered it
---@param item any					The item to be destroyed
SpawnMenu.DestroyItem = function(player, item)
	-- Prevent destroying a player character
	if (not item or ((item:IsA(Character) or item:IsA(CharacterSimple)) and item:GetPlayer())) then
		return
	end

	-- Spawns some sounds and particles
	Events.BroadcastRemote("SpawnSound", Reliability.Reliable, item:GetLocation(), "nanos-world::A_Player_Eject", false, 0.3, 1)
	Particle(item:GetLocation() + Vector(0, 0, 30), Rotator(), "nanos-world::P_OmnidirectionalBurst")

	-- Destroy the item
	item:Destroy()
end

SpawnMenu.AddInheritedClasses = function(tab, parent_class, custom_validator)
	-- Iterates all existing classes
	for _, class in pairs(parent_class.GetInheritedClasses(true)) do
		SpawnMenu.AddInheritedClass(tab, class, custom_validator)
	end

	-- Subscribes for further created classes
	parent_class.Subscribe("ClassRegister", function(class)
		SpawnMenu.AddInheritedClass(tab, class, custom_validator)
	end)
end

SpawnMenu.AddInheritedClass = function(tab, class, custom_validator)
	if (not custom_validator or custom_validator(class)) then

		-- Overrides custom tab
		if (class.tab) then
			tab = class.tab
		end

		SpawnMenu.AddItem(tab, class.GetName(), class)
	end
end

-- Adds a new item to the Spawn Menu
---@param tab_id string				Tab of this item - it must be 'props', 'weapons', 'tools' or 'vehicles'
---@param id string					Unique ID used to identify this item
---@param spawn_function function	Spawn function
SpawnMenu.AddItem = function(tab_id, id, spawn_function)
	if (not SpawnMenu.items[tab_id]) then
		Console.Warn("Invalid tab when trying to add a new Spawn Menu item: '%s'.", tab_id)
	end

	SpawnMenu.items[tab_id][id] = {
		spawn_function = spawn_function
	}
end

-- Event for Spawning and Item from the SpawnMenu
Events.SubscribeRemote("SpawnItem", function(...)
	-- Note: we explicitly call it so other scripts can override this function
	SpawnMenu.SpawnItem(...)
end)

-- Called by Client to destroy an spawned item
Events.SubscribeRemote("DestroyItem", function(...)
	-- Note: we explicitly call it so other scripts can override this function
	SpawnMenu.DestroyItem(...)
end)

Events.SubscribeRemote("SetGravityEnabled", function(player, item)
	if (item and item:IsValid()) then
		if (item:IsA(Character) and item:GetPlayer()) then
			return
		end

		item:SetGravityEnabled(not item:IsGravityEnabled())
	end
end)

Package.Subscribe("Load", function()
	SpawnMenu.AddInheritedClasses("npcs", Character)
	SpawnMenu.AddInheritedClasses("npcs", CharacterSimple)
	SpawnMenu.AddInheritedClasses("weapons", Melee)
	-- All inherited from Prop we consider Entity
	SpawnMenu.AddInheritedClasses("entities", Prop)
	SpawnMenu.AddInheritedClasses("weapons", Grenade)
	SpawnMenu.AddInheritedClasses("weapons", Weapon)
	SpawnMenu.AddInheritedClasses("vehicles", VehicleWheeled)
	SpawnMenu.AddInheritedClasses("vehicles", VehicleWater)
end)

-- Function to apply a Texture Pattern in a Weapon (currently only work on default nanos world Weapons as their materials have the proper material parameters)
function ApplyWeaponPattern(weapon, pattern_texture)
	if (pattern_texture ~= "") then
		weapon:SetMaterialTextureParameter("PatternTexture", pattern_texture)
		weapon:SetMaterialScalarParameter("PatternBlend", 1)
		weapon:SetMaterialScalarParameter("PatternTiling", 2)
		weapon:SetMaterialScalarParameter("PatternRoughness", 0.3)
	else
		weapon:SetMaterialScalarParameter("PatternBlend", 0)
	end

	-- Syncs it so Context Menu can get it
	-- We could do GetMaterialTextureParameter("PatternTexture") but it currently doesn't allow cleaning the parameter
	weapon:SetValue("PatternTexture", pattern_texture, true)
end

Events.SubscribeRemote("ApplyWeaponPattern", function(player, weapon, pattern_texture)
	ApplyWeaponPattern(weapon, pattern_texture)
end)

Events.SubscribeRemote("SetPropGrabMode", function(player, prop, grabbable)
	prop:SetGrabMode(grabbable and GrabMode.Enabled or GrabMode.Disabled)
end)

-- Exposes SpawnMenu to other packages
Package.Export("SpawnMenu", SpawnMenu)

-- Requires all the Tools
Package.Require("Tools/BaseToolGun.lua")
RequireAllLuaFilesInFolder("Server/Tools")

-- Weapons
RequireAllLuaFilesInFolder("Server/Weapons")

-- Entities
RequireAllLuaFilesInFolder("Server/Entities")

-- Configure Limits
ConfigureSpawnLimits("props", "Props", Prop.GetCount, "max_props")
ConfigureSpawnLimits("weapons", "Weapons", function() return Weapon.GetCount() + Melee.GetCount() + Grenade.GetCount() end, "max_weapons")
ConfigureSpawnLimits("tools", "Tools", ToolGun.GetTotalCount, "max_tools")
ConfigureSpawnLimits("vehicles", "Vehicles", function() return VehicleWheeled.GetCount() + VehicleWater.GetCount() end, "max_vehicles")
ConfigureSpawnLimits("npcs", "NPCs", function() return Character.GetCount() + CharacterSimple.GetCount() - Player.GetCount() end, "max_npcs")