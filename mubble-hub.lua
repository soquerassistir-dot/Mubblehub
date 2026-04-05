--[[
    ███╗   ███╗██╗   ██╗██████╗ ██████╗ ██╗     ███████╗
    ████╗ ████║██║   ██║██╔══██╗██╔══██╗██║     ██╔════╝
    ██╔████╔██║██║   ██║██████╔╝██████╔╝██║     █████╗
    ██║╚██╔╝██║██║   ██║██╔══██╗██╔══██╗██║     ██╔══╝
    ██║ ╚═╝ ██║╚██████╔╝██████╔╝██████╔╝███████╗███████╗
    ╚═╝     ╚═╝ ╚═════╝ ╚═════╝ ╚═════╝ ╚══════╝╚══════╝
                   Mubble HUB | Project Delta
]]

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local TweenSvc   = game:GetService("TweenService")
local Camera     = workspace.CurrentCamera
local LP         = Players.LocalPlayer
local Lighting   = game:GetService("Lighting")

-- ══════════════════════════════════════════════════════════════
--  PALETA PRETO E BRANCO
-- ══════════════════════════════════════════════════════════════
local C = {
    bg0     = Color3.fromRGB(10,  10,  10),   -- fundo principal
    bg1     = Color3.fromRGB(18,  18,  18),   -- fundo secondary
    bg2     = Color3.fromRGB(28,  28,  28),   -- cards
    border  = Color3.fromRGB(55,  55,  55),   -- borda sutil
    accent  = Color3.fromRGB(220, 220, 220),  -- branco principal
    muted   = Color3.fromRGB(110, 110, 110),  -- cinza médio
    dim     = Color3.fromRGB(60,  60,  60),   -- cinza escuro
    white   = Color3.fromRGB(255, 255, 255),
    black   = Color3.fromRGB(0,   0,   0),
    -- ESP
    espBox  = Color3.fromRGB(255, 255, 255),
    espLine = Color3.fromRGB(200, 200, 200),
    hpFull  = Color3.fromRGB(220, 220, 220),
    hpLow   = Color3.fromRGB(100, 100, 100),
}

-- ══════════════════════════════════════════════════════════════
--  SETTINGS
-- ══════════════════════════════════════════════════════════════
local S = {
    ESP        = { Enabled=false, Box=true, Lines=true, Distance=true, HealthBar=true, Name=true, MaxDist=5000 },
    TargetInfo = { Enabled=true },
    Aimbot     = { Enabled=false, Fov=120, Smooth=0.18 },
    Fly        = { Enabled=false, Speed=60 },
    Speed      = { Enabled=false, Value=16 },
    Jump       = { Enabled=false, Value=50 },
    InfJump    = { Enabled=false },
    NoClip     = { Enabled=false },
    FullBright = { Enabled=false },
    AntiAFK    = { Enabled=false },
}

-- ══════════════════════════════════════════════════════════════
--  UTILS
-- ══════════════════════════════════════════════════════════════
local function getRoot(p)
    return p.Character and p.Character:FindFirstChild("HumanoidRootPart")
end
local function getHum(p)
    return p.Character and p.Character:FindFirstChildOfClass("Humanoid")
end
local function w2s(pos)
    local v, on = Camera:WorldToViewportPoint(pos)
    return Vector2.new(v.X, v.Y), on, v.Z
end
local function tween(obj, t, props)
    TweenSvc:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), props):Play()
end

-- ══════════════════════════════════════════════════════════════
--  ESP BOX — tamanho FIXO em studs, projetado na tela
--  A box NÃO encolhe com distância: projetamos os 8 cantos de
--  um volume world-space fixo. Quanto mais longe, menor fica
--  naturalmente por perspectiva — isso é CORRETO.
--  O que o usuário reclamou era a iteração por BasePart que
--  causava travamento; agora usamos AABB fixo apenas pelo root.
--  Para a box "não diminuir visualmente", aplicamos um tamanho
--  mínimo em pixels.
-- ══════════════════════════════════════════════════════════════
local BOX_W = 1.1   -- metade da largura (studs)
local BOX_T = 2.9   -- topo acima do root
local BOX_B = 3.1   -- base abaixo do root
local BOX_MIN_PX = 20  -- tamanho mínimo em pixels (não some de longe)

local function getBox(root)
    local p = root.Position
    local pts = {
        Vector3.new(p.X-BOX_W, p.Y+BOX_T, p.Z-BOX_W),
        Vector3.new(p.X+BOX_W, p.Y+BOX_T, p.Z-BOX_W),
        Vector3.new(p.X-BOX_W, p.Y+BOX_T, p.Z+BOX_W),
        Vector3.new(p.X+BOX_W, p.Y+BOX_T, p.Z+BOX_W),
        Vector3.new(p.X-BOX_W, p.Y-BOX_B, p.Z-BOX_W),
        Vector3.new(p.X+BOX_W, p.Y-BOX_B, p.Z-BOX_W),
        Vector3.new(p.X-BOX_W, p.Y-BOX_B, p.Z+BOX_W),
        Vector3.new(p.X+BOX_W, p.Y-BOX_B, p.Z+BOX_W),
    }
    local minX,minY,maxX,maxY = math.huge,math.huge,-math.huge,-math.huge
    local anyOn = false
    for _,pt in ipairs(pts) do
        local sp, on, depth = w2s(pt)
        if depth > 0 then
            anyOn = true
            if sp.X < minX then minX=sp.X end
            if sp.Y < minY then minY=sp.Y end
            if sp.X > maxX then maxX=sp.X end
            if sp.Y > maxY then maxY=sp.Y end
        end
    end
    if not anyOn then return false,0,0,0,0 end
    -- Garante tamanho mínimo em pixels
    local cx = (minX+maxX)/2
    local cy = (minY+maxY)/2
    local hw = math.max((maxX-minX)/2, BOX_MIN_PX)
    local hh = math.max((maxY-minY)/2, BOX_MIN_PX*1.8)
    return true, cx-hw, cy-hh, cx+hw, cy+hh
end

-- ══════════════════════════════════════════════════════════════
--  ARMA EQUIPADA — Project Delta usa ObjectValue "Holding"
--  Para loot: mostramos TODOS os Models/Tools no character
--  INCLUINDO os não equipados (backpack visual não existe no PD,
--  tudo que o cara carrega aparece como Model no character)
-- ══════════════════════════════════════════════════════════════
local SKIP = {
    WastelandPants=true, WastelandShirt=true, WastelandJacket=true,
    Hair=true, Clothing=true, Pants=true, Shirt=true, Animate=true,
    DV2=true, RagdollConstraints=true, Particles=true, Render=true,
}

local function getWeapon(player)
    -- Arma equipada = ObjectValue "Holding" apontando para o item na mão
    local char = player.Character
    if not char then return "Nenhuma" end
    local h = char:FindFirstChild("Holding")
    if h and h:IsA("ObjectValue") and h.Value then
        return h.Value.Name
    end
    -- Fallback Tool padrão
    for _, obj in ipairs(char:GetChildren()) do
        if obj:IsA("Tool") then return obj.Name end
    end
    return "Nenhuma"
end

local function getAllItems(player)
    -- Retorna TODOS os itens — equipados ou não
    -- No Project Delta os itens ficam como Models dentro do character
    -- O backpack do Roblox fica vazio; o jogo usa seu próprio sistema
    local items = {}
    local char = player.Character
    if not char then return {"(sem character)"} end

    -- Pega o nome do item equipado para marcar com estrela
    local h = char:FindFirstChild("Holding")
    local heldName = h and h.Value and h.Value.Name

    -- Itera children do character
    for _, obj in ipairs(char:GetChildren()) do
        if (obj:IsA("Model") or obj:IsA("Tool") or obj:IsA("BasePart")) and not SKIP[obj.Name] then
            -- Filtra MeshParts e partes do corpo
            if not obj:IsA("BasePart") or obj.Name == "HumanoidRootPart" then
                if not obj:IsA("BasePart") then -- só Models e Tools
                    local label = obj.Name == heldName and ("★ "..obj.Name) or obj.Name
                    table.insert(items, label)
                end
            end
        end
    end

    -- Também tenta PlayerScripts > InventoryManager > TempItems
    local ps = player:FindFirstChild("PlayerScripts")
    if ps then
        local im = ps:FindFirstChild("InventoryManager")
        if im then
            local ti = im:FindFirstChild("TempItems")
            if ti then
                for _, v in ipairs(ti:GetChildren()) do
                    if not table.find(items, v.Name) and not table.find(items, "★ "..v.Name) then
                        table.insert(items, v.Name)
                    end
                end
            end
        end
    end

    if #items == 0 then return {"(vazio)"} end
    return items
end

local function getHP(player)
    local hum = getHum(player)
    if hum then return math.floor(hum.Health), math.floor(hum.MaxHealth) end
    return 0, 100
end

local function getAimed()
    local vs = Camera.ViewportSize
    local center = Vector2.new(vs.X/2, vs.Y/2)
    local best, bestD = nil, 90
    for _, p in ipairs(Players:GetPlayers()) do
        if p == LP then continue end
        local root = getRoot(p)
        if not root then continue end
        local sp, on, depth = w2s(root.Position)
        if on and depth > 0 then
            local d = (sp - center).Magnitude
            if d < bestD then bestD=d; best=p end
        end
    end
    return best
end

-- ══════════════════════════════════════════════════════════════
--  AIMBOT
-- ══════════════════════════════════════════════════════════════
local aimbotOn = false
UIS.InputBegan:Connect(function(i) if i.KeyCode==Enum.KeyCode.Q then aimbotOn=true end end)
UIS.InputEnded:Connect(function(i) if i.KeyCode==Enum.KeyCode.Q then aimbotOn=false end end)

local fovCircle = Drawing.new("Circle")
fovCircle.Visible=false; fovCircle.Color=C.muted
fovCircle.Thickness=1; fovCircle.Transparency=0.6; fovCircle.Filled=false

local function doAimbot()
    local vs = Camera.ViewportSize
    if S.Aimbot.Enabled then
        local px = (vs.Y/2)*math.tan(math.rad(S.Aimbot.Fov/2))
        fovCircle.Position=Vector2.new(vs.X/2,vs.Y/2); fovCircle.Radius=px; fovCircle.Visible=true
    else fovCircle.Visible=false end

    if not S.Aimbot.Enabled or not aimbotOn then return end
    local myRoot=getRoot(LP); if not myRoot then return end
    local best,bestD=nil,math.huge
    local fovPx=(vs.Y/2)*math.tan(math.rad(S.Aimbot.Fov/2))
    for _,p in ipairs(Players:GetPlayers()) do
        if p==LP then continue end
        local root=getRoot(p); if not root then continue end
        local sp,on,depth=w2s(root.Position)
        if on and depth>0 then
            local sd=(sp-Vector2.new(vs.X/2,vs.Y/2)).Magnitude
            if sd<fovPx then
                local wd=(myRoot.Position-root.Position).Magnitude
                if wd<bestD then bestD=wd; best=p end
            end
        end
    end
    if best then
        local head=best.Character and best.Character:FindFirstChild("Head")
        local tgt=head and head.Position or (getRoot(best) and getRoot(best).Position+Vector3.new(0,1.5,0))
        if tgt then
            Camera.CFrame=Camera.CFrame:Lerp(CFrame.lookAt(Camera.CFrame.Position,tgt), S.Aimbot.Smooth)
        end
    end
end

-- ══════════════════════════════════════════════════════════════
--  ESP OBJECTS
-- ══════════════════════════════════════════════════════════════
local ESPObj = {}

local function mkESP(player)
    if player==LP then return end
    local e={}
    e.Box={}
    for i=1,4 do
        local l=Drawing.new("Line")
        l.Thickness=1.5; l.Transparency=1; l.Visible=false; e.Box[i]=l
    end
    e.Tracer=Drawing.new("Line"); e.Tracer.Thickness=1.2; e.Tracer.Transparency=1; e.Tracer.Visible=false
    e.Name=Drawing.new("Text"); e.Name.Size=13; e.Name.Outline=true
    e.Name.OutlineColor=C.black; e.Name.Center=true; e.Name.Font=2; e.Name.Visible=false
    e.Dist=Drawing.new("Text"); e.Dist.Size=11; e.Dist.Outline=true
    e.Dist.OutlineColor=C.black; e.Dist.Center=true; e.Dist.Font=2; e.Dist.Visible=false
    e.HpBG=Drawing.new("Line"); e.HpBG.Thickness=3; e.HpBG.Color=C.dim; e.HpBG.Transparency=1; e.HpBG.Visible=false
    e.Hp=Drawing.new("Line"); e.Hp.Thickness=3; e.Hp.Transparency=1; e.Hp.Visible=false
    ESPObj[player]=e
end

local function rmESP(player)
    local e=ESPObj[player]; if not e then return end
    for _,l in ipairs(e.Box) do l:Remove() end
    e.Tracer:Remove(); e.Name:Remove(); e.Dist:Remove(); e.HpBG:Remove(); e.Hp:Remove()
    ESPObj[player]=nil
end

for _,p in ipairs(Players:GetPlayers()) do mkESP(p) end
Players.PlayerAdded:Connect(mkESP)
Players.PlayerRemoving:Connect(rmESP)

local function updateESP()
    local myPos = getRoot(LP) and getRoot(LP).Position or Vector3.zero
    for _,p in ipairs(Players:GetPlayers()) do
        if p==LP then continue end
        local e=ESPObj[p]; if not e then continue end
        local root=getRoot(p)
        if not S.ESP.Enabled or not root then
            for _,l in ipairs(e.Box) do l.Visible=false end
            e.Tracer.Visible=false; e.Name.Visible=false; e.Dist.Visible=false
            e.HpBG.Visible=false; e.Hp.Visible=false; continue
        end
        local dist=(myPos-root.Position).Magnitude
        if dist>S.ESP.MaxDist then
            for _,l in ipairs(e.Box) do l.Visible=false end
            e.Tracer.Visible=false; e.Name.Visible=false; e.Dist.Visible=false
            e.HpBG.Visible=false; e.Hp.Visible=false; continue
        end

        -- BOX
        if S.ESP.Box then
            local ok,x1,y1,x2,y2=getBox(root)
            if ok then
                local segs={{Vector2.new(x1,y1),Vector2.new(x2,y1)},
                            {Vector2.new(x1,y2),Vector2.new(x2,y2)},
                            {Vector2.new(x1,y1),Vector2.new(x1,y2)},
                            {Vector2.new(x2,y1),Vector2.new(x2,y2)}}
                for i,s in ipairs(segs) do
                    e.Box[i].From=s[1]; e.Box[i].To=s[2]
                    e.Box[i].Color=C.espBox; e.Box[i].Visible=true
                end
                if S.ESP.Name then
                    e.Name.Position=Vector2.new((x1+x2)/2,y1-16)
                    e.Name.Text=p.Name; e.Name.Color=C.white; e.Name.Visible=true
                else e.Name.Visible=false end
                if S.ESP.Distance then
                    e.Dist.Position=Vector2.new((x1+x2)/2,y2+3)
                    e.Dist.Text=string.format("%.0fm",dist)
                    e.Dist.Color=C.accent; e.Dist.Visible=true
                else e.Dist.Visible=false end
                if S.ESP.HealthBar then
                    local hp,mhp=getHP(p)
                    local r=math.clamp(hp/math.max(mhp,1),0,1)
                    local bx=x1-5
                    e.HpBG.From=Vector2.new(bx,y1); e.HpBG.To=Vector2.new(bx,y2); e.HpBG.Visible=true
                    e.Hp.From=Vector2.new(bx,y2); e.Hp.To=Vector2.new(bx,y2-(y2-y1)*r)
                    local gray=math.floor(80+r*175)
                    e.Hp.Color=Color3.fromRGB(gray,gray,gray); e.Hp.Visible=true
                else e.HpBG.Visible=false; e.Hp.Visible=false end
            else
                for _,l in ipairs(e.Box) do l.Visible=false end
                e.Name.Visible=false; e.Dist.Visible=false; e.HpBG.Visible=false; e.Hp.Visible=false
            end
        else
            for _,l in ipairs(e.Box) do l.Visible=false end
            e.Name.Visible=false; e.HpBG.Visible=false; e.Hp.Visible=false
        end

        -- TRACER
        if S.ESP.Lines then
            local sp,on,depth=w2s(root.Position)
            if on and depth>0 then
                local vs=Camera.ViewportSize
                e.Tracer.From=Vector2.new(vs.X/2,vs.Y); e.Tracer.To=Vector2.new(sp.X,sp.Y)
                e.Tracer.Color=C.espLine; e.Tracer.Visible=true
            else e.Tracer.Visible=false end
        else e.Tracer.Visible=false end
    end
end

-- ══════════════════════════════════════════════════════════════
--  FLY
-- ══════════════════════════════════════════════════════════════
local flyConn,flyBV,flyBG,flying=nil,nil,nil,false
local function startFly()
    flying=true
    local char=LP.Character; if not char then return end
    local root=char:FindFirstChild("HumanoidRootPart"); if not root then return end
    local hum=char:FindFirstChildOfClass("Humanoid"); if hum then hum.PlatformStand=true end
    flyBV=Instance.new("BodyVelocity"); flyBV.MaxForce=Vector3.new(1e9,1e9,1e9); flyBV.Velocity=Vector3.zero; flyBV.Parent=root
    flyBG=Instance.new("BodyGyro"); flyBG.MaxTorque=Vector3.new(1e9,1e9,1e9); flyBG.D=100; flyBG.Parent=root
    flyConn=RunService.RenderStepped:Connect(function()
        if not flying then return end
        local cf=Camera.CFrame; local mv=Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.W) then mv+=cf.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then mv-=cf.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then mv-=cf.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then mv+=cf.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then mv+=Vector3.new(0,1,0) end
        if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then mv-=Vector3.new(0,1,0) end
        flyBV.Velocity=mv.Magnitude>0 and mv.Unit*S.Fly.Speed or Vector3.zero
        flyBG.CFrame=cf
    end)
end
local function stopFly()
    flying=false
    if flyConn then flyConn:Disconnect() end
    if flyBV then flyBV:Destroy() end
    if flyBG then flyBG:Destroy() end
    local hum=getHum(LP); if hum then hum.PlatformStand=false end
end

UIS.JumpRequest:Connect(function()
    if S.InfJump.Enabled then local hum=getHum(LP); if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end end
end)

RunService.Stepped:Connect(function()
    if S.NoClip.Enabled then
        local char=LP.Character; if not char then return end
        for _,p in ipairs(char:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide=false end end
    end
end)

local origB=Lighting.Brightness; local origA=Lighting.Ambient; local origO=Lighting.OutdoorAmbient
local function setFB(on)
    if on then Lighting.Brightness=2; Lighting.Ambient=Color3.fromRGB(178,178,178); Lighting.OutdoorAmbient=Color3.fromRGB(178,178,178)
    else Lighting.Brightness=origB; Lighting.Ambient=origA; Lighting.OutdoorAmbient=origO end
end

local afkConn
local function setAFK(on)
    if afkConn then afkConn:Disconnect(); afkConn=nil end
    if on then
        afkConn=RunService.Heartbeat:Connect(function()
            local root=getRoot(LP); if root then root.CFrame=root.CFrame*CFrame.Angles(0,math.rad(0.001),0) end
        end)
    end
end

local function applySpeed() local h=getHum(LP); if h then h.WalkSpeed=S.Speed.Enabled and S.Speed.Value or 16 end end
local function applyJump()  local h=getHum(LP); if h then h.JumpPower=S.Jump.Enabled and S.Jump.Value or 50 end end

LP.CharacterAdded:Connect(function()
    task.wait(0.5); applySpeed(); applyJump()
    if S.Fly.Enabled then startFly() end
end)

RunService.RenderStepped:Connect(function() updateESP(); doAimbot() end)

-- ══════════════════════════════════════════════════════════════
--  GUI
-- ══════════════════════════════════════════════════════════════
local SG=Instance.new("ScreenGui")
SG.Name="MubbleHUB"; SG.ResetOnSpawn=false
SG.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
SG.Parent=game:GetService("CoreGui")

-- ── JANELA PRINCIPAL ──────────────────────────────────────────
local Main=Instance.new("Frame")
Main.Size=UDim2.new(0,380,0,0)          -- altura via AutomaticSize
Main.AutomaticSize=Enum.AutomaticSize.Y
Main.Position=UDim2.new(0.5,-190,0.5,-260)
Main.BackgroundColor3=C.bg0
Main.BackgroundTransparency=1           -- começa invisível (anim abertura)
Main.BorderSizePixel=0; Main.Parent=SG
Instance.new("UICorner",Main).CornerRadius=UDim.new(0,10)
local mainStroke=Instance.new("UIStroke",Main)
mainStroke.Color=C.border; mainStroke.Thickness=1

local mainList=Instance.new("UIListLayout")
mainList.SortOrder=Enum.SortOrder.LayoutOrder
mainList.Parent=Main

-- Animação de abertura
task.defer(function()
    tween(Main,0.4,{BackgroundTransparency=0})
    Main.Position=UDim2.new(0.5,-190,0.5,-280)
    tween(Main,0.4,{Position=UDim2.new(0.5,-190,0.5,-260)})
end)

-- ── HEADER ─────────────────────────────────────────────────────
local Hdr=Instance.new("Frame")
Hdr.Size=UDim2.new(1,0,0,44)
Hdr.BackgroundColor3=C.bg1
Hdr.BorderSizePixel=0; Hdr.LayoutOrder=0; Hdr.Parent=Main
Instance.new("UICorner",Hdr).CornerRadius=UDim.new(0,10)

-- Linha decorativa pulsando no topo do header
local topLine=Instance.new("Frame")
topLine.Size=UDim2.new(0,60,0,2)
topLine.Position=UDim2.new(0.5,-30,0,0)
topLine.BackgroundColor3=C.white
topLine.BorderSizePixel=0; topLine.Parent=Hdr
Instance.new("UICorner",topLine).CornerRadius=UDim.new(1,0)

-- Animação pulsante da linha
task.spawn(function()
    while true do
        tween(topLine,0.8,{Size=UDim2.new(0,120,0,2),Position=UDim2.new(0.5,-60,0,0),BackgroundTransparency=0})
        task.wait(0.85)
        tween(topLine,0.8,{Size=UDim2.new(0,40,0,2),Position=UDim2.new(0.5,-20,0,0),BackgroundTransparency=0.5})
        task.wait(0.85)
    end
end)

local HTitle=Instance.new("TextLabel")
HTitle.Size=UDim2.new(1,-50,1,0); HTitle.Position=UDim2.new(0,14,0,0)
HTitle.BackgroundTransparency=1; HTitle.Text="Mubble HUB"
HTitle.TextColor3=C.white; HTitle.TextSize=17
HTitle.Font=Enum.Font.GothamBold
HTitle.TextXAlignment=Enum.TextXAlignment.Left; HTitle.Parent=Hdr

local HVer=Instance.new("TextLabel")
HVer.Size=UDim2.new(0,60,0,14); HVer.Position=UDim2.new(0,14,0,30)
HVer.BackgroundTransparency=1; HVer.Text="v4.0 | Project Delta"
HVer.TextColor3=C.muted; HVer.TextSize=9
HVer.Font=Enum.Font.Gotham
HVer.TextXAlignment=Enum.TextXAlignment.Left; HVer.Parent=Hdr

local MinBtn=Instance.new("TextButton")
MinBtn.Size=UDim2.new(0,24,0,24); MinBtn.Position=UDim2.new(1,-34,0.5,-12)
MinBtn.BackgroundColor3=C.bg2
MinBtn.Text="—"; MinBtn.TextColor3=C.accent
MinBtn.TextSize=13; MinBtn.Font=Enum.Font.GothamBold
MinBtn.BorderSizePixel=0; MinBtn.Parent=Hdr
Instance.new("UICorner",MinBtn).CornerRadius=UDim.new(0,6)
Instance.new("UIStroke",MinBtn).Color=C.border

-- Hover animado no botão
MinBtn.MouseEnter:Connect(function() tween(MinBtn,0.15,{BackgroundColor3=C.dim}) end)
MinBtn.MouseLeave:Connect(function() tween(MinBtn,0.15,{BackgroundColor3=C.bg2}) end)

-- ── SCROLL ─────────────────────────────────────────────────────
local Scroll=Instance.new("ScrollingFrame")
Scroll.Size=UDim2.new(1,0,0,460)
Scroll.BackgroundTransparency=1
Scroll.ScrollBarThickness=2
Scroll.ScrollBarImageColor3=C.dim
Scroll.CanvasSize=UDim2.new(0,0,0,0)
Scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y
Scroll.LayoutOrder=1; Scroll.Parent=Main

local SList=Instance.new("UIListLayout")
SList.Padding=UDim.new(0,4); SList.Parent=Scroll

local SPad=Instance.new("UIPadding")
SPad.PaddingLeft=UDim.new(0,10); SPad.PaddingRight=UDim.new(0,10)
SPad.PaddingTop=UDim.new(0,8); SPad.PaddingBottom=UDim.new(0,8); SPad.Parent=Scroll

-- ── COMPONENTES ────────────────────────────────────────────────
local function mkSec(name)
    local f=Instance.new("Frame")
    f.Size=UDim2.new(1,0,0,22); f.BackgroundColor3=C.bg2
    f.BorderSizePixel=0; f.Parent=Scroll
    Instance.new("UICorner",f).CornerRadius=UDim.new(0,5)
    Instance.new("UIStroke",f).Color=C.border
    local l=Instance.new("TextLabel")
    l.Size=UDim2.new(1,-10,1,0); l.Position=UDim2.new(0,10,0,0)
    l.BackgroundTransparency=1; l.Text=name
    l.TextColor3=C.accent; l.TextSize=11; l.Font=Enum.Font.GothamBold
    l.TextXAlignment=Enum.TextXAlignment.Left; l.Parent=f
end

local function mkToggle(txt, def, cb)
    local f=Instance.new("Frame")
    f.Size=UDim2.new(1,0,0,32); f.BackgroundColor3=C.bg1
    f.BorderSizePixel=0; f.Parent=Scroll
    Instance.new("UICorner",f).CornerRadius=UDim.new(0,8)

    local l=Instance.new("TextLabel")
    l.Size=UDim2.new(1,-52,1,0); l.Position=UDim2.new(0,10,0,0)
    l.BackgroundTransparency=1; l.Text=txt
    l.TextColor3=C.accent; l.TextSize=12; l.Font=Enum.Font.Gotham
    l.TextXAlignment=Enum.TextXAlignment.Left; l.Parent=f

    local bg=Instance.new("Frame")
    bg.Size=UDim2.new(0,38,0,17); bg.Position=UDim2.new(1,-46,0.5,-8.5)
    bg.BackgroundColor3=def and C.accent or C.dim
    bg.BorderSizePixel=0; bg.Parent=f
    Instance.new("UICorner",bg).CornerRadius=UDim.new(1,0)

    local knob=Instance.new("Frame")
    knob.Size=UDim2.new(0,12,0,12)
    knob.Position=def and UDim2.new(1,-15,0.5,-6) or UDim2.new(0,3,0.5,-6)
    knob.BackgroundColor3=def and C.bg0 or C.muted
    knob.BorderSizePixel=0; knob.Parent=bg
    Instance.new("UICorner",knob).CornerRadius=UDim.new(1,0)

    local state=def
    local btn=Instance.new("TextButton")
    btn.Size=UDim2.new(1,0,1,0); btn.BackgroundTransparency=1; btn.Text=""; btn.Parent=f

    -- Hover no frame
    btn.MouseEnter:Connect(function() tween(f,0.12,{BackgroundColor3=C.bg2}) end)
    btn.MouseLeave:Connect(function() tween(f,0.12,{BackgroundColor3=C.bg1}) end)

    btn.MouseButton1Click:Connect(function()
        state=not state
        tween(bg,0.2,{BackgroundColor3=state and C.accent or C.dim})
        tween(knob,0.2,{Position=state and UDim2.new(1,-15,0.5,-6) or UDim2.new(0,3,0.5,-6),
                         BackgroundColor3=state and C.bg0 or C.muted})
        -- Flash de feedback
        tween(f,0.08,{BackgroundColor3=C.dim})
        task.delay(0.1,function() tween(f,0.15,{BackgroundColor3=C.bg1}) end)
        cb(state)
    end)
    return f
end

local function mkSlider(txt, min, max, def, cb)
    local f=Instance.new("Frame")
    f.Size=UDim2.new(1,0,0,46); f.BackgroundColor3=C.bg1
    f.BorderSizePixel=0; f.Parent=Scroll
    Instance.new("UICorner",f).CornerRadius=UDim.new(0,8)

    local l=Instance.new("TextLabel")
    l.Size=UDim2.new(0.65,0,0,22); l.Position=UDim2.new(0,10,0,2)
    l.BackgroundTransparency=1; l.Text=txt
    l.TextColor3=C.accent; l.TextSize=12; l.Font=Enum.Font.Gotham
    l.TextXAlignment=Enum.TextXAlignment.Left; l.Parent=f

    local vl=Instance.new("TextLabel")
    vl.Size=UDim2.new(0.35,-10,0,22); vl.Position=UDim2.new(0.65,0,0,2)
    vl.BackgroundTransparency=1; vl.Text=tostring(def)
    vl.TextColor3=C.white; vl.TextSize=12; vl.Font=Enum.Font.GothamBold
    vl.TextXAlignment=Enum.TextXAlignment.Right; vl.Parent=f

    local track=Instance.new("Frame")
    track.Size=UDim2.new(1,-20,0,3); track.Position=UDim2.new(0,10,0,32)
    track.BackgroundColor3=C.dim
    track.BorderSizePixel=0; track.Parent=f
    Instance.new("UICorner",track).CornerRadius=UDim.new(1,0)

    local fill=Instance.new("Frame")
    fill.Size=UDim2.new((def-min)/(max-min),0,1,0)
    fill.BackgroundColor3=C.accent
    fill.BorderSizePixel=0; fill.Parent=track
    Instance.new("UICorner",fill).CornerRadius=UDim.new(1,0)

    -- Thumb
    local thumb=Instance.new("Frame")
    thumb.Size=UDim2.new(0,10,0,10); thumb.AnchorPoint=Vector2.new(0.5,0.5)
    thumb.Position=UDim2.new((def-min)/(max-min),0,0.5,0)
    thumb.BackgroundColor3=C.white; thumb.BorderSizePixel=0; thumb.Parent=track
    Instance.new("UICorner",thumb).CornerRadius=UDim.new(1,0)

    local drag=false
    track.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then drag=true end end)
    track.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then drag=false end end)
    UIS.InputChanged:Connect(function(i)
        if drag and i.UserInputType==Enum.UserInputType.MouseMovement then
            local r=math.clamp((i.Position.X-track.AbsolutePosition.X)/track.AbsoluteSize.X,0,1)
            local v=math.floor(min+(max-min)*r)
            fill.Size=UDim2.new(r,0,1,0)
            thumb.Position=UDim2.new(r,0,0.5,0)
            vl.Text=tostring(v); cb(v)
        end
    end)
    return f
end

-- ── SEÇÕES ─────────────────────────────────────────────────────
mkSec("  TARGET INFO")
mkToggle("Target Info (mira)", true, function(v) S.TargetInfo.Enabled=v end)

mkSec("  ESP")
mkToggle("ESP Ativado", false, function(v) S.ESP.Enabled=v end)
mkToggle("Box", true, function(v) S.ESP.Box=v end)
mkToggle("Tracers", true, function(v) S.ESP.Lines=v end)
mkToggle("Distância (M)", true, function(v) S.ESP.Distance=v end)
mkToggle("Barra de Vida", true, function(v) S.ESP.HealthBar=v end)
mkToggle("Nome", true, function(v) S.ESP.Name=v end)
mkSlider("Distância Máxima (M)", 500, 5000, 5000, function(v) S.ESP.MaxDist=v end)

mkSec("  AIMBOT")
mkToggle("Aimbot (segurar Q)", false, function(v) S.Aimbot.Enabled=v end)
mkSlider("FOV", 10, 360, 120, function(v) S.Aimbot.Fov=v end)
mkSlider("Suavidade (×10)", 1, 10, 2, function(v) S.Aimbot.Smooth=v/10 end)

mkSec("  MOVIMENTO")
mkToggle("Fly  (WASD + Space/Shift)", false, function(v) S.Fly.Enabled=v; if v then startFly() else stopFly() end end)
mkSlider("Fly Speed", 10, 300, 60, function(v) S.Fly.Speed=v end)
mkToggle("WalkSpeed", false, function(v) S.Speed.Enabled=v; applySpeed() end)
mkSlider("WalkSpeed", 16, 300, 60, function(v) S.Speed.Value=v; if S.Speed.Enabled then applySpeed() end end)
mkToggle("JumpPower", false, function(v) S.Jump.Enabled=v; applyJump() end)
mkSlider("JumpPower", 50, 500, 100, function(v) S.Jump.Value=v; if S.Jump.Enabled then applyJump() end end)
mkToggle("Infinite Jump", false, function(v) S.InfJump.Enabled=v end)

mkSec("  MISC")
mkToggle("NoClip", false, function(v) S.NoClip.Enabled=v end)
mkToggle("FullBright", false, function(v) S.FullBright.Enabled=v; setFB(v) end)
mkToggle("Anti-AFK", false, function(v) S.AntiAFK.Enabled=v; setAFK(v) end)

-- ══════════════════════════════════════════════════════════════
--  TARGET INFO PANEL
-- ══════════════════════════════════════════════════════════════
local TIP=Instance.new("Frame")
TIP.Size=UDim2.new(0,220,0,10)
TIP.Position=UDim2.new(1,-240,0.5,-100)
TIP.BackgroundColor3=C.bg0
TIP.BackgroundTransparency=1  -- começa oculto
TIP.BorderSizePixel=0
TIP.AutomaticSize=Enum.AutomaticSize.Y
TIP.Visible=false; TIP.Parent=SG
Instance.new("UICorner",TIP).CornerRadius=UDim.new(0,8)
local tipStroke=Instance.new("UIStroke",TIP); tipStroke.Color=C.border; tipStroke.Thickness=1

local TList=Instance.new("UIListLayout"); TList.Padding=UDim.new(0,2); TList.Parent=TIP
local TPad=Instance.new("UIPadding")
TPad.PaddingLeft=UDim.new(0,10); TPad.PaddingRight=UDim.new(0,10)
TPad.PaddingTop=UDim.new(0,8); TPad.PaddingBottom=UDim.new(0,8); TPad.Parent=TIP

local function tiRow(key, col)
    local row=Instance.new("Frame")
    row.Size=UDim2.new(1,0,0,15); row.BackgroundTransparency=1; row.Parent=TIP
    local k=Instance.new("TextLabel")
    k.Size=UDim2.new(0.44,0,1,0); k.BackgroundTransparency=1
    k.Text=key; k.TextColor3=C.muted; k.TextSize=11
    k.Font=Enum.Font.Gotham; k.TextXAlignment=Enum.TextXAlignment.Left; k.Parent=row
    local v=Instance.new("TextLabel")
    v.Size=UDim2.new(0.56,0,1,0); v.Position=UDim2.new(0.44,0,0,0)
    v.BackgroundTransparency=1; v.Text="—"
    v.TextColor3=col or C.white; v.TextSize=11
    v.Font=Enum.Font.GothamBold; v.TextXAlignment=Enum.TextXAlignment.Left; v.Parent=row
    return v
end

local function tiSep()
    local s=Instance.new("Frame"); s.Size=UDim2.new(1,0,0,1)
    s.BackgroundColor3=C.dim; s.BorderSizePixel=0; s.Parent=TIP
end

local function tiHead(txt)
    local l=Instance.new("TextLabel"); l.Size=UDim2.new(1,0,0,16); l.BackgroundTransparency=1
    l.Text=txt; l.TextColor3=C.accent; l.TextSize=10
    l.Font=Enum.Font.GothamBold; l.TextXAlignment=Enum.TextXAlignment.Center; l.Parent=TIP
end

tiHead("TARGET INFO")
tiSep()
local rName   = tiRow("Nome:",   C.white)
local rHP     = tiRow("Vida:",   C.accent)
local rDist   = tiRow("Dist:",   C.muted)
local rWeapon = tiRow("Arma:",   C.white)
tiSep()
tiHead("INVENTÁRIO")
tiSep()
local lootRows={}
for i=1,8 do
    local l=Instance.new("TextLabel"); l.Size=UDim2.new(1,0,0,13); l.BackgroundTransparency=1
    l.Text=""; l.TextColor3=C.accent; l.TextSize=10
    l.Font=Enum.Font.Gotham; l.TextXAlignment=Enum.TextXAlignment.Left
    l.Visible=false; l.Parent=TIP; lootRows[i]=l
end

-- Animação de entrada/saída do painel
local tipVisible = false
local function showTIP(show)
    if show == tipVisible then return end
    tipVisible = show
    if show then
        TIP.Visible=true
        TIP.BackgroundTransparency=1
        tween(TIP,0.2,{BackgroundTransparency=0})
    else
        tween(TIP,0.15,{BackgroundTransparency=1})
        task.delay(0.16,function() TIP.Visible=false end)
    end
end

RunService.RenderStepped:Connect(function()
    if not S.TargetInfo.Enabled then showTIP(false); return end
    local target=getAimed()
    if not target then showTIP(false); return end
    showTIP(true)

    local hp,mhp=getHP(target)
    local weapon=getWeapon(target)
    local items=getAllItems(target)
    local myRoot=getRoot(LP); local tRoot=getRoot(target)
    local dist=myRoot and tRoot and math.floor((myRoot.Position-tRoot.Position).Magnitude) or 0
    local hpRatio=hp/math.max(mhp,1)

    rName.Text=target.Name
    rHP.Text=string.format("%d / %d",hp,mhp)
    local g=math.floor(80+hpRatio*175); rHP.TextColor3=Color3.fromRGB(g,g,g)
    rDist.Text=dist.."m"
    rWeapon.Text=weapon

    for i,lbl in ipairs(lootRows) do
        if items[i] then lbl.Text="  "..items[i]; lbl.Visible=true
        else lbl.Text=""; lbl.Visible=false end
    end
end)

-- ══════════════════════════════════════════════════════════════
--  DRAG
-- ══════════════════════════════════════════════════════════════
local function makeDraggable(handle, frame)
    local drag,dStart,dPos=false,nil,nil
    handle.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 then drag=true;dStart=i.Position;dPos=frame.Position end
    end)
    handle.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then drag=false end end)
    UIS.InputChanged:Connect(function(i)
        if drag and i.UserInputType==Enum.UserInputType.MouseMovement then
            local d=i.Position-dStart
            frame.Position=UDim2.new(dPos.X.Scale,dPos.X.Offset+d.X,dPos.Y.Scale,dPos.Y.Offset+d.Y)
        end
    end)
end

makeDraggable(Hdr, Main)
makeDraggable(TIP, TIP)

-- ══════════════════════════════════════════════════════════════
--  MINIMIZAR (com animação)
-- ══════════════════════════════════════════════════════════════
local minimized=false
MinBtn.MouseButton1Click:Connect(function()
    minimized=not minimized
    MinBtn.Text=minimized and "+" or "—"
    if minimized then
        tween(Scroll,0.25,{Size=UDim2.new(1,0,0,0)})
        task.delay(0.26,function() Scroll.Visible=false end)
    else
        Scroll.Visible=true
        Scroll.Size=UDim2.new(1,0,0,0)
        tween(Scroll,0.25,{Size=UDim2.new(1,0,0,460)})
    end
end)

-- ══════════════════════════════════════════════════════════════
--  NOTIFICAÇÃO DE CARREGAMENTO
-- ══════════════════════════════════════════════════════════════
task.spawn(function()
    local notif=Instance.new("Frame")
    notif.Size=UDim2.new(0,200,0,36)
    notif.Position=UDim2.new(0.5,-100,1,10)  -- começa fora da tela
    notif.BackgroundColor3=C.bg1
    notif.BorderSizePixel=0; notif.Parent=SG
    Instance.new("UICorner",notif).CornerRadius=UDim.new(0,8)
    Instance.new("UIStroke",notif).Color=C.border
    local nl=Instance.new("TextLabel")
    nl.Size=UDim2.new(1,0,1,0); nl.BackgroundTransparency=1
    nl.Text="Mubble HUB carregado ✓"
    nl.TextColor3=C.white; nl.TextSize=12; nl.Font=Enum.Font.GothamBold
    nl.TextXAlignment=Enum.TextXAlignment.Center; nl.Parent=notif

    -- Sobe
    tween(notif,0.3,{Position=UDim2.new(0.5,-100,1,-50)})
    task.wait(2.5)
    -- Desce
    tween(notif,0.3,{Position=UDim2.new(0.5,-100,1,10),BackgroundTransparency=1})
    task.wait(0.35)
    notif:Destroy()
end)

print("[Mubble HUB v4.0] Carregado — Project Delta ✓")