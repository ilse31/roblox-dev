local Pool={}
Pool.halfX=4.72
Pool.halfZ=8.35
Pool.radius=.28
Pool.cueStart=Vector2.new(0,4.65)
Pool.pockets={
	Vector2.new(-4.70,-8.32), Vector2.new(4.70,-8.32),
	Vector2.new(-4.68,0), Vector2.new(4.68,0),
	Vector2.new(-4.70,8.32), Vector2.new(4.70,8.32),
}
local diameter=Pool.radius*2
local dragRate=.76
local stopSpeed=.17
local cushionRestitution=.88
local englishKick=.22 -- seberapa besar putaran samping membelokkan bola saat kena bantalan
local spinTransfer=.55 -- seberapa besar top/back spin mengubah laju bola putih setelah tabrakan

function Pool.shotSpeed(power)
	return 7+math.clamp(power,.15,1)*29
end

Pool.colors={
	[0]=Color3.fromRGB(255,250,240),
	[1]=Color3.fromRGB(255,205,0),
	[2]=Color3.fromRGB(0,85,180),
	[3]=Color3.fromRGB(210,25,25),
	[4]=Color3.fromRGB(80,20,150),
	[5]=Color3.fromRGB(255,125,25),
	[6]=Color3.fromRGB(0,130,45),
	[7]=Color3.fromRGB(135,25,25),
	[8]=Color3.fromRGB(18,18,20),
	[9]=Color3.fromRGB(255,225,60),
	[10]=Color3.fromRGB(65,130,220),
	[11]=Color3.fromRGB(235,70,70),
	[12]=Color3.fromRGB(130,75,195),
	[13]=Color3.fromRGB(255,165,75),
	[14]=Color3.fromRGB(55,175,95),
	[15]=Color3.fromRGB(185,65,65),
}
function Pool.group(n)
	if n==0 then return "cue" end
	if n==8 then return "eight" end
	if n<=7 then return "solid" end
	return "stripe"
end
function Pool.groupLabel(g)
	if g=="solid" then return "SOLID (1-7)" end
	if g=="stripe" then return "STRIPES (9-15)" end
	return ""
end
function Pool.isInGroup(n,g)
	return Pool.group(n)==g
end

function Pool.rack()
	local positions={}
	for row=0,4 do
		for col=0,row do
			positions[#positions+1]=Vector2.new((col-row/2)*.58,-2.85-row*.507)
		end
	end
	local eightIndex=5
	local cornerA,cornerB=11,15
	local numbers={}
	for i=1,15 do numbers[i]=i end
	for i=15,2,-1 do
		local j=math.random(i)
		numbers[i],numbers[j]=numbers[j],numbers[i]
	end
	local eightPos=table.find(numbers,8)
	numbers[eightPos],numbers[eightIndex]=numbers[eightIndex],numbers[eightPos]
	local function findGroup(exclude,grp)
		for i=1,15 do
			if i~=exclude and Pool.group(numbers[i])==grp then return i end
		end
		return 1
	end
	local solidCorner=findGroup(eightIndex,"solid")
	numbers[solidCorner],numbers[cornerA]=numbers[cornerA],numbers[solidCorner]
	local stripeCorner=findGroup(eightIndex,"stripe")
	numbers[stripeCorner],numbers[cornerB]=numbers[cornerB],numbers[stripeCorner]
	local balls={{p=Pool.cueStart,v=Vector2.zero,inPlay=true,number=0}}
	for i=1,15 do
		balls[#balls+1]={p=positions[i],v=Vector2.zero,inPlay=true,number=numbers[i]}
	end
	return balls
end

local function pocketRadius(index)
	return (index==3 or index==4) and .64 or .67
end

function Pool.inPocket(position)
	for j,pocket in ipairs(Pool.pockets) do
		if (position-pocket).Magnitude<pocketRadius(j) then return true end
	end
	return false
end

function Pool.canPlaceCue(position,occupied)
	if math.abs(position.X)>Pool.halfX-Pool.radius or math.abs(position.Y)>Pool.halfZ-Pool.radius then return false end
	if Pool.inPocket(position) then return false end
	for _,ball in ipairs(occupied) do
		if (ball-position).Magnitude<diameter+.02 then return false end
	end
	return true
end

function Pool.spot(occupied)
	for z=4.65,-1.35,-.64 do
		for _,x in ipairs({0,-.72,.72,-1.44,1.44,-2.16,2.16,-2.88,2.88,-3.60,3.60}) do
			local candidate=Vector2.new(x,z)
			if Pool.canPlaceCue(candidate,occupied) then return candidate end
		end
	end
	return Pool.cueStart
end

function Pool.step(balls,dt,shotInfo)
	local drag=math.exp(-dragRate*dt)
	for _,b in ipairs(balls) do
		if b.inPlay and b.v.Magnitude>0 then
			local nextPosition=b.p+b.v*dt
			if Pool.inPocket(nextPosition) then
				b.inPlay=false b.v=Vector2.zero
				table.insert(shotInfo.pocketed,b.number)
			end
			if b.inPlay then
				local x,z=nextPosition.X,nextPosition.Y
				local vx,vz=b.v.X,b.v.Y
				local hitRail=false
				local english=b.spinX or 0
				if math.abs(x)>Pool.halfX then
					local side=math.sign(x)
					x=side*(Pool.halfX-(math.abs(x)-Pool.halfX)*cushionRestitution)
					if english~=0 then vz-=side*english*math.abs(vx)*englishKick end
					vx=-vx*cushionRestitution
					hitRail=true
				end
				if math.abs(z)>Pool.halfZ then
					local side=math.sign(z)
					z=side*(Pool.halfZ-(math.abs(z)-Pool.halfZ)*cushionRestitution)
					if english~=0 then vx+=side*english*math.abs(vz)*englishKick end
					vz=-vz*cushionRestitution
					hitRail=true
				end
				if hitRail and english~=0 then b.spinX=english*.55 end
				if hitRail and shotInfo.firstContact~=nil then shotInfo.railAfterContact=true end
				local position=Vector2.new(x,z)
				local travel=position-b.p
				local distance=travel.Magnitude
				if distance>.00001 then
					local axis=Vector3.new(travel.Y,0,-travel.X)/distance
					b.roll=CFrame.fromAxisAngle(axis,distance/Pool.radius)*(b.roll or CFrame.identity)
				end
				b.p=position
				b.v=Vector2.new(vx,vz)*drag
				if b.v.Magnitude<stopSpeed then b.v=Vector2.zero end
			end
		end
	end
	for i=1,#balls-1 do
		local a=balls[i]
		if a.inPlay then
			for j=i+1,#balls do
				local b=balls[j]
				if b.inPlay then
					local delta=b.p-a.p
					local distance=delta.Magnitude
					if distance<diameter then
						local n=distance>.00001 and delta/distance or Vector2.xAxis
						local correction=n*((diameter-distance)*.5+.0001)
						a.p-=correction b.p+=correction
						local impact=(a.v-b.v):Dot(n)
						if impact>0 then
							local push=n*(impact*.971)
							a.v-=push b.v+=push
							local cueBall=a.number==0 and a or b.number==0 and b or nil
							if cueBall and (cueBall.spinY or 0)~=0 then
								local forward=cueBall==a and n or -n
								cueBall.v+=forward*(impact*cueBall.spinY*spinTransfer)
								cueBall.spinY=0
							end
						end
						if shotInfo.firstContact==nil then
							if a.number==0 and b.number~=0 then shotInfo.firstContact=b.number
							elseif b.number==0 and a.number~=0 then shotInfo.firstContact=a.number end
						end
					end
				end
			end
		end
	end
end

local function rayCircle(origin,dir,point,radius)
	local delta=point-origin
	local ahead=delta:Dot(dir)
	if ahead<=0 then return nil end
	local square=radius^2-(delta:Dot(delta)-ahead^2)
	if square<0 then return nil end
	local first=ahead-math.sqrt(square)
	return math.max(.001,first)
end
local function trace(origin,dir,speed,objects,ignored,maxBounces)
	local path={}
	local impact,objectIndex
	for i=0,maxBounces do
		local limit=math.max(0,(speed-stopSpeed)/dragRate)
		local kind,index,axis="end",nil,nil
		if math.abs(dir.X)>.00001 then
			local d=(math.sign(dir.X)*Pool.halfX-origin.X)/dir.X
			if d>=0 and d<limit then limit,kind,axis=d,"rail","x" end
		end
		if math.abs(dir.Y)>.00001 then
			local d=(math.sign(dir.Y)*Pool.halfZ-origin.Y)/dir.Y
			if d>=0 and d<limit then limit,kind,axis=d,"rail","z" end
		end
		for j,p in ipairs(Pool.pockets) do
			local d=rayCircle(origin,dir,p,pocketRadius(j))
			if d and d<limit then limit,kind,index=d,"pocket",j end
		end
		if objects then
			for j,p in pairs(objects) do
				if j~=ignored then
					local d=rayCircle(origin,dir,p,Pool.radius*2)
					if d and d<limit then limit,kind,index=d,"ball",j end
				end
			end
		end
		speed=math.max(0,speed-limit*dragRate)
		local contact=origin+dir*limit
		table.insert(path,{from=origin,to=contact,kind=kind,pocket=kind=="pocket" and index or nil})
		if kind=="ball" then
			impact,objectIndex=contact,index
			break
		end
		if kind~="rail" then break end
		local reflected=axis=="x" and Vector2.new(-dir.X*cushionRestitution,dir.Y)
			or Vector2.new(dir.X,-dir.Y*cushionRestitution)
		speed=speed*reflected.Magnitude
		if speed<=stopSpeed then break end
		dir=reflected.Unit
		origin=contact+dir*.003
	end
	return path,impact,objectIndex,dir,speed
end
function Pool.predict(cue,dir,power,objects)
	local cuePath,contact,index,incoming,speed=trace(cue,dir,Pool.shotSpeed(power),objects,nil,2)
	local objectPath=nil
	if index then
		local center=objects[index]
		local normal=(center-contact).Unit
		local objectSpeed=speed*math.max(0,incoming:Dot(normal))*.971
		if objectSpeed>stopSpeed then
			objectPath=trace(center,normal,objectSpeed,objects,index,1)
		end
	end
	return cuePath,contact,objectPath
end

return Pool
