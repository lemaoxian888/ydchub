--loadstring(game:HttpGet("https://pastefy.app/pDhoQmem/raw"))()

local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local RepStorage   = game:GetService("ReplicatedStorage")
local UIS          = game:GetService("UserInputService")
local Workspace    = game:GetService("Workspace")
local Debris       = game:GetService("Debris")
local CoreGui      = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local LocalPlayer  = Players.LocalPlayer
local Camera       = Workspace.CurrentCamera
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
  local previous = Camera
  Camera = Workspace.CurrentCamera
  local effect = previous and previous:FindFirstChild("CATColorCorr")
  if effect then effect:Destroy() end
end)
local ClientAPI = {}
function ClientAPI.State()
  return getrenv()._G
end
function ClientAPI.Stats()
  local api = ClientAPI.State()
  if type(api.GVF) ~= "function" then return nil end
  return api.GVF()
end
function ClientAPI.Gun(tool)
  if not ClientAPI.LoadGun then
    local modules = RepStorage:FindFirstChild("NewModules")
    local shared = modules and modules:FindFirstChild("Shared")
    local extensions = shared and shared:FindFirstChild("Extensions")
    local loader = extensions and extensions:FindFirstChild("LoadGun")
    if not loader then return nil end
    ClientAPI.LoadGun = require(loader)
  end
  local registry = getupvalue(ClientAPI.LoadGun, 1)
  if type(registry) ~= "table" then return nil end
  local record = rawget(registry, tool)
  local controller = record and record.gun
  if not controller or controller.Tool ~= tool or type(controller.Reload) ~= "function" then return nil end
  return controller
end
function ClientAPI.Invoke(remote, timeout, active, ...)
  local args = table.pack(...)
  local results, done = nil, false
  local worker = task.spawn(function()
    results = table.pack(remote:InvokeServer(table.unpack(args, 1, args.n)))
    done = true
  end)
  local deadline = os.clock() + timeout
  while not done and os.clock() < deadline and (not active or active()) do task.wait(0.03) end
  if not done then
    if coroutine.status(worker) ~= "dead" then task.cancel(worker) end
    return false
  end
  return true, table.unpack(results, 1, results.n)
end
function ClientAPI.Config(tool)
  if not tool or not tool:FindFirstChild("Config") then return nil end
  if not ClientAPI.GetConfig then
    local modules = RepStorage:FindFirstChild("NewModules")
    local shared = modules and modules:FindFirstChild("Shared")
    local extensions = shared and shared:FindFirstChild("Extensions")
    local configModule = extensions and extensions:FindFirstChild("GetConfig")
    if not configModule then return nil end
    ClientAPI.GetConfig = require(configModule)
  end
  return ClientAPI.GetConfig(tool, true)
end

local function FindGameRemote(name, timeout)
  local deadline = os.clock() + (timeout or 10)
  repeat
    local remote = RepStorage:FindFirstChild(name, true)
    if remote then
      return remote
    end
    task.wait(0.25)
  until os.clock() >= deadline
  return nil
end

local GN_S = FindGameRemote("GNX_S", 10)
local ZF_H = FindGameRemote("ZFKLF__H", 10)
local GN_R = FindGameRemote("GNX_R", 10)

if not GN_S or not ZF_H then
  error("游戏事件未找到：请确认已进入正确的犯罪游戏服务器，且 GNX_S / ZFKLF__H 已加载。")
end

local windSource = game:HttpGet("https://raw.githubusercontent.com/LumiereSeren/UI/refs/heads/main/cyyWind.lua")
local function patchWindSource(source, oldText, newText)
    local first, last = string.find(source, oldText, 1, true)
    if not first then return source end
    return string.sub(source, 1, first - 1) .. newText .. string.sub(source, last + 1)
end
windSource = patchWindSource(windSource, 'Position=UDim2.new(1,-29,0,56)', 'Position=UDim2.new(0,12,0,12)')
local function patchWindPattern(source, pattern, replacement)
    return (string.gsub(source, pattern, replacement, 1))
end
windSource = patchWindPattern(windSource, 'HorizontalAlignment="Center",%s*SortOrder="LayoutOrder",%s*VerticalAlignment="Bottom",%s*Padding=UDim.new%(0,8%)', 'HorizontalAlignment="Center",SortOrder="LayoutOrder",VerticalAlignment="Top",Padding=UDim.new(0,8)')
windSource = patchWindPattern(windSource, 'Size=UDim2.new%(0,0,1,0%),%s*BackgroundTransparency=%.95', 'Position=UDim2.new(0,0,1,-3),Size=UDim2.new(0,0,0,3),BackgroundTransparency=.05')
windSource = patchWindPattern(windSource, 'e%(m,h.Duration,{Size=UDim2.new%(1,0,1,0%)%s*}', 'e(m,h.Duration,{Size=UDim2.new(1,0,0,3)}')
local WindUI = loadstring(windSource)()
if not WindUI then error("WindUI 加载失败") end
local Options = {}
local Toggles = {}
local Library = {}
function Library:Notify(...)
    local args = {...}
    pcall(function()
        if WindUI.Notify then WindUI:Notify(unpack(args)) end
    end)
end

local DoTweak_fn = nil
local DT_ScanNext = 0
local RB_State, RF_State, AutoReload, DownCheck   = false, false, false, false
local Debug_Rays = false
local TargetMode, HitSoundSelection = "Near", "None"
local Origin_Radius, Hit_Radius                   = 18.50, 23.50
local Origin_Scans, Hit_Scans                     = 24, 24
local ScanRate                                    = 14
local Last_Shot, Valid_Pair, Locked_Path          = 0, nil, nil
local WB = {LastScan=0, Cached=false, Toggle=false, Threshold=0.5, Round=0}
local NoFallEnabled                               = false
local NR = {Enabled=false, Conns={}, OrigVals={}, Cache={}, RecoilVal=0}

local RS_Values = RepStorage:FindFirstChild("Values")
local function ServerTickValue()
  local v = RS_Values and RS_Values:FindFirstChild("ServerTick")
  return v and v.Value or 0
end
local function GunToken()
  return ServerTickValue() - 28951
end
local function MeleeToken(salt)
  return ServerTickValue() - (salt or 38506)
end
local RB_KeySeq = 0
local function MakeShotKey()
  RB_KeySeq = RB_KeySeq + 1
  local s = ""
  for i = 1, 30 do s = s .. string.char(math.random(65, 122)) end
  return s .. tostring(RB_KeySeq)
end

local WV = {
WV_Dirty = false,
LightingModeEnabled=false, LightingMode="ShadowMap",
WorldTimeEnabled=false, WorldTime=12,
AmbientEnabled=false, AmbientColor=Color3.fromRGB(255,255,255), OutdoorAmbientColor=Color3.fromRGB(255,255,255),
AtmosphereEnabled=false, AtmoColor=Color3.fromRGB(255,255,255), AtmoDecay=Color3.fromRGB(120,120,120),
AtmoHaze=1, AtmoGlare=10, AtmoDensity=0.35, AtmoOffset=0,
WeatherEnabled=false, WeatherType="Rain", WeatherColor=Color3.fromRGB(255,255,255), WeatherRate=600,
SkyboxEnabled=false, SkyboxType="Black Storm",
BGSoundEnabled=false, BGSoundTrack="Night", BGSoundVolume=25,
}
local WV_Lit  = game:GetService("Lighting")
WV.LightingProfiles = {Compatibility = 0.16, ShadowMap = 0.08, Voxel = 0.12, Future = 0.05}
function WV.ApplyLightingMode()
  local brightness = WV.LightingModeEnabled and WV.LightingProfiles[WV.LightingMode] or nil
  local effect = WV.LightingEffect
  if brightness == nil then
    if effect then effect:Destroy(); WV.LightingEffect = nil end
    return
  end
  if not effect or effect.Parent ~= WV_Lit then
    if effect then effect:Destroy() end
    effect = Instance.new("ColorCorrectionEffect")
    effect.Name = "RbLocalBrightness"
    effect.Brightness = brightness
    effect.Parent = WV_Lit
    WV.LightingEffect = effect
  elseif effect.Brightness ~= brightness then
    effect.Brightness = brightness
  end
end
WV.WorldActive = {}
local WV_Skyboxes = {
["Stormy"]     ={Up="18703232671",Bk="18703245834",Lf="18703237556",Dn="18703243349",Ft="18703240532",Rt="18703235430"},
["Blue Space"] ={Up="15536117282",Bk="15536110634",Lf="15536114370",Dn="15536112543",Ft="15536116141",Rt="15536118762"},
["Pink"]       ={Up="12216108877",Bk="12216109205",Lf="12216110170",Dn="12216109875",Ft="12216109489",Rt="12216110471"},
["Black Storm"]={Up="15502511911",Bk="15502511288",Lf="15502507918",Dn="15502508460",Ft="15502510289",Rt="15502509398"},
["Realistic"]  ={Up="653719321",  Bk="653719502",  Lf="653719190",  Dn="653718790",  Ft="653719067",  Rt="653718931"},
}
local WV_Sounds = {
["Windy Winter"]="rbxassetid://6046340391", ["Light Rain"]="rbxassetid://18862087062",
["Thunderstorm"]="rbxassetid://4305545740", ["Night"]="rbxassetid://179507208", ["Day"]="rbxassetid://6189453706",
}
local WV_BGSound = Instance.new("Sound", CoreGui); WV_BGSound.Looped=true
local WV_WeatherPart = Instance.new("Part")
WV_WeatherPart.Size=Vector3.new(40,40,85); WV_WeatherPart.Anchored=true
WV_WeatherPart.CanCollide=false; WV_WeatherPart.Transparency=1
local WV_Emitter = Instance.new("ParticleEmitter", WV_WeatherPart)
WV_Emitter.EmissionDirection=Enum.NormalId.Bottom
WV_Emitter.Orientation=Enum.ParticleOrientation.FacingCameraWorldUp

local SA = {
Enabled=false, HitChance=100, WallCheck=true,
TargetPart="Head", IsRandom=false,
RandomParts={"Head","Torso","Left Arm","Right Arm","Left Leg","Right Leg"},
RandomIdx=1, RandomTimer=0,
VisualizeEvent=nil, DamageEvent=nil,
FOV_Visible=false, FOV_Radius=100, FOV_Sides=16,
FOV_Color=Color3.fromRGB(255,0,0), FOV_PositionMode="Center",
FOV_SpinEnabled=false, FOV_SpinSpeed=50,
FOV_Rotation=0,
}

local SilkscreenFont = Font.new("rbxassetid://12187371840")
local CONFIG = {
Rate_Active = 1/8, Rate_Idle = 1, ContentRate = 1/10,
StrokeThickness = 0.8,
DistOffset = Vector3.new(0, -5.5, 0),
NameOffset = Vector3.new(0, 5, 0),
VelocityThreshold = 0.5,
}

local NametagEnabled, DistanceEnabled, HealthEnabled = false, false, false
local LastVisualUpdate, LastContentUpdate         = 0, 0
local InfStaminaEnabled, InfStaminaConnection, InfStaminaScan     = false, nil, nil
local TR = {Enabled=false, Size=1, Color=Color3.fromRGB(255,255,255), Alpha=0}
local HitLogEnabled                               = false

local HeadMode, HandsModSelection                 = nil, nil
local OriginalNeckC0, OriginalNeckC1              = nil, nil
local HeadYaw, HeadRotSpeed, HeadYawTime          = 0, 30, 0
local HeadCustomYaw                               = 0

local Invis_Enabled, Invis_Track, Invis_SavedCF  = false, nil, nil
local PoseState = {Root = nil, RealCF = nil, RealVelocity = nil, RealAngularVelocity = nil}
local Invis_Anim = Instance.new("Animation")
Invis_Anim.AnimationId = "rbxassetid://282574440"

local DS = {
Enabled=false, Visualize=true, TPRate=60,
X=8.5, Y=3, Z=8.5,
LastTPTime=0, LastFFlagTime=0,
CurrentOffset=Vector3.zero, Y_Toggle=false,
AppliedOffset=Vector3.zero,
Model=nil,
}

local LF = {
Enabled=false, SpinSpeed=100, TimePosRatio=0.5,
Track1=nil, Track2=nil, Angle=0,
Anim1=Instance.new("Animation"),
Anim2=Instance.new("Animation"),
}
LF.Anim1.AnimationId = "rbxassetid://215384594"
LF.Anim2.AnimationId = "rbxassetid://68339848"
LF.Rotating = false

function PoseState.Restore()
  local character = LocalPlayer.Character
  local humanoid = character and character:FindFirstChildOfClass("Humanoid")
  if humanoid and LF.Rotating then humanoid.AutoRotate = true; LF.Rotating = false end
  PoseState.Root, PoseState.RealCF = nil, nil
  PoseState.RealVelocity, PoseState.RealAngularVelocity = nil, nil
end

local SafeChamsEnabled, SafeChamsLoop = false, nil
local SC = {APM_Enabled=false, APM_Loop=nil, AUS_Enabled=false, AUS_Loop=nil}
local Pickup = {Busy=false, Generation=0, Prompt=nil, Cooldown=setmetatable({}, {__mode="k"})}
local function ReleaseMoneyPickup(generation)
    if generation ~= Pickup.Generation then return end
    local prompt = Pickup.Prompt
    Pickup.Prompt = nil
    if prompt and prompt.Parent then prompt:InputHoldEnd() end
    Pickup.Busy = false
end
local function PickupMoney(item, event, isActive)
    if not item or not item.Parent or Pickup.Busy or os.clock() < (Pickup.Cooldown[item] or 0) then return false end
    Pickup.Generation = Pickup.Generation + 1
    local generation = Pickup.Generation
    Pickup.Busy = true
    Pickup.Cooldown[item] = os.clock() + 0.8
    task.delay(3, function() ReleaseMoneyPickup(generation) end)
    event:FireServer(item, nil)
    local deadline = os.clock() + 0.3
    while item.Parent and isActive() and os.clock() < deadline do task.wait(0.05) end
    if item.Parent and isActive() then
        local prompt = item:FindFirstChildWhichIsA("ProximityPrompt", true)
        if prompt then
            Pickup.Prompt = prompt
            prompt:InputHoldBegin()
            deadline = os.clock() + math.clamp(prompt.HoldDuration + 0.25, 0.25, 2.25)
            while item.Parent and isActive() and os.clock() < deadline do task.wait(0.05) end
            if prompt.Parent then prompt:InputHoldEnd() end
            if Pickup.Prompt == prompt then Pickup.Prompt = nil end
        end
    end
    ReleaseMoneyPickup(generation)
    return not item.Parent
end

DS.Model = Instance.new("Model")
DS.Model.Name = "FakePosVisual"
do
  local outer = Instance.new("Part")
  outer.Name, outer.Shape  = "Outer", Enum.PartType.Ball
  outer.Size               = Vector3.new(1.5, 1.5, 1.5)
  outer.Color              = Color3.fromRGB(150, 150, 150)
  outer.Transparency       = 0.6
  outer.Material           = Enum.Material.SmoothPlastic
  outer.Anchored           = true
  outer.CanCollide, outer.CanQuery, outer.CanTouch = false, false, false
  outer.Parent             = DS.Model
  
  local inner = Instance.new("Part")
  inner.Name, inner.Shape  = "Inner", Enum.PartType.Ball
  inner.Size               = Vector3.new(0.6, 0.6, 0.6)
  inner.Color              = Color3.fromRGB(0, 255, 0)
  inner.Transparency       = 0
  inner.Material           = Enum.Material.Neon
  inner.Anchored           = true
  inner.CanCollide, inner.CanQuery, inner.CanTouch = false, false, false
  inner.CFrame             = outer.CFrame
  inner.Parent             = DS.Model
  
  local weld = Instance.new("WeldConstraint")
  weld.Part0, weld.Part1, weld.Parent = outer, inner, outer
  DS.Model.PrimaryPart = outer
  
  local hl = Instance.new("Highlight")
  hl.FillTransparency    = 1
  hl.OutlineColor        = Color3.fromRGB(255, 255, 255)
  hl.OutlineTransparency = 0.2
  hl.Parent              = DS.Model
end

local FF_S = {BodyEnabled=false, ToolEnabled=false, Color=Color3.fromRGB(255,255,255), LastSkin=0, BodyProps={}, ToolProps={}}
local TargetList, WhiteList                        = {}, {}

local HitSounds = {
["Skeet"]     = "rbxassetid://5633695679",
["Neverlose"] = "rbxassetid://8726881116",
["Gamesense"] = "rbxassetid://4817809188",
}

local SpeedState, JumpState, SpeedValue, JumpValue = false, false, 33.5, 73
local CurrentHum = nil

local CL = {
Enabled=false, DownCheck=false, TargetOnly=false, AutoPrediction=false, ForceTrack=false,
FOV=170, Power=1, Shake=0.2, Delay=0.1,
TargetParts={"Torso","Left Arm","Right Arm","Left Leg","Right Leg"},
CurrentTarget=nil, LockedPart=nil,
LastSwitchTime=0, ScanTimer=0,
CachedTool=nil, CachedVel=1100,
}


local MA = {
Enabled=false, DownCheck=false, TargetOnly=false,
ShowAnim=true, Distance=20,
TargetPart="Random", LastHit=0, Loop=nil,
Parts={"Head","Torso","Left Arm","Right Arm","Left Leg","Right Leg"},
Remote1=RepStorage:WaitForChild("Events"):WaitForChild("XMHH.2"),
Remote2=RepStorage:WaitForChild("Events"):WaitForChild("XMHH2.2"),
}


local AC_Vals = {
NeckC0 = CFrame.new(0, 0.4, 0.3),
NeckC1 = CFrame.new(0, -0.1, 0.4) * CFrame.Angles(math.rad(90), math.rad(-180), 0),
LShoulder  = CFrame.new(-1, 0.5, 0,  0.020794034, -7.74860382e-07, -0.999783635, -0.98459357,  0.173654854, -0.0204781592,  0.173617214,  0.984806538,  0.00361025333),
RShoulder  = CFrame.new( 1, 0.5, 0,  0.020793736,  1.07288361e-06,  0.999783933,  0.984594166,  0.173652649, -0.0204781592, -0.173615277,  0.984807134,  0.00360971689),
Mag6D      = CFrame.new(0.00922322646, 0.729015231, -1.10657895, 0.999783754, -6.51925802e-09, -0.0207949243, -0.0204789862, 0.173652411, -0.984594107,  0.00361109618,  0.984807014,  0.17361486),
Tool6D     = CFrame.new(0.00922359806, 0.729012489, -1.10657847, 0.999783754, -2.79396772e-09, -0.0207949281, -0.0204789862, 0.173653483, -0.984593868,  0.00361111294,  0.984806776,  0.173615932),
AntiDown   = Vector3.new(0.006237113382667303, -6, -0.18136750161647797),
OpenHands  = Vector3.new(0.006237113382667303,  6,  0.18136750161647797),
HandsUp1   = Vector3.new(-4237.62255859375,  9848.9267578125, -2292.4501953125),
HandsUp2   = Vector3.new(-4264.8974609375,   0.9520299434661865, -556.17333984375),
}

local MC = {AntiShift=false, ShiftDelay=0.05, SmoothCam=false, LerpSpeed=6}
local AMB    = {Enabled=false, Color=Color3.fromRGB(190, 220, 255), Density=0.45, Brightness=0.15, Gui=nil}
local AMB_Dirty = false
local CAM_FOV = nil

local FLY = {
Enabled = false, Active = false, Speed = 60,
LastSafeCF = nil, AnimTrack = nil, SpeedLabel = nil,
PM = nil, PC = nil,
CurrentYaw = nil, OffTime = nil,
Gui = nil, Btn = nil,
RZDONL = nil, NextSend = 0,
AnimObj = nil,
AnimId = "rbxassetid://",
Joints = {"Left Hip","Right Hip","Left Shoulder","Right Shoulder","Neck","RootJoint","Waist"},
EvArgs = {"-r__r3"},
NocolChar = nil,
MobileMode = false,
}

local HitLog = { ActiveLogs = {} }
HitLog.THEME = {
RowHeight = 13, PaddingY = 7, SidePadding = 16, FontSize = 10,
Font = SilkscreenFont,
Color_Bg        = Color3.fromRGB(0, 0, 0),
Color_Accent    = Color3.fromRGB(0, 255, 0),
Color_Secondary = Color3.fromRGB(200, 200, 200),
BgTransparency  = 0.5, Lifetime = 5.0, MaxLogs = 8,
Position        = UDim2.new(0, 20, 0, 70),
}

local BoxESP = { Boxes = {}, Conn = {} }
local espSets = {
enabled = false, targetOnly = false, outline = true, inline = true,
outCol = Color3.fromRGB(255,255,255), inCol  = Color3.fromRGB(0,0,0),
outAlpha = 0.5, inAlpha = 0.2, outSize = 0.1, inSize = 0.05,
}
local bodyParts = {
"Head","Torso","Left Arm","Right Arm","Left Leg","Right Leg",
"UpperTorso","LowerTorso","LeftUpperArm","LeftLowerArm","LeftHand",
"RightUpperArm","RightLowerArm","RightHand",
"LeftUpperLeg","LeftLowerLeg","LeftFoot",
"RightUpperLeg","RightLowerLeg","RightFoot",
}

local reloadConnections = {}
local ReloadState = {Generation = 0, Tools = setmetatable({}, {__mode = "k"})}
local lastTickHadGun = false
local ChangeMouseLockEvent = RepStorage:WaitForChild("Events2"):WaitForChild("ChangeMouseLock")

local function GetLocalRealPosition()
  local char = LocalPlayer.Character
  local hrp  = char and char:FindFirstChild("HumanoidRootPart")
  if not hrp then return Vector3.zero end
  return hrp.Position - DS.AppliedOffset
end

local function IsBodyPart(p)
  return p:IsA("BasePart") and
  (p.Name=="Head" or p.Name=="Torso" or p.Name=="Left Arm" or p.Name=="Right Arm" or p.Name=="Left Leg" or p.Name=="Right Leg")
end

local function clearBoxes(p)
  if BoxESP.Boxes[p] then
    for _,b in pairs(BoxESP.Boxes[p]) do b:Destroy() end
    BoxESP.Boxes[p]=nil
  end
end

local function createAdorn(class, part, name, z, color, alpha, size)
  local a = Instance.new(class)
  a.Name=name; a.Adornee=part; a.AlwaysOnTop=true; a.ZIndex=z; a.Color3=color; a.Transparency=alpha; a.Parent=CoreGui
  if class=="BoxHandleAdornment" then a.Size=size else a.Height=size.Y; a.Radius=size.X; a.CFrame=CFrame.Angles(math.rad(90),0,0) end
  return a
end

local function updatePlayerBoxes(p)
  if not p or not espSets.enabled then clearBoxes(p) return end
  if espSets.targetOnly and not table.find(TargetList,p.Name) then clearBoxes(p) return end
  local char = p.Character
  if not char or not char:FindFirstChildOfClass("Humanoid") then return end
  clearBoxes(p); BoxESP.Boxes[p]={}
  for _, pn in pairs(bodyParts) do
    local obj = char:FindFirstChild(pn)
    if obj and obj:IsA("BasePart") then
      if obj.Name=="Head" then
        local s=(obj.Size.X/2)*0.6
        if espSets.outline then table.insert(BoxESP.Boxes[p], createAdorn("CylinderHandleAdornment",obj,"out",-1,espSets.outCol,espSets.outAlpha,Vector2.new(s+espSets.outSize,obj.Size.Y+espSets.outSize))) end
        if espSets.inline  then table.insert(BoxESP.Boxes[p], createAdorn("CylinderHandleAdornment",obj,"in", 1,espSets.inCol, espSets.inAlpha, Vector2.new(s+espSets.inSize, obj.Size.Y+espSets.inSize)))  end
      else
        if espSets.outline then table.insert(BoxESP.Boxes[p], createAdorn("BoxHandleAdornment",obj,"out",-1,espSets.outCol,espSets.outAlpha,obj.Size+Vector3.new(espSets.outSize,espSets.outSize,espSets.outSize))) end
        if espSets.inline  then table.insert(BoxESP.Boxes[p], createAdorn("BoxHandleAdornment",obj,"in", 1,espSets.inCol, espSets.inAlpha, obj.Size+Vector3.new(espSets.inSize, espSets.inSize, espSets.inSize)))  end
      end
    end
  end
end

local function refreshAllESP()
  for _,p in pairs(Players:GetPlayers()) do updatePlayerBoxes(p) end
end

local function GetCustomTag(char, tagName, offset)
  local tag = char:FindFirstChild(tagName)
  if not tag then
    local head = char:FindFirstChild("Head")
    local root = char:FindFirstChild("HumanoidRootPart")
    local adorn = head or root
    if not adorn then return nil end
    tag = Instance.new("BillboardGui")
    tag.Name             = tagName
    tag.AlwaysOnTop      = true
    tag.Size             = UDim2.new(0, 200, 0, 36)
    tag.StudsOffset      = Vector3.new(0, 0.6, 0)
    tag.StudsOffsetWorldSpace = Vector3.new(0, 0, 0)
    tag.Enabled          = false
    local nameL = Instance.new("TextLabel"); nameL.Name = "L"
    nameL.BackgroundTransparency = 1
    nameL.Size     = UDim2.new(1, 0, 0.5, 0)
    nameL.Position = UDim2.new(0, 0, 0, 0)
    nameL.TextColor3 = Color3.new(1,1,1)
    nameL.FontFace   = SilkscreenFont
    nameL.TextSize   = 7
    nameL.TextXAlignment = Enum.TextXAlignment.Center
    local s1 = Instance.new("UIStroke"); s1.Thickness = CONFIG.StrokeThickness
    s1.Color = Color3.new(0,0,0); s1.Parent = nameL
    nameL.Parent = tag
    local distL = Instance.new("TextLabel"); distL.Name = "DL"
    distL.BackgroundTransparency = 1
    distL.Size     = UDim2.new(1, 0, 0.5, 0)
    distL.Position = UDim2.new(0, 0, 0.5, 0)
    distL.TextColor3 = Color3.fromRGB(200, 200, 200)
    distL.FontFace   = SilkscreenFont
    distL.TextSize   = 7
    distL.TextXAlignment = Enum.TextXAlignment.Center
    local s2 = Instance.new("UIStroke"); s2.Thickness = CONFIG.StrokeThickness
    s2.Color = Color3.new(0,0,0); s2.Parent = distL
    distL.Parent = tag
    local ffTag = Instance.new("BillboardGui")
    ffTag.Name          = "CAT_FFTag"
    ffTag.AlwaysOnTop   = true
    ffTag.Size          = UDim2.new(0, 60, 0, 20)
    ffTag.StudsOffset   = Vector3.new(2.5, 0, 0)
    ffTag.Enabled       = false
    local ffL = Instance.new("TextLabel"); ffL.Name = "L"
    ffL.BackgroundTransparency = 1
    ffL.Size     = UDim2.new(1,0,1,0)
    ffL.Text     = "FF"
    ffL.TextColor3 = Color3.new(1,1,1)
    ffL.FontFace   = SilkscreenFont
    ffL.TextSize   = 7
    ffL.TextXAlignment = Enum.TextXAlignment.Center
    local sFF = Instance.new("UIStroke"); sFF.Thickness = CONFIG.StrokeThickness
    sFF.Color = Color3.new(0,0,0); sFF.Parent = ffL
    ffL.Parent  = ffTag
    ffTag.Parent  = char
    ffTag.Adornee = root
    local hpTag = Instance.new("BillboardGui")
    hpTag.Name          = "CAT_HPTag"
    hpTag.AlwaysOnTop   = true
    hpTag.Size          = UDim2.new(0, 60, 0, 20)
    hpTag.StudsOffset   = Vector3.new(-2.5, 0, 0)
    hpTag.Enabled       = false
    local hpL = Instance.new("TextLabel"); hpL.Name = "L"
    hpL.BackgroundTransparency = 1
    hpL.Size     = UDim2.new(1,0,1,0)
    hpL.TextColor3 = Color3.new(1,1,1)
    hpL.FontFace   = SilkscreenFont
    hpL.TextSize   = 7
    hpL.TextXAlignment = Enum.TextXAlignment.Center
    local sHP = Instance.new("UIStroke"); sHP.Thickness = CONFIG.StrokeThickness
    sHP.Color = Color3.new(0,0,0); sHP.Parent = hpL
    hpL.Parent  = hpTag
    hpTag.Parent  = char
    hpTag.Adornee = root
    tag.Parent  = char
    tag.Adornee = adorn
  end
  return tag
end

local function clearReloadConnections()
  ReloadState.Generation = ReloadState.Generation + 1
  for _, connection in ipairs(reloadConnections) do connection:Disconnect() end
  table.clear(reloadConnections)
  for tool, state in pairs(ReloadState.Tools) do
    if state.Busy then
      local controller = ClientAPI.Gun(tool)
      if controller and tool.Parent == LocalPlayer.Character then controller.Unequip(true); controller.Equip() end
      if state.Worker and coroutine.status(state.Worker) ~= "dead" then task.cancel(state.Worker) end
    end
  end
  ReloadState.Tools = setmetatable({}, {__mode = "k"})
end

local function setupTool(tool)
  if not tool or not tool:IsA("Tool") or not tool:FindFirstChild("IsGun") or ReloadState.Tools[tool] then return end
  local values = tool:FindFirstChild("Values")
  local ammo = values and values:FindFirstChild("SERVER_Ammo")
  local stored = values and values:FindFirstChild("SERVER_StoredAmmo")
  if not ammo or not stored then return end
  local state = {Busy = false, NextTry = 0, Sequence = 0}
  ReloadState.Tools[tool] = state
  local generation = ReloadState.Generation
  local function reload()
    local character = LocalPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not AutoReload or generation ~= ReloadState.Generation or tool.Parent ~= character or not humanoid or humanoid.Health <= 0 then return end
    if state.Busy or os.clock() < state.NextTry or ammo.Value > 0 then return end
    local config = ClientAPI.Config(tool)
    if not config or (stored.Value <= 0 and not (config.Customs and config.Customs.SnowReload)) then return end
    local controller = ClientAPI.Gun(tool)
    if not controller then return end
    state.Busy = true
    if RB_State then
      local displayed, displayedStore = values:FindFirstChild("Ammo"), values:FindFirstChild("StoredAmmo")
      if displayed then displayed.Value = ammo.Value end
      if displayedStore then displayedStore.Value = stored.Value end
    end
    state.NextTry = os.clock() + 0.75
    state.Sequence = state.Sequence + 1
    local sequence = state.Sequence
    state.Worker = task.spawn(function()
      controller.Reload()
      state.Busy, state.Worker = false, nil
      state.NextTry = os.clock() + 0.75
    end)
    local timeout = math.max(10, (tonumber(config.ReloadTime) or 0) + (tonumber(config.MagSize) or 0) * (config.ShotgunSettings and config.ShotgunSettings.ShotgunReload and tonumber(config.ShotgunSettings.ShellInTime) or 0)) + 3
    task.delay(timeout, function()
      if generation ~= ReloadState.Generation or sequence ~= state.Sequence or not state.Busy then return end
      if tool.Parent == LocalPlayer.Character then controller.Unequip(true); controller.Equip() end
      if state.Worker and coroutine.status(state.Worker) ~= "dead" then task.cancel(state.Worker) end
      state.Busy, state.Worker = false, nil
      state.NextTry = os.clock() + 1
    end)
  end
  state.Check = reload
  table.insert(reloadConnections, ammo:GetPropertyChangedSignal("Value"):Connect(reload))
  table.insert(reloadConnections, stored:GetPropertyChangedSignal("Value"):Connect(reload))
  local localAmmo = values:FindFirstChild("Ammo")
  if localAmmo then table.insert(reloadConnections, localAmmo:GetPropertyChangedSignal("Value"):Connect(reload)) end
  task.defer(reload)
end

local function AutoReloadSetup()
  clearReloadConnections()
  if not AutoReload then return end
  local function hookCharacter(character)
    for _, object in ipairs(character:GetChildren()) do
      if object:IsA("Tool") then setupTool(object) end
    end
    table.insert(reloadConnections, character.ChildAdded:Connect(function(object)
      if object:IsA("Tool") then task.defer(setupTool, object) end
    end))
  end
  table.insert(reloadConnections, LocalPlayer.CharacterAdded:Connect(function(character)
    AutoReloadSetup()
  end))
  if LocalPlayer.Character then hookCharacter(LocalPlayer.Character) end
  local elapsed = 0
  table.insert(reloadConnections, RunService.Heartbeat:Connect(function(dt)
    elapsed = elapsed + dt
    if elapsed < 0.2 then return end
    elapsed = 0
    local character = LocalPlayer.Character
    local tool = character and character:FindFirstChildOfClass("Tool")
    if tool then
      local state = ReloadState.Tools[tool]
      if not state then setupTool(tool)
      else
        state.Check()
      end
    end
  end))
end

local function SafeVal(object, default)
  if not object or not object:IsA("ValueBase") then return default end
  return object.Value
end

local function ShouldLock()
  if not CL.Enabled then return false end
  local character = LocalPlayer.Character
  local tool = character and character:FindFirstChildOfClass("Tool")
  if not tool or not tool:FindFirstChild("IsGun") then return false end
  if CL.ForceTrack then return true end
  local values = tool:FindFirstChild("Values")
  local aim = values and values:FindFirstChild("AimDown")
  return aim and aim.Value == true or false
end

local function IsVisible(origin, tPart)
  local p = RaycastParams.new()
  p.FilterType = Enum.RaycastFilterType.Exclude
  p.FilterDescendantsInstances = {LocalPlayer.Character, Camera}
  local r = workspace:Raycast(origin, tPart.Position - origin, p)
  return not r or r.Instance:IsDescendantOf(tPart.Parent)
end

local function GetVisibleParts(origin, character)
  local visible = {}
  for _, name in ipairs(CL.TargetParts) do
    local part = character:FindFirstChild(name)
    if part and part:IsA("BasePart") and IsVisible(origin, part) then table.insert(visible, part) end
  end
  return visible
end

local function StartMeleeLoop()
  if MA.Loop then return end
  MA.Loop = task.spawn(function()
    local previousTool, lastSwing, nextSwing = nil, 0, 0
    local previousResult, previousHit = nil, nil
    while MA.Enabled do
      task.wait(0.03)
      local character = LocalPlayer.Character
      local humanoid = character and character:FindFirstChildOfClass("Humanoid")
      local root = character and character:FindFirstChild("HumanoidRootPart")
      local tool = character and character:FindFirstChildOfClass("Tool")
      if not root or not humanoid or humanoid.Health <= 0 or not tool then continue end
      if tool ~= previousTool then
        previousTool, lastSwing, nextSwing, previousResult, previousHit = tool, 0, 0, nil, nil
      end
      if os.clock() < nextSwing then continue end
      local config = ClientAPI.Config(tool)
      if not config or type(config.Mains) ~= "table" then continue end
      local target, targetDistance = nil, MA.Distance
      for _, player in ipairs(Players:GetPlayers()) do
        local other = player.Character
        local otherHum = other and other:FindFirstChildOfClass("Humanoid")
        local otherRoot = other and other:FindFirstChild("HumanoidRootPart")
        if player ~= LocalPlayer and otherHum and otherRoot and otherHum.Health > (MA.DownCheck and 15 or 0)
          and not other:FindFirstChildOfClass("ForceField") and not table.find(WhiteList, player.Name)
          and (not MA.TargetOnly or table.find(TargetList, player.Name)) then
          local distance = (GetLocalRealPosition() - otherRoot.Position).Magnitude
          if distance < targetDistance then target, targetDistance = other, distance end
        end
      end
      if not target then continue end
      local api = ClientAPI.State()
      local pingSync = api.GSettings and api.GSettings.PingSync
      local responded, result, stage = ClientAPI.Invoke(MA.Remote1, 3, function() return MA.Enabled and tool.Parent == LocalPlayer.Character end,
        "🍞", MeleeToken(81919), tool, "43TRFWX", "Normal", tick() - lastSwing, pingSync, previousHit, nil)
      nextSwing = os.clock() + 0.2
      if not responded or not result then continue end
      lastSwing = tick()
      MA.LastHit = lastSwing
      previousResult, previousHit = result, nil
      local swing = config.Mains["S" .. tostring(stage or 1)]
      if type(swing) ~= "table" then continue end
      local swingWait, swingTime = tonumber(swing.SwingWait) or 0, tonumber(swing.SwingTime) or 0
      nextSwing = os.clock() + math.max(tonumber(swing.DebounceTime) or 0, swingWait + swingTime)
      if MA.ShowAnim then
        local animations = tool:FindFirstChild("AnimsFolder")
        local animation = animations and animations:FindFirstChild("Slash" .. tostring(stage or 1))
        local animator = humanoid:FindFirstChildOfClass("Animator")
        if animation and animator then
          local track = animator:LoadAnimation(animation)
          track:Play(0.1, 1, tonumber(swing.AnimSpeed) or 1)
          Debris:AddItem(track, math.max(swingWait + swingTime, 1) + 1)
        end
      end
      task.wait(swingWait + math.min(0.02, swingTime * 0.25))
      if not MA.Enabled or tool.Parent ~= LocalPlayer.Character or target.Parent == nil then continue end
      local hitPart = target:FindFirstChild(MA.TargetPart == "Random" and MA.Parts[math.random(1, #MA.Parts)] or MA.TargetPart)
      local hitter = swing.Hitter
      local handle = type(hitter) == "table" and (hitter[1] == "Tool" and tool:FindFirstChild(hitter[2]) or hitter[1] == "Char" and character:FindFirstChild(hitter[2]))
      if hitPart and hitPart:IsA("BasePart") and handle and handle:IsA("BasePart")
        and (GetLocalRealPosition() - hitPart.Position).Magnitude <= MA.Distance then
        MA.Remote2:FireServer("🍞", MeleeToken(81919), tool, "2389ZFX34", result, true, handle, hitPart, hitPart.Parent, hitPart.Position, handle.Position, nil, nil)
        previousHit = true
      end
    end
    MA.Loop = nil
  end)
end

local function MeleeToolName()
  return "Crowbar"
end

local function StartAutoPickUpMoney()
  if SC.APM_Loop then return end
  SC.APM_Loop = task.spawn(function()
    while SC.APM_Enabled do
      task.wait(0.1)
      local character = LocalPlayer.Character
      local root = character and character:FindFirstChild("HumanoidRootPart")
      local humanoid = character and character:FindFirstChildOfClass("Humanoid")
      local filter = Workspace:FindFirstChild("Filter")
      local folder = filter and filter:FindFirstChild("SpawnedBread")
      local event = RepStorage:FindFirstChild("CZDPZUS", true)
      if not root or not humanoid or humanoid.Health <= 0 or not folder or not event or Pickup.Busy then continue end
      local candidate, distance = nil, 6
      for _, item in ipairs(folder:GetChildren()) do
        if item:IsA("BasePart") and os.clock() >= (Pickup.Cooldown[item] or 0) then
          local d = (root.Position - item.Position).Magnitude
          if d < distance then candidate, distance = item, d end
        end
      end
      if candidate then
        PickupMoney(candidate, event, function()
          return SC.APM_Enabled and LocalPlayer.Character == character and humanoid.Health > 0
        end)
      end
    end
    SC.APM_Loop = nil
  end)
end

local function StartAutoUnlockSafe()
  if SC.AUS_Loop then return end
  SC.AUS_Loop = task.spawn(function()
  while SC.AUS_Enabled do
    local processed = false
    local char = LocalPlayer.Character
    local hrp  = char and char:FindFirstChild("HumanoidRootPart")
    local hum  = char and char:FindFirstChild("Humanoid")
    if hrp and hum and hum.Health > 0 then
      local map        = Workspace:FindFirstChild("Map")
      local bredMakurz = map and map:FindFirstChild("BredMakurz")
      if bredMakurz then
        local closestSafe, minDist = nil, 8
        for _, obj in ipairs(bredMakurz:GetChildren()) do
          if string.find(string.lower(obj.Name), "safe") then
            local vals   = obj:FindFirstChild("Values")
            local broken = vals and vals:FindFirstChild("Broken")
            if broken and SafeVal(broken, true) == false then
              local part = obj:FindFirstChild("MainPart") or (obj:IsA("Model") and obj.PrimaryPart) or obj:FindFirstChildWhichIsA("BasePart")
              if part and part:IsA("BasePart") then
                local dist = (hrp.Position - part.Position).Magnitude
                if dist <= minDist then minDist = dist; closestSafe = obj end
              end
            end
          end
        end
        if closestSafe then
          processed = true
          local lockpick = char:FindFirstChild("Lockpick")
          if not lockpick then
            local bp = LocalPlayer.Backpack:FindFirstChild("Lockpick")
            if bp then hum:EquipTool(bp); lockpick = bp; task.wait(0.25) end
          end
          if lockpick then
            local remote = lockpick:FindFirstChild("Remote")
            local vals0 = closestSafe:FindFirstChild("Values")
            local can = vals0 and vals0:FindFirstChild("CanLock")
            local busyV = vals0 and (vals0:FindFirstChild("Busy") or vals0:FindFirstChild("Busy2"))
            if remote and not (can and can.Value == false) and not (busyV and busyV.Value == true) then
              local token = nil
              for attempt = 1, 8 do
                local responded, result = ClientAPI.Invoke(remote, 2, function() return SC.AUS_Enabled and lockpick.Parent == LocalPlayer.Character end, "S", closestSafe, "s")
                if responded then token = result end
                if token then break end
                task.wait(0.2)
              end
              if token then
                ClientAPI.Invoke(remote, 2, function() return SC.AUS_Enabled end, "D", closestSafe, "s", token)
                task.wait(1.2)
                ClientAPI.Invoke(remote, 2, function() return SC.AUS_Enabled end, "C")
                task.wait(0.8)
                local vals2   = closestSafe:FindFirstChild("Values")
                local broken2 = vals2 and vals2:FindFirstChild("Broken")
                if broken2 and SafeVal(broken2, true) == false then
                  ClientAPI.Invoke(remote, 2, function() return SC.AUS_Enabled end, "D", closestSafe, "s", token)
                  task.wait(0.5)
                end
              end
            end
          end
          task.wait(0.5)
        end
      end
    end
    if not processed then task.wait(0.1) end
  end
  SC.AUS_Loop = nil
end)
end

local function StartSafeChams()
  if SafeChamsLoop then return end
  SafeChamsLoop = task.spawn(function()
  while SafeChamsEnabled do
    local map = Workspace:FindFirstChild("Map")
    local bredMakurz = map and map:FindFirstChild("BredMakurz")
    if bredMakurz then
      for _, obj in ipairs(bredMakurz:GetChildren()) do
        if string.find(string.lower(obj.Name), "safe") then
          local vals = obj:FindFirstChild("Values")
          local broken = vals and vals:FindFirstChild("Broken")
          if broken then
            local hl = obj:FindFirstChild("SafeHighlight")
            if SafeVal(broken, true) == false then
              if not hl then
                hl = Instance.new("Highlight")
                hl.Name = "SafeHighlight"
                hl.FillColor = Color3.fromRGB(0, 255, 0)
                hl.FillTransparency = 0.5
                hl.OutlineColor = Color3.fromRGB(0, 0, 0)
                hl.Parent = obj
              end
            else
              if hl then hl:Destroy() end
            end
          end
        end
      end
    end
    task.wait(1)
  end
  local map = Workspace:FindFirstChild("Map")
  local bredMakurz = map and map:FindFirstChild("BredMakurz")
  if bredMakurz then
    for _, obj in ipairs(bredMakurz:GetChildren()) do
      local hl = obj:FindFirstChild("SafeHighlight")
      if hl then hl:Destroy() end
    end
  end
  SafeChamsLoop = nil
end)
end

local function CheckWallbang(origin, destination)
  if not WB.Params then
    WB.Params = RaycastParams.new()
    WB.Params.FilterType = Enum.RaycastFilterType.Exclude
    WB.Params.IgnoreWater = true
    WB.Params.RespectCanCollide = true
  end
  WB.Params.FilterDescendantsInstances = {LocalPlayer.Character, Camera, Workspace:FindFirstChild("Characters")}
  return Workspace:Raycast(origin, destination - origin, WB.Params) == nil
end

local function GetTarget()
  local char = LocalPlayer.Character
  local root = char and char:FindFirstChild("HumanoidRootPart")
  if not root then return nil end
  local best, metric = nil, math.huge
  local ml = UIS:GetMouseLocation()
  local sc = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
  local myPos = GetLocalRealPosition()
  for _, p in pairs(Players:GetPlayers()) do
    if p ~= LocalPlayer and p.Character then
      if not table.find(WhiteList,p.Name) and not (TargetMode=="Lock" and #TargetList>0 and not table.find(TargetList,p.Name)) then
        local pr = p.Character:FindFirstChild("HumanoidRootPart")
        local ph = p.Character:FindFirstChildOfClass("Humanoid")
        if pr and ph and ph.Health > (DownCheck and 15 or 0) and not p.Character:FindFirstChildOfClass("ForceField") then
          if TargetMode == "Near" or TargetMode == "Lock" then
            local d = (myPos-pr.Position).Magnitude
            if d < metric then metric = d; best = p end
          else
            local sp, on = Camera:WorldToViewportPoint(pr.Position)
            if on then
              local d2 = ((TargetMode == "Mouse" and ml or sc) - Vector2.new(sp.X, sp.Y)).Magnitude
              if d2 < metric then metric = d2; best = p end
            end
          end
        end
      end
    end
  end
  return best
end

local function ApplyBodyFF()
  local char = LocalPlayer.Character; if not char then return end
  for _, p in ipairs(char:GetChildren()) do
    if IsBodyPart(p) then p.Material = Enum.Material.ForceField; p.Color = FF_S.Color end
  end
end

local function RestoreBody()
  for p, props in pairs(FF_S.BodyProps) do if p and p.Parent then p.Material = props.Material; p.Color = props.Color end end
  FF_S.BodyProps = {}
end

local function ApplyToolFF()
  local char = LocalPlayer.Character
  local tool = char and char:FindFirstChildOfClass("Tool")
  if tool then for _, p in ipairs(tool:GetDescendants()) do if p:IsA("BasePart") then p.Material = Enum.Material.ForceField; p.Color = FF_S.Color end end end
end

local function RestoreTool()
  for p, props in pairs(FF_S.ToolProps) do if p and p.Parent then p.Material = props.Material; p.Color = props.Color end end
  FF_S.ToolProps = {}
end

local function GetAllPlayerNames()
  local n = {}
  for _, p in pairs(Players:GetPlayers()) do if p ~= LocalPlayer then table.insert(n, p.Name) end end
  return n
end

local function NR_CacheWeapons()
  NR.Cache = {}
  local seen = {}
  local function consider(v)
    if seen[v] then return end
    if type(v) ~= "table" then return end
    if not (rawget(v, "EquipTime") and rawget(v, "Recoil") ~= nil) then return end
    seen[v] = true
    table.insert(NR.Cache, v)
    if not NR.OrigVals[v] then
      NR.OrigVals[v] = {
      Recoil=v.Recoil, CameraRecoilingEnabled=v.CameraRecoilingEnabled,
      AngleX_Min=v.AngleX_Min, AngleX_Max=v.AngleX_Max,
      AngleY_Min=v.AngleY_Min, AngleY_Max=v.AngleY_Max,
      AngleZ_Min=v.AngleZ_Min, AngleZ_Max=v.AngleZ_Max,
      Spread=v.Spread
    }
  end
end
local function scanTool(tool)
  if not tool then return end
  local cfg = tool:FindFirstChild("Config")
  if cfg and cfg:IsA("ModuleScript") then
    local ok, c = pcall(require, cfg)
    if ok and type(c) == "table" then
      consider(c)
      if type(c.Customs) == "table" and type(c.Customs.UnderbarrelLauncher) == "table" then consider(c.Customs.UnderbarrelLauncher) end
    end
  end
end
local function scanChar(ch)
  if not ch then return end
  for _, c in ipairs(ch:GetChildren()) do
    if c:IsA("Tool") then scanTool(c) end
  end
end
if LocalPlayer.Character then scanChar(LocalPlayer.Character) end
if LocalPlayer.Backpack then for _, c in ipairs(LocalPlayer.Backpack:GetChildren()) do if c:IsA("Tool") then scanTool(c) end end end
end

local function NR_Apply()
  for _, w in ipairs(NR.Cache) do
    w.Recoil = NR.RecoilVal; w.CameraRecoilingEnabled = false
    w.AngleX_Min = 0; w.AngleX_Max = 0; w.AngleY_Min = 0; w.AngleY_Max = 0
    w.AngleZ_Min = 0; w.AngleZ_Max = 0; w.Spread = 0
  end
end

local function NR_Reset()
  for w, val in pairs(NR.OrigVals) do
    w.Recoil = val.Recoil; w.CameraRecoilingEnabled = val.CameraRecoilingEnabled
    w.AngleX_Min = val.AngleX_Min; w.AngleX_Max = val.AngleX_Max
    w.AngleY_Min = val.AngleY_Min; w.AngleY_Max = val.AngleY_Max
    w.AngleZ_Min = val.AngleZ_Min; w.AngleZ_Max = val.AngleZ_Max
    w.Spread = val.Spread
  end
  NR.OrigVals = {}
end

local function NR_OnChar(char)
  local function refresh() if NR.Enabled then NR_CacheWeapons(); NR_Apply() end end
  for _, c in ipairs(char:GetChildren()) do
    if c:IsA("Tool") then task.delay(0.1, refresh) end
  end
  table.insert(NR.Conns, char.ChildAdded:Connect(function(c)
  if c:IsA("Tool") then task.delay(0.1, refresh) end
end))
local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
if bp then
  table.insert(NR.Conns, bp.ChildAdded:Connect(function(c)
  if c:IsA("Tool") then task.delay(0.1, refresh) end
end))
end
local hum = char:WaitForChild("Humanoid", 2)
if hum then
  table.insert(NR.Conns, hum.Died:Connect(function()
  if NR.Enabled then task.wait(1.5); refresh() end
end))
end
end

local function NR_Enable()
  if NR.Enabled then return end; NR.Enabled = true
    NR_CacheWeapons(); NR_Apply()
    table.insert(NR.Conns, LocalPlayer.CharacterAdded:Connect(NR_OnChar))
    if LocalPlayer.Character then NR_OnChar(LocalPlayer.Character) end
    Library:Notify("无后座力已启用", 1)
  end
  
  local function NR_Disable()
    if not NR.Enabled then return end; NR.Enabled = false
      NR_Reset()
      for _, c in ipairs(NR.Conns) do c:Disconnect() end; NR.Conns = {}
        Library:Notify("无后座力已禁用", 1)
      end
      
      FLY.AnimObj = Instance.new("Animation")
      FLY.AnimObj.AnimationId = FLY.AnimId
      
      local function FlyGetInputDir()
  if not Camera or not FLY.PC then return Vector3.zero end
  local move = FLY.PC:GetMoveVector()
  local direction = Camera.CFrame.RightVector * move.X - Camera.CFrame.LookVector * move.Z
  return direction.Magnitude > 1 and direction.Unit or direction
end
      
      local function FlyPlayAnim()
  if not FLY.AnimId:match("%d+") then return end
  local character = LocalPlayer.Character
  local humanoid = character and character:FindFirstChildOfClass("Humanoid")
  local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
  if not animator then return end
  if not FLY.AnimTrack then
    FLY.AnimTrack = animator:LoadAnimation(FLY.AnimObj)
    FLY.AnimTrack.Priority = Enum.AnimationPriority.Action4
    FLY.AnimTrack.Looped = true
  end
  if not FLY.AnimTrack.IsPlaying then FLY.AnimTrack:Play() end
end
    
    local function FlyStopAnim()
  if FLY.AnimTrack then FLY.AnimTrack:Stop(0.15); FLY.AnimTrack:Destroy(); FLY.AnimTrack = nil end
end
    
    local function FlyOn()
  if FLY.Active then return end
  local character = LocalPlayer.Character
  local root = character and character:FindFirstChild("HumanoidRootPart")
  local humanoid = character and character:FindFirstChildOfClass("Humanoid")
  if not root or not humanoid or humanoid.Health <= 0 then return end
  if not FLY.PC then
    local scripts = LocalPlayer:FindFirstChild("PlayerScripts")
    local module = scripts and scripts:FindFirstChild("PlayerModule")
    if not module then return end
    FLY.PM = require(module)
    FLY.PC = FLY.PM:GetControls()
  end
  FLY.Active = true
  FLY.Character, FLY.Humanoid = character, humanoid
  FLY.SavedPlatformStand, FLY.SavedAutoRotate = humanoid.PlatformStand, humanoid.AutoRotate
  FLY.Collisions = {}
  for _, object in ipairs(character:GetDescendants()) do
    if object:IsA("BasePart") then FLY.Collisions[object] = object.CanCollide; object.CanCollide = false end
  end
  FLY.PartConnection = character.DescendantAdded:Connect(function(object)
    if object:IsA("BasePart") then FLY.Collisions[object] = object.CanCollide; object.CanCollide = false end
  end)
  humanoid.PlatformStand, humanoid.AutoRotate = true, false
  humanoid:ChangeState(Enum.HumanoidStateType.Physics)
  local attachment = Instance.new("Attachment")
  attachment.Name = "RbFlightAttachment"
  attachment.Parent = root
  local velocity = Instance.new("LinearVelocity")
  velocity.Name = "RbFlightVelocity"
  velocity.Attachment0 = attachment
  velocity.RelativeTo = Enum.ActuatorRelativeTo.World
  velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
  velocity.MaxForce = math.huge
  velocity.VectorVelocity = Vector3.zero
  velocity.Parent = root
  FLY.Attachment, FLY.Velocity = attachment, velocity
  FlyPlayAnim()
  if FLY.Btn then FLY.Btn.Text = "ON"; FLY.Btn.BackgroundColor3 = Color3.fromRGB(30, 165, 60) end
end
    
    local function FlyOff()
  FLY.Active = false
  if FLY.PartConnection then FLY.PartConnection:Disconnect(); FLY.PartConnection = nil end
  if FLY.Velocity then FLY.Velocity:Destroy(); FLY.Velocity = nil end
  if FLY.Attachment then FLY.Attachment:Destroy(); FLY.Attachment = nil end
  FlyStopAnim()
  for object, value in pairs(FLY.Collisions or {}) do if object.Parent then object.CanCollide = value end end
  FLY.Collisions = nil
  local humanoid = FLY.Humanoid
  if humanoid and humanoid.Parent then
    humanoid.PlatformStand, humanoid.AutoRotate = FLY.SavedPlatformStand, FLY.SavedAutoRotate
    if humanoid.Health > 0 then humanoid:ChangeState(Enum.HumanoidStateType.GettingUp) end
  end
  FLY.Character, FLY.Humanoid = nil, nil
  if FLY.Btn then FLY.Btn.Text = "OFF"; FLY.Btn.BackgroundColor3 = Color3.fromRGB(185, 45, 45) end
end
    
    local function FlyCreateUI()
      if FLY.Gui then FLY.Gui:Destroy(); FLY.Gui = nil; FLY.Btn = nil end
      FLY.Gui = Instance.new("ScreenGui")
      FLY.Gui.Name           = "FlyHUD"
      FLY.Gui.ResetOnSpawn   = false
      FLY.Gui.IgnoreGuiInset = true
      FLY.Gui.DisplayOrder   = 99
      FLY.Gui.Parent         = CoreGui
      local frame = Instance.new("Frame", FLY.Gui)
      frame.Size                   = UDim2.new(0, 140, 0, 78)
      frame.Position               = UDim2.new(1, -160, 1, -110)
      frame.BackgroundColor3       = Color3.fromRGB(16, 16, 16)
      frame.BackgroundTransparency = 0.08
      frame.BorderSizePixel        = 0
      frame.Active                 = true
      frame.Draggable              = true
      Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 5)
      local stroke = Instance.new("UIStroke", frame)
      stroke.Color        = Color3.fromRGB(55, 55, 55)
      stroke.Thickness    = 1
      stroke.Transparency = 0.2
      local title = Instance.new("TextLabel", frame)
      title.Size                 = UDim2.new(1, -16, 0, 20)
      title.Position             = UDim2.new(0, 8, 0, 6)
      title.BackgroundTransparency = 1
      title.Text                 = "FLY"
      title.TextColor3           = Color3.fromRGB(160, 160, 160)
      title.TextSize             = 12
      title.Font                 = Enum.Font.GothamMedium
      title.TextXAlignment       = Enum.TextXAlignment.Left
      local speedLabel = Instance.new("TextLabel", frame)
      speedLabel.Size                 = UDim2.new(1, -16, 0, 16)
      speedLabel.Position             = UDim2.new(0, 8, 0, 26)
      speedLabel.BackgroundTransparency = 1
      speedLabel.Text                 = "spd  " .. FLY.Speed
      speedLabel.TextColor3           = Color3.fromRGB(100, 100, 100)
      speedLabel.TextSize             = 10
      speedLabel.Font                 = Enum.Font.Gotham
      speedLabel.TextXAlignment       = Enum.TextXAlignment.Left
      FLY.SpeedLabel = speedLabel
      local div = Instance.new("Frame", frame)
      div.Size                 = UDim2.new(1, -16, 0, 1)
      div.Position             = UDim2.new(0, 8, 0, 46)
      div.BackgroundColor3     = Color3.fromRGB(50, 50, 50)
      div.BorderSizePixel      = 0
      local btn = Instance.new("TextButton", frame)
      btn.Size                 = UDim2.new(1, -16, 0, 22)
      btn.Position             = UDim2.new(0, 8, 0, 50)
      btn.BackgroundColor3     = Color3.fromRGB(185, 45, 45)
      btn.BorderSizePixel      = 0
      btn.Text                 = "OFF"
      btn.TextColor3           = Color3.fromRGB(240, 240, 240)
      btn.TextSize             = 12
      btn.Font                 = Enum.Font.GothamBold
      Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
      FLY.Btn = btn
      
      btn.MouseButton1Click:Connect(function()
      if FLY.Active then
        FlyOff()
        FLY.Btn.Text = "OFF"
        FLY.Btn.BackgroundColor3 = Color3.fromRGB(185, 45, 45)
      else
        FlyOn()
        FLY.Btn.Text = "ON"
        FLY.Btn.BackgroundColor3 = Color3.fromRGB(30, 165, 60)
      end
    end)
  end
  
  local function FlyDestroyUI()
    if FLY.Gui then FLY.Gui:Destroy(); FLY.Gui = nil; FLY.Btn = nil end
    FLY.SpeedLabel = nil
  end
  
do
  local function InitHitLog()
    if HitLog.Gui then return end
    HitLog.Gui = Instance.new("ScreenGui")
    HitLog.Gui.Name          = "CatHitLog"
    HitLog.Gui.ResetOnSpawn  = false
    HitLog.Gui.IgnoreGuiInset = true
    HitLog.Gui.Enabled       = false
    HitLog.Gui.Parent        = CoreGui
    local c = Instance.new("Frame")
    c.Name, c.Position = "LogContainer", HitLog.THEME.Position
    c.Size = UDim2.new(0, 500, 0, 800)
    c.BackgroundTransparency = 1
    c.Parent = HitLog.Gui
    HitLog.Container = c
  end
  
  local function RecalculateLogPositions()
    for i, frame in ipairs(HitLog.ActiveLogs) do
      local y = (i-1)*(HitLog.THEME.RowHeight + HitLog.THEME.PaddingY)
      TweenService:Create(frame, TweenInfo.new(0.4, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {Position = UDim2.new(0,0,0,y)}):Play()
    end
  end
  
  local function AnimateRemoveLog(frame)
    if not frame then return end
    local info = TweenInfo.new(0.5, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
    TweenService:Create(frame, info, {Position = frame.Position - UDim2.new(0,0,0,15), BackgroundTransparency = 1}):Play()
    local lbl = frame:FindFirstChild("Content")
    if lbl then TweenService:Create(lbl, info, {TextTransparency = 1}):Play() end
    task.delay(0.5, function() if frame then frame:Destroy() end end)
  end
  
  local function AddLogEntry(text)
    if not HitLogEnabled or not HitLog.Container then return end
    if #HitLog.ActiveLogs >= HitLog.THEME.MaxLogs then
      AnimateRemoveLog(table.remove(HitLog.ActiveLogs, 1))
      RecalculateLogPositions()
    end
    local bg = Instance.new("Frame")
    bg.AutomaticSize = Enum.AutomaticSize.X
    bg.Size = UDim2.new(0, 0, 0, HitLog.THEME.RowHeight)
    bg.BackgroundColor3 = HitLog.THEME.Color_Bg
    bg.BackgroundTransparency = 1
    bg.Parent = HitLog.Container
    local grad = Instance.new("UIGradient")
    grad.Color = ColorSequence.new(Color3.new(1,1,1))
    grad.Transparency = NumberSequence.new{
    NumberSequenceKeypoint.new(0.00, 1.00), NumberSequenceKeypoint.new(0.20, HitLog.THEME.BgTransparency),
    NumberSequenceKeypoint.new(0.80, HitLog.THEME.BgTransparency), NumberSequenceKeypoint.new(1.00, 1.00),
  }
  grad.Parent = bg
  local pad = Instance.new("UIPadding")
  pad.PaddingLeft  = UDim.new(0, HitLog.THEME.SidePadding)
  pad.PaddingRight = UDim.new(0, HitLog.THEME.SidePadding)
  pad.Parent = bg
  local lbl = Instance.new("TextLabel")
  lbl.Name = "Content"; lbl.AutomaticSize = Enum.AutomaticSize.X
  lbl.Size = UDim2.new(0,0,1,0); lbl.BackgroundTransparency = 1
  lbl.Text = text; lbl.TextColor3 = HitLog.THEME.Color_Secondary
  lbl.TextSize = HitLog.THEME.FontSize; lbl.FontFace = HitLog.THEME.Font
  lbl.RichText = true; lbl.TextXAlignment = Enum.TextXAlignment.Left
  lbl.TextTransparency = 1; lbl.Parent = bg
  table.insert(HitLog.ActiveLogs, bg)
  local ty = (#HitLog.ActiveLogs-1)*(HitLog.THEME.RowHeight+HitLog.THEME.PaddingY)
  bg.Position = UDim2.new(0,-25,0,ty)
  local info = TweenInfo.new(0.5, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
  TweenService:Create(bg,  info, {Position = UDim2.new(0,0,0,ty), BackgroundTransparency = 0}):Play()
  TweenService:Create(lbl, info, {TextTransparency = 0}):Play()
  task.delay(HitLog.THEME.Lifetime, function()
  if not bg or not bg.Parent then return end
  local idx = table.find(HitLog.ActiveLogs, bg)
  if idx then table.remove(HitLog.ActiveLogs, idx); AnimateRemoveLog(bg); RecalculateLogPositions() end
end)
end

local function ProcessHitLog(tName, toolName, dmg, dist, cached)
  local s = string.format("rgb(%d,%d,%d)", 200,200,200)
  local g = string.format("rgb(%d,%d,%d)", 0,255,0)
  local ct = cached and string.format(' <font color="%s">Via Cache</font>', g) or ""
  AddLogEntry(string.format(
  '<font color="%s">Hit </font><font color="%s">%s </font><font color="%s">use </font>'..
  '<font color="%s">%s </font><font color="%s">in the Head for </font>'..
  '<font color="%s">%s </font><font color="%s">damage </font><font color="%s">%sm</font>%s',
  s,g,tName,s,g,toolName,s,g,tostring(dmg),s,g,dist,ct))
end

InitHitLog()

local function CreateTracer(origin, dir)
  if not TR.Enabled then return end
  local range = 1000
  local p = RaycastParams.new()
  p.FilterType = Enum.RaycastFilterType.Exclude
  p.FilterDescendantsInstances = {LocalPlayer.Character, Camera}
  p.IgnoreWater = true
  local r = Workspace:Raycast(origin, dir.Unit * range, p)
  local endPos = r and r.Position or (origin + dir.Unit * range)
  local a0 = Instance.new("Attachment", Workspace.Terrain); a0.Position = origin
  local a1 = Instance.new("Attachment", Workspace.Terrain); a1.Position = endPos
  local beam = Instance.new("Beam", Workspace.Terrain)
  beam.Texture = "rbxassetid://446111271"
  beam.Width0, beam.Width1 = TR.Size, TR.Size
  beam.Color = ColorSequence.new(TR.Color)
  beam.Transparency = NumberSequence.new(TR.Alpha)
  beam.Attachment0, beam.Attachment1 = a0, a1
  beam.FaceCamera, beam.LightEmission = true, 1
  Debris:AddItem(a0, 2); Debris:AddItem(a1, 2); Debris:AddItem(beam, 2)
end

local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
local method = getnamecallmethod()
local args = table.pack(...)
if method == "FireServer" and self == ZF_H then
  if HitSoundSelection ~= "None" and HitSounds[HitSoundSelection] then
    task.spawn(function()
    local s = Instance.new("Sound", Camera); s.SoundId = HitSounds[HitSoundSelection]; s.Volume = 1; s:Play()
    Debris:AddItem(s, 1)
  end)
end
end
if method == "FireServer" and NoFallEnabled and self.Name == "__RZDONL" then
  local cs = getcallingscript()
  if cs and cs:IsDescendantOf(game) then
    if args[1] == "__---r" then return nil end
  end
end
if (HeadMode or HandsModSelection) and method == "FireServer" and self.Name == "MOVZREP" then
  if args[1] and type(args[1]) == "table" and args[1][1] then
    pcall(function()
    if HandsModSelection == "Hands up" then
      args[1][1][1] = AC_Vals.HandsUp1; args[1][1][2] = AC_Vals.HandsUp2
    elseif HandsModSelection == "Open hands" then
      args[1][1][1] = AC_Vals.OpenHands; args[1][1][2] = AC_Vals.OpenHands
    end
    if HeadMode == "Hide head" then args[1][1][3] = AC_Vals.AntiDown end
  end)
end
end
if not checkcaller() then
  if SA.Enabled and SA.HandleShot and self == GN_S and method == "FireServer" then
    task.defer(SA.HandleShot, nil, args[2], nil, args[3], nil, args[5], args[6])
  end
  if self == ZF_H and method == "FireServer" and args[1] ~= "🧈" then return nil end
  if self == GN_S and method == "FireServer" and TR.Enabled then
    if typeof(args[5]) == "Vector3" and typeof(args[6]) == "table" and args[6][1] then
      for _, d in ipairs(args[6]) do
        if typeof(d) == "Vector3" and d.Magnitude > 0 then task.spawn(CreateTracer, args[5], d) end
      end
    end
  end
end
return oldNamecall(self, table.unpack(args, 1, args.n))
end)

local function DoSkinUpdate()
  local now = tick()
  if now - FF_S.LastSkin < 1 then return end
  FF_S.LastSkin = now
  if FF_S.BodyEnabled then
    local char = LocalPlayer.Character
    if char then
      for _, p in ipairs(char:GetChildren()) do
        if IsBodyPart(p) then
          if not FF_S.BodyProps[p] then
            FF_S.BodyProps[p] = {Material=p.Material, Color=p.Color}
            p.Material = Enum.Material.ForceField; p.Color = FF_S.Color
          elseif p.Material ~= Enum.Material.ForceField then
            p.Material = Enum.Material.ForceField; p.Color = FF_S.Color
          end
        end
      end
    end
  end
  if FF_S.ToolEnabled then
    local char = LocalPlayer.Character
    local tool = char and char:FindFirstChildOfClass("Tool")
    if tool then
      for _, p in ipairs(tool:GetDescendants()) do
        if p:IsA("BasePart") then
          if not FF_S.ToolProps[p] then
            FF_S.ToolProps[p] = {Material=p.Material, Color=p.Color}
          end
          p.Material = Enum.Material.ForceField
          p.Color = FF_S.Color
        end
      end
    end
  end
end

local function DoDesyncLogic()
  if not DS.Enabled or Invis_Enabled then
    DS.AppliedOffset = Vector3.zero
    if not DS.Enabled and DS.Model.Parent then DS.Model.Parent = nil end
    return
  end
  local char = LocalPlayer.Character
  local hrp  = char and char:FindFirstChild("HumanoidRootPart")
  if not hrp then return end
  local ragebotActive = false
  if RB_State and Valid_Pair and Valid_Pair.Target and Valid_Pair.Target.Character then
    local th = Valid_Pair.Target.Character:FindFirstChild("HumanoidRootPart")
    local tu = Valid_Pair.Target.Character:FindFirstChildOfClass("Humanoid")
    if th and tu and tu.Health > 0 then
      local tool = char:FindFirstChildOfClass("Tool")
      if tool and tool:FindFirstChild("IsGun") then ragebotActive = true end
    end
  end
  if ragebotActive then
    if DS.Model.Parent then DS.Model.Parent = nil end
    DS.AppliedOffset = Vector3.zero; return
  end
  local clk = os.clock()
  local interval = DS.TPRate > 0 and (1/DS.TPRate) or 0
  if clk - DS.LastTPTime >= interval then
    DS.LastTPTime = clk
    DS.Y_Toggle = not DS.Y_Toggle
    local yOff = DS.Y_Toggle and (math.random(0, DS.Y*10)/10) or 0
    local tOff = Vector3.new((math.random()-0.5)*2*DS.X, yOff, (math.random()-0.5)*2*DS.Z)
    local p = RaycastParams.new()
    p.FilterDescendantsInstances = {char, DS.Model, Camera}
    p.FilterType = Enum.RaycastFilterType.Exclude
    local rr = workspace:Raycast(hrp.Position, tOff, p)
    if rr then DS.CurrentOffset = (rr.Position + rr.Normal*1.5) - hrp.Position
    else DS.CurrentOffset = tOff end
  end
  if DS.Visualize then
    if DS.Model.Parent ~= workspace.Terrain then DS.Model.Parent = workspace.Terrain end
    DS.Model:PivotTo(CFrame.new(hrp.Position + DS.CurrentOffset))
  else
    if DS.Model.Parent then DS.Model.Parent = nil end
  end
  DS.AppliedOffset = DS.CurrentOffset
end

local function DoLuanFeiLogic(dt)
  if not LF.Enabled or Invis_Enabled then return end
  local character = LocalPlayer.Character
  local humanoid = character and character:FindFirstChildOfClass("Humanoid")
  local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
  if not animator or humanoid.Health <= 0 then return end
  if not LF.Track1 then
    LF.Track1 = animator:LoadAnimation(LF.Anim1)
    LF.Track1.Priority = Enum.AnimationPriority.Action4
  end
  if not LF.Track2 then
    LF.Track2 = animator:LoadAnimation(LF.Anim2)
    LF.Track2.Priority = Enum.AnimationPriority.Action4
    LF.Track2.Looped = true
  end
  if not LF.Track1.IsPlaying then LF.Track1:Play() end
  LF.Track1:AdjustSpeed(0)
  LF.Track1.TimePosition = LF.Track1.Length > 0 and LF.TimePosRatio * LF.Track1.Length or LF.TimePosRatio
  if not LF.Track2.IsPlaying then LF.Track2:Play() end
  LF.Track2:AdjustSpeed(1)
  LF.Angle = (LF.Angle + LF.SpinSpeed * math.clamp(dt, 0, 0.1) * 60) % 360
end

local function ApplySpoofs(dt)
  PoseState.Restore()
  DS.AppliedOffset = Vector3.zero
  DoDesyncLogic()
  DoLuanFeiLogic(dt)
  local character = LocalPlayer.Character
  local root = character and character:FindFirstChild("HumanoidRootPart")
  local humanoid = character and character:FindFirstChildOfClass("Humanoid")
  if not root or not humanoid or humanoid.Health <= 0 then return end
  if Invis_Enabled or FLY.Active then
    DS.AppliedOffset = Vector3.zero
    return
  end
  if DS.Enabled then DS.Model:PivotTo(CFrame.new(root.Position + DS.CurrentOffset)) end
  if LF.Enabled then
    humanoid.AutoRotate = false
    root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, math.rad(LF.Angle), 0)
    LF.Rotating = true
  elseif LF.Rotating then
    LF.Rotating = false
    humanoid.AutoRotate = true
  end
end

local function DoInvisible()
  if not Invis_Enabled or DS.Enabled or LF.Enabled or FLY.Active then return end
  local character = LocalPlayer.Character
  local root = character and character:FindFirstChild("HumanoidRootPart")
  local humanoid = character and character:FindFirstChildOfClass("Humanoid")
  local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
  if not root or not animator or humanoid.Health <= 0 then
    PoseState.Restore(); Invis_SavedCF = nil
    return
  end
  if not Invis_Track then
    Invis_Track = animator:LoadAnimation(Invis_Anim)
    Invis_Track.Priority = Enum.AnimationPriority.Action
  end
  if not Invis_Track.IsPlaying then Invis_Track:Play() end
  Invis_Track:AdjustSpeed(0)
  Invis_Track.TimePosition = 0.3
  Invis_SavedCF = root.CFrame
end

local ScanVectors = {
Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 1, 0),
-Vector3.new(1, 0, 0), -Vector3.new(0, 0, 1), -Vector3.new(0, 1, 0),
Vector3.new(1, 1, 0)/math.sqrt(2), Vector3.new(1, 0, 1)/math.sqrt(2), Vector3.new(0, 1, 1)/math.sqrt(2),
Vector3.new(-1, 1, 0)/math.sqrt(2), Vector3.new(-1, 0, 1)/math.sqrt(2),
-Vector3.new(1, 0, 1)/math.sqrt(2), -Vector3.new(-1, 0, 1)/math.sqrt(2), -Vector3.new(0, -1, 1)/math.sqrt(2),
Vector3.new(1, 1, 1)/math.sqrt(3), Vector3.new(-1, 1, 1)/math.sqrt(3), Vector3.new(1, 1, -1)/math.sqrt(3),
-Vector3.new(1, 1, 1)/math.sqrt(3), -Vector3.new(1, -1, 1)/math.sqrt(3),
Vector3.new(1,2,0)/math.sqrt(5), Vector3.new(-1,2,0)/math.sqrt(5), Vector3.new(1,0,2)/math.sqrt(5), Vector3.new(-1,0,2)/math.sqrt(5),
-Vector3.new(-1,0,2)/math.sqrt(5), -Vector3.new(1,0,2)/math.sqrt(5),
}

local function GetOffsets_Algo1(firePos, targetPos, offset)
  if not offset or offset <= 0 then return {firePos} end
  local offsets = {firePos}
  local cfOffset = CFrame.new(firePos, targetPos) * CFrame.Angles(0, 0, math.rad(math.random(1, 90)))
  for _, pos in ipairs(ScanVectors) do table.insert(offsets, cfOffset * (pos * offset)) end
  return offsets
end

local function GetOffsets_Algo2(center, poleDir, radius, count)
  if not radius or radius <= 0 or count <= 0 then return {center} end
  local offsets = {center}
  local PHI = 0.6180339887
  local arb = math.abs(poleDir.X) < 0.9 and Vector3.new(1,0,0) or Vector3.new(0,1,0)
  local t1 = poleDir:Cross(arb).Unit
  local t2 = poleDir:Cross(t1).Unit
  for i = 0, count - 1 do
    local phi = i * PHI * 2 * math.pi
    local cosT = 1 - (i + 0.5) / count
    local sinT = math.sqrt(1 - cosT * cosT)
    local r = radius * (math.random()^(1/3))
    local dir = t1 * (sinT * math.cos(phi)) + t2 * (sinT * math.sin(phi)) + poleDir * cosT
    table.insert(offsets, center + dir * r)
  end
  return offsets
end

local function GetTargetHeadPart(tChar, fallback)
  if not tChar then return fallback end
  local order = {"Head", "UpperTorso", "Torso", "HumanoidRootPart"}
  for _, n in ipairs(order) do
    local p = tChar:FindFirstChild(n)
    if p and p:IsA("BasePart") then return p end
  end
  return fallback
end

local function GetTargetPartForGun(tChar, gunConfig, fallback)
  if not tChar then return fallback end
  local bps = gunConfig and tonumber(gunConfig.BulletsPerShot) or 1
  local order
  if bps >= 4 then
    order = {"Torso", "UpperTorso", "HumanoidRootPart", "Head"}
  else
    order = {"Head", "UpperTorso", "Torso", "HumanoidRootPart"}
  end
  for _, n in ipairs(order) do
    local p = tChar:FindFirstChild(n)
    if p and p:IsA("BasePart") then return p end
  end
  return fallback
end

local function DoRagebot()
  if not RB_State then Valid_Pair=nil; Locked_Path=nil; return end
  local target=GetTarget()
  if not target or not target.Character then Valid_Pair=nil; Locked_Path=nil; return end
  if Locked_Path and Locked_Path.Target~=target then Locked_Path=nil end

  local character = LocalPlayer.Character
  local myRoot = character and character:FindFirstChild("HumanoidRootPart")
  local tool = character and character:FindFirstChildOfClass("Tool")
  local gunConfig = tool and ClientAPI.Config(tool)
  if not tool or not tool:FindFirstChild("IsGun") or not gunConfig then Valid_Pair=nil; Locked_Path=nil; return end
  local tRoot=target.Character:FindFirstChild("HumanoidRootPart")
  if not myRoot or not tRoot then return end
  local tHum=target.Character:FindFirstChildOfClass("Humanoid")
  if not tHum or tHum.Health <= 0 then Valid_Pair=nil; Locked_Path=nil; return end
  local myPos=GetLocalRealPosition()
  local tPos=tRoot.Position

  if Locked_Path and (Locked_Path.Tool ~= tool or not Locked_Path.Part or not Locked_Path.Part:IsDescendantOf(target.Character)) then Locked_Path = nil end
  if Locked_Path then
    local dO=(myPos-Locked_Path.MyPos).Magnitude
    local dH=(tPos-Locked_Path.TPos).Magnitude
    local inRange=(myPos-Locked_Path.AbsO).Magnitude<=Origin_Radius and (tPos-Locked_Path.AbsH).Magnitude<=Hit_Radius
    if dO<=WB.Threshold and dH<=WB.Threshold and inRange then
      if CheckWallbang(Locked_Path.AbsO,Locked_Path.AbsH) then
        Valid_Pair={Origin=Locked_Path.AbsO,Hit=Locked_Path.AbsH,Target=target,Part=Locked_Path.Part}
        WB.Cached=true; return
      end
    end
    Locked_Path=nil
  end

  if tick()-WB.LastScan < 1/ScanRate then return end
  WB.LastScan=tick()
  WB.Round=WB.Round+1

  local newOrigin, newTarget
  if WB.Round % 2 == 0 then
    newOrigin = GetOffsets_Algo1(myPos, tPos, Origin_Radius)
    newTarget = GetOffsets_Algo1(tPos, myPos, Hit_Radius)
  else
    local oPole = (tPos - myPos)
    if oPole.Magnitude < 0.001 then return end
    oPole = oPole.Unit
    local hPole = -oPole
    newOrigin = GetOffsets_Algo2(myPos, oPole, Origin_Radius, Origin_Scans)
    newTarget = GetOffsets_Algo2(tPos, hPole, Hit_Radius, Hit_Scans)
  end

  local bestPO, bestPH = nil, nil
  for _, pO in ipairs(newOrigin) do
    for _, pH in ipairs(newTarget) do
      if CheckWallbang(pO, pH) then bestPO = pO; bestPH = pH; break end
    end
    if bestPO then break end
  end

  if bestPO then
    local hitPart = GetTargetPartForGun(target.Character, gunConfig, tRoot)
    local hitC = hitPart.CFrame
    local localOff = hitC:PointToObjectSpace(bestPH)
    local m = hitPart.Size * 0.5
    localOff = Vector3.new(math.clamp(localOff.X, -m.X, m.X), math.clamp(localOff.Y, -m.Y, m.Y), math.clamp(localOff.Z, -m.Z, m.Z))
    local realHit = hitC:PointToWorldSpace(localOff)
    if not CheckWallbang(bestPO, realHit) then Valid_Pair = nil; Locked_Path = nil; return end
    Locked_Path={AbsO=bestPO,AbsH=realHit,Target=target,MyPos=myPos,TPos=tPos,Part=hitPart,Tool=tool}
    Valid_Pair={Origin=bestPO,Hit=realHit,Target=target,Part=hitPart}
    WB.Cached=false
  else
    Valid_Pair=nil
  end
end

do
  local FOV_Lines = {}
  local FOV_Rotation = 0
  
  local function ClearLines()
    for _, line in pairs(FOV_Lines) do if line then line:Remove() end end
    FOV_Lines = {}
  end
  
  RunService.RenderStepped:Connect(function(dt)
  if not SA.FOV_Visible then ClearLines(); return end
  local center
  if SA.FOV_PositionMode == "Mouse" then center = UIS:GetMouseLocation() else center = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2) end
  local sides  = SA.FOV_Sides
  local radius = SA.FOV_Radius
  if SA.FOV_SpinEnabled then FOV_Rotation = FOV_Rotation + (SA.FOV_SpinSpeed * dt) end
  local base_rad = math.rad(FOV_Rotation)
  if #FOV_Lines ~= sides then
    ClearLines()
    for i = 1, sides do
      local l = Drawing.new("Line")
      l.Visible = true; FOV_Lines[i] = l
    end
  end
  local verts = {}
  for i = 1, sides do
    local angle = base_rad + math.rad((i-1) * (360/sides))
    verts[i] = center + Vector2.new(math.cos(angle)*radius, math.sin(angle)*radius)
  end
  for i = 1, sides do
    local line = FOV_Lines[i]
    if line then
      line.Visible = true; line.From = verts[i]; line.To = verts[i+1] or verts[1]
      line.Thickness = 1.5; line.Color = SA.FOV_Color; line.Transparency = 1
    end
  end
end)
end

do
  SA.VisualizeEvent = RepStorage:WaitForChild("Events2"):WaitForChild("Visualize")
  SA.DamageEvent = ZF_H
  local function FindSATarget()
    local partName = SA.TargetPart
    local center
    if SA.FOV_PositionMode == "Mouse" then center = UIS:GetMouseLocation() else center = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2) end
    local target, shortestDist = nil, SA.FOV_Radius
    for _, v in ipairs(Players:GetPlayers()) do
      if v == LocalPlayer or not v.Character then continue end
      if table.find(WhiteList, v.Name) then continue end
      if TargetMode == "Lock" and #TargetList > 0 and not table.find(TargetList, v.Name) then continue end
      local h = v.Character:FindFirstChildOfClass("Humanoid")
      if not h or h.Health <= (DownCheck and 15 or 0) then continue end
      if v.Character:FindFirstChildOfClass("ForceField") then continue end
      local part = v.Character:FindFirstChild(partName)
      if not part then continue end
      local pos, onScreen = Camera:WorldToViewportPoint(part.Position)
      if not onScreen then continue end
      local dist = (Vector2.new(pos.X, pos.Y) - center).Magnitude
      if dist < shortestDist then
        if SA.WallCheck then
          local p = RaycastParams.new()
          p.FilterType = Enum.RaycastFilterType.Exclude
          p.FilterDescendantsInstances = {LocalPlayer.Character, Camera}
          local r = Workspace:Raycast(Camera.CFrame.Position, part.Position - Camera.CFrame.Position, p)
          if r and not r.Instance:IsDescendantOf(v.Character) then continue end
        end
        target = v; shortestDist = dist
      end
    end
    return target
  end
  local function GunConfig(Gun)
    return ClientAPI.Config(Gun)
  end
  local function FireSAHits(gun, key, origin, bullets, hitPart, player)
    local config = GunConfig(gun)
    if not config or not hitPart:IsA("BasePart") then return end
    local customs = config.Customs
    if config.GrenadeLauncherEnabled or config.RocketLauncherEnabled or (customs and (customs.Snowball or customs.Flamethrower or customs.SMK4)) then return end
    local delta = hitPart.Position - origin
    local range = tonumber(config.Range) or 1000
    if delta.Magnitude <= 0.001 or delta.Magnitude > range then return end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = {hitPart}
    local hit = Workspace:Raycast(origin, delta.Unit * (delta.Magnitude + hitPart.Size.Magnitude), params)
    if not hit or hit.Instance ~= hitPart then return end
    local humanoid = hitPart.Parent:FindFirstChildOfClass("Humanoid")
    local mods = humanoid and humanoid:GetAttribute("__ABSRBBULTS") and {SHKW = true} or nil
    local count = math.min(#bullets, math.max(1, math.floor(tonumber(config.BulletsPerShot) or 1)))
    for index = 1, count do SA.DamageEvent:FireServer("🧈", gun, key, index, hitPart, hit.Position, hit.Normal, mods, nil, nil, nil) end
    local marker = gun:FindFirstChild("Hitmarker")
    if marker and marker:IsA("BindableEvent") then marker:Fire(hitPart) end
    if HitLogEnabled then
      local damage = tonumber(config.Damage) or 0
      local multiplier = hitPart.Name == "Head" and (tonumber(config.HeadshotMultiplier) or 1) or (tonumber(config.LimbMultiplier) or 1)
      ProcessHitLog(player.Name, gun.Name, damage * multiplier * count, math.floor(delta.Magnitude), WB.Cached)
    end
  end
  local function SAHandler(_, key, _, gun, _, origin, bullets)
    if not SA.Enabled or not Camera or type(key) ~= "string" or typeof(origin) ~= "Vector3" or type(bullets) ~= "table" or #bullets == 0 then return end
    local tool = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Tool")
    if gun ~= tool or not gun:FindFirstChild("IsGun") then return end
    if SA.LastShotKey == key then return end
    SA.LastShotKey = key
    if math.random(1, 100) > SA.HitChance then return end
    local target = FindSATarget()
    local part = target and target.Character and target.Character:FindFirstChild(SA.TargetPart)
    if part then FireSAHits(gun, key, origin, bullets, part, target) end
  end
  SA.HandleShot = SAHandler
  if SA.VisualizeEvent then SA.VisualizeEvent.Event:Connect(SAHandler) end
end

local currentPartIndex = 1
local lastRandomSwap = 0
RunService.Heartbeat:Connect(function()
if not SA.Enabled then return end
local now = tick()
if SA.IsRandom and now - lastRandomSwap >= 0.1 then
  lastRandomSwap = now
  currentPartIndex = (currentPartIndex % #SA.RandomParts) + 1
  SA.TargetPart = SA.RandomParts[currentPartIndex]
end
end)

RunService:BindToRenderStep("RbWorldSettings", Enum.RenderPriority.Camera.Value + 7, function()
  local active = WV.WorldActive
  local function scalar(key, enabled, value)
    if enabled then
      if active[key] == nil then active[key] = WV_Lit[key] end
      if WV_Lit[key] ~= value then WV_Lit[key] = value end
    elseif active[key] ~= nil then
      WV_Lit[key], active[key] = active[key], nil
    end
  end
  scalar("ClockTime", WV.WorldTimeEnabled, WV.WorldTime)
  scalar("Ambient", WV.AmbientEnabled or WV.LightingModeEnabled, WV.AmbientEnabled and WV.AmbientColor or Color3.fromRGB(160, 160, 160))
  scalar("OutdoorAmbient", WV.AmbientEnabled or WV.LightingModeEnabled, WV.AmbientEnabled and WV.OutdoorAmbientColor or Color3.fromRGB(160, 160, 160))
  local mode = WV.LightingMode
  scalar("Brightness", WV.LightingModeEnabled, mode == "Future" and 2 or mode == "ShadowMap" and 2.5 or 3)
  scalar("GlobalShadows", WV.LightingModeEnabled, mode == "Future" or mode == "ShadowMap")
  WV.ApplyLightingMode()
  if WV.AtmosphereEnabled then
    local snapshot = active.Atmosphere
    if not snapshot then
      local object = WV_Lit:FindFirstChildOfClass("Atmosphere")
      snapshot = {Object = object or Instance.new("Atmosphere"), Created = object == nil}
      for _, key in ipairs({"Color", "Decay", "Density", "Haze", "Glare", "Offset"}) do snapshot[key] = snapshot.Object[key] end
      active.Atmosphere = snapshot
    end
    local object = snapshot.Object
    object.Parent = WV_Lit
    object.Color, object.Decay = WV.AtmoColor, WV.AtmoDecay
    object.Density, object.Haze = WV.AtmoDensity, WV.AtmoHaze
    object.Glare, object.Offset = WV.AtmoGlare, WV.AtmoOffset
  elseif active.Atmosphere then
    local snapshot = active.Atmosphere
    if snapshot.Created then snapshot.Object:Destroy()
    else
      for _, key in ipairs({"Color", "Decay", "Density", "Haze", "Glare", "Offset"}) do snapshot.Object[key] = snapshot[key] end
    end
    active.Atmosphere = nil
  end
  if WV.SkyboxEnabled then
    local snapshot = active.Sky
    if not snapshot then
      local object = WV_Lit:FindFirstChildOfClass("Sky")
      snapshot = {Object = object or Instance.new("Sky"), Created = object == nil}
      for _, face in ipairs({"Bk", "Dn", "Ft", "Lf", "Rt", "Up"}) do snapshot[face] = snapshot.Object["Skybox" .. face] end
      active.Sky = snapshot
    end
    snapshot.Object.Parent = WV_Lit
    local faces = WV_Skyboxes[WV.SkyboxType]
    if faces then
      for _, face in ipairs({"Bk", "Dn", "Ft", "Lf", "Rt", "Up"}) do snapshot.Object["Skybox" .. face] = "rbxassetid://" .. faces[face] end
    end
  elseif active.Sky then
    local snapshot = active.Sky
    if snapshot.Created then snapshot.Object:Destroy()
    else
      for _, face in ipairs({"Bk", "Dn", "Ft", "Lf", "Rt", "Up"}) do snapshot.Object["Skybox" .. face] = snapshot[face] end
    end
    active.Sky = nil
  end
  if WV.WeatherEnabled and WV_WeatherPart.Parent and Camera then WV_WeatherPart.CFrame = Camera.CFrame + Vector3.new(0, 25, 0) end
end)

RunService:BindToRenderStep("CAM_FOV_Enforce", Enum.RenderPriority.Camera.Value+2, function()
if not Camera or (not CAM_FOV and not AMB.Enabled and not AMB_Dirty) then return end
AMB_Dirty = false
if CAM_FOV then Camera.FieldOfView = CAM_FOV end
if AMB.Enabled then
  local cc = Camera:FindFirstChild("CATColorCorr")
  if not cc then
    cc = Instance.new("ColorCorrectionEffect")
    cc.Name   = "CATColorCorr"
    cc.Parent = Camera
  end
  cc.TintColor  = AMB.Color; cc.Brightness = AMB.Brightness
  cc.Contrast   = AMB.Density * 0.3; cc.Saturation = -(AMB.Density * 0.5)
  cc.Enabled    = true
else
  local cc = Camera:FindFirstChild("CATColorCorr")
  if cc then cc.Enabled = false end
end
end)

RunService.RenderStepped:Connect(function(dt)
if not HeadMode and not HandsModSelection then return end
local char = LocalPlayer.Character
if not (char and char.Parent) then return end
local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
local head  = char:FindFirstChild("Head")
local hrp   = char:FindFirstChild("HumanoidRootPart")

if HeadMode then
  local neck = (head and head:FindFirstChild("Neck")) or (torso and torso:FindFirstChild("Neck"))
  if HeadMode == "Hide head" and neck then
    if not OriginalNeckC0 then OriginalNeckC0 = neck.C0; OriginalNeckC1 = neck.C1 end
    neck.C0 = AC_Vals.NeckC0
    neck.C1 = AC_Vals.NeckC1
  elseif (HeadMode == "Yaw head" or HeadMode == "Custom") and hrp then
    if not DoTweak_fn and tick() >= DT_ScanNext then
      DT_ScanNext = tick() + 5
      task.defer(function()
        for _, candidate in getgc(true) do
          if type(candidate) == "function" then
            local info = debug.getinfo(candidate)
            if info and info.name == "DoTweak" and info.numparams == 11 then DoTweak_fn = candidate; break end
          end
        end
      end)
    end
    if DoTweak_fn then
      local angle
      if HeadMode == "Yaw head" then
        HeadYawTime = HeadYawTime + dt
        angle = math.sin(HeadYawTime * HeadRotSpeed) * math.rad(HeadYaw)
      else
        angle = math.rad(HeadCustomYaw)
      end
      local neckRot = CFrame.Angles(angle, 0, 0)
      pcall(DoTweak_fn, char, hrp.Position + Vector3.new(0, 10, 0), hrp.Position, neckRot.LookVector, true, false, true, true, true, 9e9, true)
    end
  end
end

if HandsModSelection and torso then
  local tool = char:FindFirstChildOfClass("Tool")
  if HandsModSelection == "Hands up" and tool then
    local lS = torso:FindFirstChild("Left Shoulder")
    local rS = torso:FindFirstChild("Right Shoulder")
    if lS then lS.C0 = AC_Vals.LShoulder end
    if rS then rS.C0 = AC_Vals.RShoulder end
    for _, v in ipairs(tool:GetDescendants()) do
      if v.Name == "Mag6D_Torso"  and v:IsA("Motor6D") then v.C0 = AC_Vals.Mag6D  end
      if v.Name == "Tool6D_Torso" and v:IsA("Motor6D") then v.C0 = AC_Vals.Tool6D end
    end
  end
end
end)

do
  local speedNode, jumpNodes, currentFolder = nil, {}, nil
  local function clear()
    if speedNode then speedNode:Destroy(); speedNode = nil end
    for _, node in ipairs(jumpNodes) do node:Destroy() end
    table.clear(jumpNodes)
  end
  local function ApplySpeedJump()
    if not SpeedState and not JumpState then clear(); currentFolder = nil; return end
    local character = LocalPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local api = ClientAPI.State()
    local stats = ClientAPI.Stats()
    local folder = stats and stats:FindFirstChild("Currents")
    if not humanoid or humanoid.Health <= 0 or not folder or type(api.AffectChar) ~= "function" then clear(); currentFolder = nil; return end
    if folder ~= currentFolder then clear(); currentFolder = folder end
    if SpeedState then
      if not speedNode or speedNode.Parent ~= folder then
        if speedNode then speedNode:Destroy() end
        speedNode = api.AffectChar("SP", math.huge, "RbSpeed", math.clamp(SpeedValue, 1, 100) / 16)
      end
      if speedNode then speedNode.Value = math.clamp(SpeedValue, 1, 100) / 16 end
    elseif speedNode then speedNode:Destroy(); speedNode = nil end
    if JumpState then
      local base = 40
      local crouching = stats:FindFirstChild("Crouching")
      local sprinting = stats:FindFirstChild("Sprinting")
      if crouching and crouching.Value then base = 0
      elseif sprinting and sprinting.Value then base = 45 end
      if humanoid:GetState() == Enum.HumanoidStateType.Swimming then base = 50 end
      local health = stats:FindFirstChild("HealthValues")
      if humanoid:GetState() ~= Enum.HumanoidStateType.Swimming and health then
        for _, name in ipairs({"Right Leg", "Left Leg"}) do
          local leg = health:FindFirstChild(name)
          local broken = leg and leg:FindFirstChild("Broken")
          if broken and broken.Value then base = base * 0.9 end
        end
      end
      local delta = base - math.clamp(JumpValue, 1, 100)
      local count = math.max(1, math.ceil(math.max(-delta, 0) / 30))
      while #jumpNodes > count do table.remove(jumpNodes):Destroy() end
      for index = 1, count do
        local node = jumpNodes[index]
        if not node or node.Parent ~= folder then
          if node then node:Destroy() end
          node = api.AffectChar("JR", math.huge, "RbJump" .. index, delta / count)
          if node then jumpNodes[index] = node end
        end
        if node then node.Value = delta / count end
      end
    else
      for _, node in ipairs(jumpNodes) do node:Destroy() end
      table.clear(jumpNodes)
    end
  end
  RunService.PreSimulation:Connect(function()
    PoseState.Restore()
    DS.AppliedOffset = Vector3.zero
    Invis_SavedCF = nil
  end)
  RunService:UnbindFromRenderStep("RbSpeedJump")
  RunService.PreSimulation:Connect(ApplySpeedJump)
  LocalPlayer.CharacterRemoving:Connect(function() clear(); currentFolder = nil end)
end

RunService:BindToRenderStep("RbCamlock", Enum.RenderPriority.Camera.Value + 8, function(dt)
if not CL.Enabled or not Camera then return end
local char = LocalPlayer.Character
local hum = char and char:FindFirstChildOfClass("Humanoid")
if not ShouldLock() then CL.CurrentTarget = nil; CL.LockedPart = nil; return end
local origin = Camera.CFrame.Position
CL.ScanTimer = CL.ScanTimer + dt
if CL.ScanTimer > 0.1 then
  CL.ScanTimer = 0
  local best, bDist, b3D = nil, CL.FOV, math.huge
  for _, p in ipairs(Players:GetPlayers()) do
    if p ~= LocalPlayer and p.Character then
      if not table.find(WhiteList,p.Name) and (not CL.TargetOnly or table.find(TargetList,p.Name)) then
        local ph = p.Character:FindFirstChild("Humanoid")
        local pr = p.Character:FindFirstChild("HumanoidRootPart")
        if ph and ph.Health > (CL.DownCheck and 15 or 0) and pr then
          local sp, on = Camera:WorldToViewportPoint(pr.Position)
          local sd = (Vector2.new(sp.X, sp.Y) - Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)).Magnitude
          local d3 = (pr.Position - origin).Magnitude
          if d3 < 15 then
            if d3 < b3D and IsVisible(origin, pr) then b3D = d3; best = p.Character; bDist = 0 end
          elseif on and sd < bDist and IsVisible(origin, pr) then bDist = sd; best = p.Character end
        end
      end
    end
  end
  CL.CurrentTarget = best
end
if CL.CurrentTarget then
  if tick() - CL.LastSwitchTime >= CL.Delay then
    local vp = GetVisibleParts(origin, CL.CurrentTarget)
    CL.LockedPart = #vp > 0 and vp[math.random(1, #vp)] or nil
    CL.LastSwitchTime = tick()
  end
  if CL.LockedPart and CL.LockedPart:IsDescendantOf(CL.CurrentTarget) then
    local targetHumanoid = CL.CurrentTarget:FindFirstChildOfClass("Humanoid")
    if not targetHumanoid or targetHumanoid.Health <= 0 then CL.CurrentTarget, CL.LockedPart = nil, nil; return end
    local jit = Vector3.new((math.random()-0.5)*CL.Shake, (math.random()-0.5)*CL.Shake, (math.random()-0.5)*CL.Shake)
    local tPos = CL.LockedPart.Position
    if CL.AutoPrediction then
      local ctool = char and char:FindFirstChildOfClass("Tool")
      local bs = nil
      if ctool then
        local cdata = ClientAPI.Config(ctool)
        if cdata and type(cdata.BulletSettings) == "table" then bs = cdata.BulletSettings end
      end
      if ctool ~= CL.CachedTool then
        CL.CachedTool = ctool
        CL.CachedVel = (bs and bs.Velocity) or 1100
      elseif bs and bs.Velocity then
        CL.CachedVel = bs.Velocity
      end
      if CL.CachedVel < 1 then CL.CachedVel = 1100 end
      local dist = (tPos - origin).Magnitude
      local tt = dist / CL.CachedVel
      local vel = CL.LockedPart.AssemblyLinearVelocity
      local acc = (bs and bs.Acceleration) or Vector3.zero
      tPos = tPos + vel * tt - acc * (0.5 * tt * tt)
    end
    local aimDir = tPos + jit - origin
    if aimDir.Magnitude > 0.01 then
      Camera.CFrame = CFrame.lookAt(origin, origin + Camera.CFrame.LookVector:Lerp(aimDir.Unit, CL.Power))
    end
  end
end
end)

local function GunCfgRB(tool)
  return ClientAPI.Config(tool)
end

RunService.Heartbeat:Connect(function()
  if not RB_State or not Valid_Pair then return end
  local character = LocalPlayer.Character
  local tool = character and character:FindFirstChildOfClass("Tool")
  local humanoid = character and character:FindFirstChildOfClass("Humanoid")
  if not tool or not tool:FindFirstChild("IsGun") or not humanoid or humanoid.Health <= 0 then return end
  local reload = ReloadState.Tools[tool]
  if reload and reload.Busy then return end
  local pair = Valid_Pair
  local target = pair.Target and pair.Target.Character
  local targetHum = target and target:FindFirstChildOfClass("Humanoid")
  if not targetHum or targetHum.Health <= (DownCheck and 15 or 0) or target:FindFirstChildOfClass("ForceField") then return end
  local config = GunCfgRB(tool)
  if not config then return end
  local rate = tonumber(config.FireRate)
  if not rate or rate <= 0 then return end
  local interval = math.max(1, math.ceil(60 / rate - 1e-6)) / 60
  if not RF_State then interval = math.max(interval, 0.12) end
  if tick() - Last_Shot < interval then return end
  local values = tool:FindFirstChild("Values")
  local ammo = values and values:FindFirstChild("SERVER_Ammo")
  if not ammo or ammo.Value <= 0 then return end
  local part = GetTargetPartForGun(target, config, pair.Part)
  if not part or not part:IsA("BasePart") then return end
  local point = part.Position
  if pair.Part == part and pair.Hit then
    local offset = part.CFrame:PointToObjectSpace(pair.Hit)
    local half = part.Size * 0.5
    point = part.CFrame:PointToWorldSpace(Vector3.new(math.clamp(offset.X, -half.X, half.X), math.clamp(offset.Y, -half.Y, half.Y), math.clamp(offset.Z, -half.Z, half.Z)))
  end
  local delta = point - pair.Origin
  if delta.Magnitude < 0.01 or delta.Magnitude > (tonumber(config.Range) or 1000) then return end
  local direction = delta.Unit
  local key = MakeShotKey()
  local customs = config.Customs or {}
  if config.GrenadeLauncherEnabled or config.RocketLauncherEnabled or config.MinigunEnabled or config.ChargeUpEnabled
    or customs.Snowball or customs.Flamethrower or customs.SMK4 or customs.UnderbarrelLauncher then
    local controller = ClientAPI.Gun(tool)
    if not controller or WB.NativeBusy or not Camera then return end
    WB.NativeBusy = true
    Last_Shot = tick()
    task.spawn(function()
      local camera, saved = Camera, Camera.CFrame
      camera.CFrame = CFrame.lookAt(camera.CFrame.Position, point)
      local holdTime = math.max(interval, config.ChargeUpSettings and tonumber(config.ChargeUpSettings.ChargeTime) or 0.1)
      task.delay(holdTime + 0.05, function()
        controller.DEACTIIV(true)
        if Workspace.CurrentCamera == camera then camera.CFrame = saved end
        WB.NativeBusy = false
      end)
      controller.ACTIIV(true)
    end)
    return
  end
  local params = RaycastParams.new()
  params.FilterType = Enum.RaycastFilterType.Include
  params.FilterDescendantsInstances = {part}
  local hit = Workspace:Raycast(pair.Origin, direction * (delta.Magnitude + part.Size.Magnitude), params)
  if not hit or hit.Instance ~= part then return end
  local count = math.max(1, math.floor(tonumber(config.BulletsPerShot) or 1))
  local directions = table.create(count, direction)
  local bulletType = config.BulletTypeChange and config.BulletTypeChange.Enabled and config.BulletTypeChange.M1 or nil
  GN_S:FireServer(GunToken(), key, tool, "FDS9I83", pair.Origin, directions, bulletType, nil)
  local mods = targetHum:GetAttribute("__ABSRBBULTS") and {SHKW = true} or nil
  for index = 1, count do ZF_H:FireServer("🧈", tool, key, index, part, hit.Position, hit.Normal, mods, nil, nil, nil) end
  local marker = tool:FindFirstChild("Hitmarker")
  if marker and marker:IsA("BindableEvent") then marker:Fire(part) end
  if HitLogEnabled then
    local damage = tonumber(config.Damage) or 0
    local multiplier = part.Name == "Head" and (tonumber(config.HeadshotMultiplier) or 1) or (tonumber(config.LimbMultiplier) or 1)
    ProcessHitLog(pair.Target.Name, tool.Name, damage * multiplier * count, math.floor(delta.Magnitude), WB.Cached)
  end
  Last_Shot = tick()
end)

RunService.Heartbeat:Connect(function()
if not MC.AntiShift then return end
local char = LocalPlayer.Character
local tool = char and char:FindFirstChildOfClass("Tool")
local hasGun = tool ~= nil and tool:FindFirstChild("IsGun") ~= nil
if lastTickHadGun and not hasGun then
  task.delay(MC.ShiftDelay, function()
  if not MC.AntiShift then return end
  local current = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Tool")
  if current and current:FindFirstChild("IsGun") then return end
  if ChangeMouseLockEvent then ChangeMouseLockEvent:Fire(false, nil, true) end
  UIS.MouseBehavior = Enum.MouseBehavior.Default
end)
end
lastTickHadGun = hasGun
end)

RunService.Heartbeat:Connect(function()
if not (NametagEnabled or DistanceEnabled or HealthEnabled) then return end
local myChar = LocalPlayer.Character
local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
if not myRoot then return end
local now = tick()
if now - LastVisualUpdate >= ((myRoot.Velocity.Magnitude > (CONFIG.VelocityThreshold or 0.5)) and CONFIG.Rate_Active or CONFIG.Rate_Idle) then
  LastVisualUpdate = now
  for _, player in pairs(Players:GetPlayers()) do
    if player ~= LocalPlayer and player.Character then
      local ch = player.Character
      local h = ch:FindFirstChildOfClass("Humanoid")
      local alive = h and h.Health > 0
      local show = alive and (not espSets.targetOnly or table.find(TargetList, player.Name) ~= nil)
      local tag = GetCustomTag(ch, "CAT_NameTag", CONFIG.NameOffset)
      if tag then
        local showName = NametagEnabled and show
        local showDist = DistanceEnabled and show
        local scaledHP = h and math.clamp(math.ceil(h.Health / math.max(h.MaxHealth, 1) * 100), 0, 100) or 0
        local showHP = HealthEnabled and show and scaledHP < 100
        tag.Enabled = (showName or showDist)
        local nameL = tag:FindFirstChild("L")
        local distL = tag:FindFirstChild("DL")
        if nameL then
          nameL.Visible = showName
          if showName then
            if table.find(WhiteList, player.Name) ~= nil then nameL.TextColor3 = Color3.fromRGB(135,206,235)
            elseif table.find(TargetList, player.Name) ~= nil then nameL.TextColor3 = Color3.fromRGB(255,0,0)
            else nameL.TextColor3 = Color3.fromRGB(255,255,255) end
          end
        end
        if distL then distL.Visible = showDist end
      end
      local hpTag = ch:FindFirstChild("CAT_HPTag")
      if hpTag then
        local scaledHP = h and math.clamp(math.ceil(h.Health / math.max(h.MaxHealth, 1) * 100), 0, 100) or 0
        local showHP = HealthEnabled and show and scaledHP < 100
        hpTag.Enabled = showHP
        if showHP then
          local l = hpTag:FindFirstChild("L")
          if l then l.Text = tostring(scaledHP) end
        end
      end
      local ffTag = ch:FindFirstChild("CAT_FFTag")
      if ffTag then
        local hasFF = ch:FindFirstChildOfClass("ForceField") ~= nil
        ffTag.Enabled = (NametagEnabled or DistanceEnabled or HealthEnabled) and show and hasFF
      end
    end
  end
end
if now - LastContentUpdate >= CONFIG.ContentRate then
  LastContentUpdate = now
  local myPos = GetLocalRealPosition()
  for _, player in pairs(Players:GetPlayers()) do
    if player.Character then
      local tag = player.Character:FindFirstChild("CAT_NameTag")
      if tag and tag.Enabled then
        local nameL = tag:FindFirstChild("L")
        local distL = tag:FindFirstChild("DL")
        local tr = player.Character:FindFirstChild("HumanoidRootPart")
        if nameL and nameL.Visible then nameL.Text = player.Name end
        if distL and distL.Visible and tr then
          distL.Text = math.floor((myPos - tr.Position).Magnitude) .. "M"
        end
      end
    end
  end
end
end)

local function onCharacterAdded()
  FF_S.BodyProps, FF_S.ToolProps = {}, {}
  OriginalNeckC0, OriginalNeckC1 = nil, nil
  PoseState.Restore()
  DS.AppliedOffset, DS.CurrentOffset = Vector3.zero, Vector3.zero
  Valid_Pair, Locked_Path = nil, nil
  if Invis_Track then Invis_Track:Stop(0); Invis_Track:Destroy() end
  Invis_Track, Invis_SavedCF = nil, nil
  if LF.Track1 then LF.Track1:Stop(0); LF.Track1:Destroy() end
  if LF.Track2 then LF.Track2:Stop(0); LF.Track2:Destroy() end
  LF.Track1, LF.Track2, LF.Angle = nil, nil, 0
  FlyOff()
  FLY.LastSafeCF = nil
  if FLY.Btn then
    FLY.Btn.Text = "OFF"
    FLY.Btn.BackgroundColor3 = Color3.fromRGB(185, 45, 45)
  end
end

local function MonitorChar(c)
  if c then CurrentHum = c:WaitForChild("Humanoid",10) end
end

if LocalPlayer.Character then
  task.spawn(onCharacterAdded)
  MonitorChar(LocalPlayer.Character)
end
LocalPlayer.CharacterAdded:Connect(onCharacterAdded)
LocalPlayer.CharacterAdded:Connect(MonitorChar)

local function OnToolEquipped(tool)
  task.spawn(function()
  task.wait(0.15)
  if not FF_S.ToolEnabled then return end
  if not tool or not tool.Parent then return end
  for _, p in ipairs(tool:GetDescendants()) do
    if p:IsA("BasePart") then
      if not FF_S.ToolProps[p] then FF_S.ToolProps[p] = {Material=p.Material, Color=p.Color} end
      p.Material = Enum.Material.ForceField; p.Color = FF_S.Color
    end
  end
end)
end

LocalPlayer.CharacterAdded:Connect(function(char)
char.ChildAdded:Connect(function(obj) if obj:IsA("Tool") then OnToolEquipped(obj) end end)
MonitorChar(char)
end)
if LocalPlayer.Character then
  LocalPlayer.Character.ChildAdded:Connect(function(obj) if obj:IsA("Tool") then OnToolEquipped(obj) end end)
end

RunService.PreSimulation:Connect(function()
  if not FLY.Active then return end
  local character = LocalPlayer.Character
  local humanoid = character and character:FindFirstChildOfClass("Humanoid")
  local root = character and character:FindFirstChild("HumanoidRootPart")
  if character ~= FLY.Character or not humanoid or humanoid.Health <= 0 or not root or not FLY.Velocity then FlyOff(); return end
  local direction = FlyGetInputDir()
  if FLY.Vertical then direction = direction + Vector3.new(0, FLY.Vertical, 0) end
  if direction.Magnitude > 1 then direction = direction.Unit end
  FLY.Velocity.VectorVelocity = direction * FLY.Speed
  root.AssemblyAngularVelocity = Vector3.zero
  if FLY.SpeedLabel then FLY.SpeedLabel.Text = "spd  " .. FLY.Speed end
end)
LocalPlayer.CharacterRemoving:Connect(FlyOff)

RunService:BindToRenderStep("InvisFix", Enum.RenderPriority.Camera.Value - 1, function()
  PoseState.Restore()
  DS.AppliedOffset = Vector3.zero
  Invis_SavedCF = nil
  if Invis_Track and Invis_Track.IsPlaying then Invis_Track:Stop(0) end
end)

RunService:BindToRenderStep("LuanFeiAnimFix", 199, function()
if LF.Enabled and not Invis_Enabled then
  if LF.Track1 then pcall(function() LF.Track1:Stop(0) end) end
  if LF.Track2 then pcall(function() LF.Track2:Stop(0) end) end
end
end)

RunService:UnbindFromRenderStep("SmoothMovementCamera")
function MC.SetSmoothCam(enabled)
  enabled = enabled == true
  if MC.SmoothCam == enabled then return end
  MC.SmoothCam = enabled
  RunService:UnbindFromRenderStep("SmoothMovementCamera")
  if not enabled then return end

  local maxLag, snapDistance, zoomSnap, maxFrameTime = 2, 12, 0.25, 0.25
  local lastCamera, lastSubject, lastType, lastCharacter, lastDistance, smoothPos
  local rayParams = RaycastParams.new()
  rayParams.FilterType = Enum.RaycastFilterType.Exclude
  rayParams.IgnoreWater = true
  rayParams.RespectCanCollide = true

  RunService:BindToRenderStep("SmoothMovementCamera", Enum.RenderPriority.Camera.Value + 6, function(dt)
    local camera = Workspace.CurrentCamera
    if not camera then
      lastCamera, lastSubject, lastType, lastCharacter, lastDistance, smoothPos = nil, nil, nil, nil, nil, nil
      rayParams.FilterDescendantsInstances = {}
      return
    end
    local subject, kind, character = camera.CameraSubject, camera.CameraType, LocalPlayer.Character
    local pose = camera.CFrame
    local position = pose.Position
    local distance = (position - camera.Focus.Position).Magnitude
    if not smoothPos or camera ~= lastCamera or subject ~= lastSubject or kind ~= lastType or character ~= lastCharacter then
      lastCamera, lastSubject, lastType, lastCharacter = camera, subject, kind, character
      rayParams.FilterDescendantsInstances = character and {camera, character} or {camera}
      smoothPos, lastDistance = position, distance
      return
    end

    local movedCloser = distance < lastDistance - zoomSnap
    lastDistance = distance
    if not subject or kind == Enum.CameraType.Scriptable or movedCloser
      or dt <= 0 or dt > maxFrameTime or (position - smoothPos).Magnitude > snapDistance then
      smoothPos = position
      return
    end

    local alpha = 1 - math.exp(-MC.LerpSpeed * dt)
    local offset = smoothPos:Lerp(position, alpha) - position
    local magnitude = offset.Magnitude
    if magnitude < 0.001 then
      smoothPos = position
      return
    end
    if magnitude > maxLag then offset = offset * (maxLag / magnitude) end
    if Workspace:Raycast(position, offset, rayParams) then
      smoothPos = position
      return
    end
    smoothPos = position + offset
    camera.CFrame = pose + offset
  end)
end

RunService.Heartbeat:Connect(function(dt)
DoSkinUpdate()
ApplySpoofs(dt)
DoInvisible()
DoRagebot()
end)

end
local Window = WindUI:CreateWindow({
    Title = "YDCHUB | 犯罪",
    Author = "YDCHUB",
    Folder = "YDCHUB",
    Size = UDim2.fromOffset(520, 390),
    Transparent = true,
    Theme = "Dark",
    User = {Enabled = false, Callback = function() end, Anonymous = false},
    SideBarWidth = 132,
    ScrollBarEnabled = true,
    Background = nil,
    Radius = 0,
})
Window:EditOpenButton({
    Title = "YDC HUB · 犯罪",
    Enabled = true,
    CornerRadius = UDim.new(0, 0),
    StrokeThickness = 1,
    Color = ColorSequence.new(Color3.fromRGB(125, 135, 145)),
    Draggable = false,
})
local mainGui = Window.Parent
if mainGui then
    local function applySaintFont(obj)
        if obj:IsA("TextLabel") or obj:IsA("TextButton") then
            if obj.Font ~= Enum.Font.Code then
                obj.Font = Enum.Font.GothamMedium
            end
        end
    end
    for _, obj in ipairs(mainGui:GetDescendants()) do
        applySaintFont(obj)
        if obj:IsA("UICorner") then
            obj.CornerRadius = UDim.new(0, 0)
        end
    end
    mainGui.DescendantAdded:Connect(function(obj)
        applySaintFont(obj)
        if obj:IsA("UICorner") then
            obj.CornerRadius = UDim.new(0, 0)
        end
    end)
end

local function MakeTabAdapter(tab)
    local adapter = {}
    function adapter:AddLeftGroupbox() return self end
    function adapter:AddRightGroupbox() return self end
    function adapter:AddToggle(id, cfg)
        local state = {Value = cfg.Default == true}
        local control
        control = tab:Toggle({
            Title = cfg.Text or id,
            Default = cfg.Default == true,
            Callback = function(v)
                state.Value = v == true
                if cfg.Callback then cfg.Callback(v) end
            end
        })
        function state:SetValue(v)
            self.Value = v == true
            local applied = false
            if control then
                for _, method in ipairs({"SetValue", "Set"}) do
                    if type(control[method]) == "function" then
                        local ok = pcall(control[method], control, v)
                        if ok then applied = true break end
                    end
                end
            end
            if not applied and cfg.Callback then cfg.Callback(v) end
        end
        function state:AddColorPicker(name, colorCfg)
            pcall(function()
                tab:Colorpicker({
                    Title = colorCfg.Title or name,
                    Default = colorCfg.Default,
                    Callback = colorCfg.Callback
                })
            end)
            return self
        end
        function state:AddKeyPicker(_, keyCfg)
            local keyName = keyCfg and keyCfg.Default or "RightShift"
            local keyCode = Enum.KeyCode[keyName] or Enum.KeyCode.RightShift
            UIS.InputBegan:Connect(function(input, processed)
                if processed or input.KeyCode ~= keyCode then return end
                if Window then
                    if Window.Close and Window.Open then
                        if Window.UIElements and Window.UIElements.Main and Window.UIElements.Main.Visible then
                            pcall(function() Window:Close() end)
                        else
                            pcall(function() Window:Open() end)
                        end
                    end
                end
            end)
            return self
        end
        Options[id] = state
        return state
    end
    function adapter:AddSlider(id, cfg)
        local state = {Value = cfg.Default}
        tab:Slider({
            Title = cfg.Text or id,
            Value = {Min = cfg.Min, Max = cfg.Max, Default = cfg.Default},
            Step = cfg.Rounding and (10 ^ -cfg.Rounding) or nil,
            Callback = function(v)
                state.Value = v
                if cfg.Callback then cfg.Callback(v) end
            end
        })
        Options[id] = state
        return state
    end
    function adapter:AddDropdown(id, cfg)
        local values = cfg.Values or {}
        local defaultValue = cfg.Default
        if type(defaultValue) == "number" then defaultValue = values[defaultValue] end
        if defaultValue == nil then defaultValue = values[1] end
        local state = {Value = defaultValue, Values = values}
        local control = tab:Dropdown({
            Title = cfg.Text or id,
            Values = values,
            Value = defaultValue,
            Multi = cfg.Multi == true,
            AllowNone = cfg.AllowNone == true,
            Callback = function(v)
                state.Value = v
                if cfg.Callback then
                    if cfg.Multi then
                        local selected = {}
                        if type(v) == "table" then
                            for k, item in pairs(v) do
                                if type(k) == "number" then selected[item] = true
                                elseif item then selected[k] = true end
                            end
                        end
                        cfg.Callback(selected)
                    else
                        cfg.Callback(v)
                    end
                end
            end
        })
        function state:SetValues(newValues)
            self.Values = newValues
            if control then
                for _, method in ipairs({"SetValues", "Refresh", "SetOptions"}) do
                    if type(control[method]) == "function" then
                        pcall(control[method], control, newValues)
                        break
                    end
                end
            end
        end
        Options[id] = state
        return state
    end
    function adapter:AddButton(cfg)
        return tab:Button({Title = cfg.Text or "按钮", Callback = cfg.Func})
    end
    return adapter
end

local Tabs = {
    Rage = MakeTabAdapter(Window:Tab({Title = "核心功能"})),
    Silent = MakeTabAdapter(Window:Tab({Title = "精准瞄准"})),
    Visuals = MakeTabAdapter(Window:Tab({Title = "透视信息"})),
    Player = MakeTabAdapter(Window:Tab({Title = "角色设置"})),
    Misc = MakeTabAdapter(Window:Tab({Title = "金钱功能"}))
}
Tabs.Camlock = Tabs.Silent
Tabs.Antis = Tabs.Rage
Tabs.Target = Tabs.Visuals

local RageGroup = Tabs.Rage:AddLeftGroupbox("狂暴设置")
RageGroup:AddToggle("RagebotToggle", { Text = "狂暴bot", Default = false, Callback = function(v) RB_State = v end }):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "菜单快捷键" })
RageGroup:AddToggle("RapidFireToggle", { Text = "快速射击", Default = false, Callback = function(v) RF_State = v end })
RageGroup:AddToggle("AutoReloadToggle", { Text = "自动换弹", Default = false, Callback = function(v)
AutoReload = v; if v then AutoReloadSetup() else clearReloadConnections() end
end })
RageGroup:AddToggle("DownCheckToggle", { Text = "下蹲检测", Default = false, Callback = function(v) DownCheck = v end })

RageGroup:AddSlider("MaxCacheSlider", { Text = "最大射速", Min = 0.1, Max = 25, Default = 0.5, Rounding = 2, Callback = function(v) WB.Threshold = v end })
RageGroup:AddSlider("OriginRadiusSlider", { Text = "命中率", Min = 0.1, Max = 20, Default = 18.5, Rounding = 2, Callback = function(v) Origin_Radius = v end })
RageGroup:AddSlider("OriginScansSlider", { Text = "精准度", Min = 1, Max = 50, Default = 24, Rounding = 0, Callback = function(v) Origin_Scans = math.floor(v) end })
RageGroup:AddSlider("ScanRateSlider", { Text = "攻击速度", Min = 1, Max = 60, Default = 14, Rounding = 0, Callback = function(v) ScanRate = math.floor(v) end })
RageGroup:AddSlider("HitRadiusSlider", { Text = "命中半径", Min = 0.1, Max = 25, Default = 23.5, Rounding = 2, Callback = function(v) Hit_Radius = v end })
RageGroup:AddSlider("HitScansSlider", { Text = "命中速度", Min = 1, Max = 50, Default = 24, Rounding = 0, Callback = function(v) Hit_Scans = math.floor(v) end })

local TargetGroup = Tabs.Rage:AddRightGroupbox("目标选择")
TargetGroup:AddDropdown("TargetModeDropdown", { Values = {"Near", "Mouse", "Centre", "Lock"}, Default = 1, Text = "目标选择模式", Callback = function(v) TargetMode = v end })
TargetGroup:AddDropdown("HitSoundDropdown", { Values = {"None", "Skeet", "Neverlose", "Gamesense"}, Default = 1, Text = "命中音效", Callback = function(v) HitSoundSelection = v end })

local MeleeGroup = Tabs.Rage:AddRightGroupbox("近战功能")
MeleeGroup:AddToggle("MeleeAuraToggle", { Text = "近战光环", Default = false, Callback = function(v) MA.Enabled = v
  if v then StartMeleeLoop()
  end
end })
MeleeGroup:AddToggle("MeleeTargetOnlyToggle", { Text = "单目标攻击", Default = false, Callback = function(v) MA.TargetOnly = v end })
MeleeGroup:AddToggle("MeleeDownCheckToggle", { Text = "下蹲检测", Default = false, Callback = function(v) MA.DownCheck = v end })
MeleeGroup:AddToggle("MeleeShowAnimToggle", { Text = "显示动画", Default = true, Callback = function(v) MA.ShowAnim = v end })
MeleeGroup:AddSlider("MeleeDistanceSlider", { Text = "攻击光环范围", Min = 5, Max = 25, Default = 20, Rounding = 0, Callback = function(v) MA.Distance = v end })
MeleeGroup:AddDropdown("MeleePartDropdown", { Values = {"Random", "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg"}, Default = 1, Text = "攻击部位", Callback = function(v) MA.TargetPart = v end })

local SilentGroup = Tabs.Silent:AddLeftGroupbox("子追设置")
SilentGroup:AddToggle("SilentToggle", { Text = "启用子追", Default = false, Callback = function(v) SA.Enabled = v end })
SilentGroup:AddDropdown("SilentPartDropdown", { Values = {"Random", "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg"}, Default = 2, Text = "目标部位", Callback = function(v)
if v == "Random" then SA.IsRandom = true; SA.RandomIdx = 1; SA.RandomTimer = 0; SA.TargetPart = SA.RandomParts[1]
else SA.IsRandom = false; SA.TargetPart = v end
end })
SilentGroup:AddSlider("HitChanceSlider", { Text = "命中概率", Min = 0, Max = 100, Default = 100, Rounding = 0, Callback = function(v) SA.HitChance = v end })
SilentGroup:AddToggle("WallCheckToggle", { Text = "墙壁检测", Default = true, Callback = function(v) SA.WallCheck = v end })

local FOVGroup = Tabs.Silent:AddRightGroupbox("FOV设置")
FOVGroup:AddToggle("DrawFOVToggle", { Text = "显示Fov圈", Default = false, Callback = function(v) SA.FOV_Visible = v end }):AddColorPicker('FOVColorPicker', { Default = Color3.fromRGB(255, 0, 0), Title = "颜色选择", Callback = function(v) SA.FOV_Color = v end })
FOVGroup:AddDropdown("FOVPositionDropdown", { Values = {"Center", "Mouse"}, Default = 1, Text = "显示位置", Callback = function(v) SA.FOV_PositionMode = v end })
FOVGroup:AddSlider("FOVRadiusSlider", { Text = "Fov圈半径", Min = 10, Max = 600, Default = 100, Rounding = 0, Callback = function(v) SA.FOV_Radius = v end })
FOVGroup:AddSlider("FOVSidesSlider", { Text = "线条粗细", Min = 3, Max = 32, Default = 16, Rounding = 0, Callback = function(v) SA.FOV_Sides = math.floor(v) end })
FOVGroup:AddToggle("FOVSpinToggle", { Text = "旋转", Default = false, Callback = function(v) SA.FOV_SpinEnabled = v end })
FOVGroup:AddSlider("FOVSpinSpeedSlider", { Text = "旋转速度", Min = 0, Max = 500, Default = 50, Rounding = 0, Callback = function(v) SA.FOV_SpinSpeed = v end })

local CamlockGroup = Tabs.Camlock:AddLeftGroupbox("自瞄设置")
CamlockGroup:AddToggle("CamlockToggle", { Text = "开启/关闭自瞄", Default = false, Callback = function(v) CL.Enabled = v end })
CamlockGroup:AddToggle("TargetOnlyToggle", { Text = "单目标瞄准", Default = false, Callback = function(v) CL.TargetOnly = v end })
CamlockGroup:AddToggle("AutoPredictionToggle", { Text = "预判自瞄", Default = false, Callback = function(v) CL.AutoPrediction = v end })
CamlockGroup:AddToggle("DownCheckCamToggle", { Text = "下蹲检测", Default = false, Callback = function(v) CL.DownCheck = v end })
CamlockGroup:AddSlider("CamlockFOVSlider", { Text = "自瞄范围", Min = 10, Max = 800, Default = 170, Rounding = 0, Callback = function(v) CL.FOV = v end })
CamlockGroup:AddSlider("CamlockPowerSlider", { Text = "自瞄强度", Min = 0.1, Max = 1, Default = 1, Rounding = 1, Callback = function(v) CL.Power = v end })
CamlockGroup:AddSlider("CamlockShakeSlider", { Text = "自瞄摆动", Min = 0, Max = 1, Default = 0.2, Rounding = 1, Callback = function(v) CL.Shake = v end })
CamlockGroup:AddSlider("CamlockDelaySlider", { Text = "自瞄延迟", Min = 0.1, Max = 1, Default = 0.1, Rounding = 1, Callback = function(v) CL.Delay = v end })

local CLPartsGroup = Tabs.Camlock:AddRightGroupbox("自瞄配置")
CLPartsGroup:AddDropdown("CamlockPartsDropdown", { Values = {"Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg"}, Default = 1, Multi = true, Text = "瞄准部位", Callback = function(v)
CL.TargetParts = {}
for key, val in pairs(v) do if val then table.insert(CL.TargetParts, key) end end
if #CL.TargetParts == 0 then CL.TargetParts = {"Head"} end
end })

local NoRecoilGroup = Tabs.Camlock:AddRightGroupbox("后坐力控制")
NoRecoilGroup:AddToggle("NoRecoilToggle", { Text = "消除后坐力", Default = false, Callback = function(v) if v then NR_Enable() else NR_Disable() end end })
NoRecoilGroup:AddSlider("RecoilValSlider", { Text = "后坐力强度", Min = 0, Max = 1, Default = 0, Rounding = 1, Callback = function(v) NR.RecoilVal = v; if NR.Enabled then NR_Apply() end end })

local SkinGroup = Tabs.Visuals:AddLeftGroupbox("皮肤功能")
SkinGroup:AddToggle("BodyFFToggle", { Text = "身体力场", Default = false, Callback = function(v)
FF_S.BodyEnabled = v
if v then
  local char = LocalPlayer.Character
  if char then for _, p in ipairs(char:GetChildren()) do if IsBodyPart(p) and not FF_S.BodyProps[p] then FF_S.BodyProps[p] = {Material=p.Material, Color=p.Color} end end end
  task.delay(0.1, function() if FF_S.BodyEnabled then ApplyBodyFF() end end)
else RestoreBody() end
end }):AddColorPicker('BodyFFColor', { Default = FF_S.Color, Title = "颜色选择", Callback = function(c) FF_S.Color = c; if FF_S.BodyEnabled then ApplyBodyFF() end end })
SkinGroup:AddToggle("ToolFFToggle", { Text = "工具力场", Default = false, Callback = function(v)
FF_S.ToolEnabled = v
if v then
  local char = LocalPlayer.Character; local tool = char and char:FindFirstChildOfClass("Tool")
  if tool then for _, p in ipairs(tool:GetDescendants()) do if p:IsA("BasePart") and not FF_S.ToolProps[p] then FF_S.ToolProps[p] = {Material=p.Material, Color=p.Color} end end end
  task.delay(0.1, function() if FF_S.ToolEnabled then ApplyToolFF() end end)
else RestoreTool() end
end })

local TracerGroup = Tabs.Visuals:AddRightGroupbox("子弹显示")
TracerGroup:AddToggle("TracerToggle", { Text = "弹道显示", Default = false, Callback = function(v) TR.Enabled = v end }):AddColorPicker('TracerColor', { Default = TR.Color, Title = "颜色选择", Callback = function(c) TR.Color = c end })
TracerGroup:AddSlider("TracerSizeSlider", { Text = "范围大小", Min = 0.1, Max = 10, Default = 1, Rounding = 1, Callback = function(v) TR.Size = v end })

local HitLogGroup = Tabs.Visuals:AddLeftGroupbox("命中日志")
HitLogGroup:AddToggle("HitLogToggle", { Text = "命中记录", Default = false, Callback = function(v) HitLogEnabled = v; if HitLog.Gui then HitLog.Gui.Enabled = v end end })

local ESPGroup = Tabs.Visuals:AddLeftGroupbox("透视功能")
ESPGroup:AddToggle("NametagToggle", { Text = "显示名字", Default = false, Callback = function(v) NametagEnabled = v; if not v then for _, p in pairs(Players:GetPlayers()) do local t = p.Character and p.Character:FindFirstChild("CAT_NameTag"); if t then t.Enabled = false end end end end })
ESPGroup:AddToggle("DistanceToggle", { Text = "显示距离", Default = false, Callback = function(v) DistanceEnabled = v end })
ESPGroup:AddToggle("HealthToggle", { Text = "显示血量", Default = false, Callback = function(v) HealthEnabled = v end })
ESPGroup:AddToggle("SafeChamsToggle", { Text = "安全高亮显示", Default = false, Callback = function(v) SafeChamsEnabled = v; if v then StartSafeChams() end end })

ESPGroup:AddToggle("ChamsToggle", { Text = "常规高亮显示", Default = false, Callback = function(v)
espSets.enabled = v
if not v then
  if BoxESP.Conn.M then BoxESP.Conn.M:Disconnect() end
  for _, c in pairs(BoxESP.Conn) do if typeof(c) == "RBXScriptConnection" then c:Disconnect() end end
  for p in pairs(BoxESP.Boxes) do clearBoxes(p) end; BoxESP = {Boxes={}, Conn={}}
  else
    local function s(p) if p == LocalPlayer then return end; BoxESP.Conn[p] = p.CharacterAdded:Connect(function() task.wait(0.5); updatePlayerBoxes(p) end); if p.Character then updatePlayerBoxes(p) end end
    for _, p in pairs(Players:GetPlayers()) do s(p) end; BoxESP.Conn.M = Players.PlayerAdded:Connect(s)
    end
  end }):AddColorPicker('OutColor', { Default = espSets.outCol, Title = "外轮廓颜色", Callback = function(c) espSets.outCol = c; if espSets.enabled then refreshAllESP() end end })
  
  ESPGroup:AddToggle("ESPTargetOnlyToggle", { Text = "单人透视", Default = false, Callback = function(v) espSets.targetOnly = v; if espSets.enabled then refreshAllESP() end end })
  ESPGroup:AddToggle("OutlineToggle", { Text = "显示外轮廓", Default = true, Callback = function(v) espSets.outline = v; if espSets.enabled then refreshAllESP() end end })
  ESPGroup:AddToggle("InlineToggle", { Text = "显示内轮廓", Default = true, Callback = function(v) espSets.inline = v; if espSets.enabled then refreshAllESP() end end }):AddColorPicker('InColor', { Default = espSets.inCol, Title = "内轮廓颜色", Callback = function(c) espSets.inCol = c; if espSets.enabled then refreshAllESP() end end })
  ESPGroup:AddSlider("OutlineSizeSlider", { Text = "外轮廓粗细", Min = 0.01, Max = 1, Default = 0.1, Rounding = 2, Callback = function(v) espSets.outSize = v; if espSets.enabled then refreshAllESP() end end })
  ESPGroup:AddSlider("InlineSizeSlider", { Text = "内轮廓粗细", Min = 0.01, Max = 0.5, Default = 0.05, Rounding = 2, Callback = function(v) espSets.inSize = v; if espSets.enabled then refreshAllESP() end end })
  
  local AntiHitGroup = Tabs.Antis:AddLeftGroupbox("攻击屏蔽")
  AntiHitGroup:AddDropdown("HeadModeDropdown", { Values = {"Hide head", "Yaw head", "Custom"}, Default = "", Text = "头部模式", Callback = function(v)
  if not v or v == "" then if OriginalNeckC0 then local ch = LocalPlayer.Character; if ch then local hd = ch:FindFirstChild("Head"); local ts = ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso"); local nk = (hd and hd:FindFirstChild("Neck")) or (ts and ts:FindFirstChild("Neck")); if nk then nk.C0 = OriginalNeckC0; nk.C1 = OriginalNeckC1 end end; OriginalNeckC0, OriginalNeckC1 = nil, nil end end
  HeadYawTime = 0; HeadMode = v
end })
AntiHitGroup:AddSlider("CustomYawSlider", { Text = "偏移量", Min = -90, Max = 90, Default = 30, Rounding = 1, Callback = function(v) HeadYaw = v; HeadCustomYaw = v end })
AntiHitGroup:AddSlider("RotSpeedSlider", { Text = "旋转速度", Min = -50, Max = 50, Default = 30, Rounding = 1, Callback = function(v) HeadRotSpeed = v end })
AntiHitGroup:AddDropdown("HandsModeDropdown", { Values = {"Hands up", "Open hands"}, Default = "", Text = "手部模式", Callback = function(v) HandsModSelection = v end })
AntiHitGroup:AddToggle("LuanFeiToggle", { Text = "反制自瞄", Default = false, Callback = function(v)
  LF.Enabled = v
  if not v then
    PoseState.Restore()
    if LF.Track1 then LF.Track1:Stop(0); LF.Track1:Destroy(); LF.Track1 = nil end
    if LF.Track2 then LF.Track2:Stop(0); LF.Track2:Destroy(); LF.Track2 = nil end
    LF.Angle = 0
  end
end })
AntiHitGroup:AddToggle("InvisibleToggle", { Text = "隐身", Default = false, Callback = function(v)
  Invis_Enabled = v
  if not v then
    PoseState.Restore()
    Invis_SavedCF = nil
    if Invis_Track then Invis_Track:Stop(0); Invis_Track:Destroy(); Invis_Track = nil end
  end
end })

local DesyncGroup = Tabs.Antis:AddRightGroupbox("假身功能")
DesyncGroup:AddToggle("DesyncToggle", { Text = "启用假身", Default = false, Callback = function(v)
  DS.Enabled = v
  if not v then PoseState.Restore(); DS.AppliedOffset, DS.CurrentOffset = Vector3.zero, Vector3.zero; DS.Model.Parent = nil end
end })
DesyncGroup:AddToggle("DesyncVisualizeToggle", { Text = "显示假身位置", Default = true, Callback = function(v) DS.Visualize = v end })
DesyncGroup:AddSlider("TPRateSlider", { Text = "同步延迟", Min = 1, Max = 100, Default = 60, Rounding = 0, Callback = function(v) DS.TPRate = v end })
DesyncGroup:AddSlider("XOffsetSlider", { Text = "X轴偏移", Min = 1, Max = 20, Default = 8.5, Rounding = 1, Callback = function(v) DS.X = v end })
DesyncGroup:AddSlider("YOffsetSlider", { Text = "Y轴偏移", Min = 1, Max = 20, Default = 3, Rounding = 1, Callback = function(v) DS.Y = v end })
DesyncGroup:AddSlider("ZOffsetSlider", { Text = "Z轴偏移", Min = 1, Max = 20, Default = 8.5, Rounding = 1, Callback = function(v) DS.Z = v end })

local MoveGroup = Tabs.Player:AddLeftGroupbox("移动功能")
MoveGroup:AddToggle("WalkSpeedToggle", { Text = "移动速度调整", Default = false, Callback = function(v) SpeedState = v end })
MoveGroup:AddSlider("WalkSpeedValueSlider", { Text = "移动速度", Min = 1, Max = 100, Default = 33.5, Rounding = 1, Callback = function(v) SpeedValue = v end })
MoveGroup:AddToggle("JumpPowerToggle", { Text = "跳跃设置", Default = false, Callback = function(v) JumpState = v end })
MoveGroup:AddSlider("JumpValueSlider", { Text = "跳跃力度", Min = 1, Max = 100, Default = 73, Rounding = 1, Callback = function(v) JumpValue = v end })
MoveGroup:AddToggle("NoFallToggle", { Text = "防摔伤", Default = false, Callback = function(v) NoFallEnabled = v end })
MoveGroup:AddToggle("FlyToggle", { Text = "开启/关闭飞天", Default = false, Callback = function(v) FLY.Enabled = v; if v then FlyCreateUI(); FlyOn() else FlyOff(); FlyDestroyUI() end end })
MoveGroup:AddSlider("FlySpeedSlider", { Text = "飞行速度", Min = 1, Max = 100, Default = 60, Rounding = 0, Callback = function(v) FLY.Speed = v end })
MoveGroup:AddToggle("MobileModeToggle", { Text = "手机操作模式", Default = false, Callback = function(v) FLY.MobileMode = v end })
MoveGroup:AddToggle("InfStaminaToggle", { Text = "无限体力", Default = false, Callback = function(enabled)
  InfStaminaEnabled = enabled
  if InfStaminaConnection then InfStaminaConnection:Disconnect(); InfStaminaConnection = nil end
  if InfStaminaScan then task.cancel(InfStaminaScan); InfStaminaScan = nil end
  if not enabled then return end
  InfStaminaConnection = RunService.PreSimulation:Connect(function()
    local api = ClientAPI.State()
    if type(api.S_Get) ~= "function" then return end
    local getter = getupvalue(api.S_Get, 1)
    if type(getter) ~= "function" then return end
    local current, base = getupvalue(getter, 1), getupvalue(getter, 2)
    if type(current) ~= "table" or type(base) ~= "table" then return end
    local maximum = rawget(base, "S")
    if type(maximum) ~= "number" or type(rawget(current, "S")) ~= "number" then return end
    local character = LocalPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid and humanoid.Health > 0 then rawset(current, "S", maximum) end
  end)
end })

local ShiftlockGroup = Tabs.Misc:AddLeftGroupbox("视角锁定")
ShiftlockGroup:AddToggle("AntiShiftlockToggle", { Text = "禁用自动锁定视角", Default = false, Callback = function(v) MC.AntiShift = v end })
ShiftlockGroup:AddSlider("ShiftDelaySlider", { Text = "延迟设置", Min = 0.01, Max = 0.5, Default = 0.05, Rounding = 2, Callback = function(v) MC.ShiftDelay = v end })

local FarmGroup = Tabs.Misc:AddRightGroupbox("自动农场")
FarmGroup:AddToggle("AutoPickupToggle", { Text = "自动捡钱", Default = false, Callback = function(v) SC.APM_Enabled = v; if v then StartAutoPickUpMoney() end end })
FarmGroup:AddToggle("AutoUnlockToggle", { Text = "自动解锁保险箱", Default = false, Callback = function(v) SC.AUS_Enabled = v; if v then StartAutoUnlockSafe() end end })

FarmGroup:AddButton({ Text = "打开自动农场界面", Func = function()
if SC.FarmLoaded then return end
SC.FarmLoaded = true

local s1 = game:GetService("RunService")
local s2 = game:GetService("Players")
local s3 = game:GetService("Workspace")
local s4 = game:GetService("ReplicatedStorage")
local s5 = game:GetService("TweenService")
local s6 = game:GetService("PathfindingService")
local s7 = s2.LocalPlayer
local s8 = game:GetService("VirtualInputManager")
local s9 = game:GetService("UserInputService")
local s10 = game:GetService("TeleportService")
local s11 = game:GetService("HttpService")

local farmControls = nil
local function FarmControls()
    if farmControls then return farmControls end
    local ok, module = pcall(require, s7:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule"))
    if ok and module then farmControls = module:GetControls() end
    return farmControls
end

local ValuesFolder = s4:WaitForChild("Values")

local t1 = {
    a1 = false,
    a2 = false,
    a3 = {},
    a4 = {},
    a5 = {},
    a6 = 60,
    a7 = true,
    a8 = -5,
    a9 = 17,
    a10 = true,
    a11 = 3,
    a12 = 3,
    a13 = 8,
    a14 = 999999
}

local t2 = {b1 = {b2 = false}}
local t3 = tick()
local t4 = nil
local t5 = false
local t6 = false
local t7 = nil
local t8 = "等待"
local t9 = 0
local t10 = 0
local t11 = 0
local t12 = 0
local t13 = 0
local t14 = 0
local t15 = {}
local t16 = {}
local t17 = 0
local t18 = ""
local t19 = nil
local t20 = {}
local t21 = 0
local t22 = nil
local t23 = false
local t24 = {}
local t25 = false
local farmSpeedNode = nil
s1.PreSimulation:Connect(function()
    local stats = ClientAPI.Stats()
    local folder = stats and stats:FindFirstChild("Currents")
    if not t1.a1 or not folder then
        if farmSpeedNode then farmSpeedNode:Destroy(); farmSpeedNode = nil end
        return
    end
    local api = ClientAPI.State()
    if type(api.AffectChar) ~= "function" then return end
    if farmSpeedNode and farmSpeedNode.Parent ~= folder then farmSpeedNode:Destroy(); farmSpeedNode = nil end
    if SpeedState then
        if farmSpeedNode then farmSpeedNode:Destroy(); farmSpeedNode = nil end
    else
        if not farmSpeedNode then farmSpeedNode = api.AffectChar("SP", math.huge, "RbFarm", t1.a9 / 16) end
        if farmSpeedNode then farmSpeedNode.Value = t1.a9 / 16 end
    end
end)

local function l1(t)
    if t1.a7 then print("[自动农场]", t) end 
end

local u1 = game:GetService("VirtualUser")
local u2 = true
local u3 = nil

local function u4()
    if u3 then return end
    u3 = s7.Idled:Connect(function()
        if u2 then 
            u1:CaptureController() 
            u1:ClickButton2(Vector2.new())
        end
    end)
end
local function u5()
    if u3 then u3:Disconnect() u3=nil end 
end
u4()

local v1 = false
local v2 = nil

local function v3()
    if v1 then return end
    v1 = true
    local elapsed = 0
    v2 = s1.Heartbeat:Connect(function(dt)
        elapsed = elapsed + dt
        if elapsed < 0.12 then return end
        elapsed = 0
        if not v1 or t1.a2 or Pickup.Busy then return end
        local filter = s3:FindFirstChild("Filter")
        local bread = filter and filter:FindFirstChild("SpawnedBread")
        local events = s4:FindFirstChild("Events")
        local event = events and events:FindFirstChild("CZDPZUS")
        local character = s7.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not bread or not event or not root or not humanoid or humanoid.Health <= 0 then return end
        local nearest, distance = nil, math.min(t1.a13, 6)
        for _, item in ipairs(bread:GetChildren()) do
            if item:IsA("BasePart") and os.clock() >= (Pickup.Cooldown[item] or 0) then
                local d = (item.Position - root.Position).Magnitude
                if d < distance then nearest, distance = item, d end
            end
        end
        if nearest then
            task.spawn(PickupMoney, nearest, event, function()
                return v1 and not t1.a2 and s7.Character == character and humanoid.Health > 0
            end)
        end
    end)
end
local function v10()
    v1 = false
    ReleaseMoneyPickup(Pickup.Generation)
    if v2 then v2:Disconnect(); v2=nil end
    if t2 and t2.b1 then t2.b1.b2=false end
end
v3()

local w1 = true
local w2 = false
local w3 = nil
local w4 = Instance.new("Animation")
w4.AnimationId = "rbxassetid://215384594"
local w5 = nil
local farmTransparency = {}
local function restoreFarmTransparency()
    for part, properties in pairs(farmTransparency) do
        if part.Parent then part.Transparency, part.LocalTransparencyModifier = properties[1], properties[2] end
    end
    table.clear(farmTransparency)
end

do
    repeat task.wait() until game:IsLoaded()
    local w6 = cloneref or function(...) return... end
    local w7 = setmetatable({}, {__index=function(_,k) return w6(game:GetService(k)) end})
    local w8 = w7.Players.LocalPlayer
    local w9, w10, w11
    
    local function w12()
        w9 = w8.Character
        if w9 then
            w11 = w9:FindFirstChild("HumanoidRootPart")
            w10 = w9:FindFirstChildOfClass("Humanoid")
        else w11 = nil w10 = nil end
    end
    w12()

    local w13 = s1.Heartbeat
    local w14 = s1.RenderStepped
    local w15 = game:GetService("CoreGui")
    local w16 = game:GetService("StarterGui")

    if w9 and not w9:FindFirstChild("Torso") then
        pcall(function() w16:SetCore("SendNotification", {Title="隐身无效", Text="需要R6模型", Duration=5}) end)
        w1 = false
    end

    local w17 = Instance.new("ScreenGui")
    w17.Name = "InvisWarningGUI"
    w17.Parent = w15
    w17.ResetOnSpawn = false
    w17.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    w5 = Instance.new("TextLabel", w17)
    w5.Text = "你当前可见"
    w5.Visible = false
    w5.Size = UDim2.new(0,200,0,30)
    w5.Position = UDim2.new(0.5,-100,0.85,0)
    w5.BackgroundTransparency = 1
    w5.Font = Enum.Font.GothamSemibold
    w5.TextSize = 24
    w5.TextColor3 = Color3.fromRGB(255,255,0)
    w5.TextStrokeTransparency = 0.5
    w5.ZIndex = 10

    local function w18() return w10 and w10:IsDescendantOf(workspace) and w10.FloorMaterial ~= Enum.Material.Air end

    local function w19()
        if w3 then pcall(function() w3:Stop() end) w3=nil end
        if w10 then
            local w20, w21 = pcall(function() return w10:LoadAnimation(w4) end)
            if w20 then w3 = w21 w3.Priority = Enum.AnimationPriority.Action4 else w3 = nil end
        else w3 = nil end
    end

    local function w22()
        if not w2 then return end
        w2 = false
        if w3 then pcall(function() w3:Stop() end) end
        if w10 then workspace.CurrentCamera.CameraSubject = w10 end
        restoreFarmTransparency()
        if w5 then w5.Visible = false end
    end

    local function w24()
        if w2 or not w1 then return end
        w12()
        if not w9 or not w10 or not w11 then return end
        if not w9:FindFirstChild("Torso") then
            pcall(function() w16:SetCore("SendNotification",{Title="隐身无效", Text="需要R6", Duration=5}) end)
            return
        end
        w2 = true
        workspace.CurrentCamera.CameraSubject = w11
        w19()
    end

    local function w25() if w2 then w22() else w24() end return w2 end

    _G.Invis_Enable = w24
    _G.Invis_Disable = w22
    _G.Invis_Toggle = w25
    _G.IsInvisEnabled = function() return w2 end

    w8.CharacterAdded:Connect(function(w26)
        if w3 then pcall(function() w3:Stop() end) w3=nil end
        task.wait()
        w12()
        if not w10 then
            task.wait(0.5)
            w12()
            if not w10 then
                w1 = false
                if w2 then w22() end
                pcall(function() w16:SetCore("SendNotification",{Title="隐身错误", Text="无法识别角色类型", Duration=5}) end)
                return
            end
        end
        if w10.RigType ~= Enum.HumanoidRigType.R6 then
            w1 = false
            if w2 then w22() end
            pcall(function() w16:SetCore("SendNotification",{Title="提示", Text="检测到非R6模型，已关闭隐身", Duration=5}) end)
            return
        else w1 = true end
        if w2 then if w11 then workspace.CurrentCamera.CameraSubject = w11 end w19() end
    end)

    w8.CharacterRemoving:Connect(function() if w3 then pcall(function() w3:Stop() end) w3=nil end if w5 then w5.Visible=false end end)

    w13:Connect(function(w27)
        if not w2 or not w1 then
            if not w2 then restoreFarmTransparency() end
            if w5 then w5.Visible = false end
            return
        end
        if not w9 or not w10 or not w11 or not w10:IsDescendantOf(workspace) or w10.Health <= 0 then if w5 then w5.Visible=false end return end
        if w5 then w5.Visible = not w18() end

        local w28 = 12
        if w10.MoveDirection.Magnitude > 0 then
            local w29 = w10.MoveDirection * w28 * w27
            w11.CFrame = w11.CFrame + w29
        end

        local w30 = w11.CFrame
        local w31 = w10.CameraOffset
        local _, w32 = workspace.CurrentCamera.CFrame:ToOrientation()

        w11.CFrame = CFrame.new(w11.CFrame.Position) * CFrame.fromOrientation(0,w32,0)
        w11.CFrame = w11.CFrame * CFrame.Angles(math.rad(90),0,0)
        w10.CameraOffset = Vector3.new(0,1.44,0)

        if w3 then
            local w33 = pcall(function() if not w3.IsPlaying then w3:Play() end w3:AdjustSpeed(0) w3.TimePosition=0.3 end)
            if not w33 then w19() end
        elseif w10 and w10.Health > 0 then w19() end

        w14:Wait()

        if w10 and w10:IsDescendantOf(workspace) then w10.CameraOffset = w31 end
        if w11 and w11:IsDescendantOf(workspace) then w11.CFrame = w30 end
        if w3 then pcall(function() w3:Stop() end) end
        if w11 and w11:IsDescendantOf(workspace) then
            local w34 = workspace.CurrentCamera.CFrame.LookVector
            local w35 = Vector3.new(w34.X, 0, w34.Z)
            if w35.Magnitude > 0.1 then w11.CFrame = CFrame.lookAt(w11.Position, w11.Position + w35.Unit) end
        end
        if w9 then
            for _, part in ipairs(w9:GetDescendants()) do
                if part:IsA("BasePart") and part.Transparency ~= 1 then
                    if not farmTransparency[part] then farmTransparency[part] = {part.Transparency, part.LocalTransparencyModifier} end
                    part.Transparency = 0.5
                end
            end
        end
    end)
end

local function x5()
    local character = s7.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not root or not humanoid or humanoid.Health <= 0 then return false end
    if root.Position.Y <= s3.FallenPartsDestroyHeight + 5 then
        t8 = "等待角色恢复"
        return false
    end
    return true
end

local y1 = Instance.new("Folder")
y1.Name = "PathVisuals"
y1.Parent = s3

local function y2()
    for _, object in ipairs(y1:GetChildren()) do object:Destroy() end
end

local function y4(y5, y6)
    y2()
    if not y5 or #y5 == 0 then return end
    for y7, y8 in ipairs(y5) do
        local y9 = Instance.new("Part")
        y9.Name = "Waypoint" .. y7
        y9.Size = Vector3.new(2,2,2)
        y9.Position = y8.Position
        y9.Anchored = true
        y9.CanCollide = false
        y9.CanQuery, y9.CanTouch = false, false
        y9.Material = Enum.Material.Neon
        y9.Color = Color3.fromHSV(y7/#y5, 1, 1)
        y9.Transparency = 0.3
        y9.Parent = y1
    end
    local y10 = y6
    for y11, y12 in ipairs(y5) do
        local y13 = y10
        local y14 = y12.Position
        local y15 = (y14 - y13).Magnitude
        if y15 > 0.5 then
            local y16 = Instance.new("Part")
            y16.Name = "PathLine" .. y11
            y16.Anchored = true
            y16.CanCollide = false
            y16.CanQuery, y16.CanTouch = false, false
            y16.Material = Enum.Material.Neon
            y16.Color = Color3.new(0,1,0)
            y16.Transparency = 0.5
            y16.Size = Vector3.new(0.5, 0.5, y15)
            y16.CFrame = CFrame.lookAt(y13 + (y14 - y13)/2, y14)
            y16.Parent = y1
        end
        y10 = y14
    end
end

local function z1(origin, destination)
    local path = s6:CreatePath({AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, AgentCanClimb = true, WaypointSpacing = t1.a11})
    local ok, message = pcall(function() path:ComputeAsync(origin, destination) end)
    if not ok then l1("路径计算失败: " .. tostring(message)); return nil end
    if path.Status ~= Enum.PathStatus.Success then return nil end
    return path:GetWaypoints(), path
end

local function aa1(part, origin)
    if not part or not part:IsA("BasePart") then return nil end
    local direction
    local parent = part.Parent
    local filter = s3:FindFirstChild("Filter")
    local bread = filter and filter:FindFirstChild("SpawnedBread")
    if parent == bread then
        direction = origin - part.Position
    else
        direction = part.CFrame.LookVector
    end
    direction = Vector3.new(direction.X, 0, direction.Z)
    if direction.Magnitude <= 0.01 then direction = Vector3.zAxis end
    direction = direction.Unit
    local distance = parent == bread and 2 or 3
    local position = part.Position + direction * distance
    local character = s7.Character
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {character, y1}
    params.RespectCanCollide = true
    local floor = s3:Raycast(position + Vector3.new(0, 4, 0), Vector3.new(0, -12, 0), params)
    if not floor then return nil end
    return floor.Position
end

local function ab1()
    local ab2 = s7.Character
    if not ab2 then return nil end
    local ab3 = ab2:FindFirstChild("HumanoidRootPart")
    if not ab3 then return nil end
    return ab3.Position - Vector3.new(0, 2.5, 0)
end

local function ac1(target)
    if not t1.a1 or not x5() or not target or not target:IsA("BasePart") then return false end
    local character = s7.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not root or not humanoid then return false end
    local destination = aa1(target, root.Position)
    if not destination then return false end
    local waypoints, path = z1(root.Position, destination)
    if not waypoints then return false end
    local controls = FarmControls()
    if controls then controls:Disable() end
    t4, t5, t6, t8 = target, true, false, "前往目标"
    y4(waypoints, root.Position)
    local waypointIndex, blocked = 1, false
    local connection = path.Blocked:Connect(function(index)
        if index >= waypointIndex then blocked = true end
    end)
    local reached = true
    for index, waypoint in ipairs(waypoints) do
        waypointIndex = index
        if not t1.a1 or t6 or blocked or character ~= s7.Character or humanoid.Health <= 0 or not target.Parent then reached = false; break end
        if waypoint.Action == Enum.PathWaypointAction.Jump then humanoid.Jump = true end
        humanoid:MoveTo(waypoint.Position)
        local timeout = os.clock() + math.max(3, (root.Position - waypoint.Position).Magnitude / math.max(humanoid.WalkSpeed, 1) + 2)
        while (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(waypoint.Position.X, 0, waypoint.Position.Z)).Magnitude > 1.75 do
            if not t1.a1 or t6 or blocked or character ~= s7.Character or humanoid.Health <= 0 or not target.Parent or os.clock() >= timeout then reached = false; break end
            t3 = tick()
            task.wait(0.05)
        end
        if not reached then break end
    end
    connection:Disconnect()
    if controls then controls:Enable() end
    if root.Parent then humanoid:MoveTo(root.Position) end
    y2()
    t5 = false
    t8 = "等待"
    return reached and target.Parent ~= nil and (root.Position - target.Position).Magnitude <= 6.5
end

local function ae1(ae2)
    local ae3 = s7:FindFirstChild("Backpack")
    local ae4 = s7.Character
    return (ae3 and ae3:FindFirstChild(ae2)) or (ae4 and ae4:FindFirstChild(ae2))
end

local function af1(name)
    local backpack = s7:FindFirstChild("Backpack")
    local character = s7.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local tool = character and character:FindFirstChild(name)
    if tool then return true end
    tool = backpack and backpack:FindFirstChild(name)
    if not tool or not humanoid or humanoid.Health <= 0 then return false end
    humanoid:EquipTool(tool)
    return tool.Parent == character
end

local function ag1()
    local global = ValuesFolder:FindFirstChild("GlobalStocks")
    if global and global.Value then
        local stocks = global:FindFirstChild("CurrentStocks")
        local stock = stocks and stocks:FindFirstChild(MeleeToolName())
        local filter = s3:FindFirstChild("Filter")
        local zones = filter and filter:FindFirstChild("BuyZones")
        local character = s7.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not stock or stock.Value <= 0 or not zones or not root then return nil end
        local nearest, distance = nil, math.huge
        for _, zone in ipairs(zones:GetChildren()) do
            local enabled = zone:FindFirstChild("Enabled")
            local part = zone:FindFirstChild("MainPart")
            if enabled and enabled.Value and part then
                local d = (root.Position - part.Position).Magnitude
                if d < distance then nearest, distance = zone, d end
            end
        end
        return nearest
    end
    local map = s3:FindFirstChild("Map")
    local shops = map and map:FindFirstChild("Shopz")
    local character = s7.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not shops or not root then return nil end
    local name, nearest, distance = MeleeToolName(), nil, math.huge
    for _, shop in ipairs(shops:GetChildren()) do
        local stocks = shop:FindFirstChild("CurrentStocks")
        local stock = stocks and stocks:FindFirstChild(name)
        local part = shop:FindFirstChild("MainPart")
        if stock and stock:IsA("ValueBase") and stock.Value > 0 and part and part:IsA("BasePart") then
            local d = (root.Position - part.Position).Magnitude
            if d < distance then nearest, distance = shop, d end
        end
    end
    return nearest
end

local function ah1()
    local name = MeleeToolName()
    if ae1(name) then return true end
    local shop = ag1()
    local part = shop and shop:FindFirstChild("MainPart")
    if not part then t8 = "没有售卖撬棍的商人"; return false end
    if t22 ~= part then t22, t21 = part, 0 end
    t8 = "前往商人"
    if not ac1(part) then
        t21 = t21 + 1
        t8 = "商人路径失败 " .. t21
        return false
    end
    t21 = 0
    local character = s7.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local api = ClientAPI.State()
    if not root or not humanoid or type(api.CheckIfCan) ~= "function" then return false end
    local groundedUntil = os.clock() + 2
    while t1.a1 and humanoid.FloorMaterial == Enum.Material.Air and os.clock() < groundedUntil do task.wait(0.05) end
    if not t1.a1 or humanoid.FloorMaterial == Enum.Material.Air or (root.Position - part.Position).Magnitude > 6.5 or not api.CheckIfCan(character, "Any") then return false end
    local playerGui = s7:FindFirstChildOfClass("PlayerGui")
    local gui = playerGui and playerGui:FindFirstChild("CoreGUI")
    local openValue = gui and gui:FindFirstChild("OpenValue")
    local shopValue = gui and gui:FindFirstChild("ShopValue")
    local shopType = gui and gui:FindFirstChild("ShopType")
    local buyZone = gui and gui:FindFirstChild("BuyZoneValue")
    local event = s4.Events2:FindFirstChild("Shop")
    local itemStats = s4.Storage:FindFirstChild("ItemStats")
    local category = itemStats and itemStats:FindFirstChild("Melees")
    local item = category and category:FindFirstChild(name)
    if not openValue or not shopValue or not shopType or not buyZone or not event or not item then
        t8 = "商店数据未就绪"
        return false
    end
    local global = ValuesFolder:FindFirstChild("GlobalStocks")
    local source, zone = part, nil
    if global and global.Value then source, zone = global, part end
    if openValue.Value and shopValue.Value ~= source then t8 = "请先关闭其他商店"; return false end
    event:Fire(source, zone)
    local deadline = os.clock() + 3
    while t1.a1 and (not openValue.Value or shopValue.Value ~= source) and os.clock() < deadline do task.wait(0.05) end
    if not openValue.Value or shopValue.Value ~= source then t8 = "商店未打开"; return false end
    t8 = "购买撬棍"
    local owned = false
    for attempt = 1, 3 do
        if not t1.a1 or not openValue.Value then break end
        local responded, success, response = ClientAPI.Invoke(s4.Events.SSHPRMTE1, 6, function() return t1.a1 and openValue.Value end,
            shopType.Value, category.Name, item.Name, shopValue.Value, nil,
            api.GSettings and api.GSettings.ShopFromBank == true, buyZone.Value, nil, nil)
        if responded and success then
            local deadline = os.clock() + 3
            while t1.a1 and not ae1(name) and os.clock() < deadline do task.wait(0.05) end
            owned = ae1(name) ~= nil
            if owned then break end
        end
        if not t1.a1 then break end
        t8 = "购买重试 " .. attempt
        task.wait(0.5)
    end
    s4.Events.BYZERSPROTEC:FireServer(false)
    openValue.Value = false
    buyZone.Value = nil
    t8 = owned and "等待" or "购买失败"
    t3 = tick()
    return owned
end

local function ai1()
    local ai2 = tick()
    for ai3, ai4 in pairs(t1.a5) do
        if ai2 > ai4 then
            t1.a5[ai3] = nil
            for ai5, ai6 in ipairs(t1.a3) do if ai6 == ai3 then table.remove(t1.a3, ai5) break end end
        end
    end
end

local function aj1()
    ai1()
    local map = s3:FindFirstChild("Map")
    local aj2 = map and map:FindFirstChild("BredMakurz")
    if not aj2 then return 0, 0 end

    local aj6 = s7.Character
    if not aj6 then return 0, 0 end
    local aj7 = aj6:FindFirstChild("HumanoidRootPart")
    if not aj7 then return 0, 0 end
    local aj8 = {}
    local aj9 = {}
    t13 = 0
    t14 = 0
    t24 = {}
    for _, aj10 in ipairs(aj2:GetChildren()) do
        local aj11 = aj10.Name:lower()
        local isSafe = aj11:find("safe") ~= nil
        local isReg = aj11:find("register") ~= nil
        if not isSafe and not isReg then
            local hasMP = aj10:FindFirstChild("MainPart")
            local hasBrk = aj10:FindFirstChild("Values") and aj10.Values:FindFirstChild("Broken")
            if hasMP and hasBrk then
                local tv = aj10:FindFirstChild("Type")
                local tnum = tv and SafeVal(tv, 0) or 0
                if tnum == 2 then isReg = true else isSafe = true end
            end
        end
        if isSafe or isReg then
            if isSafe then t13 = t13 + 1 else t14 = t14 + 1 end
            if t1.a4[aj10] then continue end
            if t1.a5[aj10] then continue end
            local aj12 = aj10:FindFirstChild("Values")
            if aj12 then
                local aj13 = aj12:FindFirstChild("Broken")
                if aj13 and SafeVal(aj13, true) == false then
                    local aj14 = aj10:FindFirstChild("MainPart") or aj10.PrimaryPart
                    if aj14 and aj14.Position.Y > t1.a8 then
                        local aj15 = {obj = aj10, part = aj14, pos = aj14.Position}
                        if isSafe then table.insert(aj8, aj15) else table.insert(aj9, aj15) end
                        table.insert(t24, aj15)
                    end
                end
            end
        end
    end
    t15 = aj8
    t16 = aj9
    table.sort(t24, function(aj16, aj17) return (aj16.pos - aj7.Position).Magnitude < (aj17.pos - aj7.Position).Magnitude end)
    t9 = #t15
    t10 = #t16
    return t9 + t10, t13 + t14
end

local function ak1()
    local count = aj1()
    t17 = count
    t18 = count < 20 and "目标过少(" .. count .. ")，竞争激烈建议更换服务器" or "目标充足(" .. count .. ")，可以正常农场"
end
ak1()

local function al1(target)
    local part = target and target:FindFirstChild("MainPart")
    local filter = s3:FindFirstChild("Filter")
    local bread = filter and filter:FindFirstChild("SpawnedBread")
    if not part or not bread then return {} end
    local items = {}
    for _, item in ipairs(bread:GetChildren()) do
        if item:IsA("BasePart") and (item.Position - part.Position).Magnitude <= 25 then table.insert(items, item) end
    end
    local character = s7.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if root then table.sort(items, function(a, b) return (a.Position - root.Position).Magnitude < (b.Position - root.Position).Magnitude end) end
    return items
end

local function am1(target)
    if not v1 or not t1.a1 then return false end
    local event = s4.Events:FindFirstChild("CZDPZUS")
    if not event then return false end
    for _, item in ipairs(al1(target)) do
        if not t1.a1 or not v1 then break end
        if item.Parent then
            local character = s7.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            if root and (root.Position - item.Position).Magnitude > 6 then ac1(item) end
            root = s7.Character and s7.Character:FindFirstChild("HumanoidRootPart")
            if item.Parent and root and (root.Position - item.Position).Magnitude <= 6 then
                t8 = "收集金钱"
                PickupMoney(item, event, function()
                    return t1.a1 and v1 and s7.Character == character and item.Parent ~= nil
                end)
            end
        end
    end
    t8 = "等待"
    return #al1(target) > 0
end

local function an1(target)
    local name = MeleeToolName()
    if not ae1(name) and not ah1() then return false end
    if not af1(name) then t8 = "无法装备撬棍"; return false end
    local character = s7.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local tool = character and character:FindFirstChild(name)
    local part = target and target:FindFirstChild("MainPart")
    local values = target and target:FindFirstChild("Values")
    local broken = values and values:FindFirstChild("Broken")
    local targetType = target and target:FindFirstChild("Type")
    local config = tool and ClientAPI.Config(tool)
    local action = config and config.Customs and config.Customs.RegisterHit
    if not root or not part or not broken or not targetType or not action then t8 = "目标或撬棍数据不完整"; return false end
    if targetType.Value > action.BreakType then t8 = "撬棍打不动该目标类型"; return false end
    if part.CFrame:PointToObjectSpace(root.Position).Z >= 0 then t8 = "站位在目标背面"; return false end
    local hitter = action.Hitter
    local handle = type(hitter) == "table" and (hitter[1] == "Tool" and tool:FindFirstChild(hitter[2]) or hitter[1] == "Char" and character:FindFirstChild(hitter[2]))
    if not handle or not handle:IsA("BasePart") then return false end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = {target}
    local deadline = os.clock() + 30
    local nextHit = 0
    t8 = "破解保险箱"
    while t1.a1 and target.Parent and not broken.Value and os.clock() < deadline do
        if character ~= s7.Character or tool.Parent ~= character then break end
        if os.clock() < nextHit then task.wait(0.05); continue end
        local delta = part.Position - root.Position
        if delta.Magnitude > (tonumber(action.Range) or 4) + 3 then t8 = "距离目标过远"; break end
        local flatTarget = Vector3.new(part.Position.X, root.Position.Y, part.Position.Z)
        if (flatTarget - root.Position).Magnitude > 0.01 then root.CFrame = CFrame.lookAt(root.Position, flatTarget) end
        local responded, code = ClientAPI.Invoke(s4.Events["XMHH.2"], 3, function() return t1.a1 and target.Parent ~= nil and character == s7.Character end,
            "🍞", MeleeToken(81919), tool, "DZDRRRKI", target, "Register", nil)
        nextHit = os.clock() + math.max(tonumber(action.DebounceTime) or 0, (tonumber(action.SwingWait) or 0) + (tonumber(action.SwingTime) or 0))
        if not responded or not code then task.wait(0.2); continue end
        task.wait((tonumber(action.SwingWait) or 0) + math.min(0.02, (tonumber(action.SwingTime) or 0) * 0.25))
        if not t1.a1 or not part.Parent or character ~= s7.Character then break end
        local hit = s3:Raycast(handle.Position, part.Position - handle.Position, params)
        if hit and hit.Instance == part then
            s4.Events["XMHH2.2"]:FireServer("🍞", MeleeToken(81919), tool, "2389ZFX34", code, false, handle, part, target, hit.Position, handle.Position, nil, nil)
        end
        t3 = tick()
        task.wait(0.03)
    end
    t8 = "等待"
    return broken.Value == true
end

local ao1 = false
local ao2 = nil

local function ap1()
    s8:SendKeyEvent(true, Enum.KeyCode.E, false, game)
    task.wait(0.1)
    s8:SendKeyEvent(false, Enum.KeyCode.E, false, game)
end

local function aq1()
    if ao1 then
        ao1 = false
        if ao2 then ao2:Disconnect() ao2=nil end
    end
end

local function ar1()
    if ao1 then return end
    ao1 = true
    t8 = "角色死亡"
    local nextPress = 0
    ao2 = s1.Heartbeat:Connect(function()
        if not ao1 then return end
        local character = s7.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if humanoid and humanoid.Health > 0 then aq1(); t8 = "等待"; return end
        if not t1.a1 or os.clock() < nextPress then return end
        nextPress = os.clock() + 1
        s8:SendKeyEvent(true, Enum.KeyCode.E, false, game)
        s8:SendKeyEvent(false, Enum.KeyCode.E, false, game)
    end)
end

local function at1(au1)
    aq1()
    task.wait(3)
    t23 = false
    t25 = false
    if t1.a1 then 
        t1.a2 = false 
        t3 = tick() 
        x5()
        t8 = "等待" 
    end
    local au2 = au1:WaitForChild("Humanoid", 5)
    if au2 then au2.Died:Connect(ar1) end
end

s7.CharacterAdded:Connect(at1)
if s7.Character then at1(s7.Character) end

local au3 = false
local au4 = nil
local au5 = {}
local au6 = 20

local function au7(au8)
    au8 = string.gsub(au8, "([a-z])([A-Z])", "%1 %2")
    au8 = string.gsub(au8, "_", " ")
    if au8:lower():find("safe") then
        return "锁 " .. au8
    elseif au8:lower():find("register") then
        return "钱 " .. au8
    end
    return au8
end

local function au9(au10, au11)
    local au12 = Instance.new("Highlight")
    au12.Name = "au12"
    au12.Adornee = au10
    au12.FillColor = au11
    au12.FillTransparency = 0.5
    au12.OutlineColor = Color3.new(1,1,1)
    au12.OutlineTransparency = 0
    au12.Parent = au10
    return au12
end

local function au13()
    if not au3 then return end
    local map = s3:FindFirstChild("Map")
    local au14 = map and map:FindFirstChild("BredMakurz")
    if not au14 then return end
    local au16 = s7.Character
    local au17 = au16 and au16:FindFirstChild("HumanoidRootPart")
    if not au17 then return end
    for _, au18 in ipairs(au14:GetChildren()) do
        local au19 = au18.Name:lower()
        if au19:find("safe") or au19:find("register") then
            local au20 = au18.PrimaryPart or au18:FindFirstChildOfClass("BasePart")
            if not au20 then continue end
            if au20.Position.Y <= -5 then continue end
            local au21 = au18:FindFirstChild("Values")
            local au22 = au21 and au21:FindFirstChild("Broken")
            local au23 = au22 and SafeVal(au22, false)
            local au24 = au23 and Color3.new(1,0,0) or Color3.new(0,1,0)
            local au25 = au5[au18]
            if not au25 then
                local au26 = Instance.new("BillboardGui")
                au26.Name = "au26"
                au26.Adornee = au20
                au26.Size = UDim2.new(0,200,0,50)
                au26.StudsOffset = Vector3.new(0,4,0)
                au26.AlwaysOnTop = true
                au26.MaxDistance = 1000
                au26.Parent = au18
                local au27 = Instance.new("TextLabel")
                au27.Size = UDim2.new(1,0,1,0)
                au27.BackgroundTransparency = 1
                au27.Font = Enum.Font.SourceSansBold
                au27.TextScaled = false
                au27.Text = au7(au18.Name)
                au27.TextColor3 = au24
                au27.TextStrokeTransparency = 0
                au27.TextStrokeColor3 = Color3.new(0,0,0)
                au27.TextSize = au6
                au27.Parent = au26
                local au28 = au9(au18, au24)
                au5[au18] = {
                    au26 = au26,
                    au28 = au28,
                    au27 = au27
                }
                if au22 then
                    au5[au18].Connection = au22:GetPropertyChangedSignal("Value"):Connect(function()
                        if not au3 or not au5[au18] then return end
                        local au29 = au5[au18]
                        if SafeVal(au22, false) then
                            au29.au27.TextColor3 = Color3.new(1,0,0)
                            if au29.au28 then
                                au29.au28.FillColor = Color3.new(1,0,0)
                            end
                        else
                            au29.au27.TextColor3 = Color3.new(0,1,0)
                            if au29.au28 then
                                au29.au28.FillColor = Color3.new(0,1,0)
                            end
                        end
                    end)
                end
            else
                if au22 then
                    au25.au27.TextColor3 = au23 and Color3.new(1,0,0) or Color3.new(0,1,0)
                    if au25.au28 then
                        au25.au28.FillColor = au23 and Color3.new(1,0,0) or Color3.new(0,1,0)
                    end
                end
                if au25.au27 then
                    au25.au27.TextSize = au6
                end
            end
        end
    end
    for au18, au30 in pairs(au5) do
        if not au18 or not au18.Parent then
            if au30.Connection then au30.Connection:Disconnect() end
            pcall(function()
                if au30.au26 then au30.au26:Destroy() end
                if au30.au28 then au30.au28:Destroy() end
            end)
            au5[au18] = nil
        end
    end
end

local function au31()
    if au3 then return end
    au3 = true
    local elapsed = 0
    au4 = s1.Heartbeat:Connect(function(dt)
        elapsed = elapsed + dt
        if elapsed < 0.25 then return end
        elapsed = 0
        au13()
    end)
end

local function au32()
    if not au3 then return end
    au3 = false
    if au4 then
        au4:Disconnect()
        au4 = nil
    end
    for au18, au30 in pairs(au5) do
        if au30.Connection then au30.Connection:Disconnect() end
        pcall(function()
            if au30.au26 then au30.au26:Destroy() end
            if au30.au28 then au30.au28:Destroy() end
        end)
    end
    au5 = {}
end

local function av1()
    t20 = {}
    local map = s3:FindFirstChild("Map")
    local av2 = map and map:FindFirstChild("BredMakurz")
    if av2 then
        for _, av6 in ipairs(av2:GetChildren()) do
            local av7 = av6:FindFirstChild("Values")
            if av7 then
                local av8 = av7:FindFirstChild("Broken")
                if av8 then
                    t20[av6] = SafeVal(av8, false)
                    av8:GetPropertyChangedSignal("Value"):Connect(function()
                        if t1.a1 then
                            t20[av6] = av8.Value
                            if not av8.Value then t1.a4[av6], t1.a5[av6] = nil, nil end
                            aj1()
                            ak1()
                        end
                    end)
                end
            end
        end
    end
end
av1()

local function aw1()
    x5()
    while true do
        task.wait(1)
        if not t1.a1 then task.wait(1) continue end
        
        local ax1 = s7.Character
        local ax2 = ax1 and ax1:FindFirstChildOfClass("Humanoid")
        t1.a2 = (not ax2) or (ax2.Health <= 0)
        if t1.a2 then task.wait(3) continue end
        if not x5() then task.wait(1); continue end
        if not ae1(MeleeToolName()) then
            local ax3 = ah1()
            if not ax3 then task.wait(5) continue end
        end
        local ax4, ax5 = aj1()
        t17 = ax4
        if ax4 == 0 then
            task.wait(5)
            continue
        end
        local ax6 = nil
        local ax7 = math.huge
        for _, ax8 in ipairs(t24) do
            if not t1.a5[ax8.obj] then
                local ax9 = (ax8.pos - s7.Character.HumanoidRootPart.Position).Magnitude
                if ax9 < ax7 then
                    ax7 = ax9
                    ax6 = ax8.obj
                end
            end
        end
        if not ax6 then
            task.wait(5)
            continue
        end
        local ax12 = ax6:FindFirstChild("MainPart") or ax6.PrimaryPart
        if not ax12 then
            t1.a4[ax6] = true
            continue
        end
        local ax13 = ac1(ax12)
        if ax13 then
            if not s7.Character:FindFirstChild(MeleeToolName()) then af1(MeleeToolName()) end
            local ax14 = an1(ax6)
            if ax14 then
                local ax15 = am1(ax6)
                local ax16 = 5
                while ax15 and ax16 > 0 do
                    task.wait(2)
                    ax15 = am1(ax6)
                    ax16 = ax16 - 1
                end
                t1.a4[ax6] = true
            else
                t1.a5[ax6] = tick() + t1.a6
                table.insert(t1.a3, ax6)
            end
        else
            l1("无法到达目标地点，暂时跳过")
            t1.a5[ax6] = tick() + t1.a6
            table.insert(t1.a3, ax6)
        end
        task.wait(2)
    end
end


local FLOW_SPEED = 5.5
local BORDER_THICKNESS = 1.7
local FIXED_FONT = Enum.Font.SourceSansBold
local WhiteFlowTheme = ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Color3.fromHex("1A0101")),
	ColorSequenceKeypoint.new(0.25, Color3.fromHex("5A0A0A")),
	ColorSequenceKeypoint.new(0.45, Color3.fromHex("C80000")),
	ColorSequenceKeypoint.new(0.55, Color3.fromHex("FFFFFF")),
	ColorSequenceKeypoint.new(0.75, Color3.fromHex("B02B2B")),
	ColorSequenceKeypoint.new(1.00, Color3.fromHex("1F0303")),
})
local borderAnimation
local borderInitialized = false

function gradient(text, startColor, endColor)
    local result = ""
    local chars = {}
    for uchar in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        table.insert(chars, uchar)
    end
    local length = #chars
    for i = 1, length do
        local t = (i - 1) / math.max(length - 1, 1)
        local r = startColor.R + (endColor.R - startColor.R) * t
        local g = startColor.G + (endColor.G - startColor.G) * t
        local b = startColor.B + (endColor.B - startColor.B) * t
        result = result .. string.format('<font color="rgb(%d,%d,%d)">%s</font>', 
            math.floor(r * 255), math.floor(g * 255), math.floor(b * 255), chars[i])
    end
    return result
end

local function StartFontEnforcer()
    if not Window or not Window.UIElements then 
        task.wait(1)
        if not Window or not Window.UIElements then return end
    end  
    local MainFrame = Window.UIElements.Main
    local function setFont(instance)
        if instance:IsA("TextLabel") or instance:IsA("TextButton") or instance:IsA("TextBox") then
            pcall(function() 
                instance.Font = FIXED_FONT 
                instance.RichText = true
            end)
        end
    end
    for _, child in ipairs(MainFrame:GetDescendants()) do
        setFont(child)
    end
    MainFrame.DescendantAdded:Connect(function(child)
        setFont(child)
    end)
end

local function createBorder(window)
    if not window or not window.UIElements then
        task.wait(1)
        if not window or not window.UIElements then return nil end
    end
    local mainFrame = window.UIElements.Main
    if not mainFrame then return nil end    
    if mainFrame:FindFirstChild("FlowBorder") then return mainFrame.FlowBorder end    
    if not mainFrame:FindFirstChildOfClass("UICorner") then
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 16)
        corner.Parent = mainFrame
    end    
    local stroke = Instance.new("UIStroke")
    stroke.Name = "FlowBorder"
    stroke.Thickness = BORDER_THICKNESS
    stroke.Color = Color3.new(1, 1, 1)
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.LineJoinMode = Enum.LineJoinMode.Round
    stroke.Enabled = true
    stroke.Parent = mainFrame    
    local gradient = Instance.new("UIGradient")
    gradient.Name = "StreamEffect"
    gradient.Color = WhiteFlowTheme
    gradient.Rotation = 0
    gradient.Parent = stroke    
    return stroke
end

local function startBorderAnimation(window)
    if not window or not window.UIElements then return nil end
    local mainFrame = window.UIElements.Main
    if not mainFrame then return nil end    
    local stroke = mainFrame:FindFirstChild("FlowBorder")
    if not stroke then return nil end    
    local gradient = stroke:FindFirstChild("StreamEffect")
    if not gradient then return nil end    
    if borderAnimation then borderAnimation:Disconnect() borderAnimation = nil end    
    local animation
    animation = game:GetService("RunService").Heartbeat:Connect(function()
        if not stroke or stroke.Parent == nil then
            animation:Disconnect()
            return
        end
        gradient.Rotation = (tick() * FLOW_SPEED * 20) % 360
    end)
    borderAnimation = animation
    return animation
end

Window = WindUI:CreateWindow({
    Title = gradient("YDCHUB | 自动农场", Color3.fromHex("#00FFAA"), Color3.fromHex("#00FFFF")), 
    Author = gradient("YDCHUB", Color3.fromHex("#00FFAA"), Color3.fromHex("#00AAFF")),
    IconThemed = true,
    Folder = "AutoFarm",
    Transparent = true,
    Theme = "Dark",
    SideBarWidth = 125,
    HideSearchBar = false,
    ScrollBarEnabled = true,
    Background = "rbxassetid://74038033740767",
    BackgroundImageTransparency = 1,
    User = {
        Enabled = true,
        Anonymous = false,
        Callback = function() end
    },
})

Window:EditOpenButton({
    Title = "YDCHUB | 犯罪",
    CornerRadius = UDim.new(0,2),
    StrokeThickness = 0.5
})

Window:SetToggleKey(Enum.KeyCode.RightControl, true)

if not borderInitialized then
    task.spawn(function()
        task.wait(0.5) 
        local stroke = createBorder(Window)
        if stroke then
            startBorderAnimation(Window)
            borderInitialized = true
        end
        StartFontEnforcer()
    end)
end

local originalOpenFunction = Window.Open
Window.Open = function(...)
    local result = originalOpenFunction(...)
    if borderInitialized and not borderAnimation then
        task.wait(0.1)
        startBorderAnimation(Window)
    end
    return result
end

Window:OnClose(function()
    if borderAnimation then
        borderAnimation:Disconnect()
        borderAnimation = nil
    end
end)

local Tabs = {
    Main = Window:Tab({ Title = "核心功能", Icon = "house" }),
    Stats = Window:Tab({ Title = "运行状态", Icon = "info"}),
    Visuals = Window:Tab({ Title = "视觉功能", Icon = "eye" })
}    

Tabs.Main:Toggle({
    Title = "开启自动农场",
    Value = false,
    Callback = function(az1)
        t1.a1 = az1
        if az1 then
            t1.a3 = {}
            t1.a4 = {}
            t1.a5 = {}
            aj1()
            ak1()
            x5()
        else
            y2()
            t6 = true
            local character = s7.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            local root = character and character:FindFirstChild("HumanoidRootPart")
            if humanoid and root then humanoid:MoveTo(root.Position) end
            t8 = "等待"
        end
    end,
})

Tabs.Main:Toggle({
    Title = "自动捡钱",
    Value = true,
    Callback = function(ba1)
        if ba1 then
            v3()
        else
            v10()
        end
    end
})

Tabs.Main:Toggle({
    Title = "隐身模式 (需R6模型)",
    Value = false,
    Callback = function(bb1)
        if bb1 then
            _G.Invis_Enable()
        else
            _G.Invis_Disable()
        end
    end
})

Tabs.Main:Toggle({
    Title = "防挂机踢出",
    Value = true,
    Callback = function(bc1)
        u2 = bc1
        if bc1 then
            u4()
        else
            u5()
        end
    end
})

Tabs.Main:Slider({
    Title = "移动速度",
    Step = 1,
    Value = {Min = 10, Max = 45, Default = 17},
    Callback = function(bd1) 
        t1.a9 = bd1
    end
})

Tabs.Visuals:Toggle({
    Title = "保险箱/收银机透视",
    Value = false,
    Callback = function(be1)
        if be1 then
            au31()
        else
            au32()
        end
    end
})

Tabs.Visuals:Slider({
    Title = "ESP 文本大小",
    Step = 1,
    Value = {Min = 10, Max = 40, Default = 20},
    Callback = function(bf1)
        au6 = bf1
        for _, bf2 in pairs(au5) do
            if bf2.au27 then
                bf2.au27.TextSize = au6
            end
        end
    end
})

SC.StopFarm = function()
    t1.a1, t6, SC.APM_Enabled = false, true, false
    v10()
    ReleaseMoneyPickup(Pickup.Generation)
    u5()
    aq1()
    au32()
    _G.Invis_Disable()
    y2()
    if farmSpeedNode then farmSpeedNode:Destroy(); farmSpeedNode = nil end
end

local bf3 = Tabs.Stats:Paragraph({
    Title = "当前状态",
    Desc = "加载中..."
})

local bf4 = Tabs.Stats:Paragraph({
    Title = "保险箱状态",
    Desc = "0/0"
})

local bf5 = Tabs.Stats:Paragraph({
    Title = "收银机状态",
    Desc = "0/0"
})

local bf6 = Tabs.Stats:Paragraph({
    Title = "总剩余数量",
    Desc = "0/0"
})

local bf7 = Tabs.Stats:Paragraph({
    Title = "服务器建议",
    Desc = "加载中..."
})

task.spawn(function()
    local uiLast = {}
    while true do
        local vals
        if t1.a1 then
            vals = {t8, t9 .. "/" .. t13, t10 .. "/" .. t14, (t9 + t10) .. "/" .. (t13 + t14), t18}
        else
            vals = {"等待", "0/0", "0/0", "0/0", "请先启动自动农场"}
        end
        if uiLast[1] ~= vals[1] then uiLast[1] = vals[1]; bf3:SetDesc(vals[1]) end
        if uiLast[2] ~= vals[2] then uiLast[2] = vals[2]; bf4:SetDesc(vals[2]) end
        if uiLast[3] ~= vals[3] then uiLast[3] = vals[3]; bf5:SetDesc(vals[3]) end
        if uiLast[4] ~= vals[4] then uiLast[4] = vals[4]; bf6:SetDesc(vals[4]) end
        if uiLast[5] ~= vals[5] then uiLast[5] = vals[5]; bf7:SetDesc(vals[5]) end
        task.wait(0.5)
    end
end)

Window:SelectTab(1)

task.spawn(aw1)

end })

local TargetGroupPage = Tabs.Target:AddLeftGroupbox("黑名单列表")
TargetGroupPage:AddDropdown('BlacklistDrop', { Text = "查找黑名单玩家", Items = GetAllPlayerNames(), Multi = true, Callback = function(v)
TargetList = {}
for key, val in pairs(v) do if val then table.insert(TargetList, key) end end
if espSets.enabled and espSets.targetOnly then refreshAllESP() end
end })
TargetGroupPage:AddButton({ Text = "清空黑名单", Func = function() TargetList = {}; Options.BlacklistDrop:SetValues({}); Library:Notify("已清空所有黑名单目标", 2); if espSets.enabled and espSets.targetOnly then refreshAllESP() end end })

local WhitelistGroup = Tabs.Target:AddRightGroupbox("白名单列表")
WhitelistGroup:AddDropdown('WhitelistDrop', { Text = "查找白名单玩家", Items = GetAllPlayerNames(), Multi = true, Callback = function(v)
WhiteList = {}
for key, val in pairs(v) do if val then table.insert(WhiteList, key) end end
end })
WhitelistGroup:AddButton({ Text = "清空白名单", Func = function() WhiteList = {}; Options.WhitelistDrop:SetValues({}); Library:Notify("已清空所有白名单目标", 2) end })

TargetGroupPage:AddButton({ Text = "刷新玩家名单", Func = function()
local names = GetAllPlayerNames()
Options.BlacklistDrop:SetValues(names)
Options.WhitelistDrop:SetValues(names)
Library:Notify("已刷新，共 " .. #names .. " 名玩家", 2)
end })




local shortcutGui = Instance.new("ScreenGui")
shortcutGui.Name = ""
shortcutGui.ResetOnSpawn = false
shortcutGui.DisplayOrder = 1001
shortcutGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local shortcutParent = UI_PARENT or resolveGuiParent()
shortcutGui.Parent = shortcutParent

local shortcutPanel = Instance.new("Frame")
shortcutPanel.Name = "RightShortcuts"
shortcutPanel.Size = UDim2.fromOffset(126, 0)
shortcutPanel.AutomaticSize = Enum.AutomaticSize.Y
shortcutPanel.Position = UDim2.new(1, -14, 0, 115)
shortcutPanel.AnchorPoint = Vector2.new(1, 0)
shortcutPanel.BackgroundColor3 = Color3.fromRGB(12, 14, 17)
shortcutPanel.BackgroundTransparency = 0.34
shortcutPanel.BorderSizePixel = 0
shortcutPanel.Active = true
shortcutPanel.Parent = shortcutGui

local shortcutStroke = Instance.new("UIStroke")
shortcutStroke.Color = Color3.fromRGB(145, 153, 163)
shortcutStroke.Transparency = 0.38
shortcutStroke.Thickness = 1
shortcutStroke.Parent = shortcutPanel

local shortcutPadding = Instance.new("UIPadding")
shortcutPadding.PaddingTop = UDim.new(0, 6)
shortcutPadding.PaddingBottom = UDim.new(0, 7)
shortcutPadding.PaddingLeft = UDim.new(0, 6)
shortcutPadding.PaddingRight = UDim.new(0, 6)
shortcutPadding.Parent = shortcutPanel

local shortcutLayout = Instance.new("UIListLayout")
shortcutLayout.Padding = UDim.new(0, 5)
shortcutLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
shortcutLayout.SortOrder = Enum.SortOrder.LayoutOrder
shortcutLayout.Parent = shortcutPanel

local shortcutHeader = Instance.new("Frame")
shortcutHeader.Name = "DragHeader"
shortcutHeader.Size = UDim2.new(1, 0, 0, 28)
shortcutHeader.BackgroundTransparency = 1
shortcutHeader.LayoutOrder = 0
shortcutHeader.Parent = shortcutPanel

local shortcutTitle = Instance.new("TextLabel")
shortcutTitle.Size = UDim2.new(1, -88, 1, 0)
shortcutTitle.BackgroundTransparency = 1
shortcutTitle.Font = Enum.Font.GothamSemibold
shortcutTitle.Text = "快捷方式"
shortcutTitle.TextColor3 = Color3.fromRGB(238, 241, 245)
shortcutTitle.TextSize = 11
shortcutTitle.TextXAlignment = Enum.TextXAlignment.Left
shortcutTitle.Active = true
shortcutTitle.Parent = shortcutHeader

local function makeShortcutHeaderButton(name, label, xOffset, width)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Size = UDim2.fromOffset(width, 23)
    button.Position = UDim2.new(1, xOffset, 0, 2)
    button.BackgroundColor3 = Color3.fromRGB(50, 56, 64)
    button.BackgroundTransparency = 0.28
    button.BorderSizePixel = 0
    button.Font = Enum.Font.GothamMedium
    button.Text = label
    button.TextColor3 = Color3.fromRGB(235, 238, 242)
    button.TextSize = 10
    button.Parent = shortcutHeader
    return button
end

local shortcutEditButton = makeShortcutHeaderButton("EditShortcuts", "编辑", -82, 38)
local shortcutLockButton = makeShortcutHeaderButton("LockShortcuts", "锁定", -40, 38)
local shortcutButtons = {}
local shortcutSlots = {"隐身", "飞天", "自动捡钱", "狂暴bot"}
local shortcutLocked = false
local shortcutEditing = false
local shortcutEditingSlot = nil

local shortcutPopup = Instance.new("Frame")
shortcutPopup.Name = "ShortcutPicker"
shortcutPopup.Size = UDim2.fromOffset(148, 0)
shortcutPopup.AutomaticSize = Enum.AutomaticSize.Y
shortcutPopup.BackgroundColor3 = Color3.fromRGB(12, 14, 17)
shortcutPopup.BackgroundTransparency = 0.2
shortcutPopup.BorderSizePixel = 0
shortcutPopup.Visible = false
shortcutPopup.ZIndex = 20
shortcutPopup.Parent = shortcutGui

local shortcutPopupStroke = Instance.new("UIStroke")
shortcutPopupStroke.Color = Color3.fromRGB(145, 153, 163)
shortcutPopupStroke.Transparency = 0.35
shortcutPopupStroke.Parent = shortcutPopup

local shortcutPopupPadding = Instance.new("UIPadding")
shortcutPopupPadding.PaddingTop = UDim.new(0, 5)
shortcutPopupPadding.PaddingBottom = UDim.new(0, 5)
shortcutPopupPadding.PaddingLeft = UDim.new(0, 5)
shortcutPopupPadding.PaddingRight = UDim.new(0, 5)
shortcutPopupPadding.Parent = shortcutPopup

local shortcutPopupLayout = Instance.new("UIListLayout")
shortcutPopupLayout.Padding = UDim.new(0, 3)
shortcutPopupLayout.SortOrder = Enum.SortOrder.LayoutOrder
shortcutPopupLayout.Parent = shortcutPopup

local function initializeShortcutControls()
local shortcutActions = {
    ["隐身"] = {option = "InvisibleToggle"},
    ["飞天"] = {option = "FlyToggle"},
    ["自动捡钱"] = {option = "AutoPickupToggle"},
    ["狂暴bot"] = {option = "RagebotToggle"},
    ["近战光环"] = {option = "MeleeAuraToggle"},
    ["启用子追"] = {option = "SilentToggle"},
    ["开启/关闭自瞄"] = {option = "CamlockToggle"},
    ["快速射击"] = {option = "RapidFireToggle"},
    ["自动换弹"] = {option = "AutoReloadToggle"},
    ["防摔伤"] = {option = "NoFallToggle"},
    ["无限体力"] = {option = "InfStaminaToggle"}
}

local function refreshShortcuts()
    for index, button in ipairs(shortcutButtons) do
        local actionName = shortcutSlots[index]
        local action = shortcutActions[actionName]
        local option = action and Options[action.option]
        if option then
            local enabled = option.Value == true
            button.Text = actionName .. (enabled and "  ·  开" or "  ·  关")
            button.BackgroundColor3 = enabled and Color3.fromRGB(66, 77, 88) or Color3.fromRGB(38, 43, 50)
        else
            button.Text = actionName or "未设置"
        end
    end
end

local function closeShortcutPicker()
    shortcutPopup.Visible = false
    shortcutEditingSlot = nil
end

local function openShortcutPicker(slotIndex)
    shortcutEditingSlot = slotIndex
    local position = shortcutPanel.AbsolutePosition
    local viewport = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(800, 600)
    shortcutPopup.Position = UDim2.fromOffset(
        math.max(8, math.min(position.X - 154, viewport.X - 156)),
        math.max(8, math.min(position.Y + 30, viewport.Y - 260))
    )
    shortcutPopup.Visible = true
end

local shortcutActionNames = {
    "隐身", "飞天", "自动捡钱", "狂暴bot", "近战光环",
    "启用子追", "开启/关闭自瞄", "快速射击", "自动换弹",
    "防摔伤", "无限体力"
}

(function()
    for index, actionName in ipairs(shortcutActionNames) do
        local optionButton = Instance.new("TextButton")
        optionButton.Name = "Action_" .. tostring(index)
        optionButton.Size = UDim2.new(1, 0, 0, 27)
        optionButton.BackgroundColor3 = Color3.fromRGB(37, 42, 49)
        optionButton.BackgroundTransparency = 0.16
        optionButton.BorderSizePixel = 0
        optionButton.Font = Enum.Font.GothamMedium
        optionButton.Text = actionName
        optionButton.TextColor3 = Color3.fromRGB(230, 234, 239)
        optionButton.TextSize = 11
        optionButton.LayoutOrder = index
        optionButton.ZIndex = 21
        optionButton.Parent = shortcutPopup
        optionButton.MouseButton1Click:Connect(function()
            if shortcutEditingSlot then
                shortcutSlots[shortcutEditingSlot] = actionName
                closeShortcutPicker()
                refreshShortcuts()
            end
        end)
    end
end)()

for index = 1, 4 do
    local button = Instance.new("TextButton")
    button.Name = "ShortcutSlot_" .. tostring(index)
    button.Size = UDim2.new(1, 0, 0, 31)
    button.BackgroundColor3 = Color3.fromRGB(38, 43, 50)
    button.BackgroundTransparency = 0.22
    button.BorderSizePixel = 0
    button.AutoButtonColor = true
    button.Font = Enum.Font.GothamMedium
    button.TextColor3 = Color3.fromRGB(230, 234, 239)
    button.TextSize = 10
    button.LayoutOrder = index
    button.Parent = shortcutPanel
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(130, 139, 149)
    stroke.Transparency = 0.62
    stroke.Thickness = 0.7
    stroke.Parent = button
    shortcutButtons[index] = button
    button.MouseButton1Click:Connect(function()
        if shortcutEditing then
            openShortcutPicker(index)
        else
            local action = shortcutActions[shortcutSlots[index]]
            local option = action and Options[action.option]
            if option then
                pcall(function()
                    option:SetValue(not (option.Value == true))
                end)
                refreshShortcuts()
            end
        end
    end)
end

refreshShortcuts()

shortcutEditButton.MouseButton1Click:Connect(function()
    shortcutEditing = not shortcutEditing
    shortcutEditButton.Text = shortcutEditing and "完成" or "编辑"
    if not shortcutEditing then closeShortcutPicker() end
end)

shortcutLockButton.MouseButton1Click:Connect(function()
    shortcutLocked = not shortcutLocked
    shortcutLockButton.Text = shortcutLocked and "已锁" or "锁定"
end)

local shortcutDragging = false
local shortcutDragInput = nil
local shortcutDragStart = nil
local shortcutPanelStart = nil

shortcutTitle.InputBegan:Connect(function(input)
    if shortcutLocked then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        shortcutDragging = true
        shortcutDragInput = input
        shortcutDragStart = input.Position
        shortcutPanelStart = shortcutPanel.Position
    end
end)

UIS.InputChanged:Connect(function(input)
    if not shortcutDragging or shortcutLocked then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        local delta = input.Position - shortcutDragStart
        shortcutPanel.Position = UDim2.new(
            shortcutPanelStart.X.Scale,
            shortcutPanelStart.X.Offset + delta.X,
            shortcutPanelStart.Y.Scale,
            shortcutPanelStart.Y.Offset + delta.Y
        )
        if shortcutPopup.Visible then openShortcutPicker(shortcutEditingSlot or 1) end
    end
end)

UIS.InputEnded:Connect(function(input)
    if input == shortcutDragInput or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        shortcutDragging = false
        shortcutDragInput = nil
    end
end)

task.spawn(function()
    while shortcutGui.Parent do
        refreshShortcuts()
        task.wait(0.2)
    end
end)
end

initializeShortcutControls()


Players.PlayerAdded:Connect(function(p)
task.wait(0.5)
if Options.BlacklistDrop and Options.WhitelistDrop then
  local names = GetAllPlayerNames()
  Options.BlacklistDrop:SetValues(names)
  Options.WhitelistDrop:SetValues(names)
end
end)

Players.PlayerRemoving:Connect(function(p)
if Options.BlacklistDrop and Options.WhitelistDrop then
  local names = GetAllPlayerNames()
  Options.BlacklistDrop:SetValues(names)
  Options.WhitelistDrop:SetValues(names)
end
clearBoxes(p)
if p.Character then
  local t1 = p.Character:FindFirstChild("CAT_NameTag")
  local t2 = p.Character:FindFirstChild("CAT_FFTag")
  local t3 = p.Character:FindFirstChild("CAT_HPTag")
  if t1 then t1:Destroy() end
  if t2 then t2:Destroy() end
  if t3 then t3:Destroy() end
end
end)










