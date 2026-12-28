UselessGun = ToolGunSingleTarget.Inherit("UselessGun")

-- Tool Info
UselessGun.name = "Useless Gun"
UselessGun.image = "package://sandbox/Client/Media/Tools/UselessGun.webp"
UselessGun.description = "Transforms objects into useless web browsers"
UselessGun.category = "hidden"

-- Tool Tutorials
UselessGun.tutorials = {
	{ key = "LeftClick", text = "make object useless" }
}

-- Tool Crosshair Trace Debug Settings
UselessGun.debug_trace = {
	collision_channel = CollisionChannel.WorldStatic | CollisionChannel.WorldDynamic | CollisionChannel.PhysicsBody | CollisionChannel.Vehicle,
	show_crosshair = true,
}


-- Overrides ToolGunSingleTarget method
function UselessGun:OnLocalPlayerTarget(location, relative_location, relative_rotation, normal, entity)
	-- If hit an object, then get a random Useless and call server to update the Useless for everyone
	self:CallRemoteEvent("UselessObject", Reliability.Reliable, entity, location, normal)
end


Events.SubscribeRemote("MakeObjectUseless", function(entity, website)
	-- Checks if the WebUI already exists
	local website_webui_value = entity:GetValue("MaterialWebUI")

	-- If so, just reloads the page
	if (website_webui_value and website_webui_value:IsValid()) then
		website_webui_value:LoadURL(website)
		return
	end

	-- Spawns the WebUI
	local website_webui = WebUI("useless-object", website, {
		visibility = WidgetVisibility.Hidden,
		is_transparent = false,
		auto_resize = false,
		width = 500,
		height = 500,
	})

	-- Sets the new WebUI as the Material
	entity:SetMaterialFromWebUI(website_webui)

	-- Stores the WebUI in the entity to be destroyed later
	entity:SetValue("MaterialWebUI", website_webui)

	-- When entity is destroyed, destroy the WebUI as well
	entity:Subscribe("Destroy", function(item)
		local _website_webui_value = item:GetValue("MaterialWebUI")

		if (_website_webui_value and _website_webui_value:IsValid()) then
			_website_webui_value:Destroy()
		end
	end)
end)
