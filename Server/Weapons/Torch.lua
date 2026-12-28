Torch = Melee.Inherit("Torch")

function Torch:Constructor(location, rotation)
	self.Super:Constructor(location or Vector(), rotation or Rotator(), "nanos-world::SM_Torch", {
		spawn_mode = SpawnMode.Manual,
	})
	self:AddAnimationCharacterUse("nanos-world::AM_Mannequin_Torch_Attack")
	self:SetImpactSound(SurfaceType.Flesh, "nanos-world::A_Punch_Cue")
	self:SetImpactSound(SurfaceType.Default, "nanos-world::A_WoodHeavy_Impact_MS")
	self:SetDamageSettings(0.5, 0.25)
	self:SetCooldown(1.5)
	self:SetBaseDamage(25)
	self:FinishSpawn()

	local light = Light(Vector(), Rotator(), {
		color = Color(1, 0.7, 0.4),
		intensity = 1,
		attenuation_radius = 1000,
	})
	light:AttachTo(self, AttachmentRule.SnapToTarget, "", {
		lifespan_when_detached = 0,
	})
	light:SetRelativeLocation(Vector(0, 0, 75))

	local particle = Particle(Vector(), Rotator(), "nanos-world::P_Fire", {
		auto_destroy = false,
	})
	particle:AttachTo(self, AttachmentRule.SnapToTarget, "", {
		lifespan_when_detached = 0,
	})
	particle:SetRelativeLocation(Vector(0, 0, 50))
end