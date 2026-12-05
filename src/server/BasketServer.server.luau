local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local remote=game:GetService("ReplicatedStorage"):WaitForChild("BasketTerasSore")
local court=script.Parent
local marker=court:WaitForChild("Titik Tembak")
local prompt=marker:WaitForChild("ProximityPrompt")
local rim=court:WaitForChild("Ring"):WaitForChild("Pusat Ring").Position
local floor=court:WaitForChild("Permukaan lapangan")
local ball=court:WaitForChild("Bola Basket")
local center=floor.Position
local surface=center.Y+floor.Size.Y/2
local ground=surface+ball.Size.Y/2
local home=Vector3.new(center.X,ground,center.Z+10)
local duration,cycle,targetHalf=45,1.62,.115
local acceleration=Vector3.new(0,-76,0)
local participants={}
local deadline=0
local holder=nil
local mode="idle"
local aimStart,protectedUntil,modeUntil=0,0,0
local flight=nil
local loose=home
local looseStart=nil
local nextCheck=0

local function clock() return workspace:GetServerTimeNow() end
local function rootOf(player)
	local character=player and player.Character
	local root=character and character:FindFirstChild("HumanoidRootPart")
	local humanoid=character and character:FindFirstChildOfClass("Humanoid")
	return root and humanoid and humanoid.Health>0 and not humanoid.Sit and root or nil
end
local function onCourt(position,margin)
	return math.abs(position.X-center.X)<=floor.Size.X/2+margin
		and math.abs(position.Z-center.Z)<=floor.Size.Z/2+margin
		and position.Y>=surface-.7 and position.Y<=surface+12
end
local function inShotRange(position)
	local offset=position-rim
	return position.Z>=rim.Z+4 and Vector2.new(offset.X,offset.Z).Magnitude<=34
end
local function clamped(pos)
	return Vector3.new(math.clamp(pos.X,center.X-floor.Size.X/2+2,center.X+floor.Size.X/2-2),
		ground,math.clamp(pos.Z,center.Z-floor.Size.Z/2+3,center.Z+floor.Size.Z/2-2))
end
local function announce(player,message)
	if player and player.Parent==Players then remote:FireClient(player,"notice",message) end
end
local function scoreboard()
	local rows={}
	for player,data in pairs(participants) do
		table.insert(rows,{name=player.DisplayName,score=data.score,id=player.UserId})
	end
	table.sort(rows,function(a,b)
		if a.score==b.score then return a.id<b.id end
		return a.score>b.score
	end)
	local words={}
	for i=1,math.min(3,#rows) do table.insert(words,string.format("%s  %d",rows[i].name,rows[i].score)) end
	local text=#words>0 and table.concat(words,"  •  ") or "DEKATI PENANDA UNTUK BERGABUNG"
	for _,face in ipairs(court["Papan Skor"]:GetChildren()) do
		local label=face:FindFirstChild("Isi")
		if label then label.Text=text end
	end
	return rows
end
local function setMode(nextMode,owner,now)
	mode,holder=nextMode,owner
	local id=owner and owner.UserId or 0
	-- Studio assigns negative user IDs to local test clients. Zero alone means nobody has the ball.
	ball:SetAttribute("Holder",id)
	ball:SetAttribute("HolderName",owner and owner.DisplayName or "")
	if owner then
		aimStart=now+.08
		protectedUntil=now+.77
		ball:SetAttribute("AimStart",aimStart)
	end
	ball:SetAttribute("Mode",nextMode)
end
local function moveBall(pos)
	ball.Position=pos
end
local function resetBall(now,delay)
	flight=nil looseStart=nil loose=home
	modeUntil=now+delay
	moveBall(home)
	setMode(delay==0 and "loose" or "reset",nil,now)
end
local function dropBall(pos,now)
	flight=nil
	loose=clamped(pos)
	local start=Vector3.new(loose.X,math.max(pos.Y,ground),loose.Z)
	looseStart={position=start,time=now}
	modeUntil=now+.27
	setMode("reset",nil,now)
end
local function takeBall(player,now)
	local root=rootOf(player)
	if not root then return end
	looseStart=nil
	local pos=root.Position+root.CFrame.RightVector*1.15+Vector3.new(0,-.55,0)
	moveBall(Vector3.new(pos.X,math.max(ground,pos.Y),pos.Z))
	setMode("held",player,now)
end
local function finish()
	local rows=scoreboard()
	local top=rows[1] and rows[1].score or 0
	local winners={}
	if top>0 then
		for _,row in ipairs(rows) do
			if row.score~=top then break end
			table.insert(winners,row.name)
		end
	end
	local result=top==0 and "Ronde selesai" or (#winners==1 and ("Pemenang: "..winners[1]) or ("Seri • "..table.concat(winners,", ")))
	for player,data in pairs(participants) do
		if data.active and player.Parent==Players then remote:FireClient(player,"finish",data.score,result) end
	end
	table.clear(participants)
	deadline=0
	court:SetAttribute("RoundEnds",0)
	ball:SetAttribute("Holder",0)
	ball:SetAttribute("HolderName","")
	ball:SetAttribute("Mode","idle")
	mode,holder,flight,looseStart="idle",nil,nil,nil
	moveBall(home)
end

prompt.Triggered:Connect(function(player)
	local root=rootOf(player)
	if not root or (root.Position-marker.Position).Magnitude>10.5 then return end
	local now=clock()
	if deadline~=0 and now>=deadline then return end
	local data=participants[player]
	if data and data.active then return end
	if deadline==0 then
		deadline=now+duration
		court:SetAttribute("RoundEnds",deadline)
		resetBall(now,0)
	end
	if not data then
		data={score=0,active=true,requestAt=0}
		participants[player]=data
	end
	data.active=true
	scoreboard()
	remote:FireClient(player,"join",data.score,cycle,targetHalf)
end)

remote.OnServerEvent:Connect(function(player,action)
	if action~="shoot" and action~="steal" then return end
	local data=participants[player]
	if not data or not data.active then return end
	local now=clock()
	if now>=deadline or now<data.requestAt then return end
	data.requestAt=now+.17
	local root=rootOf(player)
	if not root or not onCourt(root.Position,0) then return end
	if action=="steal" then
		if mode~="held" or holder==player then return end
		local previous=holder
		local other=rootOf(previous)
		if not other or (root.Position-other.Position).Magnitude>4.6 then return end
		if now<protectedUntil then return end
		takeBall(player,now)
		announce(previous,"Bolamu direbut")
		announce(player,"Bola berhasil direbut!")
		return
	end
	if mode~="held" or holder~=player or now<aimStart+.08 then return end
	if not inShotRange(root.Position) then
		announce(player,"Dekati ring dari depan")
		return
	end
	local phase=((now-aimStart)%cycle)/cycle
	local aim=1-math.abs(2*phase-1)
	local start=root.Position+Vector3.new(0,2,0)
	local offset=Vector2.new(start.X-rim.X,start.Z-rim.Z).Magnitude
	local travel=math.clamp(.76+offset*.018,.86,1.31)
	local target=rim+Vector3.new((aim-.5)*6.25,0,0)
	local velocity=(target-start-acceleration*(.5*travel^2))/travel
	flight={start=start,time=now,velocity=velocity,travel=travel,shooter=player,data=data}
	moveBall(start)
	setMode("flight",nil,now)
end)

RunService.Heartbeat:Connect(function()
	local now=clock()
	if deadline==0 then return end
	if mode=="flight" then
		local shot=flight
		local t=now-shot.time
		local pos=shot.start+shot.velocity*t+acceleration*(.5*t*t)
		moveBall(pos)
		if not shot.judged and t>=shot.travel then
			shot.judged=true
			local atRim=shot.start+shot.velocity*shot.travel+acceleration*(.5*shot.travel^2)
			local made=(shot.velocity+acceleration*shot.travel).Y<0
				and Vector2.new(atRim.X-rim.X,atRim.Z-rim.Z).Magnitude<=.72
			if made and participants[shot.shooter]==shot.data then
				shot.data.score+=1
				scoreboard()
				if shot.shooter.Parent==Players then remote:FireClient(shot.shooter,"score",shot.data.score) end
			end
			announce(shot.shooter,made and "Masuk!  +1 poin" or "Meleset. Bola bisa dipungut")
			if made then
				shot.made=true
			else
				-- Give a miss a short rebound away from the rim before it becomes loose.
				shot.start=atRim
				shot.velocity=Vector3.new(shot.velocity.X*.63,10,7)
				shot.time=now
			end
		end
		if shot.made and t>=shot.travel+.25 then
			resetBall(now,.58)
		elseif not shot.made and shot.judged and pos.Y<=ground then
			dropBall(pos,now)
		end
	elseif mode=="held" then
		local root=rootOf(holder)
		if not root or not onCourt(root.Position,1) then
			dropBall(ball.Position,now)
		else
			local side=root.CFrame.RightVector*1.15
			local bounce=(.5+.5*math.sin(now*19))*.95
			local point=root.Position+side+Vector3.new(0,-1.7+bounce,0)
			moveBall(Vector3.new(point.X,math.max(ground,point.Y),point.Z))
		end
	elseif mode=="reset" then
		if looseStart then
			local elapsed=now-looseStart.time
			local p=looseStart.position
			moveBall(Vector3.new(p.X,math.max(ground,p.Y-35*elapsed^2),p.Z))
		end
		if now>=modeUntil then
			looseStart=nil
			moveBall(loose)
			setMode("loose",nil,now)
		end
	end
	if now>=deadline and (mode~="flight" or now>deadline+1.7) then
		finish()
		return
	end
	if now<nextCheck then return end
	nextCheck=now+.085
	local nearest=nil
	local distance=2.75
	for player,data in pairs(participants) do
		if data.active then
			local root=rootOf(player)
			if not root or not onCourt(root.Position,6) then
				data.active=false
				if player.Parent==Players then remote:FireClient(player,"leave",data.score) end
			elseif mode=="loose" and now<deadline and onCourt(root.Position,0) then
				local pos=root.Position
				local d=Vector2.new(pos.X-loose.X,pos.Z-loose.Z).Magnitude
				if d<distance or (d==distance and nearest and player.UserId<nearest.UserId) then
					nearest=player distance=d
				end
			end
		end
	end
	if nearest then takeBall(nearest,now) end
end)
Players.PlayerRemoving:Connect(function(player)
	participants[player]=nil
	if holder==player then dropBall(ball.Position,clock()) end
	if deadline~=0 then scoreboard() end
end)
