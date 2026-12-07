local Players=game:GetService("Players")
local UserInputService=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local StarterGui=game:GetService("StarterGui")
local GuiService=game:GetService("GuiService")
local ProximityPromptService=game:GetService("ProximityPromptService")
local player=Players.LocalPlayer
local remote=game:GetService("ReplicatedStorage"):WaitForChild("TerasSorePool")
local venue=workspace:WaitForChild("Teras Sore"):WaitForChild("Teras Biliar")
local pool=require(venue:WaitForChild("Fisika Biliar"))
local tataLetak=require(script.Parent:WaitForChild("TataLetakBiliar") :: ModuleScript) :: any
local function screenLayout()
	local viewport=workspace.CurrentCamera.ViewportSize
	return tataLetak.compute(viewport.X,viewport.Y)
end
local gui=Instance.new("ScreenGui")
gui.Name="Teras Biliar" gui.Enabled=false gui.ResetOnSpawn=false gui.DisplayOrder=8
gui.Parent=player:WaitForChild("PlayerGui")
local cream=Color3.fromRGB(251,228,186)
local gold=Color3.fromRGB(239,171,99)
local dark=Color3.fromRGB(32,51,46)
local dull=Color3.fromRGB(99,121,105)
local blue=Color3.fromRGB(60,120,200)
local function round(parent,n)
	local o=Instance.new("UICorner") o.CornerRadius=UDim.new(0,n) o.Parent=parent
end
local panel=Instance.new("Frame")
panel.Name="Kontrol" panel.AnchorPoint=Vector2.new(.5,1) panel.Position=UDim2.new(.5,0,1,-12)
panel.Size=UDim2.new(.90,0,0,114) panel.BackgroundColor3=dark panel.BorderSizePixel=0
panel.Parent=gui round(panel,11)
local max=Instance.new("UISizeConstraint") max.MaxSize=Vector2.new(462,114) max.Parent=panel
local function label(name,y,h,size,bold,col)
	local l=Instance.new("TextLabel") l.Name=name l.BackgroundTransparency=1
	l.Position=UDim2.new(0,11,0,y) l.Size=UDim2.new(1,-22,0,h)
	l.TextSize=size l.TextColor3=col l.TextTruncate=Enum.TextTruncate.AtEnd
	l.Font=bold and Enum.Font.GothamBold or Enum.Font.GothamMedium l.Parent=panel
	return l
end
local score=label("Skor",4,20,15,true,cream)
local groupInfo=label("Grup",24,16,11,false,gold)
local status=label("Status",42,18,11,false,cream)
local sliderGutter=72
local function slider(name,title,side)
	local card=Instance.new("Frame")
	card.Name=name
	card.AnchorPoint=Vector2.new(side,.5)
	card.Position=UDim2.new(side,side==0 and 12 or -12,.47,0)
	card.Size=UDim2.new(0,50,.42,0)
	card.BackgroundColor3=dark
	card.BorderSizePixel=0
	card.Parent=gui
	round(card,8)
	local limits=Instance.new("UISizeConstraint")
	limits.MinSize=Vector2.new(50,118)
	limits.MaxSize=Vector2.new(50,320)
	limits.Parent=card

	local function caption(text,y)
		local label=Instance.new("TextLabel")
		label.BackgroundTransparency=1
		label.Size=UDim2.new(1,0,0,22)
		label.Position=y
		label.Font=Enum.Font.GothamBold
		label.TextSize=11
		label.TextColor3=cream
		label.Text=text
		label.Parent=card
		return label
	end
	caption(title,UDim2.fromOffset(0,2))
	local readout=caption("GESER",UDim2.new(0,0,1,-24))

	local track=Instance.new("TextButton")
	track.Name="Rel"
	track.Text=""
	track.AutoButtonColor=false
	track.BackgroundTransparency=1
	track.Active=true
	track.Position=UDim2.fromOffset(3,24)
	track.Size=UDim2.new(1,-6,1,-48)
	track.Parent=card

	local groove=Instance.new("Frame")
	groove.AnchorPoint=Vector2.new(.5,0)
	groove.Position=UDim2.fromScale(.5,0)
	groove.Size=UDim2.new(0,8,1,0)
	groove.BackgroundColor3=dull
	groove.BorderSizePixel=0
	groove.Parent=track
	round(groove,4)
	for i=1,15 do
		local tick=Instance.new("Frame")
		tick.AnchorPoint=Vector2.new(.5,.5) tick.Position=UDim2.new(.5,0,i/16,0) tick.Size=UDim2.fromOffset(i%5==0 and 22 or 14,2)
		tick.BackgroundColor3=cream tick.BackgroundTransparency=.45 tick.BorderSizePixel=0 tick.Parent=track
	end

	local fill=Instance.new("Frame")
	fill.AnchorPoint=Vector2.new(0,1)
	fill.Position=UDim2.fromScale(0,1)
	fill.Size=UDim2.fromScale(1,0)
	fill.BackgroundColor3=gold
	fill.BorderSizePixel=0
	fill.Parent=groove
	round(fill,4)

	local handle=Instance.new("Frame")
	handle.Name="Pegangan"
	handle.AnchorPoint=Vector2.new(.5,.5)
	handle.Position=UDim2.fromScale(.5,.5)
	handle.Size=UDim2.fromOffset(28,12)
	handle.BackgroundColor3=cream
	handle.BorderSizePixel=0
	handle.Parent=track
	round(handle,4)
	return track,handle,fill,readout
end
local aimControl,aimHandle=slider("GeserSudut","HALUS",0)
local powerControl,powerHandle,powerFill,meterText=slider("GeserDaya","DAYA",1)

local function button(name,value,pos,width,color)
	local b=Instance.new("TextButton")
	b.Name=name b.Text=value b.Position=UDim2.new(pos,0,0,68) b.Size=UDim2.new(width,0,0,35)
	b.TextSize=13 b.Font=Enum.Font.GothamBold b.TextColor3=dark
	b.BackgroundColor3=color b.BorderSizePixel=0 b.Parent=panel round(b,7)
	return b
end
local shoot=button("Pukul","PUKUL",.027,.36,gold)
local zoomOut=button("Perkecil","−",.41,.17,cream)
local zoomIn=button("Perbesar","+",.60,.17,cream)
local exit=button("Keluar","KELUAR",.80,.17,cream)
-- Tombol pancing menutupi tombol Musik, jadi disembunyikan selama bermain biliar
local function setFishingVisible(visible:boolean)
	local fishing=player.PlayerGui:FindFirstChild("PanelMancing")
	if fishing and fishing:IsA("ScreenGui") then fishing.Enabled=visible end
end
-- Layar pendek: slider lebih besar. Kanan mulai di bawah tombol Musik, kiri berhenti di atas Efek
local function applySliderLayout(control:GuiObject,side:number,layout:any)
	local card=control.Parent :: Frame
	local limits=card:FindFirstChildOfClass("UISizeConstraint") :: UISizeConstraint
	local width,compact=layout.sliderWidth,layout.compact
	limits.MinSize=Vector2.new(width,118) limits.MaxSize=Vector2.new(width,320)
	card.AnchorPoint=Vector2.new(side,compact and 0 or .5)
	card.Position=UDim2.new(side,side==0 and 12 or -12,compact and 0 or .47,compact and (side==0 and 4 or 56) or 0)
	card.Size=compact and UDim2.new(0,width,1,-112) or UDim2.new(0,width,.42,0)
	local handle=control:FindFirstChild("Pegangan") :: Frame
	handle.Size=UDim2.fromOffset(compact and 46 or 28,compact and 22 or 12)
end
-- Layar pendek: panel hanya berisi satu baris status dan tombol
local function applyPanelLayout()
	local layout=screenLayout()
	panel.Size=UDim2.new(.90,0,0,layout.panelHeight)
	panel.Position=UDim2.new(.5,0,1,-layout.panelMargin)
	max.MaxSize=Vector2.new(layout.panelMaxWidth,layout.panelHeight)
	applySliderLayout(aimControl,0,layout)
	applySliderLayout(powerControl,1,layout)
	sliderGutter=layout.sliderWidth+22
	setFishingVisible(false)
	score.Visible=not layout.compact groupInfo.Visible=not layout.compact
	status.Position=UDim2.new(0,11,0,layout.compact and 2 or 42)
	for _,b in ipairs({shoot,zoomOut,zoomIn,exit}) do
		b.Position=UDim2.new(b.Position.X.Scale,0,0,layout.compact and 21 or 68)
	end
end
local tableModel=nil
local savedType,savedCFrame,savedFocus,savedFOV
local cameraZoom=1
local zoomTouches={}
local pinchDistance,pinchZoom,aimBeforeTouch
local currentAim=Vector3.new(0,0,-1)
local power=.57
local minimumPower=.15
local chargeDuration=1.15
local chargeStarted=nil
local lastShot=0
local placing=false
local placementOrigin,placementCandidate,placementBalls,placementOffset
local placementCue,previousCueTransparency
local aimInput=nil
local sliderInput,dragControl,dragStartY,lastDragY
local aimLocked=false
local savedPromptsEnabled
local lastAimWasTouch=not UserInputService.MouseEnabled
-- Efek: pilih titik pukul pada bola putih (atas = follow, bawah = draw, samping = english)
local spinX,spinY=0,0
local spinInput
local efekHolder=Instance.new("Frame")
efekHolder.Name="Efek" efekHolder.BackgroundTransparency=1 efekHolder.AnchorPoint=Vector2.new(0,1)
efekHolder.Position=UDim2.new(0,12,1,-12) efekHolder.Size=UDim2.fromOffset(66,88) efekHolder.Parent=gui
local efekBall=Instance.new("TextButton")
efekBall.Name="Bola" efekBall.Text="" efekBall.AutoButtonColor=false efekBall.Size=UDim2.fromOffset(62,62)
efekBall.Position=UDim2.fromOffset(2,0) efekBall.BackgroundColor3=Color3.fromRGB(246,240,228) efekBall.BorderSizePixel=0
efekBall.Parent=efekHolder round(efekBall,31)
local efekShade=Instance.new("UIGradient")
efekShade.Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromRGB(190,185,175)) efekShade.Rotation=60 efekShade.Parent=efekBall
local efekStroke=Instance.new("UIStroke") efekStroke.Color=Color3.fromRGB(90,80,70) efekStroke.Thickness=2 efekStroke.Parent=efekBall
local efekDot=Instance.new("Frame")
efekDot.AnchorPoint=Vector2.new(.5,.5) efekDot.Position=UDim2.fromScale(.5,.5) efekDot.Size=UDim2.fromOffset(14,14)
efekDot.BackgroundColor3=Color3.fromRGB(214,40,40) efekDot.BorderSizePixel=0 efekDot.Parent=efekBall round(efekDot,7)
local efekLabel=Instance.new("TextLabel")
efekLabel.BackgroundTransparency=1 efekLabel.Position=UDim2.fromOffset(0,66) efekLabel.Size=UDim2.new(1,0,0,20)
efekLabel.Font=Enum.Font.GothamBold efekLabel.TextSize=14 efekLabel.TextColor3=Color3.new(1,1,1)
efekLabel.TextStrokeTransparency=.4 efekLabel.Text="Efek" efekLabel.Parent=efekHolder
local function setSpin(position)
	local radius=efekBall.AbsoluteSize.X/2
	local offset=(position-(efekBall.AbsolutePosition+efekBall.AbsoluteSize/2))/radius
	if offset.Magnitude>.85 then offset=offset.Unit*.85 end
	if offset.Magnitude<.12 then offset=Vector2.zero end
	spinX,spinY=offset.X,-offset.Y
	efekDot.Position=UDim2.fromScale(.5+offset.X/2,.5+offset.Y/2)
end
local function resetSpin()
	spinX,spinY=0,0
	efekDot.Position=UDim2.fromScale(.5,.5)
end
efekBall.InputBegan:Connect(function(input)
	local kind=input.UserInputType
	if spinInput or (kind~=Enum.UserInputType.Touch and kind~=Enum.UserInputType.MouseButton1) then return end
	spinInput=input aimLocked=true
	setSpin(Vector2.new(input.Position.X,input.Position.Y))
end)
UserInputService.InputChanged:Connect(function(input)
	if not spinInput then return end
	if input==spinInput or (spinInput.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseMovement) then
		setSpin(Vector2.new(input.Position.X,input.Position.Y))
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input==spinInput or (spinInput and input.UserInputType==Enum.UserInputType.MouseButton1) then spinInput=nil aimLocked=false end
end)
RunService.RenderStepped:Connect(function()
	if not gui.Enabled then return end
	local portrait=workspace.CurrentCamera.ViewportSize.X<560
	efekHolder.Position=UDim2.new(0,12,1,portrait and -(panel.Size.Y.Offset+26) or -12)
end)
local function marker(name)
	local part=Instance.new("Part")
	part.Name=name
	part.Anchored=true
	part.CanCollide=false
	part.CanTouch=false
	part.CanQuery=false
	part.CastShadow=false
	part.Material=Enum.Material.Neon
	part.Transparency=1
	part.Parent=workspace
	return part
end
local function cueSection(name,color)
	local part=marker(name)
	part.Shape=Enum.PartType.Cylinder
	part.Material=Enum.Material.SmoothPlastic
	part.Color=color
	return part
end
local cueGrip=cueSection("Gagang Stik Biliar",Color3.fromRGB(82,46,29))
local cueShaft=cueSection("Batang Stik Biliar",Color3.fromRGB(221,174,113))
local cueTip=cueSection("Ujung Stik Biliar",Color3.fromRGB(110,185,170))

local function drawCueSection(part,start,length,diameter)
	part.Size=Vector3.new(length,diameter,diameter)
	local center=start-currentAim*length/2
	part.CFrame=CFrame.fromMatrix(center,currentAim,Vector3.yAxis)
	part.Transparency=0
end

local guides={
	marker("Bidik Utama Biliar"),
	marker("Pantulan Biliar 1"),
	marker("Pantulan Biliar 2"),
	marker("Arah Bola Sasaran"),
	marker("Pantulan Bola Sasaran"),
}
local arrows={}
for i=1,#guides do
	arrows[i]={marker("Panah Biliar "..i.." Kiri"),marker("Panah Biliar "..i.." Kanan")}
end
local cueHighlight=Instance.new("Highlight")
cueHighlight.Name="Pegangan Bidik Bola Putih"
cueHighlight.FillTransparency=1
cueHighlight.OutlineColor=Color3.fromRGB(255,231,146)
cueHighlight.DepthMode=Enum.HighlightDepthMode.Occluded
cueHighlight.Enabled=false
cueHighlight.Parent=workspace

local impactMarker=marker("Titik Tabrakan Biliar")
impactMarker.Shape=Enum.PartType.Ball
impactMarker.Size=Vector3.one*(pool.radius*2)
impactMarker.Color=cream
local reboundColor=Color3.fromRGB(94,225,255)
local targetColor=Color3.fromRGB(255,145,115)

local function hideGuides()
	for i,part in ipairs(guides) do
		part.Transparency=1
		arrows[i][1].Transparency=1
		arrows[i][2].Transparency=1
	end
	impactMarker.Transparency=1
	cueHighlight.Enabled=false
	cueGrip.Transparency=1
	cueShaft.Transparency=1
	cueTip.Transparency=1
end

local function drawLine(part,start,finish,width,color,transparency)
	part.Size=Vector3.new(width,.045,(finish-start).Magnitude)
	part.CFrame=CFrame.lookAt((start+finish)/2,finish)
	part.Color=color
	part.Transparency=transparency
end

local function drawPath(path,startIndex,felt,y,firstColor,nextColor)
	for i,segment in ipairs(path) do
		local delta=segment.to-segment.from
		if delta.Magnitude>.04 then
			local slot=startIndex+i-1
			local a=segment.from+(i==1 and delta.Unit*math.min(pool.radius,delta.Magnitude*.5) or Vector2.zero)
			local b=segment.to
			local start=felt.CFrame:PointToWorldSpace(Vector3.new(a.X,y,a.Y))
			local finish=felt.CFrame:PointToWorldSpace(Vector3.new(b.X,y,b.Y))
			local color=i==1 and firstColor or nextColor
			drawLine(guides[slot],start,finish,.075,color,.08)
			if (finish-start).Magnitude>.75 then
				local forward=(finish-start).Unit
				local side=felt.CFrame.UpVector:Cross(forward)*.17
				local tip=start:Lerp(finish,.62)
				local base=tip-forward*.28
				drawLine(arrows[slot][1],base+side,tip,.065,color,.08)
				drawLine(arrows[slot][2],base-side,tip,.065,color,.08)
			end
		end
	end
end
local ghost=Instance.new("Part")
ghost.Name="Ghost Bola Putih" ghost.Shape=Enum.PartType.Ball ghost.Size=Vector3.new(.56,.56,.56)
ghost.Anchored=true ghost.CanCollide=false ghost.CanTouch=false ghost.CanQuery=false
ghost.Transparency=1 ghost.Color=pool.colors[0] ghost.Material=Enum.Material.SmoothPlastic ghost.Parent=workspace
local function adjustPower(n) power=math.clamp(n,minimumPower,1) end
local function chargeProgress(elapsed)
	return math.clamp(elapsed/chargeDuration,0,1)
end
local function setZoom(value)
	cameraZoom=math.clamp(value,1,2)
end
local function stepZoom(steps)
	if tableModel and not zoomTouches[2] and not placementOffset and not sliderInput then
		setZoom(cameraZoom*1.15^steps)
	end
end
zoomOut.Activated:Connect(function() stepZoom(-1) end)
zoomIn.Activated:Connect(function() stepZoom(1) end)

local function setCamera(t)
	local cam=workspace.CurrentCamera
	local felt=t["Kain Meja"]
	local viewport=cam.ViewportSize
	local topInset=GuiService:GetGuiInset().Y
	local bottom=panel.Size.Y.Offset-panel.Position.Y.Offset+12
	local availableY=math.max(1,viewport.Y-topInset-bottom)
	local width,depth=11.8,19.7
	local up=-felt.CFrame.ZVector
	if UserInputService.TouchEnabled and viewport.X>viewport.Y then
		width,depth=depth,width
		up=felt.CFrame.XVector
	end
	local halfView=math.max(depth*viewport.Y/availableY,width*viewport.Y/math.max(1,viewport.X-2*sliderGutter))/(2*cameraZoom)
	local height=halfView/math.tan(math.rad(26))
	local shift=(bottom-topInset)*halfView/math.max(1,viewport.Y)
	local focus=felt.Position+felt.CFrame.UpVector*pool.radius-up*shift
	cam.CameraType=Enum.CameraType.Scriptable cam.FieldOfView=52
	cam.CFrame=CFrame.lookAt(focus+Vector3.new(0,height,0),focus,up)
	cam.Focus=CFrame.new(focus)
end
local function canShoot()
	return tableModel and not tableModel:GetAttribute("Rolling") and tableModel:GetAttribute("TurnUserId")==player.UserId and not tableModel:GetAttribute("BallInHand") and not (tableModel:GetAttribute("Mode")=="versus" and (tableModel:GetAttribute("PlayerB") or "")=="")
end
local function fineAim(degrees)
	if not canShoot() or chargeStarted then return end
	aimLocked=true
	currentAim=CFrame.Angles(0,math.rad(degrees),0):VectorToWorldSpace(currentAim)
end

local function releaseSlider()
	sliderInput=nil
	dragControl=nil
	aimHandle.Position=UDim2.fromScale(.5,.5)
end

local function moveSlider(y)
	if not dragControl then return end
	local height=math.max(1,dragControl.AbsoluteSize.Y)
	if dragControl==aimControl then
		fineAim((lastDragY-y)*28/height)
		aimHandle.Position=UDim2.fromScale(.5,math.clamp(.5+(y-dragStartY)/height,.03,.97))
	else
		local top=dragControl.AbsolutePosition.Y
		local fraction=math.clamp(1-(y-top)/height,0,1)
		adjustPower(minimumPower+(1-minimumPower)*fraction)
	end
	lastDragY=y
end

local function ballPoints()
	local felt=tableModel["Kain Meja"]
	local points={}
	for _,part in ipairs(tableModel.Bola:GetChildren()) do
		if part.Name~="Bola Putih" and part:IsA("BasePart") and part.Transparency<.9 then
			local p=felt.CFrame:PointToObjectSpace(part.Position)
			table.insert(points,Vector2.new(p.X,p.Z))
		end
	end
	return points
end

local function showPlacement(position)
	local felt=tableModel["Kain Meja"]
	ghost.Position=felt.CFrame:PointToWorldSpace(Vector3.new(position.X,felt.Size.Y/2+pool.radius,position.Y))
	ghost.Color=pool.canPlaceCue(position,placementBalls) and pool.colors[0] or Color3.fromRGB(226,95,83)
	ghost.Transparency=0
end

local function beginPlacement()
	placing=true
	aimInput=nil
	placementCue=tableModel.Bola["Bola Putih"]
	previousCueTransparency=placementCue.LocalTransparencyModifier
	placementCue.LocalTransparencyModifier=1
	placementBalls=ballPoints()
	local point=tableModel["Kain Meja"].CFrame:PointToObjectSpace(placementCue.Position)
	local current=Vector2.new(point.X,point.Z)
	placementOrigin=placementCue.Transparency<.9 and pool.canPlaceCue(current,placementBalls) and current or pool.spot(placementBalls)
	placementCandidate=placementOrigin
	showPlacement(placementOrigin)
end

local function endPlacement()
	if not placing then return end
	placementCue.LocalTransparencyModifier=previousCueTransparency
	placementCue=nil
	placementOffset=nil
	aimInput=nil
	placing=false
	ghost.Transparency=1
end

local function close(send)
	if not tableModel then return end
	endPlacement()
	tableModel=nil gui.Enabled=false
	aimInput=nil aimLocked=false chargeStarted=nil
	table.clear(zoomTouches)
	releaseSlider()
	ProximityPromptService.Enabled=savedPromptsEnabled
	setFishingVisible(true)
	hideGuides()
	local camera=workspace.CurrentCamera
	camera.CameraType=savedType or Enum.CameraType.Custom
	if savedFOV then camera.FieldOfView=savedFOV end
	if savedType==Enum.CameraType.Scriptable and savedCFrame then camera.CFrame=savedCFrame camera.Focus=savedFocus end
	if send then remote:FireServer("leave") end
end
local function attempt(shotPower)
	if zoomTouches[2] or not canShoot() or os.clock()<lastShot+.25 then return end
	local direction=tableModel["Kain Meja"].CFrame:VectorToObjectSpace(currentAim)
	lastShot=os.clock()
	remote:FireServer("shoot",direction.X,direction.Z,shotPower or power,spinX,spinY)
	resetSpin()
end
shoot.Activated:Connect(function()
	if not chargeStarted and not sliderInput then attempt() end
end)
exit.Activated:Connect(function() close(true) end)
for _,control in ipairs({aimControl,powerControl}) do
	control.InputBegan:Connect(function(input)
		local kind=input.UserInputType
		if zoomTouches[2] or sliderInput or not canShoot() or chargeStarted then return end
		if kind~=Enum.UserInputType.Touch and kind~=Enum.UserInputType.MouseButton1 then return end
		aimInput=nil
		aimLocked=true
		lastAimWasTouch=kind==Enum.UserInputType.Touch
		sliderInput=input
		dragControl=control
		dragStartY=input.Position.Y
		lastDragY=dragStartY
		moveSlider(dragStartY)
	end)
end
local function pointOnTable(position,y)
	local ray=workspace.CurrentCamera:ScreenPointToRay(position.X,position.Y)
	if math.abs(ray.Direction.Y)<.001 then return nil end
	local distance=(y-ray.Origin.Y)/ray.Direction.Y
	return distance>0 and ray.Origin+ray.Direction*distance or nil
end

local function placementPoint(position)
	local hit=pointOnTable(position,ghost.Position.Y)
	if not hit then return nil end
	local point=tableModel["Kain Meja"].CFrame:PointToObjectSpace(hit)
	return Vector2.new(point.X,point.Z)
end

local function dragCue(position)
	local point=placementPoint(position)
	if not point then return end
	point+=placementOffset
	local x=pool.halfX-pool.radius-.001
	local z=pool.halfZ-pool.radius-.001
	placementCandidate=Vector2.new(math.clamp(point.X,-x,x),math.clamp(point.Y,-z,z))
	showPlacement(placementCandidate)
end

local function finishPlacementDrag(position)
	if not placementOffset then return end
	if position then dragCue(position) end
	placementOffset=nil
	local moved=(placementCandidate-placementOrigin).Magnitude>.07
	if position and moved and pool.canPlaceCue(placementCandidate,placementBalls) then
		placementOrigin=placementCandidate
		remote:FireServer("placeCue",placementCandidate.X,placementCandidate.Y)
	else
		placementCandidate=placementOrigin
		showPlacement(placementOrigin)
	end
end

local function aimAt(position,dragging)
	if not canShoot() or chargeStarted or sliderInput then return false end
	local cue=tableModel.Bola["Bola Putih"]
	if cue.Transparency>.9 then return false end
	local hit=pointOnTable(position,cue.Position.Y)
	if not hit then return false end
	local felt=tableModel["Kain Meja"]
	local point=felt.CFrame:PointToObjectSpace(hit)
	if not dragging and (math.abs(point.X)>pool.halfX+.45 or math.abs(point.Z)>pool.halfZ+.45) then return false end
	local delta=hit-cue.Position
	local direction=Vector3.new(delta.X,0,delta.Z)
	if direction.Magnitude>.15 then currentAim=direction.Unit end
	return true
end

UserInputService.InputBegan:Connect(function(input,processed)
	if not tableModel or processed or UserInputService:GetFocusedTextBox() then return end
	local key=input.KeyCode
	if key==Enum.KeyCode.Space then
		if canShoot() and not chargeStarted and not sliderInput then
			chargeStarted=os.clock()
			aimInput=nil
			aimLocked=true
		end
		return
	end
	if key==Enum.KeyCode.Left then fineAim(.35) return end
	if key==Enum.KeyCode.Right then fineAim(-.35) return end
	local inputType=input.UserInputType
	if inputType==Enum.UserInputType.Touch and not sliderInput then
		if zoomTouches[2] then return end
		table.insert(zoomTouches,input)
		if zoomTouches[2] then
			pinchDistance=math.max(1,(zoomTouches[1].Position-input.Position).Magnitude)
			pinchZoom=cameraZoom
			if placing then
				finishPlacementDrag()
			elseif aimInput==zoomTouches[1] then
				currentAim=aimBeforeTouch
			end
			aimInput=nil
			return
		end
		aimBeforeTouch=currentAim
	end
	if aimInput or sliderInput or (inputType~=Enum.UserInputType.MouseButton1 and inputType~=Enum.UserInputType.Touch) then return end
	if placing then
		local point=placementPoint(input.Position)
		if point and (point-placementOrigin).Magnitude<pool.radius+.20 then
			placementOffset=placementOrigin-point
			aimInput=input
		end
		return
	end
	if aimAt(input.Position,false) then
		aimInput=input
		aimLocked=true
		lastAimWasTouch=inputType==Enum.UserInputType.Touch
	end
end)

UserInputService.InputChanged:Connect(function(input,processed)
	if input.UserInputType==Enum.UserInputType.MouseWheel then
		if not processed and not UserInputService:GetFocusedTextBox() then stepZoom(input.Position.Z) end
		return
	end
	if zoomTouches[2] and (input==zoomTouches[1] or input==zoomTouches[2]) then
		local distance=(zoomTouches[1].Position-zoomTouches[2].Position).Magnitude
		setZoom(pinchZoom*distance/pinchDistance)
		return
	end
	local mouseMove=input.UserInputType==Enum.UserInputType.MouseMovement
	if sliderInput then
		if input==sliderInput or (sliderInput.UserInputType==Enum.UserInputType.MouseButton1 and mouseMove) then
			moveSlider(input.Position.Y)
		end
		return
	end
	if aimInput then
		if input==aimInput or (aimInput.UserInputType==Enum.UserInputType.MouseButton1 and mouseMove) then
			if placing then
				dragCue(input.Position)
			else
				aimAt(input.Position,true)
			end
		end
	elseif mouseMove and not aimLocked and aimAt(input.Position,false) then
		lastAimWasTouch=false
	end
end)

UserInputService.InputEnded:Connect(function(input)
	local zoomTouch=table.find(zoomTouches,input)
	if zoomTouch then table.remove(zoomTouches,zoomTouch) end
	if input==sliderInput or (sliderInput and input.UserInputType==Enum.UserInputType.MouseButton1) then
		releaseSlider()
	end
	if input.KeyCode==Enum.KeyCode.Space and chargeStarted then
		local elapsed=os.clock()-chargeStarted
		chargeStarted=nil
		if not UserInputService:GetFocusedTextBox() then
			attempt(elapsed<.12 and power or minimumPower+(1-minimumPower)*chargeProgress(elapsed))
		end
	end
	if input==aimInput or (aimInput and input.UserInputType==Enum.UserInputType.MouseButton1) then
		if placing then finishPlacementDrag(input.Position) end
		aimInput=nil
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	table.clear(zoomTouches)
	releaseSlider()
	if placing then finishPlacementDrag() end
	aimInput=nil
	chargeStarted=nil
end)
local pickerGui=Instance.new("ScreenGui")
pickerGui.Name="Pilih Mode Biliar" pickerGui.Enabled=false pickerGui.ResetOnSpawn=false pickerGui.DisplayOrder=9 pickerGui.IgnoreGuiInset=true
pickerGui.Parent=player:WaitForChild("PlayerGui")
local pickerTable=nil
local band=Instance.new("Frame")
band.AnchorPoint=Vector2.new(0,.5) band.Position=UDim2.fromScale(0,.5) band.Size=UDim2.new(1,0,0,330)
band.BackgroundColor3=Color3.new(0,0,0) band.BackgroundTransparency=.35 band.BorderSizePixel=0 band.Parent=pickerGui
local function pickerText(parent,text,size,y,color,font)
	local l=Instance.new("TextLabel") l.BackgroundTransparency=1
	l.AnchorPoint=Vector2.new(.5,0) l.Position=UDim2.new(.5,0,0,y) l.Size=UDim2.new(1,0,0,size+8)
	l.Font=font l.TextSize=size l.TextColor3=color l.Text=text l.Parent=parent
	return l
end
pickerText(band,"PILIH MODE",44,12,gold,Enum.Font.GothamBlack)
pickerText(band,"Meja Biliar 8-Ball",20,66,cream,Enum.Font.GothamMedium)
local function closePicker()
	pickerGui.Enabled=false pickerTable=nil
end
local function openPicker(name)
	local t=venue:FindFirstChild(name)
	if not t then return end
	pickerTable=t pickerGui.Enabled=true
end
local function modeCard(offset,title,desc,mode)
	local card=Instance.new("TextButton")
	card.Name=mode card.Text="" card.AutoButtonColor=true
	card.AnchorPoint=Vector2.new(.5,0) card.Position=UDim2.new(.5,offset,0,108) card.Size=UDim2.fromOffset(210,200)
	card.BackgroundColor3=dark card.BackgroundTransparency=.1 card.BorderSizePixel=0 card.Parent=band
	round(card,22)
	local stroke=Instance.new("UIStroke") stroke.Color=cream stroke.Thickness=2 stroke.Parent=card
	pickerText(card,title,34,68,Color3.new(1,1,1),Enum.Font.GothamBlack)
	pickerText(card,desc,17,118,cream,Enum.Font.GothamMedium)
	card.Activated:Connect(function()
		local t=pickerTable
		closePicker()
		if t then remote:FireServer("start",t.Name,mode) end
	end)
end
modeCard(-112,"1 VS 1","Tantang pemain lain","versus")
modeCard(112,"LATIHAN","Main sendiri","practice")
local pickerExit=Instance.new("TextButton")
pickerExit.Name="Tutup" pickerExit.Text="X" pickerExit.Font=Enum.Font.GothamBold pickerExit.TextSize=28 pickerExit.TextColor3=Color3.new(1,1,1)
pickerExit.AnchorPoint=Vector2.new(.5,0) pickerExit.Position=UDim2.new(.5,284,0,108) pickerExit.Size=UDim2.fromOffset(70,70)
pickerExit.BackgroundColor3=dark pickerExit.BackgroundTransparency=.2 pickerExit.BorderSizePixel=0 pickerExit.Parent=band
round(pickerExit,35)
local exitStroke=Instance.new("UIStroke") exitStroke.Color=cream exitStroke.Thickness=2 exitStroke.Parent=pickerExit
pickerExit.Activated:Connect(closePicker)
RunService.Heartbeat:Connect(function()
	if not pickerTable then return end
	local c=player.Character
	local r=c and c:FindFirstChild("HumanoidRootPart")
	local anchor=pickerTable:FindFirstChild("Titik Gabung")
	if not r or not anchor or (r.Position-anchor.Position).Magnitude>16 then closePicker() end
end)
remote.OnClientEvent:Connect(function(action,name)
	if action=="mode" then
		openPicker(name)
	elseif action=="busy" then
		pcall(function() StarterGui:SetCore("SendNotification",{Title="Teras Biliar",Text="Meja ini sedang dipakai latihan",Duration=3}) end)
	elseif action=="full" then
		pcall(function() StarterGui:SetCore("SendNotification",{Title="Teras Biliar",Text="Meja ini sudah diisi dua pemain",Duration=3}) end)
	elseif action=="leave" then
		close(false)
	elseif action=="join" then
		closePicker()
		local t=venue:FindFirstChild(name)
		if not t then return end
		if not tableModel then
			local cam=workspace.CurrentCamera
			savedType,savedCFrame,savedFocus,savedFOV=cam.CameraType,cam.CFrame,cam.Focus,cam.FieldOfView
			savedPromptsEnabled=ProximityPromptService.Enabled
		end
		ProximityPromptService.Enabled=false
		endPlacement()
		releaseSlider()
		aimInput=nil aimLocked=false chargeStarted=nil
		table.clear(zoomTouches)
		cameraZoom=1
		tableModel=t applyPanelLayout() currentAim=-t["Kain Meja"].CFrame.ZVector power=.57 placing=false gui.Enabled=true setCamera(t)
	end
end)
RunService.RenderStepped:Connect(function()
	if not tableModel then return end
	applyPanelLayout()
	setCamera(tableModel)
	local a,b=tableModel:GetAttribute("PlayerA") or "",tableModel:GetAttribute("PlayerB") or ""
	local aScore,bScore=tableModel:GetAttribute("Score1") or 0,tableModel:GetAttribute("Score2") or 0
	local aGroup=tableModel:GetAttribute("Group1") or ""
	local bGroup=tableModel:GetAttribute("Group2") or ""
	score.Text=b=="" and (tableModel:GetAttribute("Mode")=="versus" and string.format("%s  •  MENUNGGU LAWAN",a) or string.format("%s  •  SOLO  %d",a,aScore)) or string.format("%s %d  :  %d %s",a,aScore,bScore,b)
	local groupText=""
	if aGroup~="" then
		groupText=aGroup=="solid" and "SOLID" or "STRIPES"
		if bGroup~="" then groupText..=" vs "..(bGroup=="solid" and "SOLID" or "STRIPES") end
	end
	groupInfo.Text=groupText
	local ready=canShoot()
	if not ready or UserInputService:GetFocusedTextBox() then
		chargeStarted=nil
		if sliderInput then releaseSlider() end
	end
	local charge=chargeStarted and chargeProgress(os.clock()-chargeStarted)
	local displayedPower=charge and minimumPower+(1-minimumPower)*charge or power
	local rolling=tableModel:GetAttribute("Rolling")
	if rolling then aimLocked=false aimInput=nil end
	local nowTurn=tableModel:GetAttribute("TurnUserId") or 0
	local ballInHand=tableModel:GetAttribute("BallInHand")
	if ballInHand and nowTurn==player.UserId and not rolling then
		if not placing then beginPlacement() end
		status.Text=pool.canPlaceCue(placementCandidate,placementBalls)
			and "Seret bola putih, lalu lepas di tempat kosong"
			or "Posisi terhalang • seret bola putih ke area kosong"
		status.TextColor3=blue
	else
		endPlacement()
		status.TextColor3=cream
		if ready then
			if charge then
				status.Text="Lepas Spasi untuk memukul"
			elseif dragControl==aimControl then
				status.Text="Geser naik atau turun untuk koreksi sudut"
			elseif dragControl==powerControl then
				status.Text="Geser naik untuk tambah daya"
			elseif lastAimWasTouch then
				status.Text="Seret meja untuk bidik • geser kiri untuk sudut"
			elseif aimLocked then
				status.Text="Bidikan terkunci • tahan Spasi untuk isi daya"
			else
				status.Text="Gerakkan mouse • klik untuk kunci bidikan"
			end
		else
			status.Text=not rolling and nowTurn~=0 and "Giliran lawan" or (tableModel:GetAttribute("Status") or "")
		end
	end
	-- Label skor disembunyikan di layar pendek, jadi pindahkan info menunggu ke status
	if not score.Visible and tableModel:GetAttribute("Mode")=="versus" and b=="" then status.Text="Menunggu lawan" end
	local powerFraction=(displayedPower-minimumPower)/(1-minimumPower)
	powerFill.Size=UDim2.fromScale(1,powerFraction)
	powerHandle.Position=UDim2.fromScale(.5,1-powerFraction)
	meterText.Text=("%d%%"):format(math.floor(displayedPower*100+.5))
	shoot.Active=ready and not charge and not sliderInput
	shoot.AutoButtonColor=shoot.Active
	shoot.BackgroundColor3=shoot.Active and gold or dull
	aimControl.Active=ready and not charge
	powerControl.Active=ready and not charge
	aimHandle.BackgroundColor3=aimControl.Active and cream or dull
	powerHandle.BackgroundColor3=powerControl.Active and cream or dull
	hideGuides()
	local cue=tableModel.Bola["Bola Putih"]
	if ready and cue.Transparency<.9 then
		cueHighlight.Adornee=cue
		cueHighlight.Enabled=true
		local tip=cue.Position-currentAim*(pool.radius+.14+(charge or 0)*.8)
		drawCueSection(cueTip,tip,.15,.085)
		drawCueSection(cueShaft,tip-currentAim*.15,1.95,.10)
		drawCueSection(cueGrip,tip-currentAim*2.10,1.65,.17)
		local felt=tableModel["Kain Meja"]
		local origin=felt.CFrame:PointToObjectSpace(cue.Position)
		local aim=felt.CFrame:VectorToObjectSpace(currentAim)
		local objects=ballPoints()
		local cuePath,contact,objectPath=pool.predict(Vector2.new(origin.X,origin.Z),Vector2.new(aim.X,aim.Z).Unit,displayedPower,objects)
		drawPath(cuePath,1,felt,origin.Y+.06,gold,reboundColor)
		if objectPath then drawPath(objectPath,4,felt,origin.Y+.06,targetColor,targetColor) end
		if contact then
			impactMarker.Position=felt.CFrame:PointToWorldSpace(Vector3.new(contact.X,origin.Y,contact.Y))
			impactMarker.Transparency=.65
		end
	end
	if placing then
		cueHighlight.Adornee=ghost
		cueHighlight.Enabled=true
	end
end)

local function applyHudLayout(screen:ScreenGui,frame:Frame,note:Frame,layout:any)
	screen.IgnoreGuiInset=layout.compact
	frame.Position=UDim2.new(.5,0,0,layout.compact and 4 or 14)
	note.Position=UDim2.new(.5,0,0,layout.compact and 62 or 126)
end
local bannerSeen,bannerSince="",0
local function bannerVisible(text:string,compact:boolean):boolean
	if text~=bannerSeen then bannerSeen,bannerSince=text,os.clock() end
	return not compact or os.clock()-bannerSince<2.5
end

-- HUD mode latihan: avatar, sisa bola, dan banner status di atas layar
local hudGui=Instance.new("ScreenGui")
hudGui.Name="HUD Latihan Biliar" hudGui.Enabled=false hudGui.ResetOnSpawn=false hudGui.DisplayOrder=7
hudGui.Parent=player:WaitForChild("PlayerGui")
local white=Color3.new(1,1,1)
local hud=Instance.new("Frame")
hud.AnchorPoint=Vector2.new(.5,0) hud.Position=UDim2.new(.5,0,0,14) hud.Size=UDim2.fromOffset(640,110)
hud.BackgroundTransparency=1 hud.Parent=hudGui
local hudScale=Instance.new("UIScale") hudScale.Parent=hud
local avatar=Instance.new("ImageLabel")
avatar.Name="Avatar" avatar.Position=UDim2.fromOffset(0,5) avatar.Size=UDim2.fromOffset(100,100)
avatar.BackgroundColor3=Color3.fromRGB(20,24,30) avatar.BorderSizePixel=0 avatar.Parent=hud
round(avatar,50)
local avatarRing=Instance.new("UIStroke") avatarRing.Color=gold avatarRing.Thickness=3 avatarRing.Parent=avatar
task.spawn(function()
	local ok,image=pcall(Players.GetUserThumbnailAsync,Players,player.UserId,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size100x100)
	if ok then avatar.Image=image end
end)
local function hudLabel(x,y,w,h,size,color,font)
	local l=Instance.new("TextLabel") l.BackgroundTransparency=1
	l.Position=UDim2.fromOffset(x,y) l.Size=UDim2.fromOffset(w,h)
	l.TextXAlignment=Enum.TextXAlignment.Left l.Font=font l.TextSize=size l.TextColor3=color
	l.TextStrokeTransparency=.35 l.TextStrokeColor3=Color3.new(0,0,0) l.Parent=hud
	return l
end
local hudName=hudLabel(112,0,420,36,30,white,Enum.Font.GothamBlack)
hudName.Text=player.DisplayName hudName.TextTruncate=Enum.TextTruncate.AtEnd
local underline=Instance.new("Frame")
underline.Position=UDim2.fromOffset(112,40) underline.Size=UDim2.fromOffset(70,3)
underline.BackgroundColor3=gold underline.BorderSizePixel=0 underline.Parent=hud
local hudInfo=hudLabel(112,46,420,22,17,gold,Enum.Font.GothamBold)
local hudTag=hudLabel(520,58,120,18,15,white,Enum.Font.GothamBold)
hudTag.Text="LATIHAN" hudTag.TextXAlignment=Enum.TextXAlignment.Right
local row=Instance.new("Frame")
row.Position=UDim2.fromOffset(112,76) row.Size=UDim2.fromOffset(528,34) row.BackgroundTransparency=1 row.Parent=hud
local rowLayout=Instance.new("UIListLayout")
rowLayout.FillDirection=Enum.FillDirection.Horizontal rowLayout.Padding=UDim.new(0,4) rowLayout.SortOrder=Enum.SortOrder.LayoutOrder
rowLayout.Parent=row
local ballIcons={}
for n=1,15 do
	local icon=Instance.new("CanvasGroup")
	icon.Name="Bola "..n icon.LayoutOrder=n icon.Size=UDim2.fromOffset(32,32) icon.BackgroundTransparency=1 icon.Parent=row
	local base=Instance.new("Frame")
	base.Size=UDim2.fromScale(1,1) base.BorderSizePixel=0 base.Parent=icon round(base,16)
	if n>8 then
		base.BackgroundColor3=white
		local band=Instance.new("Frame")
		band.AnchorPoint=Vector2.new(.5,.5) band.Position=UDim2.fromScale(.5,.5) band.Size=UDim2.fromScale(.74,.74)
		band.BackgroundColor3=pool.colors[n-8] band.BorderSizePixel=0 band.Parent=base round(band,16)
	else
		base.BackgroundColor3=pool.colors[n]
	end
	local disc=Instance.new("TextLabel")
	disc.AnchorPoint=Vector2.new(.5,.5) disc.Position=UDim2.fromScale(.5,.5) disc.Size=UDim2.fromScale(.46,.46)
	disc.BackgroundColor3=white disc.BorderSizePixel=0 disc.Text=tostring(n) disc.Font=Enum.Font.GothamBold
	disc.TextSize=9 disc.TextColor3=Color3.fromRGB(25,25,25) disc.Parent=base round(disc,8)
	ballIcons[n]=icon
end
local banner=Instance.new("Frame")
banner.AnchorPoint=Vector2.new(.5,0) banner.Position=UDim2.new(.5,0,0,126) banner.Size=UDim2.fromOffset(780,56)
banner.BackgroundColor3=Color3.new(0,0,0) banner.BorderSizePixel=0 banner.Parent=hudGui
local bannerFade=Instance.new("UIGradient")
bannerFade.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.15,.45),NumberSequenceKeypoint.new(.85,.45),NumberSequenceKeypoint.new(1,1)})
bannerFade.Parent=banner
local bannerScale=Instance.new("UIScale") bannerScale.Parent=banner
local bannerText=Instance.new("TextLabel")
bannerText.BackgroundTransparency=1 bannerText.Size=UDim2.fromScale(1,1) bannerText.Font=Enum.Font.GothamBold
bannerText.TextSize=26 bannerText.TextColor3=white bannerText.TextStrokeTransparency=.5 bannerText.Parent=banner
RunService.RenderStepped:Connect(function()
	local t=tableModel
	hudGui.Enabled=t~=nil and t:GetAttribute("Mode")=="practice"
	if not hudGui.Enabled then return end
	local left=0
	for n=1,15 do
		local ball=t.Bola:FindFirstChild("Bola "..n)
		local alive=ball~=nil and ball.Transparency<.9
		ballIcons[n].GroupTransparency=alive and 0 or .8
		if alive then left+=1 end
	end
	hudInfo.Text=left>0 and string.format("LATIHAN  %d BOLA TERSISA",left) or "LATIHAN  SEMUA BOLA MASUK"
	bannerText.Text=t:GetAttribute("Status") or ""
	local layout=screenLayout()
	applyHudLayout(hudGui,hud,banner,layout)
	banner.Visible=bannerVisible(bannerText.Text,layout.compact)
	hudScale.Scale=layout.hudScale bannerScale.Scale=layout.compact and .5 or layout.hudScale
end)

-- HUD duel: avatar, grup, dan bola tersisa untuk kedua pemain
local duelGui=Instance.new("ScreenGui")
duelGui.Name="HUD Duel Biliar" duelGui.Enabled=false duelGui.ResetOnSpawn=false duelGui.DisplayOrder=7
duelGui.Parent=player:WaitForChild("PlayerGui")
local duel=Instance.new("Frame")
duel.AnchorPoint=Vector2.new(.5,0) duel.Position=UDim2.new(.5,0,0,14) duel.Size=UDim2.fromOffset(1100,110)
duel.BackgroundTransparency=1 duel.Parent=duelGui
local duelScale=Instance.new("UIScale") duelScale.Parent=duel
local function duelText(parent,x,y,w,h,size,color,font,align)
	local l=Instance.new("TextLabel") l.BackgroundTransparency=1
	l.Position=UDim2.fromOffset(x,y) l.Size=UDim2.fromOffset(w,h)
	l.TextXAlignment=align l.Font=font l.TextSize=size l.TextColor3=color
	l.TextStrokeTransparency=.35 l.TextStrokeColor3=Color3.new(0,0,0) l.TextTruncate=Enum.TextTruncate.AtEnd l.Parent=parent
	return l
end
local function ballIcon(n,parent,size)
	local icon=Instance.new("CanvasGroup")
	icon.Name="Bola "..n icon.LayoutOrder=n icon.Size=UDim2.fromOffset(size,size) icon.BackgroundTransparency=1 icon.Visible=false icon.Parent=parent
	local base=Instance.new("Frame")
	base.Size=UDim2.fromScale(1,1) base.BorderSizePixel=0 base.Parent=icon round(base,size/2)
	if n>8 then
		base.BackgroundColor3=white
		local band=Instance.new("Frame")
		band.AnchorPoint=Vector2.new(.5,.5) band.Position=UDim2.fromScale(.5,.5) band.Size=UDim2.fromScale(.74,.74)
		band.BackgroundColor3=pool.colors[n-8] band.BorderSizePixel=0 band.Parent=base round(band,size/2)
	else
		base.BackgroundColor3=pool.colors[n]
	end
	local disc=Instance.new("TextLabel")
	disc.AnchorPoint=Vector2.new(.5,.5) disc.Position=UDim2.fromScale(.5,.5) disc.Size=UDim2.fromScale(.46,.46)
	disc.BackgroundColor3=white disc.BorderSizePixel=0 disc.Text=tostring(n) disc.Font=Enum.Font.GothamBold
	disc.TextSize=9 disc.TextColor3=Color3.fromRGB(25,25,25) disc.Parent=base round(disc,size/2)
	return icon
end
type Side={avatar:ImageLabel,ring:UIStroke,name:TextLabel,info:TextLabel,bar:Frame,icons:{CanvasGroup},slots:{Frame},shownId:number}
local function buildSide(right:boolean):Side
	local anchor=right and 1 or 0
	local holder=Instance.new("Frame")
	holder.AnchorPoint=Vector2.new(anchor,0) holder.Position=UDim2.new(anchor,0,0,0) holder.Size=UDim2.fromOffset(420,110)
	holder.BackgroundTransparency=1 holder.Parent=duel
	local alignment=right and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
	local avatarImage=Instance.new("ImageLabel")
	avatarImage.AnchorPoint=Vector2.new(anchor,0) avatarImage.Position=UDim2.new(anchor,0,0,5) avatarImage.Size=UDim2.fromOffset(100,100)
	avatarImage.BackgroundColor3=Color3.fromRGB(20,24,30) avatarImage.BorderSizePixel=0 avatarImage.Parent=holder round(avatarImage,50)
	local ring=Instance.new("UIStroke") ring.Color=white ring.Thickness=3 ring.Parent=avatarImage
	local textX=right and 0 or 112
	local nameLabel=duelText(holder,textX,0,308,36,30,white,Enum.Font.GothamBlack,alignment)
	local info=duelText(holder,textX,42,308,20,16,gold,Enum.Font.GothamBold,alignment)
	local bar=Instance.new("Frame")
	bar.AnchorPoint=Vector2.new(anchor,0) bar.Position=UDim2.new(anchor,right and -112 or 112,0,38) bar.Size=UDim2.fromOffset(70,3)
	bar.BackgroundColor3=gold bar.BorderSizePixel=0 bar.Parent=holder
	local row=Instance.new("Frame")
	row.Position=UDim2.fromOffset(textX,68) row.Size=UDim2.fromOffset(308,34) row.BackgroundTransparency=1 row.Parent=holder
	local layout=Instance.new("UIListLayout")
	layout.FillDirection=Enum.FillDirection.Horizontal layout.Padding=UDim.new(0,4) layout.SortOrder=Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment=right and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left layout.Parent=row
	local icons:{CanvasGroup}={}
	for n=1,15 do icons[n]=ballIcon(n,row,32) end
	local slots:{Frame}={}
	for i=1,7 do
		local slot=Instance.new("Frame")
		slot.LayoutOrder=100+i slot.Size=UDim2.fromOffset(32,32) slot.BackgroundColor3=Color3.fromRGB(40,40,44)
		slot.BackgroundTransparency=.15 slot.BorderSizePixel=0 slot.Parent=row round(slot,16)
		slots[i]=slot
	end
	return {avatar=avatarImage,ring=ring,name=nameLabel,info=info,bar=bar,icons=icons,slots=slots,shownId=0}
end
local duelSides={buildSide(false),buildSide(true)}
local duelVs=duelText(duel,450,6,200,36,30,gold,Enum.Font.GothamBlack,Enum.TextXAlignment.Center)
duelVs.Text="VS"
local duelScore=duelText(duel,450,44,200,36,34,white,Enum.Font.GothamBlack,Enum.TextXAlignment.Center)
local duelKind=duelText(duel,450,84,200,20,15,white,Enum.Font.GothamBold,Enum.TextXAlignment.Center)
duelKind.Text="8-BALL"
local duelBanner=Instance.new("Frame")
duelBanner.AnchorPoint=Vector2.new(.5,0) duelBanner.Position=UDim2.new(.5,0,0,126) duelBanner.Size=UDim2.fromOffset(780,56)
duelBanner.BackgroundColor3=Color3.new(0,0,0) duelBanner.BorderSizePixel=0 duelBanner.Parent=duelGui
local duelFade=Instance.new("UIGradient")
duelFade.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.15,.45),NumberSequenceKeypoint.new(.85,.45),NumberSequenceKeypoint.new(1,1)})
duelFade.Parent=duelBanner
local duelBannerScale=Instance.new("UIScale") duelBannerScale.Parent=duelBanner
local duelBannerText=Instance.new("TextLabel")
duelBannerText.BackgroundTransparency=1 duelBannerText.Size=UDim2.fromScale(1,1) duelBannerText.Font=Enum.Font.GothamBold
duelBannerText.TextSize=26 duelBannerText.TextColor3=white duelBannerText.TextStrokeTransparency=.5 duelBannerText.Parent=duelBanner
RunService.RenderStepped:Connect(function()
	local t=tableModel
	local show=t~=nil and t:GetAttribute("Mode")=="versus" and (t:GetAttribute("PlayerB") or "")~=""
	duelGui.Enabled=show
	if not show or not t then return end
	local turnId=t:GetAttribute("TurnUserId") or 0
	local aScore,bScore=t:GetAttribute("Score1") or 0,t:GetAttribute("Score2") or 0
	duelScore.Text=string.format("%d - %d",aScore,bScore)
	for i,side in ipairs(duelSides) do
		local id=t:GetAttribute("UserId"..i) or 0
		side.name.Text=t:GetAttribute(i==1 and "PlayerA" or "PlayerB") or ""
		if id~=side.shownId and id~=0 then
			side.shownId=id
			task.spawn(function()
				local ok,image=pcall(Players.GetUserThumbnailAsync,Players,id,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size100x100)
				if ok and side.shownId==id then side.avatar.Image=image end
			end)
		end
		local active=id~=0 and id==turnId
		side.ring.Color=active and gold or white
		side.bar.Visible=active
		local group=t:GetAttribute("Group"..i) or ""
		local first=group=="solid" and 1 or 9
		local cleared=group~=""
		local left=0
		for n=1,15 do side.icons[n].Visible=false end
		if group=="" then
			side.info.Text="MEJA BEBAS"
		else
			for k=0,6 do
				local n=first+k
				local ball=t.Bola:FindFirstChild("Bola "..n)
				local alive=ball~=nil and ball.Transparency<.9
				side.icons[n].Visible=true
				side.icons[n].GroupTransparency=alive and 0 or .8
				if alive then left+=1 cleared=false end
			end
			if cleared then side.icons[8].Visible=true side.icons[8].GroupTransparency=0 end
			side.info.Text=string.format("%s %d/7",group=="solid" and "PENUH" or "BELANG",7-left)..(cleared and " • BOLA 8" or "")
		end
		for _,slot in ipairs(side.slots) do slot.Visible=group=="" end
	end
	duelBannerText.Text=t:GetAttribute("Status") or ""
	local layout=screenLayout()
	applyHudLayout(duelGui,duel,duelBanner,layout)
	duelBanner.Visible=bannerVisible(duelBannerText.Text,layout.compact)
	duelScale.Scale=layout.duelScale duelBannerScale.Scale=layout.compact and .5 or layout.duelScale
end)

