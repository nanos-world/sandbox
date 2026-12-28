Flashlight = Prop.Inherit("Flashlight")

ConfigureSpawnLimits("Flashlight", "Flashlights", Flashlight.GetCount, "max_flashlights")

-- The Spawn Menu calls it with (location, rotation, tab, id, player); is_off spawns it switched off
function Flashlight:Constructor(location, rotation, tab, id, player, is_off)
	self.Super:Constructor(location, rotation, "nanos-world::SM_Flashlight")

	-- Spawns a Point Light, with the color
	self.light = Light(Vector(), Rotator(), {
		color = Color(1, 0.6, 0.4),
		light_type = LightType.Spot,
		intensity = 1,
		attenuation_radius = 3000,
		cone_angle = 25,
		inner_cone_angle_percent = 0.975,
		max_draw_distance = 4000,
		use_inverse_squared_falloff = false,
		spawn_mode = SpawnMode.Manual,
	})
	self.light:SetTextureLightProfile(LightProfile.Shattered_02)

	-- Sets light to sync
	self:SetValue("Light", self.light, true)

	-- Turns on by default
	self:SetLightEnabled(not is_off)

	self.light:FinishSpawn()

	-- Attaches the lamp to the prop, offsetting 35 forwards
	self.light:AttachTo(self, AttachmentRule.SnapToTarget, "", {
		lifespan_when_detached = 0,
	})
	self.light:SetRelativeLocation(Vector(35, 0, 0))
end

function Flashlight:SetLightEnabled(is_on)
	self.is_on = is_on

	if (is_on) then
		-- Sets the prop mesh emissive color to this color
		self:SetMaterialColorParameter("Emissive", self.light:GetColor() * 100)
		self.light:SetVisibility(true)

		Events.BroadcastRemote("SpawnSound", Reliability.Reliable, self:GetLocation(), "nanos-world::A_Switch_Button_03", false, 0.5, 3)

	else
		self:SetMaterialColorParameter("Emissive", Color.BLACK)
		self.light:SetVisibility(false)

		Events.BroadcastRemote("SpawnSound", Reliability.Reliable, self:GetLocation(), "nanos-world::A_Switch_Button_03", false, 0.5, 2)
	end
end

function Flashlight:SetColor(player, color)
	if (self.is_on) then
		self:SetMaterialColorParameter("Emissive", color * 100)
	end

	self.light:SetColor(color)
end

function Flashlight:SetIntensity(player, intensity)
	self.light:SetIntensity(intensity)
end

function Flashlight:ToggleLight()
	self:SetLightEnabled(not self.is_on)
end

function Flashlight:Activate()
	self:SetLightEnabled(true)
end

function Flashlight:Deactivate()
	self:SetLightEnabled(false)
end

function Flashlight:SetActive(player, active)
	if (active) then
		self:Activate()
	else
		self:Deactivate()
	end
end


Flashlight.SubscribeRemote("SetActive", Flashlight.SetActive)
Flashlight.SubscribeRemote("ToggleLight", Flashlight.ToggleLight)
Flashlight.SubscribeRemote("SetColor", Flashlight.SetColor)
Flashlight.SubscribeRemote("SetIntensity", Flashlight.SetIntensity)