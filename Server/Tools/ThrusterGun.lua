ThrusterGun = ToolGunSingleTarget.Inherit("ThrusterGun")

function ThrusterGun:Constructor(location, rotation)
	-- Calls parent ToolGun constructor
	ToolGunSingleTarget.Constructor(self, location, rotation, Color.WHITE)
end

function ThrusterGun:OnSpawnThruster(player, hit_location, relative_location, relative_rotation, direction, entity, configs)
	-- Make sure that entity is valid
	if (not NanosUtils.IsEntityValid(entity)) then return end

	-- Refuse to attach a thruster to a character
	if (entity:IsA(Character)) then
		return
	end

	if (not Sandbox.ValidateSpawnLimits(player, "Thruster")) then
		return
	end

	local rotation = direction:ToOrientationRotator()
	local thruster = Thruster(hit_location, rotation, configs.particle_asset, configs.sound_asset, configs.force * 1000, configs.active)

	-- Gets the relative location rotated to attach to the exact point the player aimed
	thruster:AttachTo(entity, AttachmentRule.SnapToTarget, "", {
		lifespan_when_detached = 1,
	})
	thruster:SetRelativeLocation(relative_location)
	thruster:SetRelativeRotation(relative_rotation + Rotator(180, 0, 0))

	-- Updates the client's spawn history
	SpawnHistory.AddItemToHistory(player, thruster)

	Particle(hit_location, rotation, "nanos-world::P_DirectionalBurst")
end

ThrusterGun.SubscribeRemote("SpawnThruster", ThrusterGun.OnSpawnThruster)
