TV = Prop.Inherit("TV")

TV.name = "TV"
TV.image = "package://sandbox/Client/Media/Entities/TV.webp"
TV.category = "devices"

-- Context Menu Items when selecting this Entity
TV.selected_context_menu_items = {
	{
		id = "tv_model",
		type = "select",
		label = "model",
		options = TV_MODELS,
		callback = function(value)
			ContextMenu.selected_entity:CallRemoteEvent("SetModel", Reliability.Reliable, value)
		end,
		value = function()
			return ContextMenu.selected_entity:GetMesh()
		end,
	},
	{
		id = "tv_url",
		type = "text",
		label = "video",
		placeholder = "enter a YouTube URL...",
		callback = function(value)
			ContextMenu.selected_entity:CallRemoteEvent("SetWebsite", Reliability.Reliable, value)
		end,
		value = function()
			return ""
		end,
	},
	{
		id = "tv_off",
		type = "button",
		label = "turn off",
		callback = function()
			ContextMenu.selected_entity:CallRemoteEvent("SetWebsite", Reliability.Reliable, "")
		end,
	},
}


-- When TV is spawned, check if it has a URL playing already
function TV:OnSpawn()
	self:SetInteractionToolTipText("set video url")

	local website = self:GetValue("Website")

	if (website) then
		self:SetWebsite(website)
	end
end

-- When TV is destroyed, destroy the WebUI as well
function TV:OnDestroy()
	local webui = self:GetValue("MaterialWebUI")

	if (webui and webui:IsValid()) then
		webui:Destroy()
	end
end

-- A valid "Website" is always followed by "WebsiteStartedAt", which is what loads it, so it never loads twice in a row
function TV:OnValueChange(key, value)
	if (key == "WebsiteStartedAt") then
		self:SetWebsite(self:GetValue("Website"))
	elseif (key == "Website" and (not value or value == "")) then
		self:SetWebsite(value)
	elseif (key == "Model") then
		-- A new mesh comes without the screen's material: puts back what it was showing
		local webui = self:GetValue("MaterialWebUI")
		if (webui and webui:IsValid()) then
			self:SetWebUIMaterial(webui)
		elseif (self:GetValue("Website") == false) then
			self:SetNoSignal()
		end
	end
end

-- Event from server to set a website in a TV
function TV:SetWebsite(url)
	if (url and url ~= "") then
		-- Late joiners land where everyone else is
		local elapsed = math.floor((Client.GetTime() - (self:GetValue("WebsiteStartedAt") or Client.GetTime())) / 1000)
		if (elapsed > 0) then
			url = url .. "&start=" .. elapsed
		end
	end

	-- Checks if the WebUI already exists
	local website_webui_value = self:GetValue("MaterialWebUI")

	-- If so, just reloads the page
	if (website_webui_value and website_webui_value:IsValid()) then
		if (url == "") then
			website_webui_value:Destroy()
			self:ResetMaterial()
			self:Reset()
		elseif (not url) then
			website_webui_value:Destroy()
			self:SetNoSignal()
		else
			website_webui_value:LoadURL(url)
			self:SetWebUIMaterial(website_webui_value)
		end
		return
	end

	if (url == "") then
		self:ResetMaterial()
		self:Reset()
		return
	elseif (not url) then
		self:SetNoSignal()
		return
	end

	-- Spawns the WebUI
	local webui = WebUI("TV", url, {
		visibility = WidgetVisibility.Hidden,
		is_transparent = false,
		auto_resize = false,
		width = 1120,
		height = 630,
	})

	-- Spawns the Sound from the WebUI and attaches to the TV prop
	local soundbox_01 = self:GetValue("SoundBox_01")
	local sound_01 = webui:SpawnSound(self:GetLocation(), false, 1, 100, 3600, AttenuationFunction.NaturalSound)
	sound_01:AttachTo(soundbox_01, AttachmentRule.SnapToTarget, "", {
		lifespan_when_detached = 0,
	})

	local soundbox_02 = self:GetValue("SoundBox_02")
	local sound_02 = webui:SpawnSound(self:GetLocation(), false, 1, 100, 3600, AttenuationFunction.NaturalSound)
	sound_02:AttachTo(soundbox_02, AttachmentRule.SnapToTarget, "", {
		lifespan_when_detached = 0,
	})

	-- Sets the new WebUI as the Material
	self:SetWebUIMaterial(webui)

	-- Stores the WebUI in the entity to be destroyed later
	self:SetValue("MaterialWebUI", webui)
end

function TV:Reset()
	local existing_white_noise_01 = self:GetValue("WhiteNoise_01")
	if (existing_white_noise_01 and existing_white_noise_01:IsValid()) then
		existing_white_noise_01:Destroy()
	end

	local existing_white_noise_02 = self:GetValue("WhiteNoise_02")
	if (existing_white_noise_02 and existing_white_noise_02:IsValid()) then
		existing_white_noise_02:Destroy()
	end
end

-- Sets the webui URL
function TV:SetWebUIMaterial(webui)
	self:SetMaterialFromWebUI(webui, 1)
	self:SetMaterialColorParameter("Emissive", Color(0.3))
	self:SetMaterialScalarParameter("Roughness", 0.1)

	self:Reset()
end

-- Sets a no-signal effect on the TV
function TV:SetNoSignal()
	self:SetMaterial("nanos-world::M_Noise", 1)
	self:SetMaterialColorParameter("Emissive", Color(0.3))
	self:SetMaterialScalarParameter("Roughness", 0.1)

	local existing_white_noise_01 = self:GetValue("WhiteNoise_01")
	if (not existing_white_noise_01 or not existing_white_noise_01:IsValid()) then
		local soundbox_01 = self:GetValue("SoundBox_01")
		if (soundbox_01 and soundbox_01:IsValid()) then
			local white_noise_01 = Sound(Vector(), "nanos-world::A_WhiteNoise", {
				auto_destroy = false,
				volume = 0.05,
				pitch = 1.5,
				attenuation_function = AttenuationFunction.NaturalSound,
			})
			white_noise_01:AttachTo(soundbox_01, AttachmentRule.SnapToTarget, "", {
				lifespan_when_detached = 0,
			})
			self:SetValue("WhiteNoise_01", white_noise_01)
		end
	end

	local existing_white_noise_02 = self:GetValue("WhiteNoise_02")
	if (not existing_white_noise_02 or not existing_white_noise_02:IsValid()) then
		local soundbox_02 = self:GetValue("SoundBox_02")
		if (soundbox_02 and soundbox_02:IsValid()) then
			local white_noise_02 = Sound(Vector(), "nanos-world::A_WhiteNoise", {
				auto_destroy = false,
				volume = 0.05,
				pitch = 1.5,
				attenuation_function = AttenuationFunction.NaturalSound,
			})
			white_noise_02:AttachTo(soundbox_02, AttachmentRule.SnapToTarget, "", {
				lifespan_when_detached = 0,
			})
			self:SetValue("WhiteNoise_02", white_noise_02)
		end
	end
end

TV.Subscribe("Spawn", TV.OnSpawn)
TV.Subscribe("Destroy", TV.OnDestroy)
TV.Subscribe("ValueChange", TV.OnValueChange)


CURRENTLY_INTERACTING_TV = nil

-- Subscribes from WebUI, to know when the PopUp has been submitted
Sandbox.HUD:Subscribe("OnTVSetWebsite", function(submitted, text)
	Input.SetMouseEnabled(false)
	Input.SetInputEnabled(true)

	if (not submitted) then
		CURRENTLY_INTERACTING_TV = nil
		return
	end

	if (not CURRENTLY_INTERACTING_TV or not CURRENTLY_INTERACTING_TV:IsValid()) then
		Console.Error("Failed to find currently interacting TV!")
		return
	end

	-- Calls remote to sync the Website with everyone logged
	CURRENTLY_INTERACTING_TV:CallRemoteEvent("SetWebsite", Reliability.Reliable, text)
end)

-- Called by Server when Player interacts with a TV
Events.SubscribeRemote("InteractTV", function(tv_prop)
	CURRENTLY_INTERACTING_TV = tv_prop

	-- Disables Input
	Input.SetMouseEnabled(true)
	Input.SetInputEnabled(false)

	-- Opens PopUp to enter the TV URL
	Sandbox.HUD:CallEvent("ShowPopUpPrompt", "enter a YouTube URL", "OnTVSetWebsite")
end)