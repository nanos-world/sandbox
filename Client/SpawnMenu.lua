-- Spawn Menu Data
SpawnMenu = SpawnMenu or {
	-- Whether the menu is opened
	is_opened = false,

	-- List of all items
	items = {},
}

-- Exposes SpawnMenu to other packages
Sandbox.SpawnMenu = SpawnMenu

-- Configures the Highlight colors to be used
Client.SetHighlightColor(Color(0, 1, 0, 1.20), 0, HighlightMode.Always) -- Index 0
Client.SetOutlineColor(Color(0, 0, 10), 2) -- Index 2

-- Caches Sounds with Auto Play = false
SoundDeleteItemFromHistory = Sound("nanos-world::A_Player_Eject", {
	auto_destroy = false,
	sound_type = SoundType.UI,
	volume = 0.1,
	auto_play = false,
})
SoundButtonHover = Sound("nanos-world::A_Button_Hover_Cue", {
	auto_destroy = false,
	sound_type = SoundType.UI,
	auto_play = false,
})
SoundButtonClick = Sound("nanos-world::A_Button_Click_Cue", {
	auto_destroy = false,
	sound_type = SoundType.UI,
	auto_play = false,
})
SoundSpawnItem = Sound("nanos-world::A_Button_Click_Up_Cue", {
	auto_destroy = false,
	sound_type = SoundType.UI,
	pitch = 1.1,
	auto_play = false,
})
SoundSelectOption = Sound("nanos-world::A_Button_Click_Up_Cue", {
	auto_destroy = false,
	sound_type = SoundType.UI,
	pitch = 1.1,
	auto_play = false,
})
SoundInvalidAction = Sound("nanos-world::A_Invalid_Action", {
	auto_destroy = false,
	sound_type = SoundType.UI,
	auto_play = false,
})


SpawnMenu.AddInheritedClasses = function(tab, parent_class, custom_validator)
	-- Iterates all existing classes
	for _, class in pairs(parent_class.GetInheritedClasses(true)) do
		SpawnMenu.AddInheritedClass(tab, class, custom_validator, true)
	end

	-- Subscribes for further created classes
	parent_class.Subscribe("ClassRegister", function(class)
		SpawnMenu.AddInheritedClass(tab, class, custom_validator)
	end)
end

SpawnMenu.AddInheritedClass = function(tab, class, custom_validator, dont_add_to_spawn_menu)
	if (class.name and (not custom_validator or custom_validator(class))) then
		-- Overrides custom tab
		if (class.tab) then
			tab = class.tab
		end

		SpawnMenu.AddItem(tab, class.GetName(), class.name, class.image, class.category, dont_add_to_spawn_menu)
	end
end

Package.Subscribe("Load", function()
	-- Loads all Asset Packs
	local asset_packs = Assets.GetAssetPacks()
	for _, asset_pack in pairs(asset_packs) do

		-- Loads all StaticMeshes as Props
		local props = Assets.GetStaticMeshes(asset_pack.Path)

		for _, prop in pairs(props) do
			SpawnMenu.AddItem(
				"props",
				asset_pack.Path .. "::" .. prop.key,
				prop.key:gsub("SM_", ""):gsub("_", " "), -- Parses it to remove dirty names
				"assets://" .. asset_pack.Path .. "/" .. (prop.thumbnail or ("Thumbnails/" .. prop.key)), -- Gets the Thumbnail path from conventional path "my-asset-pack/Thumbnails/"
				prop.category or "uncategorized",
				true
			)
		end
	end

	SpawnMenu.AddInheritedClasses("npcs", Character)
	SpawnMenu.AddInheritedClasses("npcs", CharacterSimple)
	SpawnMenu.AddInheritedClasses("weapons", Melee)
	-- All inherited from Prop we consider Entity
	SpawnMenu.AddInheritedClasses("entities", Prop)
	SpawnMenu.AddInheritedClasses("weapons", Grenade)
	SpawnMenu.AddInheritedClasses("weapons", Weapon)
	SpawnMenu.AddInheritedClasses("vehicles", VehicleWheeled)
	SpawnMenu.AddInheritedClasses("vehicles", VehicleWater)

	-- Calls UI to add all items
	Sandbox.HUD:CallEvent("SetSpawnMenuItems", SpawnMenu.items)
end)

SpawnMenu.Close = function()
	SpawnMenu.is_opened = false

	Sandbox.HUD:CallEvent("ToggleSpawnMenuVisibility", false)
	Input.SetMouseEnabled(false)
	Chat.SetVisibility(true)

	PlayClickSound(0.9)
end

SpawnMenu.Open = function()
	local local_player = Client.GetLocalPlayer()
	if (not local_player) then return end

	-- Prevent opening spawn menu while inside a vehicle
	local character = local_player:GetControlledCharacter()
	if (character and character.GetVehicle and character:GetVehicle()) then return end

	SpawnMenu.is_opened = true

	Sandbox.HUD:CallEvent("ToggleSpawnMenuVisibility", true)
	Input.SetMouseEnabled(true)
	Chat.SetVisibility(false)
	Sandbox.HUD:BringToFront()

	PlayClickSound(1.1)
end

Input.Bind("SpawnMenu", InputEvent.Released, function()
	if (ContextMenu.is_opened) then return end

	SpawnMenu.Close()
end)

Input.Bind("SpawnMenu", InputEvent.Pressed, function()
	if (ContextMenu.is_opened) then return end

	SpawnMenu.Open()
end)

-- Sound when hovering an Item in the SpawnMenu
function PlayHoverSound(pitch)
	SoundButtonHover:SetPitch(pitch or 1)
	SoundButtonHover:Play()
end

function PlayClickSound(pitch)
	SoundButtonClick:SetPitch(pitch or 1)
	SoundButtonClick:Play()
end

Sandbox.HUD:Subscribe("HoverSound", PlayHoverSound)
Sandbox.HUD:Subscribe("ClickSound", PlayClickSound)


-- Handle for selecting an Item from the SpawnMenu
Sandbox.HUD:Subscribe("SpawnItem", function(category, asset_id)
	-- Gets the world spawn location to spawn the Item
	local start_location, direction = Sandbox.GetCameraAim()
	if (not start_location) then return end

	local trace_max_distance = 5000
	local end_location = start_location + direction * trace_max_distance

	-- Traces for world things
	local trace_result = Trace.LineSingle(start_location, end_location, CollisionChannel.WorldStatic | CollisionChannel.WorldDynamic | CollisionChannel.Water, TraceMode.TraceOnlyVisibility)

	local spawn_location = end_location

	-- Gets the rotation looking at the player, only rotated by Yaw
	local spawn_rotation = Rotator(0, direction:ToOrientationRotator().Yaw, 0)

	-- Pushed out of the hit surface so items fall into place
	if (trace_result.Success) then
		spawn_location = trace_result.Location + trace_result.Normal * 50
	end

	-- Triggers client side
	if (not Events.Call("SpawnItem_" .. asset_id, category, asset_id, spawn_location, spawn_rotation)) then
		return
	end

	-- Calls server to spawn it
	Events.CallRemote("SpawnItem", Reliability.Reliable, category, asset_id, spawn_location, spawn_rotation)

	-- Spawns a sound for 'spawning an item'
	SoundSpawnItem:Play()
end)


-- Adds a new item to the Spawn Menu
---@param tab_id string				The tab to display this item - it must be 'props', 'weapons', 'tools', 'vehicles' or 'npcs'
---@param id string					Unique ID used to identify this item
---@param name string				Display name
---@param image string				Image path
---@param category_id? string		The category of this item, each tab has it's own set of categories (Prop: 'basic', 'appliances', 'construction', 'furniture', 'funny', 'tools', 'food', 'street', 'nature' or 'uncategorized'. Weapon: 'rifles', 'smgs', 'pistols', 'shotguns', 'sniper-rifles', 'special' or 'grenades')
SpawnMenu.AddItem = function(tab_id, id, name, image, category_id, dont_add_to_spawn_menu)
	if (not SpawnMenu.items[tab_id]) then
		Console.Error("Invalid tab '%s' when trying to add a new Spawn Menu item: '%s'.", tab_id, id)
		return
	end

	if (category_id == "hidden") then
		return
	end

	if (category_id == nil or category_id == "") then
		category_id = "uncategorized"
	end

	-- Adds the category if it doesn't exist
	if (not SpawnMenu.items[tab_id][category_id]) then
		SpawnMenu.AddCategory(tab_id, category_id, category_id:gsub("^%l", string.upper), "modules/spawn-menu/images/categories/menu.webp")
	end

	local item = {
		id = id,
		name = name,
		image = image
	}

	table.insert(SpawnMenu.items[tab_id][category_id], item)

	if (not dont_add_to_spawn_menu) then
		Sandbox.HUD:CallEvent("AddSpawnMenuItem", tab_id, category_id, item)
	end
end

-- Adds a new tab to the Spawn Menu
---@param id string				Unique ID used to identify this tab
---@param label string			Display text
---@param image string			Image path of the tab
SpawnMenu.AddTab = function(id, label, image)
	-- Adds the tab
	SpawnMenu.items[id] = {}

	Sandbox.HUD:CallEvent("AddTab", id, label, image)
end

-- Adds a new category to a tab in the Spawn Menu
---@param tab_id string			Tab id
---@param id string				Unique ID used to identify this category
---@param label string			Display text
---@param image string			Image path of the category
SpawnMenu.AddCategory = function(tab_id, id, label, image)
	if (not SpawnMenu.items[tab_id]) then
		Console.Warn("Invalid tab when trying to add a new Spawn Menu category: '%s'.", tab_id)
	end

	-- Adds the category
	SpawnMenu.items[tab_id][id] = {}

	Sandbox.HUD:CallEvent("AddCategory", tab_id, id, label, image)
end

-- Configures Tabs
SpawnMenu.AddTab("props",		"props",		"modules/spawn-menu/images/tabs/chair.webp")
SpawnMenu.AddTab("entities",	"entities",		"modules/spawn-menu/images/tabs/rocket.webp")
SpawnMenu.AddTab("weapons",		"weapons",		"modules/spawn-menu/images/tabs/gun.webp")
SpawnMenu.AddTab("vehicles",	"vehicles",		"modules/spawn-menu/images/tabs/car.webp")
SpawnMenu.AddTab("tools",		"tools",		"modules/spawn-menu/images/tabs/paint-spray.webp")
SpawnMenu.AddTab("npcs",		"npcs",			"modules/spawn-menu/images/tabs/robot-humanoid.webp")

-- Configures Categories
SpawnMenu.AddCategory("props",		"basic",			"Basic",			"modules/spawn-menu/images/categories/shapes.webp")
SpawnMenu.AddCategory("props",		"appliances",		"Appliances",		"modules/spawn-menu/images/categories/appliances.webp")
SpawnMenu.AddCategory("props",		"construction",		"Construction",		"modules/spawn-menu/images/categories/construction.webp")
SpawnMenu.AddCategory("props",		"furniture",		"Furniture",		"modules/spawn-menu/images/categories/lamp.webp")
SpawnMenu.AddCategory("props",		"funny",			"Funny",			"modules/spawn-menu/images/categories/joker-hat.webp")
SpawnMenu.AddCategory("props",		"tools",			"Tools",			"modules/spawn-menu/images/categories/tools.webp")
SpawnMenu.AddCategory("props",		"food",				"Food",				"modules/spawn-menu/images/categories/hot-dog.webp")
SpawnMenu.AddCategory("props",		"street",			"Street",			"modules/spawn-menu/images/categories/street-lamp.webp")
SpawnMenu.AddCategory("props",		"nature",			"Nature",			"modules/spawn-menu/images/categories/tree.webp")
SpawnMenu.AddCategory("props",		"logic",			"Logic",			"modules/spawn-menu/images/categories/wire.webp")
SpawnMenu.AddCategory("props",		"treasure",			"Treasure",			"modules/spawn-menu/images/categories/chest.webp")
SpawnMenu.AddCategory("props",		"halloween",			"Halloween",			"modules/spawn-menu/images/categories/pumpkin.webp")

SpawnMenu.AddCategory("entities",	"devices",			"Devices",			"modules/spawn-menu/images/categories/tv.webp")
SpawnMenu.AddCategory("entities",	"display",			"Display",			"modules/spawn-menu/images/categories/size.webp")
SpawnMenu.AddCategory("entities",	"objects",			"Objects",			"modules/spawn-menu/images/categories/shapes.webp")
SpawnMenu.AddCategory("entities",	"logic",			"Logic",			"modules/spawn-menu/images/categories/wire.webp")

SpawnMenu.AddCategory("weapons",	"rifles",			"Rifles",			"modules/spawn-menu/images/categories/rifle.webp")
SpawnMenu.AddCategory("weapons",	"smgs",				"SMGs",				"modules/spawn-menu/images/categories/smg.webp")
SpawnMenu.AddCategory("weapons",	"pistols",			"Pistols",			"modules/spawn-menu/images/categories/revolver.webp")
SpawnMenu.AddCategory("weapons",	"shotguns",			"Shotguns",			"modules/spawn-menu/images/categories/shotgun.webp")
SpawnMenu.AddCategory("weapons",	"sniper-rifles",	"Sniper Rifles",	"modules/spawn-menu/images/categories/sniper-rifle.webp")
SpawnMenu.AddCategory("weapons",	"special",			"Special",			"modules/spawn-menu/images/categories/laser-gun.webp")
-- SpawnMenu.AddCategory("weapons",	"vintage",			"Vintage",			"modules/spawn-menu/images/categories/old-rifle.webp")
SpawnMenu.AddCategory("weapons",	"grenades",			"Grenades",			"modules/spawn-menu/images/categories/grenade.webp")
SpawnMenu.AddCategory("weapons",	"melees",			"Melees",			"modules/spawn-menu/images/categories/knife.webp")

SpawnMenu.AddCategory("vehicles",	"wheeled",			"Wheeled",			"modules/spawn-menu/images/categories/tire.webp")
SpawnMenu.AddCategory("vehicles",	"water",			"Water",			"modules/spawn-menu/images/categories/boat.webp")

SpawnMenu.AddCategory("tools",		"tool-guns",		"Tool Guns",		"modules/spawn-menu/images/tabs/paint-spray.webp")
SpawnMenu.AddCategory("tools",		"spawners",			"Spawner Guns",		"modules/spawn-menu/images/categories/cage.webp")
SpawnMenu.AddCategory("tools",		"constrainers",		"Constrainer Guns",	"modules/spawn-menu/images/categories/link.webp")

SpawnMenu.AddCategory("npcs",		"humanoids",		"Humanoids",		"modules/spawn-menu/images/tabs/robot-humanoid.webp")
SpawnMenu.AddCategory("npcs",		"robots",			"Robots",			"modules/spawn-menu/images/categories/robot.webp")
SpawnMenu.AddCategory("npcs",		"animals",			"Animals",			"modules/spawn-menu/images/categories/chicken.webp")


-- Requires all the Entities
RequireAllLuaFilesInFolder("Client/Entities")

-- Tools
Package.Require("Tools/BaseToolGun.lua")
RequireAllLuaFilesInFolder("Client/Tools")

-- Weapons
RequireAllLuaFilesInFolder("Client/Weapons")
