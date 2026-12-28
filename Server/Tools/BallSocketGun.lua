BallSocketGun = ToolGunDoubleTarget.Inherit("BallSocketGun")

function BallSocketGun:Constructor(location, rotation)
	-- Calls parent ToolGun constructor
	ToolGunDoubleTarget.Constructor(self, location, rotation, Color.ORANGE)
end

function BallSocketGun:OnBallSocketAttach(player, targeting_first_to, targeting_first_relative_location, targeting_second_to, targeting_second_location)
	-- Refuse attaching rope from/to a character, also refuse attaching to itself
	if (
		(targeting_first_to and targeting_first_to:IsA(Character)) or
		(targeting_second_to and targeting_second_to:IsA(Character)) or
		(targeting_first_to == targeting_second_to)
	) then
		return
	end

	if (not Sandbox.ValidateSpawnLimits(player, "Cable")) then
		return
	end

	local cable = CableUtils.SpawnCableAttached(targeting_first_to, targeting_first_relative_location, targeting_second_to, targeting_second_location, true,
		function(cable, distance)
			-- Configures the Cable Physics Limits to be rigid
			cable:SetLinearLimits({
				x_motion = ConstraintMotion.Locked,
				y_motion = ConstraintMotion.Locked,
				z_motion = ConstraintMotion.Locked,
			})

			-- Sets cable rendering settings (width = 5, sides = 4)
			cable:SetRenderingSettings(5, 4, 1)

			cable:SetCableSettings(distance * 0.75, 1, 1)
		end
	)

	cable:SetMaterialColorParameter("Tint", Color.BLACK)

	-- Updates the client's spawn history
	SpawnHistory.AddItemToHistory(player, cable)
end

BallSocketGun.SubscribeRemote("BallSocketAttach", BallSocketGun.OnBallSocketAttach)