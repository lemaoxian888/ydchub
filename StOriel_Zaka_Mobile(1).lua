
if _G.ZakaHubCleanup then pcall(_G.ZakaHubCleanup) end
_G.ZakaHubLoaded = true


local Players   = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS       = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LP = Players.LocalPlayer
if not LP then
    local t0 = os.clock()
    repeat task.wait(0.1) until Players.LocalPlayer or os.clock() - t0 > 20
    LP = Players.LocalPlayer
end
if not LP then return end


local CFG = {
    ESP       = true,
    Track     = false,
    Speed     = false,
    WalkSpeed = 90,
    FlyCar    = false,
    FlySpeed  = 130,
    MaxDist   = 900,
    TrackDist = 600,
    TeamCheck = false,
}

local ESP_COLOR   = Color3.fromRGB(0, 255, 140)
local TRACK_COLOR = Color3.fromRGB(255, 80, 80)

local function clamp(v, a, b)
    if v < a then return a end
    if v > b then return b end
    return v
end

local cons = {}
local function addConn(c)
    table.insert(cons, c)
    return c
end


local USE_DRAWING = false
if type(Drawing) == "table" and Drawing.new then
    local ok = pcall(function()
        local t = Drawing.new("Square")
        t:Remove()
    end)
    USE_DRAWING = ok and true or false
end

local esp = {}
local espFallback = {}

local function newSet()
    local s = {}
    s.box = Drawing.new("Square")
    s.box.Filled = false
    s.box.Thickness = 2
    s.box.Color = ESP_COLOR
    s.box.Visible = false

    s.hpBg = Drawing.new("Square")
    s.hpBg.Filled = true
    s.hpBg.Color = Color3.fromRGB(15, 15, 15)
    s.hpBg.Transparency = 0.55
    s.hpBg.Visible = false

    s.hp = Drawing.new("Square")
    s.hp.Filled = true
    s.hp.Color = Color3.fromRGB(0, 255, 90)
    s.hp.Visible = false

    s.name = Drawing.new("Text")
    s.name.Center = true
    s.name.Outline = true
    s.name.Size = 15
    s.name.Color = Color3.fromRGB(255, 255, 255)
    s.name.Visible = false

    s.dist = Drawing.new("Text")
    s.dist.Center = true
    s.dist.Outline = true
    s.dist.Size = 14
    s.dist.Color = Color3.fromRGB(190, 255, 200)
    s.dist.Visible = false

    s.line = Drawing.new("Line")
    s.line.Thickness = 1
    s.line.Color = ESP_COLOR
    s.line.Transparency = 0.85
    s.line.Visible = false

    return s
end

local function hideSet(s)
    if not s then return end
    pcall(function()
        s.box.Visible = false
        s.hp.Visible = false
        s.hpBg.Visible = false
        s.name.Visible = false
        s.dist.Visible = false
        s.line.Visible = false
    end)
end

local function destroySet(s)
    if not s then return end
    for _, o in pairs(s) do
        pcall(function()
            o.Visible = false
            o:Remove()
        end)
    end
end

local function ensureFallback(plr, char)
    local data = espFallback[plr]
    if not data then
        data = {}
        espFallback[plr] = data
    end

    if not data.hl or data.hl.Parent ~= char then
        if data.hl then pcall(function() data.hl:Destroy() end) end
        local hl = Instance.new("Highlight")
        hl.Name = "ZakaESP"
        hl.FillTransparency = 1
        hl.OutlineTransparency = 0
        hl.OutlineColor = ESP_COLOR
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Adornee = char
        hl.Parent = char
        data.hl = hl
    end

    if not data.bb or data.bb.Parent ~= char then
        if data.bb then pcall(function() data.bb:Destroy() end) end
        local bb = Instance.new("BillboardGui")
        bb.Name = "ZakaESPTag"
        bb.Size = UDim2.fromOffset(190, 28)
        bb.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0)
        bb.AlwaysOnTop = true
        bb.MaxDistance = CFG.MaxDist
        bb.Adornee = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")

        local tl = Instance.new("TextLabel")
        tl.Size = UDim2.fromScale(1, 1)
        tl.BackgroundTransparency = 1
        tl.Font = Enum.Font.GothamBold
        tl.TextSize = 14
        tl.TextColor3 = ESP_COLOR
        tl.TextStrokeTransparency = 0.15
        tl.Text = tostring(plr.DisplayName)
        tl.Parent = bb

        bb.Parent = char
        data.bb = bb
        data.label = tl
    end

    if data.hl then data.hl.Enabled = true end
    if data.bb then data.bb.Enabled = true end
    return data
end

local function hideFallback(plr)
    local data = espFallback[plr]
    if data then
        if data.hl and data.hl.Parent then data.hl.Enabled = false end
        if data.bb and data.bb.Parent then data.bb.Enabled = false end
    end
end

local function renderESP()
    local cam = Workspace.CurrentCamera
    if not cam then return end

    local localChar = LP.Character
    local myRoot = localChar and localChar:FindFirstChild("HumanoidRootPart")
    local vp = cam.ViewportSize

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            local char = plr.Character
            local hum  = char and char:FindFirstChildOfClass("Humanoid")
            local head = char and char:FindFirstChild("Head")
            local root = char and char:FindFirstChild("HumanoidRootPart")

            local sameTeam = CFG.TeamCheck and plr.Team ~= nil and plr.Team == LP.Team
            local show = CFG.ESP and hum ~= nil and head ~= nil and root ~= nil
                         and hum.Health > 0 and not sameTeam
            local dist = 0

            if show then
                if myRoot then
                    dist = (root.Position - myRoot.Position).Magnitude
                    if dist > CFG.MaxDist then show = false end
                else
                    dist = (cam.CFrame.Position - root.Position).Magnitude
                end
            end

            if USE_DRAWING then
                if show then
                    local s = esp[plr]
                    if not s then
                        s = newSet()
                        esp[plr] = s
                    end

                    local hs, onScreen = cam:WorldToViewportPoint(head.Position + Vector3.new(0, 0.4, 0))
                    local fs = cam:WorldToViewportPoint(root.Position - Vector3.new(0, 2.7, 0))
                    local h = math.abs(hs.Y - fs.Y)
                    local w = h * 0.55

                    if onScreen and hs.Z > 0 and h > 6 then
                        local bx = hs.X - w / 2
                        local by = hs.Y
                        local ratio = clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)

                        s.box.Size = Vector2.new(w, h)
                        s.box.Position = Vector2.new(bx, by)
                        s.box.Color = ESP_COLOR
                        s.box.Visible = true

                        s.hpBg.Size = Vector2.new(3, h)
                        s.hpBg.Position = Vector2.new(bx - 6, by)
                        s.hpBg.Visible = true

                        s.hp.Size = Vector2.new(3, h * ratio)
                        s.hp.Position = Vector2.new(bx - 6, by + h * (1 - ratio))
                        s.hp.Color = Color3.fromHSV(0.33 * ratio, 1, 1)
                        s.hp.Visible = true

                        s.name.Text = tostring(plr.DisplayName)
                        s.name.Position = Vector2.new(bx + w / 2, by - 16)
                        s.name.Visible = true

                        s.dist.Text = "[" .. math.floor(dist) .. "m]"
                        s.dist.Position = Vector2.new(bx + w / 2, by + h + 2)
                        s.dist.Visible = true

                        s.line.From = Vector2.new(vp.X / 2, vp.Y)
                        s.line.To = Vector2.new(hs.X, hs.Y)
                        s.line.Visible = true
                    else
                        hideSet(s)
                    end
                else
                    hideSet(esp[plr])
                end
            else
                if show then
                    local data = ensureFallback(plr, char)
                    if data and data.label then
                        data.label.Text = string.format("%s  [%dm]", tostring(plr.DisplayName), math.floor(dist))
                    end
                else
                    hideFallback(plr)
                end
            end
        end
    end
end


local function getClosestTarget()
    local myChar = LP.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local cam = Workspace.CurrentCamera
    if not cam then return nil end

    local best, bestDist = nil, math.huge

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            local char = plr.Character
            local hum  = char and char:FindFirstChildOfClass("Humanoid")
            local head = char and char:FindFirstChild("Head")
            if hum and head and hum.Health > 0 then
                local sameTeam = CFG.TeamCheck and plr.Team ~= nil and plr.Team == LP.Team
                if not sameTeam then
                    local base = myRoot and myRoot.Position or cam.CFrame.Position
                    local d = (head.Position - base).Magnitude
                    if d <= CFG.TrackDist and d < bestDist then
                        best, bestDist = head, d
                    end
                end
            end
        end
    end

    return best, bestDist
end

local trackTarget = nil
local trackNext = 0

local function renderTrack()
    if not CFG.Track then
        trackTarget = nil
        return
    end
    local cam = Workspace.CurrentCamera
    if not cam then return end


    local now = os.clock()
    if now >= trackNext then
        trackNext = now + 0.15
        trackTarget = getClosestTarget()
    end

    if trackTarget and trackTarget.Parent then
        pcall(function()
            cam.CFrame = CFrame.lookAt(cam.CFrame.Position, trackTarget.Position)
        end)
    else
        trackTarget = nil
    end
end


local speedBackup = nil

local function applySpeed()
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then return end

    if CFG.Speed then
        if speedBackup == nil then speedBackup = hum.WalkSpeed end
        if hum.WalkSpeed ~= CFG.WalkSpeed then
            hum.WalkSpeed = CFG.WalkSpeed
        end
    else
        if speedBackup and hum.WalkSpeed ~= speedBackup then
            hum.WalkSpeed = speedBackup
        end
    end
end


local held = {}
local vehicle = { part = nil, bv = nil, bg = nil }

local function calcInput()
    local fwd  = (held["fwd+"] and 1 or 0) - (held["fwd-"] and 1 or 0)
    local side = (held["side+"] and 1 or 0) - (held["side-"] and 1 or 0)
    local vert = (held["vert+"] and 1 or 0) - (held["vert-"] and 1 or 0)
    return fwd, side, vert
end

local function cleanupVehicle()
    if vehicle.bv then pcall(function() vehicle.bv:Destroy() end) end
    if vehicle.bg then pcall(function() vehicle.bg:Destroy() end) end
    vehicle.bv = nil
    vehicle.bg = nil
    vehicle.part = nil
end

local function getSeatRoot()
    local char = LP.Character
    if not char then return nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return nil end
    local seat = hum.SeatPart
    if not seat then return nil end

    local root = seat.AssemblyRootPart
    if not root then
        local model = seat:FindFirstAncestorOfClass("Model")
        if model then
            root = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
        end
    end
    return root
end

local function setupVehicle(part)
    pcall(function() part:SetNetworkOwner(LP) end)

    local bv = Instance.new("BodyVelocity")
    bv.Name = "ZakaFly_BV"
    bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
    bv.P = 3000
    bv.Velocity = Vector3.zero
    bv.Parent = part

    local bg = Instance.new("BodyGyro")
    bg.Name = "ZakaFly_BG"
    bg.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
    bg.P = 4000
    bg.D = 700
    bg.CFrame = part.CFrame
    bg.Parent = part

    vehicle.part = part
    vehicle.bv = bv
    vehicle.bg = bg
end

local function manageFly()
    if not CFG.FlyCar then
        if vehicle.bv or vehicle.bg then cleanupVehicle() end
        return
    end

    local root = getSeatRoot()
    if not root then
        if vehicle.bv or vehicle.bg then cleanupVehicle() end
        return
    end

    if vehicle.part ~= root or not vehicle.bv or not vehicle.bv.Parent or not vehicle.bg or not vehicle.bg.Parent then
        cleanupVehicle()
        setupVehicle(root)
    end

    local cam = Workspace.CurrentCamera
    if not cam or not vehicle.bv then return end

    local fwd, side, vert = calcInput()
    local look = cam.CFrame.LookVector
    local flat = Vector3.new(look.X, 0, look.Z)
    if flat.Magnitude < 0.01 then
        flat = Vector3.new(0, 0, -1)
    else
        flat = flat.Unit
    end
    local right = Vector3.new(-flat.Z, 0, flat.X)

    local dir = flat * fwd + right * side
    if dir.Magnitude > 1 then dir = dir.Unit end

    local move = dir * CFG.FlySpeed + Vector3.new(0, vert * CFG.FlySpeed * 0.8, 0)

    pcall(function()
        vehicle.bv.Velocity = move
        vehicle.bg.CFrame = CFrame.lookAt(root.Position, root.Position + flat * 10)
    end)
end


local ui = {}

local function buildUI()
    local pg = LP:FindFirstChildOfClass("PlayerGui") or LP:WaitForChild("PlayerGui")
    local old = pg:FindFirstChild("ZakaHubMobile")
    if old then old:Destroy() end

    local gui = Instance.new("ScreenGui")
    gui.Name = "ZakaHubMobile"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 200
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = pg

    -- 悬浮球
    local dot = Instance.new("TextButton")
    dot.Name = "ZakaDot"
    dot.Size = UDim2.fromOffset(48, 48)
    dot.Position = UDim2.new(1, -62, 0, 96)
    dot.BackgroundColor3 = Color3.fromRGB(0, 190, 110)
    dot.Text = "Z"
    dot.TextColor3 = Color3.fromRGB(255, 255, 255)
    dot.Font = Enum.Font.GothamBlack
    dot.TextSize = 22
    dot.BorderSizePixel = 0
    dot.Parent = gui

    local dc = Instance.new("UICorner")
    dc.CornerRadius = UDim.new(1, 0)
    dc.Parent = dot

    -- 主面板
    local panel = Instance.new("Frame")
    panel.Name = "Panel"
    panel.Size = UDim2.fromOffset(252, 476)
    panel.Position = UDim2.new(0, 16, 0.5, -238)
    panel.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
    panel.BackgroundTransparency = 0.05
    panel.BorderSizePixel = 0
    panel.Visible = false
    panel.Parent = gui

    local pc = Instance.new("UICorner")
    pc.CornerRadius = UDim.new(0, 12)
    pc.Parent = panel

    local ps = Instance.new("UIStroke")
    ps.Color = Color3.fromRGB(0, 200, 120)
    ps.Thickness = 1.5
    ps.Transparency = 0.35
    ps.Parent = panel

    -- 标题栏（拖动）
    local header = Instance.new("Frame")
    header.Name = "Header"
    header.Size = UDim2.new(1, 0, 0, 42)
    header.BackgroundTransparency = 1
    header.Parent = panel

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -60, 1, 0)
    title.Position = UDim2.fromOffset(12, 0)
    title.BackgroundTransparency = 1
    title.Text = "ZAKA · 圣奥里"
    title.TextColor3 = Color3.fromRGB(0, 255, 140)
    title.Font = Enum.Font.GothamBlack
    title.TextSize = 16
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

    local close = Instance.new("TextButton")
    close.Size = UDim2.fromOffset(36, 30)
    close.Position = UDim2.new(1, -44, 0, 6)
    close.BackgroundColor3 = Color3.fromRGB(55, 20, 20)
    close.Text = "✕"
    close.TextColor3 = Color3.fromRGB(255, 255, 255)
    close.Font = Enum.Font.GothamBold
    close.TextSize = 15
    close.BorderSizePixel = 0
    close.Parent = header

    local cc = Instance.new("UICorner")
    cc.CornerRadius = UDim.new(0, 8)
    cc.Parent = close

    -- 拖动逻辑（触屏 + 鼠标）
    local dragging = false
    local dragStart = nil
    local startPos = nil

    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            startPos = panel.Position
            local conn
            conn = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    if conn then pcall(function() conn:Disconnect() end) end
                end
            end)
        end
    end)

    addConn(UIS.InputChanged:Connect(function(input)
        if dragging and dragStart and startPos then
            if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement then
                local delta = input.Position - dragStart
                panel.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + delta.X,
                    startPos.Y.Scale, startPos.Y.Offset + delta.Y
                )
            end
        end
    end))

    dot.MouseButton1Click:Connect(function()
        panel.Visible = not panel.Visible
        if panel.Visible then dot.BackgroundColor3 = Color3.fromRGB(0, 120, 80) end
        if not panel.Visible then dot.BackgroundColor3 = Color3.fromRGB(0, 190, 110) end
    end)

    close.MouseButton1Click:Connect(function()
        panel.Visible = false
        dot.BackgroundColor3 = Color3.fromRGB(0, 190, 110)
    end)

    -- 控件生成
    local y = 48

    local function mkToggle(label, key, onChange)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, -24, 0, 40)
        b.Position = UDim2.fromOffset(12, y)
        b.BackgroundColor3 = Color3.fromRGB(30, 30, 36)
        b.TextColor3 = Color3.fromRGB(255, 255, 255)
        b.Font = Enum.Font.GothamBold
        b.TextSize = 14
        b.Text = label .. "    OFF"
        b.BorderSizePixel = 0
        b.AutoButtonColor = true
        b.Parent = panel

        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 8)
        c.Parent = b

        local function refresh()
            local on = CFG[key]
            b.Text = label .. (on and "    ON" or "    OFF")
            if on then
                b.BackgroundColor3 = Color3.fromRGB(0, 110, 68)
            else
                b.BackgroundColor3 = Color3.fromRGB(30, 30, 36)
            end
        end

        b.MouseButton1Click:Connect(function()
            CFG[key] = not CFG[key]
            refresh()
            if onChange then pcall(onChange) end
        end)

        refresh()
        y = y + 46
        return b, refresh
    end

    local function mkNumber(label, getter, setter, step, min, max)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -24, 0, 40)
        row.Position = UDim2.fromOffset(12, y)
        row.BackgroundColor3 = Color3.fromRGB(26, 26, 32)
        row.BorderSizePixel = 0
        row.Parent = panel

        local rc = Instance.new("UICorner")
        rc.CornerRadius = UDim.new(0, 8)
        rc.Parent = row

        local lab = Instance.new("TextLabel")
        lab.Size = UDim2.fromOffset(92, 40)
        lab.Position = UDim2.fromOffset(10, 0)
        lab.BackgroundTransparency = 1
        lab.Text = label
        lab.TextColor3 = Color3.fromRGB(200, 200, 212)
        lab.Font = Enum.Font.GothamBold
        lab.TextSize = 13
        lab.TextXAlignment = Enum.TextXAlignment.Left
        lab.Parent = row

        local val = Instance.new("TextLabel")
        val.Size = UDim2.fromOffset(52, 40)
        val.Position = UDim2.fromOffset(100, 0)
        val.BackgroundTransparency = 1
        val.Text = tostring(getter())
        val.TextColor3 = Color3.fromRGB(0, 255, 140)
        val.Font = Enum.Font.GothamBlack
        val.TextSize = 15
        val.Parent = row

        local function mkSmall(txt, x)
            local b = Instance.new("TextButton")
            b.Size = UDim2.fromOffset(34, 30)
            b.Position = UDim2.fromOffset(x, 5)
            b.BackgroundColor3 = Color3.fromRGB(46, 46, 58)
            b.Text = txt
            b.TextColor3 = Color3.fromRGB(255, 255, 255)
            b.Font = Enum.Font.GothamBold
            b.TextSize = 17
            b.BorderSizePixel = 0
            b.Parent = row

            local c2 = Instance.new("UICorner")
            c2.CornerRadius = UDim.new(0, 6)
            c2.Parent = b
            return b
        end

        local minus = mkSmall("-", 154)
        local plus  = mkSmall("+", 192)

        local function refresh()
            val.Text = tostring(getter())
        end

        minus.MouseButton1Click:Connect(function()
            setter(clamp(getter() - step, min, max))
            refresh()
        end)

        plus.MouseButton1Click:Connect(function()
            setter(clamp(getter() + step, min, max))
            refresh()
        end)

        refresh()
        y = y + 46
    end

    -- 功能开关
    mkToggle("透视", "ESP")
    mkToggle("追踪", "Track")
    mkToggle("加速", "Speed")

    mkNumber("加速值", function() return CFG.WalkSpeed end, function(v) CFG.WalkSpeed = v end, 10, 16, 500)

    local ctrl = nil
    mkToggle("飞车（先坐进车）", "FlyCar", function()
        if ctrl then ctrl.Visible = CFG.FlyCar end
    end)

    mkNumber("飞行速度", function() return CFG.FlySpeed end, function(v) CFG.FlySpeed = v end, 20, 40, 800)

    -- 飞车方向键（触屏按住）
    ctrl = Instance.new("Frame")
    ctrl.Name = "FlyPad"
    ctrl.Size = UDim2.new(1, -24, 0, 108)
    ctrl.Position = UDim2.fromOffset(12, y)
    ctrl.BackgroundTransparency = 1
    ctrl.Visible = false
    ctrl.Parent = panel

    local function dirBtn(txt, col, rowIdx, key)
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(110, 32)
        b.Position = UDim2.fromOffset(col * 114, rowIdx * 36)
        b.BackgroundColor3 = Color3.fromRGB(34, 40, 48)
        b.Text = txt
        b.TextColor3 = Color3.fromRGB(230, 255, 240)
        b.Font = Enum.Font.GothamBold
        b.TextSize = 13
        b.BorderSizePixel = 0
        b.Parent = ctrl

        local c3 = Instance.new("UICorner")
        c3.CornerRadius = UDim.new(0, 7)
        c3.Parent = b

        b.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
                held[key] = true
                b.BackgroundColor3 = Color3.fromRGB(0, 130, 85)
            end
        end)

        local function release()
            held[key] = false
            b.BackgroundColor3 = Color3.fromRGB(34, 40, 48)
        end

        b.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
                release()
            end
        end)

        b.MouseLeave:Connect(release)
        return b
    end

    dirBtn("▲ 前进", 0, 0, "fwd+")
    dirBtn("⬆ 上升", 1, 0, "vert+")
    dirBtn("◀ 左移", 0, 1, "side-")
    dirBtn("▶ 右移", 1, 1, "side+")
    dirBtn("▼ 后退", 0, 2, "fwd-")
    dirBtn("⬇ 下降", 1, 2, "vert-")

    ui.gui = gui
    ui.dot = dot
    ui.panel = panel
    ui.ctrl = ctrl
end

pcall(buildUI)


local espAccum = 0

addConn(RunService.RenderStepped:Connect(function(dt)
    espAccum = espAccum + dt
    if espAccum >= 1 / 30 then
        espAccum = 0
        pcall(renderESP)
    end
end))

addConn(RunService.RenderStepped:Connect(function()
    pcall(renderTrack)
    pcall(manageFly)
end))

-- 加速守护（服务器会顶回来，这里持续写回）
task.spawn(function()
    while _G.ZakaHubLoaded do
        task.wait(0.12)
        pcall(applySpeed)
    end
end)


addConn(LP.CharacterAdded:Connect(function()
    speedBackup = nil
    cleanupVehicle()
    for k in pairs(held) do held[k] = nil end
    task.delay(1, function()
        pcall(applySpeed)
    end)
end))

addConn(Players.PlayerRemoving:Connect(function(plr)
    local s = esp[plr]
    if s then
        destroySet(s)
        esp[plr] = nil
    end
    local d = espFallback[plr]
    if d then
        if d.hl then pcall(function() d.hl:Destroy() end) end
        if d.bb then pcall(function() d.bb:Destroy() end) end
        espFallback[plr] = nil
    end
end))


_G.ZakaHubCleanup = function()
    _G.ZakaHubLoaded = false

    for i = #cons, 1, -1 do
        local c = cons[i]
        pcall(function() c:Disconnect() end)
        cons[i] = nil
    end

    for plr, s in pairs(esp) do
        destroySet(s)
        esp[plr] = nil
    end

    for plr, d in pairs(espFallback) do
        if d.hl then pcall(function() d.hl:Destroy() end) end
        if d.bb then pcall(function() d.bb:Destroy() end) end
        espFallback[plr] = nil
    end

    cleanupVehicle()

    pcall(function()
        local char = LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and speedBackup then hum.WalkSpeed = speedBackup end
    end)

    if ui.gui then pcall(function() ui.gui:Destroy() end) end
end

print("[Zaka] 加载完成：透视 / 追踪 / 加速90 / 飞车")
