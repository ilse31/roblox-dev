local StageVoice={}
function StageVoice.attach(player)
	local character=player.Character
	local device=player:FindFirstChildOfClass("AudioDeviceInput")
	if not character or not device then return nil end
	local direct=nil
	for _,wire in ipairs(device:GetConnectedWires("Output")) do
		local emitter=wire.TargetInstance
		if wire.SourceInstance==device and emitter and emitter:IsA("AudioEmitter") and emitter:IsDescendantOf(character) then
			direct=wire
			break
		end
	end
	if not direct then return nil end
	local rack=Instance.new("Folder")
	rack.Name="Efek Vokal Panggung"
	rack.Parent=character
	local echo=Instance.new("AudioEcho")
	echo.DelayTime=.145 echo.Feedback=.12 echo.DryLevel=0 echo.WetLevel=-21
	echo.Parent=rack
	local reverb=Instance.new("AudioReverb")
	reverb.DecayTime=.81 reverb.Density=.8 reverb.Diffusion=.75
	reverb.DryLevel=0 reverb.WetLevel=-18 reverb.HighCutFrequency=5700
	reverb.Parent=rack
	local function connect(source,target)
		local w=Instance.new("Wire")
		w.SourceInstance=source w.TargetInstance=target w.Parent=rack
		return w
	end
	local incoming=connect(device,echo)
	local processed=connect(echo,reverb)
	if not incoming.Connected or not processed.Connected then rack:Destroy() return nil end
	-- Reuse the standard route so the same device, attenuation, and user controls remain in effect.
	direct.SourceInstance=reverb
	if not direct.Connected then
		direct.SourceInstance=device
		rack:Destroy()
		return nil
	end
	return {
		isActive=function()
			return device.Parent==player and rack.Parent==player.Character and direct.Parent~=nil
				and direct.SourceInstance==reverb and direct.Connected
		end,
		detach=function()
			if direct.Parent and direct.SourceInstance==reverb then
				direct.SourceInstance=device.Parent and device or nil
			end
			rack:Destroy()
		end,
	}
end
return StageVoice
