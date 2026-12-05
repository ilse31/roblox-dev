local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local song=require(ReplicatedStorage:WaitForChild("TerasSoreLagu"))
local selection=ReplicatedStorage:WaitForChild("TerasSorePanggung")
local stage=script.Parent
local StageVoice=require(stage:WaitForChild("Efek Vokal"))
local microphone=stage["Mikrofon"]["Mikrofon"].ProximityPrompt
local control=stage["Panel Karaoke"].ProximityPrompt
local screens={stage["Layar Lirik"],stage["Layar Lirik Samping"]}
local floor=stage["Lantai Panggung"]
local holder=nil
local track=nil
local started=0
local route=nil
local nextUpdate=0
local nextRoute=0
local lastChoice=0
local lastClaim=0
local lastKey=""

local function characterRoot(player)
	local char=player and player.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	local human=char and char:FindFirstChildOfClass("Humanoid")
	return root and human and human.Health>0 and root or nil
end
local function near(player,prompt,radius)
	local root=characterRoot(player)
	return root and (root.Position-prompt.Parent.Position).Magnitude<=radius
end
local function inside(player)
	local root=characterRoot(player)
	if not root then return false end
	local p=floor.CFrame:PointToObjectSpace(root.Position)
	return math.abs(p.X)<floor.Size.X*.5+2 and math.abs(p.Z)<floor.Size.Z*.5+2 and p.Y>0 and p.Y<11
end
local function display(title,line,note)
	local key=title..line..note
	if key==lastKey then return end
	lastKey=key
	for _,screen in ipairs(screens) do
		local panel=screen:FindFirstChildOfClass("SurfaceGui")
		panel.Judul.Text=title
		panel.Baris.Text=line
		panel.Petunjuk.Text=note
	end
end
local function clearEffect()
	if route then route.detach() route=nil end
	stage:SetAttribute("SoloEffects",false)
end
local function setMode(id)
	started=0
	track=nil
	stage:SetAttribute("KaraokeStarts",0)
	stage:SetAttribute("StageMode",id)
	if id=="solo" or id=="idle" then
		nextRoute=0
		return
	end
	clearEffect()
	track=song.tracks[id]
	started=workspace:GetServerTimeNow()+1.1
	stage:SetAttribute("KaraokeStarts",started)
end
local function changeOwner(player)
	if holder and holder.Parent==Players then selection:FireClient(holder,"close") end
	clearEffect()
	holder=player
	stage:SetAttribute("Performer",player and player.DisplayName or "")
	stage:SetAttribute("PerformerUserId",player and player.UserId or 0)
	microphone.ActionText=player and "Akhiri giliran" or "Ambil mikrofon"
	microphone.ObjectText=player and ("Sedang tampil: "..player.DisplayName) or "Mikrofon panggung"
	control.Enabled=player~=nil
	setMode(player and "solo" or "idle")
end
microphone.Triggered:Connect(function(player)
	if not near(player,microphone,10) or not inside(player) then return end
	local now=workspace:GetServerTimeNow()
	if now<lastClaim+.65 then return end
	if holder==player then
		lastClaim=now
		changeOwner(nil)
	elseif not holder then
		lastClaim=now
		changeOwner(player)
	end
end)
control.Triggered:Connect(function(player)
	if holder~=player or not near(player,control,9) or not inside(player) then return end
	selection:FireClient(player,"open")
end)
selection.OnServerEvent:Connect(function(player,id)
	if holder~=player or not near(player,control,10) or not inside(player) then return end
	if id~="solo" and (typeof(id)~="string" or not song.tracks[id]) then return end
	local now=workspace:GetServerTimeNow()
	if now<lastChoice+.45 then return end
	lastChoice=now
	if stage:GetAttribute("StageMode")~=id then
		setMode(id)
	end
	selection:FireClient(player,"close")
end)
Players.PlayerRemoving:Connect(function(player)
	if holder==player then changeOwner(nil) end
end)
RunService.Heartbeat:Connect(function()
	local now=workspace:GetServerTimeNow()
	if now<nextUpdate then return end
	nextUpdate=now+.12
	if holder and not inside(holder) then changeOwner(nil) end
	if not holder then
		display("PANGGUNG SAKURA","PANGGUNG TERBUKA","AMBIL MIKROFON UNTUK TAMPIL")
		return
	end
	if track then
		local elapsed=now-started
		if elapsed>=track.duration then
			setMode("solo")
		elseif track.kind=="original" then
			local beat=math.floor(elapsed/song.secondsPerBeat)
			if beat<song.intro then
				display(track.title:upper(),"BERSIAP…",holder.DisplayName)
			else
				local index=math.floor((beat-song.intro)/8)+1
				local line=song.lyrics[index]
				if line then
					display(track.title:upper(),line,song.lyrics[index+1] or "BARIS TERAKHIR")
				else
					display(track.title:upper(),"TERIMA KASIH!",holder.DisplayName)
				end
			end
			return
		else
			display("IRINGAN INSTRUMENTAL",track.title:upper(),holder.DisplayName)
			return
		end
	end
	if now>=nextRoute then
		nextRoute=now+.55
		if route and not route.isActive() then clearEffect() end
		if not route then
			route=StageVoice.attach(holder)
			if route then stage:SetAttribute("SoloEffects",true) end
		end
	end
	display("VOKAL SOLO",holder.DisplayName,route and "ECHO RINGAN  •  REVERB RINGAN" or "VOICE CHAT ROBLOX")
end)
