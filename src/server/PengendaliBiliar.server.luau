local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local remote=game:GetService("ReplicatedStorage"):WaitForChild("TerasSorePool")
local venue=script.Parent
local pool=require(venue:WaitForChild("Fisika Biliar"))
local tables={}
local sessions={}
local shotStep=1/180

local function root(player)
	local c=player and player.Character
	local h=c and c:FindFirstChildOfClass("Humanoid")
	return h and h.Health>0 and c:FindFirstChild("HumanoidRootPart") or nil
end

local function publish(t)
	local names={"PlayerA","PlayerB"}
	for i=1,2 do
		local p=t.players[i]
		t.model:SetAttribute(names[i],p and p.DisplayName or "")
		t.model:SetAttribute("Score"..i,p and t.scores[p] or 0)
		t.model:SetAttribute("Group"..i,p and t.groups[p] or "")
		t.model:SetAttribute("UserId"..i,p and p.UserId or 0)
	end
	t.model:SetAttribute("TurnUserId",t.turn and t.turn.UserId or 0)
	t.model:SetAttribute("Rolling",t.rolling)
	t.model:SetAttribute("Status",t.status)
	t.model:SetAttribute("BallInHand",t.ballInHand)
	t.model:SetAttribute("IsBreak",t.isBreak)
	t.model:SetAttribute("Assigned",t.assigned)
	t.model:SetAttribute("Mode",t.mode or "")
	local label=t.surface
	label.Text=(t.players[1] and (t.players[1].DisplayName.." "..(t.scores[t.players[1]] or 0)) or "MEJA KOSONG")
	if t.players[2] then label.Text..="   •   "..t.players[2].DisplayName.." "..(t.scores[t.players[2]] or 0) end
end

local function show(t)
	for i,state in ipairs(t.balls) do
		local part=t.parts[i]
		local visible=state.inPlay
		part.Transparency=visible and 0 or 1
		if visible then
			part.CFrame=t.felt.CFrame*CFrame.new(state.p.X,t.ballY,state.p.Y)*(state.roll or CFrame.identity)
			part.Color=pool.colors[state.number>8 and 0 or state.number]
		end
		local band=t.bands[i]
		if band then
			local striped=visible and state.number>8
			band.Transparency=striped and 0 or 1
			if striped then band.Color=pool.colors[state.number-8] end
			for _,badge in ipairs(t.badges[i]) do
				badge.Transparency=part.Transparency
				badge.Nomor.Enabled=visible
				badge.Nomor.Angka.Text=tostring(state.number)
			end
		else
			for _,mark in ipairs(t.cueMarks) do
				mark.Transparency=visible and t.rolling and 0 or 1
			end
		end
	end
end

local function countGroup(t,group)
	local count=0
	for _,b in ipairs(t.balls) do
		if b.inPlay and b.number>0 and pool.group(b.number)==group then count+=1 end
	end
	return count
end

local function reset(t)
	t.balls=pool.rack()
	t.sunk=0 t.scratch=false t.shooter=nil
	t.rolling=false t.accum=0 t.age=0 t.resetAt=nil
	t.assigned=false t.ballInHand=false t.ballInHandPlayer=nil t.isBreak=true
	t.firstContact=nil t.railAfterContact=false t.pocketedThisShot={}
	t.turn=t.players[1]
	for _,p in ipairs(t.players) do t.scores[p]=0 t.groups[p]="" end
	if #t.players==0 then t.mode=nil end
	t.status=#t.players==0 and "Dekati meja untuk bermain" or (t.mode=="versus" and #t.players<2) and "Menunggu lawan bergabung" or "Rack baru • break shot!"
	show(t) publish(t)
end

local function remove(player)
	local t=sessions[player]
	if not t then return end
	sessions[player]=nil
	local i=table.find(t.players,player)
	if i then table.remove(t.players,i) end
	t.scores[player]=nil t.groups[player]=nil
	if player.Parent==Players then remote:FireClient(player,"leave") end
	if #t.players==0 then reset(t) return end
	if t.turn==player then t.turn=t.players[1] end
	if t.ballInHandPlayer==player then t.ballInHand=true t.ballInHandPlayer=t.players[1] end
	t.status=t.mode=="versus" and "Menunggu lawan bergabung" or "Meja siap untuk latihan solo"
	publish(t)
end

local function join(t,player,mode)
	local p=root(player)
	if not p or (p.Position-t.prompt.Parent.Position).Magnitude>10 then return end
	if sessions[player]==t then return end
	if #t.players>=2 then remote:FireClient(player,"full") return end
	if #t.players==1 and t.mode~="versus" then remote:FireClient(player,"busy") return end
	if #t.players==0 then
		if mode~="versus" and mode~="practice" then return end
		t.mode=mode
	end
	if sessions[player] then remove(player) end
	sessions[player]=t
	table.insert(t.players,player) t.scores[player]=0 t.groups[player]=""
	t.turn=t.turn or player
	if #t.players==2 then
		reset(t)
		t.status="Dua pemain • bergiliran memukul"
	elseif t.mode=="versus" then
		t.status="Menunggu lawan bergabung"
	elseif not t.rolling and not t.resetAt then
		t.status=player.DisplayName.." memulai break"
	end
	publish(t)
	remote:FireClient(player,"join",t.model.Name)
end

local function assignGroup(t,pocketedNumber)
	if t.assigned then return end
	local group=pool.group(pocketedNumber)
	if group=="solid" or group=="stripe" then
		local shooter=t.shooter
		t.groups[shooter]=group
		for _,p in ipairs(t.players) do
			if p~=shooter then t.groups[p]=group=="solid" and "stripe" or "solid" end
		end
		t.assigned=true
		t.status=shooter.DisplayName.." dapat "..pool.groupLabel(group).."!"
	end
end

local function settle(t,now)
	t.rolling=false
	local shooter=t.shooter
	local pocketed=t.pocketedThisShot
	local scratch=t.scratch

	local eightPocketed=false
	for _,num in ipairs(pocketed) do if num==8 then eightPocketed=true end end

	if eightPocketed then
		local groupLeft=0
		if t.assigned and t.groups[shooter]~="" then groupLeft=countGroup(t,t.groups[shooter]) end
		if scratch or groupLeft>0 then
			if #t.players==2 then
				local winner=t.players[1]==shooter and t.players[2] or t.players[1]
				t.status=winner.DisplayName.." MENANG! • rack baru sebentar lagi"
			else
				t.status="8-ball masuk terlalu awal • rack baru sebentar lagi"
			end
		else
			t.status=shooter.DisplayName.." MENANG! • rack baru sebentar lagi"
		end
		t.resetAt=now+4 t.turn=nil
		show(t) publish(t) return
	end

	local foul=false
	local foulReason=""
	if scratch then
		foul=true foulReason="bola putih masuk lubang"
	elseif t.firstContact==nil then
		foul=true foulReason="tidak ada bola yang tersentuh"
	elseif t.assigned and t.groups[shooter]~="" then
		local contactGroup=pool.group(t.firstContact)
		if contactGroup~=t.groups[shooter] then
			foul=true foulReason="harus kena "..pool.groupLabel(t.groups[shooter]).." dulu"
		end
	end
	if not foul and not t.railAfterContact and #pocketed==0 then
		foul=true foulReason="tidak ada bola kena bantalan"
	end

	if not t.assigned and #pocketed>0 then
		for _,num in ipairs(pocketed) do
			if num>0 and num<8 then assignGroup(t,num) break end
		end
	end

	local shooterScored=false
	for _,num in ipairs(pocketed) do
		if num>0 and num<8 then
			if t.scores[shooter] then t.scores[shooter]+=1 end
			shooterScored=true
		end
	end

	if scratch then
		t.ballInHand=true
		t.ballInHandPlayer=#t.players==2 and (t.players[1]==shooter and t.players[2] or t.players[1]) or shooter
		t.status="Bola putih masuk • ball-in-hand!"
	elseif foul then
		t.ballInHand=true
		t.ballInHandPlayer=#t.players==2 and (t.players[1]==shooter and t.players[2] or t.players[1]) or shooter
		t.status="Foul: "..foulReason.." • ball-in-hand!"
	elseif shooterScored then
		t.status=#pocketed.." bola masuk • lanjutkan giliran!"
	else
		t.status="Tidak ada bola masuk • giliran berpindah"
	end

	if foul or not shooterScored then
		if #t.players>1 then t.turn=t.players[1]==shooter and t.players[2] or t.players[1]
		else t.turn=shooter end
	else
		t.turn=shooter
	end
	t.isBreak=false
	show(t) publish(t)
end

local function finite(v)
	return typeof(v)=="number" and v==v and math.abs(v)<100
end

remote.OnServerEvent:Connect(function(player,action,...)
	if action=="start" then
		local name,mode=...
		if typeof(name)~="string" or typeof(mode)~="string" then return end
		for _,candidate in ipairs(tables) do
			if candidate.model.Name==name then join(candidate,player,mode) end
		end
		return
	end
	local t=sessions[player]
	if not t then return end
	if action=="leave" then remove(player) return end

	if action=="placeCue" then
		if not t.ballInHand or t.ballInHandPlayer~=player or t.rolling then return end
		local x,z=...
		if not finite(x) or not finite(z) then return end
		local pos=Vector2.new(x,z)
		local occupied={}
		for i=2,#t.balls do
			local ball=t.balls[i]
			if ball.inPlay then table.insert(occupied,ball.p) end
		end
		if not pool.canPlaceCue(pos,occupied) then return end
		t.balls[1]={p=pos,v=Vector2.zero,inPlay=true,number=0}
		t.ballInHand=false t.ballInHandPlayer=nil
		t.status="Bola putih ditempatkan • bidik!"
		show(t) publish(t) return
	end

	if action~="shoot" then return end
	if t.rolling or t.resetAt or t.turn~=player or t.ballInHand or (t.mode=="versus" and #t.players<2) then return end
	local x,z,power,spinX,spinY=...
	local p=root(player)
	if not p or (p.Position-t.felt.Position).Magnitude>20 then return end
	if not finite(x) or not finite(z) or not finite(power) then return end
	spinX=finite(spinX) and spinX or 0
	spinY=finite(spinY) and spinY or 0
	local spinLength=math.sqrt(spinX*spinX+spinY*spinY)
	if spinLength>.85 then spinX*=.85/spinLength spinY*=.85/spinLength end
	local dir=Vector2.new(x,z)
	if dir.Magnitude<.1 or dir.Magnitude>1.2 or power<.15 or power>1 then return end
	local cue=t.balls[1]
	if not cue.inPlay then return end
	t.firstContact=nil t.railAfterContact=false t.pocketedThisShot={} t.scratch=false t.sunk=0
	cue.v=dir.Unit*pool.shotSpeed(power)
	cue.spinX=spinX cue.spinY=spinY
	t.age=0 t.accum=0 t.rolling=true t.shooter=player
	t.status="Bola bergulir…" publish(t)
end)

local monitor=0
RunService.Heartbeat:Connect(function(dt)
	local now=workspace:GetServerTimeNow()
	for _,t in ipairs(tables) do
		if t.rolling then
			t.age+=dt
			t.accum=math.min(t.accum+dt,shotStep*10)
			local shotInfo={firstContact=t.firstContact,railAfterContact=t.railAfterContact,pocketed={}}
			while t.accum>=shotStep do
				pool.step(t.balls,shotStep,shotInfo)
				t.accum-=shotStep
			end
			t.firstContact=shotInfo.firstContact
			t.railAfterContact=shotInfo.railAfterContact
			for _,num in ipairs(shotInfo.pocketed) do
				if num==0 then t.scratch=true
				else t.sunk+=1 table.insert(t.pocketedThisShot,num) end
			end
			if #shotInfo.pocketed>0 then publish(t) end
			show(t)
			local still=true
			for _,b in ipairs(t.balls) do if b.inPlay and b.v.Magnitude>.09 then still=false break end end
			if still or t.age>13 then settle(t,now) end
		elseif t.resetAt and now>=t.resetAt then
			reset(t)
		end
	end
	if now>=monitor then
		monitor=now+.4
		for player,t in pairs(sessions) do
			local p=root(player)
			if not p or (p.Position-t.felt.Position).Magnitude>23 then remove(player) end
		end
	end
end)

for i=1,3 do
	local model=venue:WaitForChild("Meja "..i)
	local group=model:WaitForChild("Bola")
	local felt=model:WaitForChild("Kain Meja")
	local t={
		model=model,felt=felt,ballY=felt.Size.Y/2+pool.radius,
		prompt=model:WaitForChild("Titik Gabung"):WaitForChild("ProximityPrompt"),
		surface=model["Papan Meja"].SurfaceGui.Isi,
		players={},scores={},groups={},parts={},bands={},badges={},
		assigned=false,turn=nil,rolling=false,status="Dekati meja untuk bermain",
		shooter=nil,sunk=0,scratch=false,
		firstContact=nil,railAfterContact=false,pocketedThisShot={},
		ballInHand=false,ballInHandPlayer=nil,isBreak=true,
		accum=0,age=0,resetAt=nil,
	}
	t.parts[1]=group:WaitForChild("Bola Putih")
	t.cueMarks={t.parts[1]:WaitForChild("Jejak Kapur 1"),t.parts[1]:WaitForChild("Jejak Kapur 2")}
	for j=1,15 do
		local ball=group:WaitForChild("Bola "..j)
		t.parts[j+1]=ball
		t.bands[j+1]=ball:WaitForChild("Garis Warna")
		t.badges[j+1]={ball:WaitForChild("Cakram Nomor Atas"),ball:WaitForChild("Cakram Nomor Bawah")}
	end
	tables[i]=t reset(t)
	t.prompt.Triggered:Connect(function(player)
		if sessions[player]==t then return end
		local p=root(player)
		if not p or (p.Position-t.prompt.Parent.Position).Magnitude>10 then return end
		if #t.players==0 then remote:FireClient(player,"mode",t.model.Name) else join(t,player) end
	end)
end

Players.PlayerRemoving:Connect(remove)
