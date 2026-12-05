local runtime=game:GetService("RunService")
local input=game:GetService("UserInputService")
local localPlayer=game:GetService("Players").LocalPlayer
local remote=game:GetService("ReplicatedStorage"):WaitForChild("BasketTerasSore")
local court=workspace:WaitForChild("Teras Sore"):WaitForChild("Lapangan Basket")
local prompt=court:WaitForChild("Titik Tembak"):WaitForChild("ProximityPrompt")
local ball=court:WaitForChild("Bola Basket")
local dark=Color3.fromRGB(28,43,42)
local cream=Color3.fromRGB(254,239,211)
local gold=Color3.fromRGB(251,185,108)
local green=Color3.fromRGB(112,173,141)
local dim=Color3.fromRGB(93,111,101)
local gui=Instance.new("ScreenGui")
gui.Name="Basket Teras Sore" gui.ResetOnSpawn=false gui.DisplayOrder=7 gui.Enabled=false
gui.Parent=localPlayer:WaitForChild("PlayerGui")
local function rounded(p,r)
	local c=Instance.new("UICorner") c.CornerRadius=UDim.new(0,r) c.Parent=p
end
local panel=Instance.new("Frame")
panel.Name="Panel" panel.AnchorPoint=Vector2.new(.5,1) panel.Position=UDim2.new(.5,0,1,-12)
panel.Size=UDim2.new(.88,0,0,143) panel.BackgroundColor3=dark panel.BorderSizePixel=0 panel.Parent=gui
rounded(panel,12)
local fit=Instance.new("UISizeConstraint") fit.MaxSize=Vector2.new(356,143) fit.Parent=panel
local function label(name,y,height,fontSize,bold)
	local tx=Instance.new("TextLabel")
	tx.Name=name tx.Position=UDim2.new(0,13,0,y) tx.Size=UDim2.new(1,-26,0,height)
	tx.BackgroundTransparency=1 tx.TextColor3=cream tx.TextSize=fontSize tx.TextTruncate=Enum.TextTruncate.AtEnd
	tx.Font=bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
	tx.Parent=panel return tx
end
local stats=label("Skor",6,22,15,true)
local status=label("Penguasaan Bola",30,23,13,false)
local meter=Instance.new("Frame")
meter.Name="Meter" meter.Position=UDim2.new(0,13,0,62) meter.Size=UDim2.new(1,-26,0,13)
meter.BorderSizePixel=0 meter.BackgroundColor3=dim meter.Parent=panel rounded(meter,6)
local zone=Instance.new("Frame") zone.Name="Zona tepat" zone.BorderSizePixel=0 zone.BackgroundColor3=green zone.Parent=meter
local needle=Instance.new("Frame")
needle.Name="Penunjuk" needle.Size=UDim2.new(0,4,1,6) needle.AnchorPoint=Vector2.new(.5,.5)
needle.BorderSizePixel=0 needle.BackgroundColor3=cream needle.Parent=meter rounded(needle,2)
local function button(name,ratio,offset)
	local p=Instance.new("TextButton")
	p.Name=name p.Size=UDim2.new(.5,-18,0,38) p.Position=UDim2.new(ratio,offset,0,91)
	p.BorderSizePixel=0 p.Font=Enum.Font.GothamBold p.TextSize=14 p.TextColor3=dark p.Parent=panel
	rounded(p,8)
	return p
end
local shoot=button("Tembak",0,13)
local steal=button("Rebut",.5,5)
local active=false
local score,cycle=0,1.62
local flashText,flashEnds="",0
local lastRequest=0
local generation=0
local function hasBall()
	return ball:GetAttribute("Mode")=="held" and ball:GetAttribute("Holder")==localPlayer.UserId
end
local function request(action)
	if not active then return end
	local now=workspace:GetServerTimeNow()
	local finish=court:GetAttribute("RoundEnds") or 0
	if now>=finish or now-lastRequest<.14 then return end
	if action=="shoot" and not hasBall() then return end
	if action=="steal" and (hasBall() or ball:GetAttribute("Mode")~="held") then return end
	lastRequest=now
	remote:FireServer(action)
end
shoot.Activated:Connect(function() request("shoot") end)
steal.Activated:Connect(function() request("steal") end)
input.InputBegan:Connect(function(event,processed)
	if processed or input:GetFocusedTextBox() then return end
	if event.KeyCode==Enum.KeyCode.F or event.KeyCode==Enum.KeyCode.ButtonX then request("shoot")
	elseif event.KeyCode==Enum.KeyCode.E or event.KeyCode==Enum.KeyCode.ButtonY then request("steal") end
end)
remote.OnClientEvent:Connect(function(event,a,b,c)
	if event=="join" then
		generation+=1
		score,cycle=a,b
		zone.Position=UDim2.fromScale(.5-c,0) zone.Size=UDim2.fromScale(c*2,1)
		flashText,flashEnds="",0
		active=true prompt.Enabled=false gui.Enabled=true shoot.Visible=true steal.Visible=true
	elseif event=="notice" and active then
		flashText,flashEnds=a,workspace:GetServerTimeNow()+1.4
	elseif event=="score" and active then
		score=a
	elseif (event=="finish" or event=="leave") and active then
		active=false meter.Visible=false shoot.Visible=false steal.Visible=false
		stats.Text=string.format("SKOR AKHIR  %d",a)
		status.Text=event=="finish" and b or "Kamu meninggalkan lapangan"
		local version=generation
		task.delay(2.6,function()
			if generation~=version or active then return end
			gui.Enabled=false prompt.Enabled=true
		end)
	end
end)
local function enable(p,allowed,color)
	p.Active=allowed p.AutoButtonColor=allowed
	p.BackgroundColor3=allowed and color or dim
end
runtime.RenderStepped:Connect(function()
	if not active then return end
	local now=workspace:GetServerTimeNow()
	local ends=court:GetAttribute("RoundEnds") or now
	local mode=ball:GetAttribute("Mode")
	local mine=hasBall()
	local current=ends>now
	stats.Text=string.format("SKOR  %d        %ds",score,math.max(0,math.ceil(ends-now)))
	local hint
	if not current then hint="Menunggu hasil tembakan terakhir"
	elseif mine then hint="Bola kamu • Tembak saat penunjuk di zona hijau"
	elseif mode=="held" then hint="Bola: "..(ball:GetAttribute("HolderName") or "").." • Dekatkan diri untuk rebut"
	elseif mode=="flight" then hint="Bola sedang ditembak"
	else hint="Bola bebas • Dekati untuk mengambil" end
	status.Text=now<flashEnds and flashText or hint
	meter.Visible=current and mine
	if mine then
		local start=ball:GetAttribute("AimStart") or now
		local p=((now-start)%cycle)/cycle
		needle.Position=UDim2.fromScale(1-math.abs(2*p-1),.5)
	end
	local device=input:GetLastInputType()
	local pad=device.Name:find("Gamepad",1,true)
	local touch=device==Enum.UserInputType.Touch
	shoot.Text=touch and "TEMBAK" or (pad and "TEMBAK  [X]" or "TEMBAK  [F]")
	steal.Text=touch and "REBUT" or (pad and "REBUT  [Y]" or "REBUT  [E]")
	enable(shoot,current and mine,gold)
	enable(steal,current and not mine and mode=="held",green)
end)
