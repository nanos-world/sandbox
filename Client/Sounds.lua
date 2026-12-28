-- Cached sounds and sounds spawned on request of the server

-- Hit Taken Feedback Sound Cached
SoundHitTakenFeedback = Sound("nanos-world::A_HitTaken_Feedback", {
	auto_destroy = false,
	auto_play = false,
})

Events.SubscribeRemote("SpawnSound", function(location, sound_asset, is_2D, volume, pitch)
	local options = {
		volume = volume or 1,
		pitch = pitch or 1,
	}

	if (is_2D) then
		Sound(sound_asset, options)
	else
		Sound(location, sound_asset, options)
	end
end)

Events.SubscribeRemote("SpawnSoundAttached", function(object, sound_asset, is_2D, auto_destroy, volume, pitch)
	local options = {
		auto_destroy = auto_destroy ~= false,
		volume = volume or 1,
		pitch = pitch or 1,
	}

	local sound
	if (is_2D) then
		sound = Sound(sound_asset, options)
	else
		sound = Sound(object:GetLocation(), sound_asset, options)
	end
	sound:AttachTo(object, AttachmentRule.SnapToTarget, "", {
		lifespan_when_detached = 0,
	})
end)
