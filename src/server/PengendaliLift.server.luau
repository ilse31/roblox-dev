local tower=script.Parent
local cooldown={}
local arrivals=tower:WaitForChild("Titik Kedatangan Lift")
local function connection(panel,destination)
	local prompt=panel:WaitForChild("ProximityPrompt")
	prompt.Triggered:Connect(function(player)
		local character=player.Character
		local root=character and character:FindFirstChild("HumanoidRootPart")
		local humanoid=character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health<=0 or humanoid.Sit then return end
		if (root.Position-panel.Position).Magnitude>prompt.MaxActivationDistance+1 then return end
		local now=os.clock()
		if (cooldown[player] or 0)>now then return end
		cooldown[player]=now+1
		character:PivotTo(destination.CFrame)
		root.AssemblyLinearVelocity=Vector3.zero
		root.AssemblyAngularVelocity=Vector3.zero
	end)
end
local panorama=tower:WaitForChild("Dek Panorama")
local langit=tower:WaitForChild("Dek Langit")
connection(tower:WaitForChild("Lift Plaza"),arrivals:WaitForChild("Panorama Barat"))
connection(panorama:WaitForChild("Lift Turun"),arrivals:WaitForChild("Plaza"))
connection(panorama:WaitForChild("Lift Dek Langit"),arrivals:WaitForChild("Langit"))
connection(langit:WaitForChild("Lift Panorama"),arrivals:WaitForChild("Panorama Timur"))
game:GetService("Players").PlayerRemoving:Connect(function(player) cooldown[player]=nil end)
