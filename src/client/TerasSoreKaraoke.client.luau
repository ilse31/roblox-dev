local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local ContentProvider=game:GetService("ContentProvider")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local UserInputService=game:GetService("UserInputService")
local player=Players.LocalPlayer
local song=require(ReplicatedStorage:WaitForChild("TerasSoreLagu"))
local selection=ReplicatedStorage:WaitForChild("TerasSorePanggung")
local stage=workspace:WaitForChild("Teras Sore"):WaitForChild("Panggung Sakura")
local speaker=stage:WaitForChild("Speaker Tengah")
local control=stage:WaitForChild("Panel Karaoke")
local musicalNotes={}
local catalog={}
local cursor=0
local function voiceSample(name,id,volume)
	local s=Instance.new("Sound")
	s.Name=name s.SoundId=id s.Volume=volume
	s.RollOffMode=Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance=19 s.RollOffMaxDistance=77
	s.Parent=speaker
	return s
end
for i=1,20 do musicalNotes[i]=voiceSample("Nada Karaoke",song.sample,0) end
for _,id in ipairs(song.trackOrder) do
	local track=song.tracks[id]
	if track.asset then catalog[id]=voiceSample(track.title,track.asset,.27) end
end
task.spawn(function() ContentProvider:PreloadAsync(musicalNotes) end)
for _,sound in pairs(catalog) do
	task.spawn(function() ContentProvider:PreloadAsync({sound}) end)
end
local function note(pitch,volume)
	cursor=cursor%#musicalNotes+1
	local sound=musicalNotes[cursor]
	if not sound.IsLoaded then return end
	sound:Stop()
	sound.PlaybackSpeed=2^(pitch/12)
	sound.Volume=volume
	sound:Play()
end
local function scoreAt(beat)
	local part=beat-song.intro
	if part<0 then
		local intro={0,4,7,12}
		note(intro[beat+1],.18)
		if beat==0 then note(-12,.12) end
		return
	end
	local phrase=song.melody[math.floor(part/8)+1]
	if not phrase then
		if part==48 then note(0,.15) note(4,.11) note(7,.10) end
		return
	end
	local chord=song.chords[math.floor(part/4)+1]
	local eighth=part%4
	note(phrase[part%8+1],.27)
	if eighth==0 then
		note(chord[1],.18) note(chord[2],.09) note(chord[3],.08)
	elseif eighth==2 then
		note(chord[4],.11)
	end
end

local palette={
	base=Color3.fromRGB(35,52,48),
	card=Color3.fromRGB(63,83,75),
	gold=Color3.fromRGB(245,183,114),
	light=Color3.fromRGB(252,233,199),
	secondary=Color3.fromRGB(205,213,190),
}
local gui=Instance.new("ScreenGui")
gui.Name="Pilihan Panggung Sakura"
gui.ResetOnSpawn=false gui.DisplayOrder=12 gui.Enabled=false
gui.Parent=player:WaitForChild("PlayerGui")
local panel=Instance.new("Frame")
panel.Name="Panel"
panel.Position=UDim2.fromScale(.5,.48)
panel.AnchorPoint=Vector2.new(.5,.5)
panel.Size=UDim2.new(.88,0,0,296)
panel.BackgroundColor3=palette.base
panel.BorderSizePixel=0 panel.Parent=gui
local max=Instance.new("UISizeConstraint")
max.MaxSize=Vector2.new(410,296) max.Parent=panel
local function rounded(parent,radius)
	local r=Instance.new("UICorner") r.CornerRadius=UDim.new(0,radius) r.Parent=parent
end
rounded(panel,13)
local function text(parent,name,value,x,y,w,h,size,color,bold)
	local t=Instance.new("TextLabel")
	t.Name=name t.Text=value t.Position=UDim2.new(0,x,0,y) t.Size=UDim2.new(1,w,0,h)
	t.TextXAlignment=Enum.TextXAlignment.Left t.TextTruncate=Enum.TextTruncate.AtEnd
	t.BorderSizePixel=0 t.BackgroundTransparency=1
	t.TextColor3=color t.TextSize=size t.Font=bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
	t.Parent=parent return t
end
text(panel,"Judul","PILIH MODE PANGGUNG",15,11,-59,27,17,palette.light,true)
local buttons={}
local function addRow(id,title,description,index)
	local button=Instance.new("TextButton")
	button.Name=id button.Text="" button.Position=UDim2.new(0,14,0,49+(index-1)*59)
	button.Size=UDim2.new(1,-28,0,51) button.BackgroundColor3=palette.card
	button.BorderSizePixel=0 button.Parent=panel rounded(button,8)
	text(button,"Pilihan",title,11,5,-22,22,15,palette.light,true)
	text(button,"Info",description,11,26,-22,18,12,palette.secondary,false)
	button.Activated:Connect(function() selection:FireServer(id) end)
	buttons[id]=button
end
addRow("solo","Vokal Solo","Tanpa lagu · echo dan reverb ringan",1)
for i,id in ipairs(song.trackOrder) do
	local track=song.tracks[id]
	addRow(id,track.title,track.kind=="original" and "Karaoke · iringan piano dan lirik layar" or "Iringan instrumental · Creator Store",i+1)
end
local close=Instance.new("TextButton")
close.Name="Tutup" close.Text="×" close.TextSize=21 close.TextColor3=palette.light
close.Position=UDim2.new(1,-42,0,9) close.Size=UDim2.fromOffset(32,31)
close.BackgroundTransparency=1 close.BorderSizePixel=0 close.Parent=panel
close.Activated:Connect(function() gui.Enabled=false end)
UserInputService.InputBegan:Connect(function(key)
	if key.KeyCode==Enum.KeyCode.Escape and gui.Enabled then gui.Enabled=false end
end)
selection.OnClientEvent:Connect(function(action)
	if action=="close" then gui.Enabled=false
	elseif action=="open" then gui.Enabled=true end
end)

local previousMode,previousStart,lastBeat="",0,-1
local catalogStarted=false
RunService.Heartbeat:Connect(function()
	local mode=stage:GetAttribute("StageMode")
	local start=stage:GetAttribute("KaraokeStarts") or 0
	if mode~=previousMode or start~=previousStart then
		if catalog[previousMode] then catalog[previousMode]:Stop() end
		for _,s in ipairs(musicalNotes) do s:Stop() end
		previousMode,previousStart,lastBeat=mode,start,-1
		catalogStarted=false
		for id,button in pairs(buttons) do
			button.BackgroundColor3=id==mode and Color3.fromRGB(86,91,62) or palette.card
		end
	end
	if gui.Enabled then
		local char=player.Character
		local root=char and char:FindFirstChild("HumanoidRootPart")
		if not root or (root.Position-control.Position).Magnitude>10
			or stage:GetAttribute("PerformerUserId")~=player.UserId then gui.Enabled=false end
	end
	if start<=0 then return end
	local elapsed=workspace:GetServerTimeNow()-start
	if elapsed<0 then return end
	local s=catalog[mode]
	if s then
		if not catalogStarted and s.IsLoaded and elapsed<s.TimeLength then
			s.TimePosition=elapsed
			s:Play()
			catalogStarted=true
		end
		return
	end
	if mode~="senja" then return end
	local beat=math.floor(elapsed/song.secondsPerBeat)
	if beat>=song.beats or beat==lastBeat then return end
	lastBeat=beat
	if elapsed-beat*song.secondsPerBeat<=.28 then scoreAt(beat) end
end)
