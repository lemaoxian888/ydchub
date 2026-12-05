if not getgenv().shared then
    getgenv().shared = {}
end

if not getgenv().RTaOHUB_loaded then
    getgenv().RTaOHUB_loaded = true
else
    local suc = pcall(function()
        shared.RTaOHUB_InkGame_Library:Unload()
    end)
    if not suc then
        return 
    end
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local function applyEffects(character)
	local torso = character:WaitForChild("Torso", 5)
	if not torso then return end

	local nametag = torso:WaitForChild("Player_Nametag", 5)
	if not nametag then return end

	local levelText = nametag:WaitForChild("LevelText", 5)
	local displayName = nametag:WaitForChild("DisplayName", 5)
	if not levelText or not displayName then return end

	local player = Players.LocalPlayer
	local isOwner = (player.Name == "Yolmar_43")

	levelText.Text = isOwner and "[ YDC HUB - OWNER ]" or "[ YDC HUB - MEMBER ]"

	local wave = 0
	local rainbowHue = 0

	local messages = {
		"YDC HUB · INK GAME",
		"@" .. player.Name .. " · YDC HUB"
	}
	local msgIndex = 1
	displayName.Text = messages[msgIndex]

	task.spawn(function()
		while character.Parent do
			msgIndex = (msgIndex % #messages) + 1
			displayName.Text = messages[msgIndex]
			task.wait(2)
		end
	end)

	RunService.RenderStepped:Connect(function(deltaTime)
		wave = (wave + deltaTime * 2) % (2 * math.pi)
		rainbowHue = (rainbowHue + deltaTime * 0.2) % 1

		if isOwner then
			local brightness = (math.sin(wave) + 1) / 2
			levelText.TextColor3 = Color3.new(1, brightness, brightness)
		else
			local brightness = (math.sin(wave) + 1) / 2
			levelText.TextColor3 = Color3.new(brightness, 1, brightness)
		end

		displayName.TextColor3 = Color3.fromHSV(rainbowHue, 1, 1)
	end)

	levelText:GetPropertyChangedSignal("Text"):Connect(function()
		local correctText = isOwner and "[ RTaO - OWNER ]" or "[ RTaO - MEMBER ]"
		if levelText.Text ~= correctText then
			levelText.Text = correctText
		end
	end)
end

local player = Players.LocalPlayer
if player.Character then
	applyEffects(player.Character)
end
player.CharacterAdded:Connect(applyEffects)

local windSource = game:HttpGet("https://raw.githubusercontent.com/LumiereSeren/UI/refs/heads/main/cyyWind.lua")
local WindUI = loadstring(windSource)()
if not WindUI then
    return
end
local mainWindow
local isWindowOpen = false
local uiSignals = {}
local unloadCallbacks = {}
local uiTabs = {}
local Options = {}
local Toggles = {}
local shortcutGui
local Library = {
    Unloaded = false,
    ShowCustomCursor = false,
    KeybindFrame = Instance.new("Frame"),
}
Library.KeybindFrame.Visible = false
shared.YDC_InkGame_Library = Library
local function addSignal(signal)
    if signal then
        table.insert(uiSignals, signal)
    end
    return signal
end
local function safeCall(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, err = pcall(fn, ...)
    if not ok then warn("[YDC HUB] " .. tostring(err)) end
end
local function makeOption(key, default, widget)
    local option = {
        Value = default,
        Widget = widget,
        Listeners = {},
        Values = nil,
    }
    function option:OnChanged(callback)
        if type(callback) == "function" then
            table.insert(self.Listeners, callback)
        end
        return self
    end
    function option:SetValue(value)
        self.Value = value
        for _, callback in ipairs(self.Listeners) do
            safeCall(callback, value)
        end
    end
    function option:SetVisible(value)
        local object = self.Widget
        pcall(function()
            if object and object.SetVisible then object:SetVisible(value)
            elseif object and object.Visible ~= nil then object.Visible = value end
        end)
    end
    function option:SetValues(values)
        self.Values = values
        local object = self.Widget
        pcall(function()
            if object and object.Refresh then object:Refresh(values)
            elseif object and object.SetValues then object:SetValues(values) end
        end)
    end
    Options[key] = option
    return option
end
local function makeToggle(key, config, widget)
    local toggle = {
        Value = config.Default == true,
        Widget = widget,
        Listeners = {},
        ConfigCallback = config.Callback,
    }
    function toggle:OnChanged(callback)
        if type(callback) == "function" then
            table.insert(self.Listeners, callback)
        end
        return self
    end
    function toggle:SetValue(value)
        value = value == true
        if self.Value == value then return end
        self.Value = value
        safeCall(self.ConfigCallback, value)
        for _, callback in ipairs(self.Listeners) do
            safeCall(callback, value)
        end
    end
    function toggle:SetVisible(value)
        local object = self.Widget
        pcall(function()
            if object and object.SetVisible then object:SetVisible(value)
            elseif object and object.Visible ~= nil then object.Visible = value end
        end)
    end
    Toggles[key] = toggle
    return toggle
end
local function getCategoryTab(category, groupName)
    local map = {
        ["Main ESP"] = "透视",
        ["Hide and Seek ESP"] = "透视",
        ["ESP Settings"] = "透视设置",
        ["Self"] = "透视设置",
        ["DYHUB / Feature"] = "核心功能",
        ["Red Light / Green Light"] = "红绿灯",
        ["Dalgona Game"] = "木糖饼",
        ["Tug Of War"] = "拔河",
        ["Mingle"] = "Mingle",
        ["Glass Bridge"] = "玻璃桥",
        ["Hide And Seek"] = "躲猫猫",
        ["Rebel"] = "叛乱",
        ["Information"] = "信息",
        ["Misc"] = "其他",
        ["Player"] = "角色",
        ["Security"] = "安全",
        ["Performance"] = "性能",
        ["Menu"] = "界面设置",
        ["Credits"] = "关于",
    }
    local title = map[groupName] or groupName
    local key = category .. "::" .. title
    if uiTabs[key] then return uiTabs[key] end
    local tab
    if category == "UI Settings" then
        if not uiTabs.__settingsSection then
            uiTabs.__settingsSection = mainWindow:Section({Title = "设置", Opened = true})
        end
        tab = uiTabs.__settingsSection:Tab({Title = title})
    else
        if not uiTabs.__mainSection then
            uiTabs.__mainSection = mainWindow:Section({Title = "墨水游戏", Opened = true})
        end
        tab = uiTabs.__mainSection:Tab({Title = title})
    end
    uiTabs[key] = tab
    return tab
end
local makeGroupbox
function Library:CreateWindow(config)
    mainWindow = WindUI:CreateWindow({
        Title = "YDC HUB/墨水游戏",
        Author = "YDC HUB",
        Folder = "YDC_HUB_InkGame",
        Size = UDim2.fromOffset(520, 390),
        Transparent = true,
        Theme = "Dark",
        User = {Enabled = false, Callback = function() end, Anonymous = false},
        SideBarWidth = 132,
        ScrollBarEnabled = true,
        Background = nil,
        BackgroundImageTransparency = 0.25,
        Radius = 0,
    })
    if not mainWindow then return nil end
    isWindowOpen = true
    pcall(function()
        mainWindow:EditOpenButton({
            Title = "YDC HUB · y1.0",
            Enabled = true,
            CornerRadius = UDim.new(0, 0),
            StrokeThickness = 1,
            Color = ColorSequence.new(Color3.fromRGB(125, 135, 145)),
            Draggable = false,
        })
    end)
    local gui = mainWindow.Parent
    if gui then
        local function squareCorners(object)
            if object:IsA("UICorner") then object.CornerRadius = UDim.new(0, 0) end
            if object:IsA("TextLabel") or object:IsA("TextButton") then
                if object.Font ~= Enum.Font.Code then object.Font = Enum.Font.GothamMedium end
            end
        end
        for _, object in ipairs(gui:GetDescendants()) do squareCorners(object) end
        addSignal(gui.DescendantAdded:Connect(squareCorners))
    end
    local mainFrame = mainWindow.UIElements and mainWindow.UIElements.Main
    if mainFrame then
        pcall(function()
            local imageUrl = "https://cdn.html2.link/images/cLNzXwwC5UiqOo7NtsFpG/f-W-Df324fVF44b5HsCQk.png"
            assert(type(writefile) == "function", "文件写入不可用")
            local data = game:HttpGet(imageUrl)
            assert(type(data) == "string" and #data > 0, "背景下载失败")
            writefile("YDC_HUB_bg.jpg", data)
            local assetLoader = getcustomasset or getsynasset
            assert(type(assetLoader) == "function", "本地图片加载不可用")
            local bg = Instance.new("ImageLabel")
            bg.Name = "YDC_CustomBackground"
            bg.Size = UDim2.fromScale(1, 1)
            bg.BackgroundTransparency = 1
            bg.Image = assetLoader("YDC_HUB_bg.jpg")
            bg.ScaleType = Enum.ScaleType.Crop
            bg.ZIndex = 0
            bg.Parent = mainFrame
        end)
        mainFrame.BackgroundTransparency = 1
        for _, object in ipairs(gui:GetDescendants()) do
            if object:IsA("UICorner") then object.CornerRadius = UDim.new(0, 0) end
        end
    end
    return {
        AddTab = function(_, title)
            local proxy = {_category = title}
            function proxy:AddLeftGroupbox(name)
                return makeGroupbox(self._category, name)
            end
            function proxy:AddRightGroupbox(name)
                return makeGroupbox(self._category, name)
            end
            return proxy
        end
    }
end
function Library:GiveSignal(signal)
    return addSignal(signal)
end
function Library:OnUnload(callback)
    if type(callback) == "function" then table.insert(unloadCallbacks, callback) end
end
function Library:Unload()
    if self.Unloaded then return end
    self.Unloaded = true
    for _, callback in ipairs(unloadCallbacks) do safeCall(callback) end
    for _, signal in ipairs(uiSignals) do
        pcall(function() signal:Disconnect() end)
    end
    uiSignals = {}
    if shortcutGui then pcall(function() shortcutGui:Destroy() end) shortcutGui = nil end
    if mainWindow then
        pcall(function() mainWindow:Destroy() end)
        mainWindow = nil
    end
    shared.YDC_InkGame_Library = nil
    getgenv().YDC_InkGame_loaded = false
end
makeGroupbox = function(category, groupName)
    local tab = getCategoryTab(category, groupName)
    local group = {}
    function group:AddToggle(key, config)
        config = config or {}
        local widget
        widget = tab:Toggle({
            Title = config.Text or key,
            Default = config.Default == true,
            Callback = function(value)
                if Toggles[key] then Toggles[key]:SetValue(value) end
            end,
        })
        return makeToggle(key, config, widget)
    end
    function group:AddSlider(key, config)
        config = config or {}
        local value = config.Default or (config.Min or 0)
        local option
        local widget = tab:Slider({
            Title = config.Text or key,
            Value = {Min = config.Min or 0, Max = config.Max or 100, Default = value},
            Step = config.Rounding == 0 and 1 or nil,
            Callback = function(nextValue)
                if Options[key] then Options[key]:SetValue(nextValue) end
            end,
        })
        option = makeOption(key, value, widget)
        return option
    end
    function group:AddDropdown(key, config)
        config = config or {}
        local value = config.Value
        local widget = tab:Dropdown({
            Title = config.Text or key,
            Values = config.Values or {},
            Value = value,
            Multi = config.Multi == true,
            AllowNone = config.AllowNone == true,
            Callback = function(nextValue)
                if Options[key] then Options[key]:SetValue(nextValue) end
            end,
        })
        return makeOption(key, value, widget)
    end
    function group:AddButton(title, callback)
        return tab:Button({Title = title, Callback = function() safeCall(callback) end})
    end
    function group:AddLabel(title)
        pcall(function() tab:Paragraph({Title = tostring(title), Desc = ""}) end)
        return {
            AddKeyPicker = function(_, key, config)
                return makeKeyPicker(tab, key, config, nil)
            end
        }
    end
    function group:AddDivider()
        pcall(function() tab:Divider() end)
    end
    return group
end
function makeKeyPicker(tab, key, config, linkedToggle)
    config = config or {}
    local default = config.Default or "RightShift"
    local option = makeOption(key, default, nil)
    local keyCode = Enum.KeyCode[default]
    if keyCode then
        local connection = game:GetService("UserInputService").InputBegan:Connect(function(input, processed)
            if processed or input.KeyCode ~= keyCode then return end
            if linkedToggle and config.SyncToggleState then
                linkedToggle:SetValue(not linkedToggle.Value)
            elseif key == "MenuKeybind" and mainWindow then
                pcall(function()
                    if mainWindow.Toggle then mainWindow:Toggle() end
                end)
            end
        end)
        addSignal(connection)
    end
    pcall(function() tab:Paragraph({Title = (config.Text or key) .. "  [" .. tostring(default) .. "]", Desc = ""}) end)
    return option
end
local oldMakeToggle = makeToggle
makeToggle = function(key, config, widget)
    local toggle = oldMakeToggle(key, config, widget)
    function toggle:AddKeyPicker(name, keyConfig)
        return makeKeyPicker(getCategoryTab("Main", "Player"), name, keyConfig, self)
    end
    function toggle:AddColorPicker(name, colorConfig)
        colorConfig = colorConfig or {}
        local value = colorConfig.Default or Color3.new(1, 1, 1)
        local colorWidget
        pcall(function()
            colorWidget = getCategoryTab("Visuals", "透视设置"):Colorpicker({
                Title = name,
                Default = value,
                Callback = function(nextValue)
                    if Options[name] then Options[name]:SetValue(nextValue) end
                end,
            })
        end)
        makeOption(name, value, colorWidget)
        return self
    end
    return toggle
end
local function createShortcuts()
    local parent
    pcall(function() if type(gethui) == "function" then parent = gethui() end end)
    if not parent then
        pcall(function() parent = game:GetService("CoreGui") end)
    end
    if not parent then parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui") end
    shortcutGui = Instance.new("ScreenGui")
    shortcutGui.Name = "YDC_InkGame_Shortcuts"
    shortcutGui.ResetOnSpawn = false
    shortcutGui.DisplayOrder = 1001
    shortcutGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    shortcutGui.Parent = parent
    local panel = Instance.new("Frame")
    panel.Name = "RightShortcuts"
    panel.Size = UDim2.fromOffset(126, 0)
    panel.AutomaticSize = Enum.AutomaticSize.Y
    panel.Position = UDim2.new(1, -14, 0, 115)
    panel.AnchorPoint = Vector2.new(1, 0)
    panel.BackgroundColor3 = Color3.fromRGB(12, 14, 17)
    panel.BackgroundTransparency = 0.34
    panel.BorderSizePixel = 0
    panel.Active = true
    panel.Parent = shortcutGui
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(145, 153, 163)
    stroke.Transparency = 0.38
    stroke.Parent = panel
    local padding = Instance.new("UIPadding")
    padding.PaddingTop = UDim.new(0, 6)
    padding.PaddingBottom = UDim.new(0, 7)
    padding.PaddingLeft = UDim.new(0, 6)
    padding.PaddingRight = UDim.new(0, 6)
    padding.Parent = panel
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 5)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = panel
    local header = Instance.new("Frame")
    header.Name = "DragHeader"
    header.Size = UDim2.new(1, 0, 0, 28)
    header.BackgroundTransparency = 1
    header.LayoutOrder = 0
    header.Parent = panel
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -88, 1, 0)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamSemibold
    title.Text = "快捷方式"
    title.TextColor3 = Color3.fromRGB(238, 241, 245)
    title.TextSize = 11
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Active = true
    title.Parent = header
    local function headerButton(name, text, x, width)
        local button = Instance.new("TextButton")
        button.Name = name
        button.Size = UDim2.fromOffset(width, 23)
        button.Position = UDim2.new(1, x, 0, 2)
        button.BackgroundColor3 = Color3.fromRGB(50, 56, 64)
        button.BackgroundTransparency = 0.28
        button.BorderSizePixel = 0
        button.Font = Enum.Font.GothamMedium
        button.Text = text
        button.TextColor3 = Color3.fromRGB(235, 238, 242)
        button.TextSize = 10
        button.Parent = header
        return button
    end
    local edit = headerButton("EditShortcuts", "编辑", -82, 38)
    local lock = headerButton("LockShortcuts", "锁定", -40, 38)
    local popup = Instance.new("Frame")
    popup.Name = "ShortcutPicker"
    popup.Size = UDim2.fromOffset(148, 0)
    popup.AutomaticSize = Enum.AutomaticSize.Y
    popup.BackgroundColor3 = Color3.fromRGB(12, 14, 17)
    popup.BackgroundTransparency = 0.2
    popup.BorderSizePixel = 0
    popup.Visible = false
    popup.ZIndex = 20
    popup.Parent = shortcutGui
    local popupStroke = Instance.new("UIStroke")
    popupStroke.Color = Color3.fromRGB(145, 153, 163)
    popupStroke.Transparency = 0.35
    popupStroke.Parent = popup
    local popupPadding = Instance.new("UIPadding")
    popupPadding.PaddingTop = UDim.new(0, 5)
    popupPadding.PaddingBottom = UDim.new(0, 5)
    popupPadding.PaddingLeft = UDim.new(0, 5)
    popupPadding.PaddingRight = UDim.new(0, 5)
    popupPadding.Parent = popup
    local popupLayout = Instance.new("UIListLayout")
    popupLayout.Padding = UDim.new(0, 3)
    popupLayout.Parent = popup
    local actions = {
        {name = "自动通关", key = "InkGameAutowin"},
        {name = "反甩飞", key = "AntiFlingToggle"},
        {name = "杀戮光环", key = "KillauraInkGame"},
        {name = "红绿灯无敌", key = "RedLightGodmode"},
        {name = "糖饼免疫", key = "ImmuneDalgonaGame"},
        {name = "自动拔河", key = "AutoPull"},
        {name = "完美拔河", key = "PerfectPull"},
        {name = "自动QTE", key = "AutoMingleQTE"},
        {name = "无限跳跃", key = "InfiniteJump"},
        {name = "飞行", key = "Fly"},
        {name = "穿墙", key = "Noclip"},
        {name = "低画质", key = "LowGFX"},
        {name = "员工检测", key = "StaffDetector"},
        {name = "玩家透视", key = "HiderESP"},
    }
    local slots = {1, 2, 3, 9}
    local buttons = {}
    local editing = false
    local locked = false
    local editingIndex
    local function refresh()
        for i, button in ipairs(buttons) do
            local action = actions[slots[i]]
            local toggle = action and Toggles[action.key]
            local enabled = toggle and toggle.Value == true
            button.Text = (action and action.name or "未设置") .. (enabled and "  ·  开" or "  ·  关")
            button.BackgroundColor3 = enabled and Color3.fromRGB(66, 77, 88) or Color3.fromRGB(38, 43, 50)
        end
    end
    local function showPicker(index)
        editingIndex = index
        local pos = panel.AbsolutePosition
        local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(800, 600)
        popup.Position = UDim2.fromOffset(math.max(8, math.min(pos.X - 154, viewport.X - 156)), math.max(8, math.min(pos.Y + 30, viewport.Y - 300)))
        popup.Visible = true
    end
    for i, action in ipairs(actions) do
        local option = Instance.new("TextButton")
        option.Name = "Action_" .. tostring(i)
        option.Size = UDim2.new(1, 0, 0, 27)
        option.BackgroundColor3 = Color3.fromRGB(37, 42, 49)
        option.BackgroundTransparency = 0.16
        option.BorderSizePixel = 0
        option.Font = Enum.Font.GothamMedium
        option.Text = action.name
        option.TextColor3 = Color3.fromRGB(230, 234, 239)
        option.TextSize = 11
        option.LayoutOrder = i
        option.ZIndex = 21
        option.Parent = popup
        option.MouseButton1Click:Connect(function()
            if editingIndex then
                slots[editingIndex] = i
                editingIndex = nil
                popup.Visible = false
                refresh()
            end
        end)
    end
    for i = 1, 4 do
        local button = Instance.new("TextButton")
        button.Name = "ShortcutSlot_" .. tostring(i)
        button.Size = UDim2.new(1, 0, 0, 31)
        button.BackgroundColor3 = Color3.fromRGB(38, 43, 50)
        button.BackgroundTransparency = 0.22
        button.BorderSizePixel = 0
        button.Font = Enum.Font.GothamMedium
        button.TextColor3 = Color3.fromRGB(230, 234, 239)
        button.TextSize = 10
        button.LayoutOrder = i
        button.Parent = panel
        local line = Instance.new("UIStroke")
        line.Color = Color3.fromRGB(130, 139, 149)
        line.Transparency = 0.62
        line.Thickness = 0.7
        line.Parent = button
        buttons[i] = button
        button.MouseButton1Click:Connect(function()
            if editing then
                showPicker(i)
            else
                local action = actions[slots[i]]
                local toggle = action and Toggles[action.key]
                if toggle then toggle:SetValue(not toggle.Value) end
                refresh()
            end
        end)
    end
    edit.MouseButton1Click:Connect(function()
        editing = not editing
        edit.Text = editing and "完成" or "编辑"
        if not editing then popup.Visible = false editingIndex = nil end
    end)
    lock.MouseButton1Click:Connect(function()
        locked = not locked
        lock.Text = locked and "已锁" or "锁定"
    end)
    local UIS = game:GetService("UserInputService")
    local dragging = false
    local dragInput
    local dragStart
    local panelStart
    title.InputBegan:Connect(function(input)
        if locked then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragInput = input
            dragStart = input.Position
            panelStart = panel.Position
        end
    end)
    addSignal(UIS.InputChanged:Connect(function(input)
        if not dragging or locked then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            local delta = input.Position - dragStart
            panel.Position = UDim2.new(panelStart.X.Scale, panelStart.X.Offset + delta.X, panelStart.Y.Scale, panelStart.Y.Offset + delta.Y)
        end
    end))
    addSignal(UIS.InputEnded:Connect(function(input)
        if input == dragInput then dragging = false dragInput = nil end
    end))
    task.spawn(function()
        while shortcutGui and shortcutGui.Parent do
            refresh()
            task.wait(0.25)
        end
    end)
end
local ThemeManager = setmetatable({}, {__index = function() return function() end end})
local SaveManager = setmetatable({}, {__index = function() return function() end end})
local Window = Library:CreateWindow({
    Title = "YDC HUB/墨水游戏",
    Center = true,
    AutoShow = true,
    Resizable = true,
    ShowCustomCursor = false,
    TabPadding = 2,
    MenuFadeTime = 0,
})
local Tabs = {
    Main = Window:AddTab("Main"),
    Visuals = Window:AddTab("Visuals"),
    ["UI Settings"] = Window:AddTab("UI Settings"),
}
getgenv().Linoria = {Options = Options, Toggles = Toggles}

local Maid = {}
Maid.__index = Maid

function Maid.new()
    return setmetatable({Tasks = {}}, Maid)
end

function Maid:Add(task)
    if typeof(task) == "RBXScriptConnection" or (typeof(task) == "Instance" and task.Destroy) or typeof(task) == "function" then
        table.insert(self.Tasks, task)
    end
    return task
end

function Maid:Clean()
    for _, task in ipairs(self.Tasks) do
		pcall(function()
			if typeof(task) == "RBXScriptConnection" then
				task:Disconnect()
			elseif typeof(task) == "Instance" then
				task:Destroy()
			elseif typeof(task) == "function" then
				task()
			end
		end)
    end
	table.clear(self.Tasks)
    self.Tasks = {}
end

local Services = setmetatable({}, {
	__index = function(self, key)
		local suc, service = pcall(game.GetService, game, key)
		if suc and service then
			self[key] = service
			return service
		else
			warn(`[Services] Warning: "{key}" is not a valid Roblox service.`)
			return nil
		end
	end
})

local Players = Services.Players
local RunService = Services.RunService
local HttpService = Services.HttpService
local TweenService = Services.TweenService
local UserInputService = Services.UserInputService
local ReplicatedStorage = Services.ReplicatedStorage

local lplr = Players.LocalPlayer
local localPlayer = lplr

local camera = workspace.CurrentCamera

type ESP = {
    Color: Color3,
    IsEntity: boolean,
    Object: Instance,
    Offset: Vector3,
    Text: string,
    TextParent: Instance,
    Type: string,
}

local Script = {
    GameStateChanged = Instance.new("BindableEvent"),
    GameState = "unknown",
    Services = Services,
    Maid = Maid.new(),
    Connections = {},
    Functions = {},
    ESPTable = {
        Player = {},
        Seeker = {},
        Hider = {},
        Guard = {},
        Door = {},
        None = {},
        Key = {},
    },
    Temp = {}
}

local States = {}

function Script.Functions.Alert(message: string, time_obj: number)
    Library:Notify(message, time_obj or 5)

    --if TogglesNotifySound..Value then
        local sound = Instance.new("Sound", workspace) do
            sound.SoundId = "rbxassetid://4590662766"
            sound.Volume = 2
            sound.PlayOnRemove = true
            sound:Destroy()
        end
    --end
end

function Script.Functions.Warn(message: string)
    warn("WARN - RTaOHUB:", message)
end

function Script.Functions.ESP(args: ESP)
    if not args.Object then return Script.Functions.Warn("ESP Object is nil") end

    local ESPManager = {
        Object = args.Object,
        Text = args.Text or "No Text",
        TextParent = args.TextParent,
        Color = args.Color or Color3.new(),
        Offset = args.Offset or Vector3.zero,
        IsEntity = args.IsEntity or false,
        Type = args.Type or "None",

        Highlights = {},
        Humanoid = nil,
        RSConnection = nil,

        Connections = {}
    }

    local tableIndex = #Script.ESPTable[ESPManager.Type] + 1

    if ESPManager.IsEntity and ESPManager.Object.PrimaryPart.Transparency == 1 then
        ESPManager.Object:SetAttribute("Transparency", ESPManager.Object.PrimaryPart.Transparency)
        ESPManager.Humanoid = Instance.new("Humanoid", ESPManager.Object)
        ESPManager.Object.PrimaryPart.Transparency = 0.99
    end

    local highlight = Instance.new("Highlight") do
        highlight.Adornee = ESPManager.Object
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.FillColor = ESPManager.Color
        highlight.FillTransparency = Options.ESPFillTransparency.Value
        highlight.OutlineColor = ESPManager.Color
        highlight.OutlineTransparency = Options.ESPOutlineTransparency.Value
        highlight.Enabled = Toggles.ESPHighlight.Value
        highlight.Parent = ESPManager.Object
    end

    table.insert(ESPManager.Highlights, highlight)
    

    local billboardGui = Instance.new("BillboardGui") do
        billboardGui.Adornee = ESPManager.TextParent or ESPManager.Object
		billboardGui.AlwaysOnTop = true
		billboardGui.ClipsDescendants = false
		billboardGui.Size = UDim2.new(0, 1, 0, 1)
		billboardGui.StudsOffset = ESPManager.Offset
        billboardGui.Parent = ESPManager.TextParent or ESPManager.Object
	end

    local textLabel = Instance.new("TextLabel") do
		textLabel.BackgroundTransparency = 1
		textLabel.Font = Enum.Font.Oswald
		textLabel.Size = UDim2.new(1, 0, 1, 0)
		textLabel.Text = ESPManager.Text
		textLabel.TextColor3 = ESPManager.Color
		textLabel.TextSize = Options.ESPTextSize.Value
        textLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
        textLabel.TextStrokeTransparency = 0.75
        textLabel.Parent = billboardGui
	end

    function ESPManager.SetColor(newColor: Color3)
        ESPManager.Color = newColor

        for _, highlight in pairs(ESPManager.Highlights) do
            highlight.FillColor = newColor
            highlight.OutlineColor = newColor
        end

        textLabel.TextColor3 = newColor
    end

    function ESPManager.Destroy()
        if ESPManager.RSConnection then
            ESPManager.RSConnection:Disconnect()
        end

        if ESPManager.IsEntity and ESPManager.Object then
            if ESPManager.Object.PrimaryPart then
                ESPManager.Object.PrimaryPart.Transparency = ESPManager.Object.PrimaryPart:GetAttribute("Transparency")
            end
            if ESPManager.Humanoid then
                ESPManager.Humanoid:Destroy()
            end
        end

        for _, highlight in pairs(ESPManager.Highlights) do
            highlight:Destroy()
        end
        if billboardGui then billboardGui:Destroy() end

        if Script.ESPTable[ESPManager.Type][tableIndex] then
            Script.ESPTable[ESPManager.Type][tableIndex] = nil
        end

        for _, conn in pairs(ESPManager.Connections) do
            pcall(function()
                conn:Disconnect()
            end)
        end
        ESPManager.Connections = {}
    end

    ESPManager.RSConnection = RunService.RenderStepped:Connect(function()
        if not ESPManager.Object or not ESPManager.Object:IsDescendantOf(workspace) then
            ESPManager.Destroy()
            return
        end

        for _, highlight in pairs(ESPManager.Highlights) do
            highlight.Enabled = Toggles.ESPHighlight.Value
            highlight.FillTransparency = Options.ESPFillTransparency.Value
            highlight.OutlineTransparency = Options.ESPOutlineTransparency.Value
        end
        textLabel.TextSize = Options.ESPTextSize.Value

        if Toggles.ESPDistance.Value then
            textLabel.Text = string.format("%s\n[%s]", ESPManager.Text, math.floor(Script.Functions.DistanceFromCharacter(ESPManager.Object)))
        else
            textLabel.Text = ESPManager.Text
        end
    end)

    function ESPManager.GiveSignal(signal)
        table.insert(ESPManager.Connections, signal)
    end

    Script.ESPTable[ESPManager.Type][tableIndex] = ESPManager
    return ESPManager
end

function Script.Functions.SeekerESP(player : Player)
    if player:GetAttribute("IsHunter") and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
        local esp = Script.Functions.ESP({
            Object = player.Character,
            Text = player.Name .. " (Seeker)",
            Color = Options.SeekerEspColor.Value,
            Offset = Vector3.new(0, 3, 0),
            Type = "Seeker"
        })
    end
end

function Script.Functions.HiderESP(player : Player)
    if player:GetAttribute("IsHider") and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
        local esp = Script.Functions.ESP({
            Object = player.Character,
            Text = player.Name .. " (Hider)",
            Color = Options.HiderEspColor.Value,
            Offset = Vector3.new(0, 3, 0),
            Type = "Hider"
        })
        player:GetAttributeChangedSignal("IsHider"):Once(function()
            if not player:GetAttribute("IsHider") then
                esp.Destroy()
            end
        end)
    end
end

function Script.Functions.KeyESP(key)
    if key:IsA("Model") and key.PrimaryPart then
        local esp = Script.Functions.ESP({
            Object = key,
            Text = key.Name .. " (Key)",
            Color = Options.KeyEspColor.Value,
            Offset = Vector3.new(0, 1, 0),
            Type = "Key",
            IsEntity = true
        })
    end
end

function Script.Functions.DoorESP(door)
    if door:IsA("Model") and door.Name == "FullDoorAnimated" and door.PrimaryPart then
        local keyNeeded = door:GetAttribute("KeyNeeded") or "None"
        local esp = Script.Functions.ESP({
            Object = door,
            Text = "Door (Key: " .. keyNeeded .. ")",
            Color = Options.DoorEspColor.Value,
            Offset = Vector3.new(0, 2, 0),
            Type = "Door",
            IsEntity = true
        })
    end
end

function Script.Functions.GuardESP(character)
    if character and character:FindFirstChild("HumanoidRootPart") then
        local esp = Script.Functions.ESP({
            Object = character,
            Text = "Guard",
            Color = Options.GuardEspColor.Value,
            Offset = Vector3.new(0, 3, 0),
            Type = "Guard"
        })
    end
end

function Script.Functions.PlayerESP(player: Player)
    if not (player.Character and player.Character.PrimaryPart and player.Character:FindFirstChild("Humanoid") and player.Character.Humanoid.Health > 0) then return end

    local playerEsp = Script.Functions.ESP({
        Type = "Player",
        Object = player.Character,
        Text = string.format("%s [%s]", player.DisplayName, player.Character.Humanoid.Health),
        TextParent = player.Character.PrimaryPart,
        Color = Options.PlayerEspColor.Value
    })

    playerEsp.GiveSignal(player.Character.Humanoid.HealthChanged:Connect(function(newHealth)
        if newHealth > 0 then
            playerEsp.Text = string.format("%s [%s]", player.DisplayName, newHealth)
        else
            playerEsp.Destroy()
        end
    end))
end

Script.Functions.SafeRequire = function(module)
    if Script.Temp[tostring(module)] then return Script.Temp[tostring(module)] end
    local suc, err = pcall(function()
        return require(module)
    end)
    if not suc then
        warn("[SafeRequire]: Failure loading "..tostring(module).." ("..tostring(err)..")")
    else
        Script.Temp[tostring(module)] = err
    end
    return suc and err
end

Script.Functions.ExecuteClick = function()
    local args = {
        "Clicked"
    }
    game:GetService("ReplicatedStorage"):WaitForChild("Replication"):WaitForChild("Event"):FireServer(unpack(args))    
end

Script.Functions.CompleteDalgonaGame = function()
    Script.Functions.ExecuteClick()
    local args = {
        {
            Completed = true
        }
    }
    game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("DALGONATEMPREMPTE"):FireServer(unpack(args))
end

Script.Functions.PullRope = function(perfect)
    local args = {
        {
            PerfectQTE = true
        }
    }
    game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("TemporaryReachedBindable"):FireServer(unpack(args))
end

Script.Functions.RevealGlassBridge = function()
    local Effects = Script.Functions.SafeRequire(ReplicatedStorage.Modules.Effects) or {
        AnnouncementTween = function(args)
            Script.Functions.Alert(args.AnnouncementDisplayText, args.DisplayTime)
        end
    }

    local glassHolder = workspace:FindFirstChild("GlassBridge") and workspace.GlassBridge:FindFirstChild("GlassHolder")
    if not glassHolder then
        warn("GlassHolder not found in workspace.GlassBridge")
        return
    end

    for _, tilePair in pairs(glassHolder:GetChildren()) do
        for _, tileModel in pairs(tilePair:GetChildren()) do
            if tileModel:IsA("Model") and tileModel.PrimaryPart then
                local primaryPart = tileModel.PrimaryPart
                local isBreakable = primaryPart:GetAttribute("exploitingisevil") == true

                local targetColor = isBreakable and Color3.fromRGB(255, 0, 0) or Color3.fromRGB(0, 255, 0)
                local transparency = 0.5

                for _, part in pairs(tileModel:GetDescendants()) do
                    if part:IsA("BasePart") then
                        TweenService:Create(part, TweenInfo.new(0.5, Enum.EasingStyle.Linear), {
                            Transparency = transparency,
                            Color = targetColor
                        }):Play()
                    end
                end

                local highlight = Instance.new("Highlight")
                highlight.FillColor = targetColor
                highlight.FillTransparency = 0.7
                highlight.OutlineTransparency = 0.5
                highlight.Parent = tileModel
            end
        end
    end

    Effects.AnnouncementTween({
        AnnouncementOneLine = true,
        FasterTween = true,
        DisplayTime = 10,
        AnnouncementDisplayText = "[DYHUB]: Safe tiles are green, breakable tiles are red!"
    })
end

local EffectsModule
Script.Functions.OnLoad = function()
    EffectsModule = EffectsModule or Script.Functions.SafeRequire(ReplicatedStorage.Modules.Effects) or {
        AnnouncementTween = function(args)
            Script.Functions.Alert(args.AnnouncementDisplayText, args.DisplayTime)
        end
    }

    Script.Functions.EffectsNotification("DYHUB - Ink Game loaded!", 5)
    Script.Functions.EffectsNotification("DYHUB - Press Fix Camera first!", 5)
    Script.Functions.EffectsNotification("Join our (dsc.gg/dyhub)", 5)
end

function Script.Functions.EffectsNotification(text, dur)
    EffectsModule = EffectsModule or Script.Functions.SafeRequire(ReplicatedStorage.Modules.Effects) or {
        AnnouncementTween = function(args)
            Script.Functions.Alert(args.AnnouncementDisplayText, args.DisplayTime)
        end
    }

    dur = dur or 5
    text = tostring(text)

    EffectsModule.AnnouncementTween({
        AnnouncementOneLine = true,
        FasterTween = true,
        DisplayTime = dur,
        AnnouncementDisplayText = text
    })
end

Script.Functions.BypassRagdoll = function()
    local Players = game:GetService("Players")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local SharedFunctions = Script.Functions.SafeRequire(ReplicatedStorage.Modules.SharedFunctions)

    local LocalPlayer = Players.LocalPlayer
    local Character = LocalPlayer.Character
    if not Character then return end
    local Humanoid = Character:FindFirstChild("Humanoid")
    local HumanoidRootPart = Character:FindFirstChild("HumanoidRootPart")
    local Torso = Character:FindFirstChild("Torso")
    if not (Humanoid and HumanoidRootPart and Torso) then return end

    local function restoreHumanoidStates()
        Humanoid.PlatformStand = false
        Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
        Humanoid:SetStateEnabled(Enum.HumanoidStateType.Freefall, true)
        Humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
        Humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
        for _, state in pairs({
            Enum.HumanoidStateType.FallingDown,
            Enum.HumanoidStateType.Seated,
            Enum.HumanoidStateType.Swimming,
            Enum.HumanoidStateType.Flying,
            Enum.HumanoidStateType.StrafingNoPhysics,
            Enum.HumanoidStateType.Ragdoll
        }) do
            Humanoid:SetStateEnabled(state, false)
        end
    end

    local function cleanupRagdoll()
        for _, obj in pairs(HumanoidRootPart:GetChildren()) do
            if obj:IsA("BallSocketConstraint") or obj.Name:match("^CacheAttachment") then
                obj:Destroy()
            end
        end

        local joints = {"Left Hip", "Left Shoulder", "Neck", "Right Hip", "Right Shoulder"}
        for _, jointName in pairs(joints) do
            local motor = Torso:FindFirstChild(jointName)
            if motor and motor:IsA("Motor6D") and not motor.Part0 then
                motor.Part0 = Torso
            end
        end

        for _, part in pairs(Character:GetChildren()) do
            if part:IsA("BasePart") and part:FindFirstChild("BoneCustom") then
                part.BoneCustom:Destroy()
            end
        end

        for _, folderName in pairs({"Ragdoll", "Stun", "RotateDisabled", "RagdollWakeupImmunity", "InjuredWalking"}) do
            local folder = Character:FindFirstChild(folderName)
            if folder then
                folder:Destroy()
            end
        end

        local LocalRagdolls = workspace.Effects:FindFirstChild("LocalRagdolls")
        if LocalRagdolls then
            local ragdollModel = LocalRagdolls:FindFirstChild(LocalPlayer.Name)
            if ragdollModel then
                ragdollModel:Destroy()
            end
        end
    end

    restoreHumanoidStates()
    cleanupRagdoll()

    --[[local connection
    connection = Character.ChildAdded:Connect(function(child)
        if child.Name == "Ragdoll" or child.Name == "Stun" or child.Name == "RotateDisabled" or child.Name == "Waiting" then
            task.defer(function()
                child:Destroy()
                restoreHumanoidStates()
                cleanupRagdoll()
            end)
        end
    end)

    return function()
        if connection then
            connection:Disconnect()
        end
    end--]]
end

Script.Functions.BypassDalgonaGame = function()
    local SharedFunctions = Script.Functions.SafeRequire(ReplicatedStorage.Modules.SharedFunctions)

    local LocalPlayer = Players.LocalPlayer
    local Character = LocalPlayer.Character
    local HumanoidRootPart = Character and Character:FindFirstChild("HumanoidRootPart")
    local Humanoid = Character and Character:FindFirstChild("Humanoid")
    local PlayerGui = LocalPlayer.PlayerGui
    local DebrisBD = LocalPlayer:WaitForChild("DebrisBD")
    local CurrentCamera = workspace.CurrentCamera
    local EffectsFolder = workspace:FindFirstChild("Effects")
    local ImpactFrames = PlayerGui:FindFirstChild("ImpactFrames")

    local shapeModel, outlineModel, pickModel, redDotModel
    if EffectsFolder then
        for _, obj in pairs(EffectsFolder:GetChildren()) do
            if obj:IsA("Model") and obj.Name:match("Outline$") then
                outlineModel = obj
            elseif obj:IsA("Model") and not obj.Name:match("Outline$") and obj.Name ~= "Pick" and obj.Name ~= "RedDot" then
                shapeModel = obj
            elseif obj.Name == "Pick" then
                pickModel = obj
            elseif obj.Name == "RedDot" then
                redDotModel = obj
            end
        end
    end

    local progressBar = ImpactFrames and ImpactFrames:FindFirstChild("ProgressBar")

    local pickViewportModel
    if ImpactFrames then
        for _, obj in pairs(ImpactFrames:GetChildren()) do
            if obj:IsA("ViewportFrame") and obj:FindFirstChild("PickModel") then
                pickViewportModel = obj.PickModel
                break
            end
        end
    end

    local Remotes = ReplicatedStorage:WaitForChild("Remotes")
    local DalgonaRemote = Remotes:WaitForChild("DALGONATEMPREMPTE")
    
    task.spawn(function()
        SharedFunctions.CreateFolder(LocalPlayer, "RecentGameStartedMessage", 0.01)

        if shapeModel and shapeModel:FindFirstChild("shape") then
            TweenService:Create(shapeModel.shape, TweenInfo.new(2, Enum.EasingStyle.Quad), {
                Position = shapeModel.shape.Position + Vector3.new(0, 0.5, 0)
            }):Play()
        end

        if shapeModel then
            for _, part in pairs(shapeModel:GetChildren()) do
                if part.Name == "DalgonaClickPart" and part:IsA("BasePart") then
                    TweenService:Create(part, TweenInfo.new(2, Enum.EasingStyle.Quad), {
                        Transparency = 1
                    }):Play()
                end
            end
        end

        if pickModel and pickModel.Parent then
            TweenService:Create(pickModel, TweenInfo.new(2, Enum.EasingStyle.Quad), {
                Transparency = 1
            }):Play()
        end
        if redDotModel and redDotModel.Parent then
            TweenService:Create(redDotModel, TweenInfo.new(2, Enum.EasingStyle.Quad), {
                Transparency = 1
            }):Play()
        end

        if pickViewportModel then
            for _, part in pairs(pickViewportModel:GetDescendants()) do
                if part:IsA("BasePart") then
                    TweenService:Create(part, TweenInfo.new(2, Enum.EasingStyle.Quad), {
                        Transparency = 1
                    }):Play()
                end
            end
        end

        if HumanoidRootPart then
            TweenService:Create(CurrentCamera, TweenInfo.new(2, Enum.EasingStyle.Quad), {
                CFrame = HumanoidRootPart.CFrame * CFrame.new(0.0841674805, 8.45438766, 6.69675446, 0.999918401, -0.00898250192, 0.00907994807, 3.31699681e-08, 0.710912943, 0.703280032, -0.0127722733, -0.703222632, 0.710854948)
            }):Play()
        end

        SharedFunctions.Invisible(Character, 0, true)

        DalgonaRemote:FireServer({
            Success = true
        })

        task.wait(2)
        for _, obj in pairs({shapeModel, outlineModel, pickModel, redDotModel, progressBar}) do
            if obj and obj.Parent then
                obj:Destroy()
            end
        end

        UserInputService.MouseIconEnabled = true
        if PlayerGui:FindFirstChild("Hotbar") and PlayerGui.Hotbar:FindFirstChild("Backpack") then
            TweenService:Create(PlayerGui.Hotbar.Backpack, TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut), {
                Position = UDim2.new(0, 0, 0, 0)
            }):Play()
        end
        if progressBar then
            DebrisBD:Fire(progressBar, 2)
            TweenService:Create(progressBar, TweenInfo.new(1.5, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut), {
                Position = UDim2.new(progressBar.Position.X.Scale, 0, progressBar.Position.Y.Scale + 1, 0)
            }):Play()
        end

        -- Forcefully reset camera
        CurrentCamera.CameraType = Enum.CameraType.Custom
        if Humanoid then
            CurrentCamera.CameraSubject = Humanoid
        end

        local cameraConnection
        local startTime = tick()
        cameraConnection = RunService.RenderStepped:Connect(function()
            if tick() - startTime >= 5 then
                cameraConnection:Disconnect()
                return
            end
            if CurrentCamera.CameraType ~= Enum.CameraType.Custom or CurrentCamera.CameraSubject ~= Humanoid then
                CurrentCamera.CameraType = Enum.CameraType.Custom
                if Humanoid then
                    CurrentCamera.CameraSubject = Humanoid
                end
            end
        end)
    end)

    return function()
        for _, obj in pairs({shapeModel, outlineModel, pickModel, redDotModel, progressBar}) do
            if obj and obj.Parent then
                obj:Destroy()
            end
        end
        UserInputService.MouseIconEnabled = true
        CurrentCamera.CameraType = Enum.CameraType.Custom
        if Humanoid then
            CurrentCamera.CameraSubject = Humanoid
        end
    end
end

Script.Functions.GetRootPart = function()
    if not lplr.Character then return end
    local rp = lplr.Character:WaitForChild("HumanoidRootPart", 10)
    return rp
end

Script.Functions.GetHumanoid = function()
    if not lplr.Character then return end
    local rp = lplr.Character:WaitForChild("Humanoid", 10)
    return rp
end

local tools = {"Fork", "Bottle", "Knife"}
Script.Functions.GetFork = function()
    local res
    for _, index in pairs(tools) do
        local tool = lplr.Character:FindFirstChild(index) or lplr:FindFirstChild("Backpack") and lplr.Backpack:FindFirstChild(index)
        if tool then
            res = tool
            break
        end
    end
    return res
end

Script.Functions.FireForkRemote = function()
    local fork = Script.Functions.GetFork()
    if not fork then return end

    if fork.Parent.Name == "Backpack" then
        lplr.Character.Humanoid:EquipTool(fork)
    end

    fork = Script.Functions.GetFork()
    if not fork then return end

    local args = {
        "UsingMoveCustom",
        fork,
        [4] = {
            Clicked = true
        }
    }
    game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("UsedTool"):FireServer(unpack(args))

    local args = {
        "UsingMoveCustom",
        fork,
        true,
        {
            Clicked = true
        }
    }
    game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("UsedTool"):FireServer(unpack(args))
    
end

Script.Functions.JoinDiscordServer = function()
    local sInvite = "https://dsc.gg/dyhub"
    
    local function getInviteCode(sInvite)
        for i = #sInvite, 1, -1 do
            local char = sInvite:sub(i, i)
            if char == "/" then
                return sInvite:sub(i + 1, #sInvite)
            end
        end
        return sInvite
    end
    
    local function getInviteData(sInvite)
        local success, result = pcall(function()
            return HttpService:JSONDecode(request({
                Url = "https://ptb.discord.com/api/invites/".. getInviteCode(sInvite),
                Method = "GET"
            }).Body)
        end)
        if not success then
            warn("Failed to get invite data:\n".. result)
            return
        end
        return success, result
    end

    local success, result = getInviteData(sInvite)
	if success and result then
        request({
            Url = "http://127.0.0.1:6463/rpc?v=1",
            Method = "POST",
            Headers = {
                ["Content-Type"] = "application/json",
                ["Origin"] = "https://discord.com"
            },
            Body = HttpService:JSONEncode({
                cmd = "INVITE_BROWSER",
                args = {
                    code = result.code
                },
                nonce = HttpService:GenerateGUID(false)
            })
        })
	end
    pcall(function()
        setclipboard("dsc.gg/dyhub")
    end)
    game:GetService("StarterGui"):SetCore("SendNotification", {
        Title = "DYHUB Discord - dsc.gg/dyhub",
        Text = "Copied to clipboard (dsc.gg/dyhub)",
        Duration = 10,
    })
end

function Script.Functions.GetDalgonaRemote()
    return game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):FindFirstChild("DALGONATEMPREMPTE")
end

function Script.Functions.DistanceFromCharacter(position: Instance | Vector3)
    if typeof(position) == "Instance" then
        position = position:GetPivot().Position
    end

    if not alive then
        return (camera.CFrame.Position - position).Magnitude
    end

    return (rootPart.Position - position).Magnitude
end

Script.Functions.FixCamera = function()
    if workspace.CurrentCamera then
        pcall(function()
            workspace.CurrentCamera:Destroy()
        end)
    end
    local new = Instance.new("Camera")
    new.Parent = workspace
    workspace.CurrentCamera = new
    new.CameraType = Enum.CameraType.Custom
    new.CameraSubject = lplr.Character.Humanoid
end

Script.Functions.RestoreVisibility = function(character)
    local humanoid = character:FindFirstChildOfClass("Humanoid")

    for _, part in pairs(character:GetDescendants()) do
        if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
            if part.Transparency >= 0.99 or part.LocalTransparencyModifier >= 0.99 then
                wasInvisible = true
                part.Transparency = 0
                part.LocalTransparencyModifier = 0
            end
        end
    end

    pcall(function()
        character.HumanoidRootPart.Transparency = 1
    end)

    for _, item in pairs(character:GetChildren()) do
        if item:IsA("Accessory") or item:IsA("Clothing") then
            if item:IsA("Accessory") then
                local handle = item:FindFirstChild("Handle")
                if handle and handle.Transparency >= 0.99 then
                    handle.Transparency = 0
                end
            end
        end
    end
end

Script.Functions.CheckPlayersVisibility = function()
    for _, player in pairs(Players:GetPlayers()) do
        if player.Character then
            Script.Functions.RestoreVisibility(player.Character)
        end
    end
end

function Script.Functions.SetupOtherPlayerConnection(player: Player)
    if player.Character then
        if Toggles.PlayerESP.Value then
            Script.Functions.PlayerESP(player)
        end
    end

    Library:GiveSignal(player.CharacterAdded:Connect(function(newCharacter)
        task.delay(0.1, function()
            if Toggles.PlayerESP.Value then
                Script.Functions.PlayerESP(player)
            end
        end)
    end))
end

function Script.Functions.DisableAntiFling()
    if Toggles.AntiFlingToggle.Value then
        Toggles.AntiFlingToggle:SetValue(false)
    end
end

function Script.Functions.EnableAntiFling()
    if not Toggles.AntiFlingToggle.Value then
        Toggles.AntiFlingToggle:SetValue(true)
    end
end

function Script.Functions.WinRLGL()
    if not lplr.Character then return end
    local call = Toggles.AntiFlingToggle.Value
    Script.Functions.DisableAntiFling()
    lplr.Character:PivotTo(CFrame.new(Vector3.new(-100.8, 1030, 115)))
    if call then
        task.delay(0.5, Script.Functions.EnableAntiFling)
    end
end

function Script.Functions.TeleportSafe()
    if not lplr.Character then return end
    local call = Toggles.AntiFlingToggle.Value
    Script.Functions.DisableAntiFling()
    lplr.Character:PivotTo(CFrame.new(Vector3.new(-108, 329.1, 462.1)))
    if call then
        task.delay(0.5, Script.Functions.EnableAntiFling)
    end
end

function Script.Functions.WinGlassBridge()
    if not lplr.Character then return end
    local call = Toggles.AntiFlingToggle.Value
    Script.Functions.DisableAntiFling()
    lplr.Character:PivotTo(CFrame.new(Vector3.new(-203.9, 520.7, -1534.3485)))
    if call then
        task.delay(0.5, Script.Functions.EnableAntiFling)
    end
end

local MAIN_ESP_META = {
    {
        metaName = "PlayerESP",
        text = "Player",
        default = false,
        color = {
            metaName = "PlayerEspColor",
            default = Color3.fromRGB(255, 255, 255)
        },
        func = function()
            for _, player in pairs(Players:GetPlayers()) do
                if player == localPlayer then continue end
                Script.Functions.PlayerESP(player)
            end
        end
    },
    {
        metaName = "GuardESP",
        text = "Guard",
        default = false,
        color = {
            metaName = "GuardEspColor",
            default = Color3.fromRGB(200, 100, 200)
        },
        func = function()
            local live = workspace:FindFirstChild("Live")
            if not live then return end
            for _, descendant in pairs(live:GetChildren()) do
                if descendant:IsA("Model") and descendant.Parent and descendant.Parent.Name == "Live" and descendant:FindFirstChild("TypeOfGuard") then
                    if string.find(descendant.Name, "Guard") then
                        Script.Functions.GuardESP(descendant)
                    end
                end
            end
        end,
        descendantcheck = function(descendant)
            if descendant:IsA("Model") and descendant.Parent and descendant.Parent.Name == "Live" and descendant:FindFirstChild("TypeOfGuard") then
                if string.find(descendant.Name, "Guard") then
                    Script.Functions.GuardESP(descendant)
                end
            end
        end
    }
}

local MainESPGroup = Tabs.Visuals:AddLeftGroupbox("Main ESP") do
    for _, meta in pairs(MAIN_ESP_META) do
        MainESPGroup:AddToggle(meta.metaName, {
            Text = meta.text,
            Default = meta.default
        }):AddColorPicker(meta.color.metaName, {
            Default = meta.color.default
        })

        Toggles[meta.metaName]:OnChanged(function(call)
            if call then
                if meta.func then
                    meta.func(call)
                end
            else
                for _, esp in pairs(Script.ESPTable[meta.text]) do
                    esp.Destroy()
                end
            end
        end)

        if meta.descendantcheck then
            Library:GiveSignal(workspace.DescendantAdded:Connect(function(descendant)
                if not Toggles[meta.metaName].Value then return end
                meta.descendantcheck(descendant)
            end))
        end
    end
end

local ESP_META = {
    {
        metaName = "HiderESP",
        text = "Hider",
        default = false,
        color = {
            metaName = "HiderEspColor",
            default = Color3.fromRGB(0, 255, 0)
        },
        checkType = "player"
    },
    {
        metaName = "SeekerESP",
        text = "Seeker",
        default = false,
        color = {
            metaName = "SeekerEspColor",
            default = Color3.fromRGB(255, 0, 0)
        },
        checktype = "player"
    },
    {
        metaName = "KeyESP",
        text = "Key",
        default = false,
        color = {
            metaName = "KeyEspColor",
            default = Color3.fromRGB(255, 255, 0)
        },
        checktype = "key",
        descendantcheck = function(descendant)
            local hideAndSeekMap = workspace:FindFirstChild("HideAndSeekMap")
            if not hideAndSeekMap then return end
            if descendant:IsA("Model") and descendant.Parent and descendant.Parent.Name == "KEYS" and descendant.Parent.Parent == hideAndSeekMap then
                Script.Functions.KeyESP(descendant)
            end
        end
    },
    {
        metaName = "DoorESP",
        text = "Door",
        default = false,
        color = {
            metaName = "DoorEspColor",
            default = Color3.fromRGB(0, 128, 255)
        },
        checktype = "door",
        descendantcheck = function(descendant)
            local hideAndSeekMap = workspace:FindFirstChild("HideAndSeekMap")
            if not hideAndSeekMap then return end
            if descendant:IsA("Model") and descendant.Name == "FullDoorAnimated" and descendant.Parent and descendant.Parent.Parent and descendant.Parent.Parent.Name == "NEWFIXEDDOORS" then
                Script.Functions.DoorESP(descendant)
            end
        end
    }
}

local ESPGroupBox = Tabs.Visuals:AddLeftGroupbox("Hide and Seek ESP") do
    for _, meta in pairs(ESP_META) do
        ESPGroupBox:AddToggle(meta.metaName, {
            Text = meta.text,
            Default = meta.default
        }):AddColorPicker(meta.color.metaName, {
            Default = meta.color.default
        })

        Toggles[meta.metaName]:OnChanged(function(call)
            if call then
                if not string.find(Script.GameState, "HideAndSeek") then return end
                if meta.checktype == "player" then
                    for _, player in pairs(Players:GetPlayers()) do
                        Script.Functions[meta.metaName](player)
                    end
                elseif meta.checktype == "key" then
                    local hideAndSeekMap = workspace:FindFirstChild("HideAndSeekMap")
                    if hideAndSeekMap then
                        local keysFolder = hideAndSeekMap:FindFirstChild("KEYS")
                        if keysFolder then
                            for _, key in pairs(keysFolder:GetChildren()) do
                                Script.Functions.KeyESP(key)
                            end
                        end
                    end
                elseif meta.checktype == "door" then
                    local hideAndSeekMap = workspace:FindFirstChild("HideAndSeekMap")
                    if hideAndSeekMap then
                        local newFixedDoors = hideAndSeekMap:FindFirstChild("NEWFIXEDDOORS")
                        if newFixedDoors then
                            for _, floor in pairs(newFixedDoors:GetChildren()) do
                                if floor.Name:match("^Floor") then
                                    for _, door in pairs(floor:GetChildren()) do
                                        Script.Functions.DoorESP(door)
                                    end
                                end
                            end
                        end
                    end
                end
            else
                for _, esp in pairs(Script.ESPTable[meta.text]) do
                    esp.Destroy()
                end
            end
        end)

        Options[meta.color.metaName]:OnChanged(function(value)
            for _, esp in pairs(Script.ESPTable[meta.text]) do
                esp.SetColor(value)
            end
        end)

        if meta.descendantcheck then
            Library:GiveSignal(workspace.DescendantAdded:Connect(function(descendant)
                if not string.find(Script.GameState, "HideAndSeek") then return end
                if not Toggles[meta.metaName].Value then return end
                meta.descendantcheck(descendant)
            end))
        end
    end
end

local ESPSettingsGroupBox = Tabs.Visuals:AddRightGroupbox("ESP Settings") do
    ESPSettingsGroupBox:AddToggle("ESPHighlight", {
        Text = "Enable Highlight",
        Default = true,
    })

    ESPSettingsGroupBox:AddToggle("ESPDistance", {
        Text = "Show Distance",
        Default = true,
    })

    ESPSettingsGroupBox:AddSlider("ESPFillTransparency", {
        Text = "Fill Transparency",
        Default = 0.75,
        Min = 0,
        Max = 1,
        Rounding = 2
    })

    ESPSettingsGroupBox:AddSlider("ESPOutlineTransparency", {
        Text = "Outline Transparency",
        Default = 0,
        Min = 0,
        Max = 1,
        Rounding = 2
    })

    ESPSettingsGroupBox:AddSlider("ESPTextSize", {
        Text = "Text Size",
        Default = 22,
        Min = 16,
        Max = 26,
        Rounding = 0
    })
end

local SelfGroupBox = Tabs.Visuals:AddRightGroupbox("Self") do
    SelfGroupBox:AddToggle("FOVToggle", {
        Text = "FOV",
        Default = false
    })
    SelfGroupBox:AddSlider("FOVSlider", {
        Text = "FOV",
        Default = 60, 
        Min = 10,
        Max = 120,
        Rounding = 1
    })
end

local FunGroupBox = Tabs.Main:AddLeftGroupbox("DYHUB / Feature") do
    FunGroupBox:AddToggle("InkGameAutowin", {
        Text = "Auto Win (All)",
        Default = false
    })

    Toggles.InkGameAutowin:OnChanged(function(call)
        if call then
            Script.Functions.Alert("Autowin enabled!", 3)
            task.spawn(function()
                Script.Functions.EffectsNotification("Autowin enabled!", 5)
            end)
            Script.Functions.HandleAutowin()
        else
            Script.Functions.Alert("Autowin disabled!", 3)
        end
    end)

    FunGroupBox:AddToggle("FlingAuraToggle", {
        Text = "Fling Aura",
        Default = false
    })
    
    FunGroupBox:AddToggle("AntiFlingToggle", {
        Text = "Anti Fling",
        Default = false
    })
    
    Toggles.AntiFlingToggle:OnChanged(function(call)
        if call then
            Script.Temp.PauseAntiFling = nil
            Script.Functions.Alert("Anti Fling Enabled", 3)
            Script.Temp.AntiFlingActive = true
            Script.Temp.AntiFlingLoop = task.spawn(function()
                local lastSafeCFrame = nil
                while Script.Temp.AntiFlingActive and not Library.Unloaded do
                    if Script.Temp.PauseAntiFling then return end
                    local character = lplr.Character
                    local root = character and (character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso"))
                    if root then
                        local gs = Script.GameState
                        local isActiveGame = gs and gs ~= "" and States[gs] ~= nil
                        for _, part in pairs(character:GetDescendants()) do
                            if part:IsA("BodyMover") or part:IsA("BodyVelocity") or part:IsA("BodyGyro") or part:IsA("BodyThrust") or part:IsA("BodyAngularVelocity") then
                                part:Destroy()
                            end
                        end
                        local maxVel = 100
                        local vel = root.Velocity
                        if vel.Magnitude > maxVel then
                            root.Velocity = Vector3.new(
                                math.clamp(vel.X, -maxVel, maxVel),
                                math.clamp(vel.Y, -maxVel, maxVel),
                                math.clamp(vel.Z, -maxVel, maxVel)
                            )
                        end
                        if not lastSafeCFrame or (root.Position - lastSafeCFrame.Position).Magnitude < 20 then
                            lastSafeCFrame = root.CFrame
                        elseif isActiveGame and (root.Position - lastSafeCFrame.Position).Magnitude > 50 then
                            root.CFrame = lastSafeCFrame
                            root.Velocity = Vector3.zero
                        end
                    end
                    task.wait(0.05)
                end
            end)
        else
            Script.Functions.Alert("Anti Fling Disabled", 3)
            Script.Temp.AntiFlingActive = false
            if Script.Temp.AntiFlingLoop then
                task.cancel(Script.Temp.AntiFlingLoop)
            end
        end
    end)

    FunGroupBox:AddToggle("KillauraInkGame", {
        Text = "Killaura",
        Default = false
    })

    Toggles.KillauraInkGame:OnChanged(function(call)
        if call then
            local fork = Script.Functions.GetFork()
            if not fork then
                Script.Functions.Alert("No Weapon found!", 3)
                Toggles.KillauraInkGame:SetValue(false)
                return
            end

            task.spawn(function()
                repeat
                    task.wait(0.5)
                    Script.Functions.FireForkRemote()
                until not Toggles.KillauraInkGame.Value or Library.Unloaded
            end)
        end
    end)
end

local GreenLightRedLightGroup = Tabs.Main:AddLeftGroupbox("Red Light / Green Light") do
    GreenLightRedLightGroup:AddToggle("RedLightGodmode", {
        Text = "Godmode",
        Default = false
    })
    
    local RLGL_OriginalNamecall
    Toggles.RedLightGodmode:OnChanged(function(enabled)
        if enabled then
            if not hookmetamethod then
                Script.Functions.Alert("Your executor doesn't support this :(")
                Toggles.RedLightGodMode:SetValue(false)
                return
            end
            local TrafficLightImage = lplr.PlayerGui:FindFirstChild("ImpactFrames") and lplr.PlayerGui.ImpactFrames:FindFirstChild("TrafficLightEmpty")
            local ReplicatedStorage = game:GetService("ReplicatedStorage")
            local lastRootPartCFrame = nil
            local isGreenLight = true
            if TrafficLightImage and ReplicatedStorage:FindFirstChild("Effects") and ReplicatedStorage.Effects:FindFirstChild("Images") and ReplicatedStorage.Effects.Images:FindFirstChild("TrafficLights") and ReplicatedStorage.Effects.Images.TrafficLights:FindFirstChild("GreenLight") then
                isGreenLight = TrafficLightImage.Image == ReplicatedStorage.Effects.Images.TrafficLights.GreenLight.Image
            end
            local function updateState()
                local character = lplr.Character
                local root = character and character:FindFirstChild("HumanoidRootPart")
                if root then
                    lastRootPartCFrame = root.CFrame
                end
            end
            updateState()
            local RLGL_Connection = ReplicatedStorage.Remotes.Effects.OnClientEvent:Connect(function(EffectsData)
                if EffectsData.EffectName ~= "TrafficLight" then return end
                isGreenLight = EffectsData.GreenLight == true
                updateState()
            end)
            Script.Temp.RLGL_Connection = RLGL_Connection
            RLGL_OriginalNamecall = RLGL_OriginalNamecall or hookmetamethod(game, "__namecall", function(self, ...)
                local args = {...}
                local method = getnamecallmethod()
                if tostring(self) == "rootCFrame" and method == "FireServer" then
                    if Toggles.RedLightGodmode.Value and not isGreenLight and lastRootPartCFrame then
                        args[1] = lastRootPartCFrame
                        return RLGL_OriginalNamecall(self, unpack(args))
                    end
                end
                return RLGL_OriginalNamecall(self, ...)
            end)
            Script.Temp.RLGL_OriginalNamecall = RLGL_OriginalNamecall
            Script.Functions.Alert("Red Light Green Light Godmode Enabled", 3)
        else
            if Script.Temp.RLGL_Connection then
                pcall(function() Script.Temp.RLGL_Connection:Disconnect() end)
                Script.Temp.RLGL_Connection = nil
            end
            if Script.Temp.RLGL_OriginalNamecall then
                hookmetamethod(game, "__namecall", Script.Temp.RLGL_OriginalNamecall)
                Script.Temp.RLGL_OriginalNamecall = nil
            end
            Script.Functions.Alert("Red Light Green Light Godmode Disabled", 3)
        end
    end)
    GreenLightRedLightGroup:AddButton("Complete Red Light / Green Light", function()
        if not game.Workspace:FindFirstChild("RedLightGreenLight") then
            Script.Functions.Alert("Game not running")
            return
        end
        Script.Functions.WinRLGL()
    end)
    GreenLightRedLightGroup:AddButton("Remove Injured Walking", function()
        if lplr.Character and lplr.Character:FindFirstChild("InjuredWalking") then
            lplr.Character.InjuredWalking:Destroy()
        end
        Script.Functions.BypassRagdoll()
        --Script.Functions.Alert("Soon...Use the Remove Ragdoll Effect button in the meantime", 3)
    end)
end

local DangolaGameGroup = Tabs.Main:AddLeftGroupbox("Dalgona Game") do
    DangolaGameGroup:AddButton("Complete Dalgona Game", function()
        if not Script.Functions.GetDalgonaRemote() then
            Script.Functions.Alert("Game hasn't started yet")
            return
        end
        Script.Functions.CompleteDalgonaGame()
        Script.Functions.BypassDalgonaGame()
        Script.Functions.FixCamera()
        Script.Functions.Alert("Completed Dalgona Game!", 2)
        Script.Functions.Alert("If the camera doesn't fix itself use the Fix Camera button.", 3)
        task.spawn(function()
            repeat 
                task.wait(1)
                Script.Functions.CheckPlayersVisibility()
            until not Script.Functions.GetDalgonaRemote()
        end)
    end)
    DangolaGameGroup:AddToggle("ImmuneDalgonaGame", {
        Text = "Immune Dalgona Game",
        Default = false
    })
end

Toggles.ImmuneDalgonaGame:OnChanged(function(call)
    if call then
        if not hookmetamethod then
            Script.Functions.Alert("Your executor doesn't suport this function :(", 5)
            Toggles.ImmuneDalgonaGame:SetValue(false)
            return
        end
        local DalgonaRemoteHook
        DalgonaRemoteHook = hookmetamethod(game, "__namecall", function(self, ...)
            local args = {...}
            local method = getnamecallmethod()

            if tostring(self) == "DALGONATEMPREMPTE" and method == "FireServer" then
                if args[1] ~= nil and type(args[1]) == "table" and args[1].CrackAmount ~= nil then
                    Script.Functions.Alert("Prevented your cookie from cracking", 3)
                    return nil
                end
            end
            
            return DalgonaRemoteHook(self, unpack(args))
        end)
        Script.Temp.DalgonaRemoteHook = DalgonaRemoteHook
        Script.Functions.Alert("Your cookie will not break from now on!", 3)
    else
        if not hookmetamethod then return end
        if not Script.Temp.DalgonaRemoteHook then return end
        hookmetamethod(game, '__namecall', Script.Temp.DalgonaRemoteHook)
    end
end)

local TugOfWarGroup = Tabs.Main:AddLeftGroupbox("Tug Of War") do
    TugOfWarGroup:AddToggle("AutoPull", {
        Text = "Auto Pull",
        Default = false
    })
    TugOfWarGroup:AddToggle("PerfectPull", {
        Text = "Perfect Pull",
        Default = true
    })
end

local MingleGroup = Tabs.Main:AddLeftGroupbox("Mingle") do
    MingleGroup:AddToggle("AutoMingleQTE", {
        Text = "Auto Mingle",
        Default = false
    })
    local RemoteForQTE
    Toggles.AutoMingleQTE:OnChanged(function(call)
        Script.Temp.AutoMingleQTEActive = call
        if call then
            Script.Temp.AutoMingleQTEThread = task.spawn(function()
                while Script.Temp.AutoMingleQTEActive and not Library.Unloaded do
                    local character = lplr.Character
                    if character then
                        if not RemoteForQTE then
                            for _, obj in pairs(character:GetChildren()) do
                                if obj:IsA("RemoteEvent") and obj.Name == "RemoteForQTE" then
                                    RemoteForQTE = obj
                                    break
                                end
                            end
                        end
                        pcall(function()
                            RemoteForQTE:FireServer()
                        end)
                    end
                    task.wait(0.5)
                end
            end)
        else
            if Script.Temp.AutoMingleQTEThread then
                task.cancel(Script.Temp.AutoMingleQTEThread)
            end
        end
    end)
end

local GlassBridgeGroup = Tabs.Main:AddLeftGroupbox("Glass Bridge") do
    GlassBridgeGroup:AddButton("Complete Glass Bridge Game", function()
        if not workspace:FindFirstChild("GlassBridge") then
            Script.Functions.Alert("Game not running")
            return
        end
        Script.Functions.WinGlassBridge()
    end)
    GlassBridgeGroup:AddButton("Reveal Glass Bridge", function()
        if not workspace:FindFirstChild("GlassBridge") then
            Script.Functions.Alert("Game not running")
            return
        end
        Script.Functions.RevealGlassBridge()
    end)
end

function Script.Functions.GetHider()
    for _, plr in pairs(Players:GetPlayers()) do
        if plr == lplr then continue end
        if not plr.Character then continue end
        if not plr:GetAttribute("IsHider") then continue end
        if plr.Character ~= nil and plr.Character:FindFirstChild("HumanoidRootPart") and plr.Character:FindFirstChild("Humanoid") and plr.Character.Humanoid.Health > 0 then
            return plr.Character
        else
            continue
        end
    end
end

local HideAndSeekGroup = Tabs.Main:AddLeftGroupbox("Hide And Seeek") do
    HideAndSeekGroup:AddButton("Teleport To Hider", function()
        if not lplr.Character then return end
        if Script.GameState ~= "HideAndSeek" then 
            Script.Functions.Alert("Game not running!")
            return
        end
        local hider = Script.Functions.GetHider()
        if not hider then
            Script.Functions.Alert("No hider found :(")
            return 
        end
        lplr.Character:PivotTo(hider:GetPrimaryPartCFrame())
    end)
end

local RebelGroup = Tabs.Main:AddLeftGroupbox("Rebel") do
    RebelGroup:AddToggle("ExpandGuardHitbox", {
        Text = "Expand Guard Hitbox",
        Default = false
    })

    local processedModels = {}
    local TARGET_SIZE = Vector3.new(4, 4, 4)
    local DEFAULT_SIZE = Vector3.new(1, 1, 1)

    local function isPlayerCharacter(model)
        return Players:FindFirstChild(model.Name) ~= nil
    end

    local function processModel(model)
        if not model or not model:IsA("Model") then return end
        if isPlayerCharacter(model) then return end
        if processedModels[model] then return end

        local head = model:FindFirstChild("Head")
        if not head or not head:IsA("BasePart") then return end

        if not model:FindFirstChild("_HeadHighlighter") then
            local highlight = Instance.new("Highlight")
            highlight.Name = "_HeadHighlighter"
            highlight.Adornee = model
            highlight.FillColor = Color3.fromRGB(255, 80, 80)
            highlight.OutlineColor = Color3.new(1, 1, 1)
            highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            highlight.Parent = model
        end

        processedModels[model] = head
    end

    local function cleanup()
        for model, head in pairs(processedModels) do
            if head and head.Parent then
                pcall(function()
                    head.Size = DEFAULT_SIZE
                    head.CanCollide = true
                end)
            end
            local highlight = model:FindFirstChild("_HeadHighlighter")
            if highlight then
                highlight:Destroy()
            end
        end
        processedModels = {}
    end

    Toggles.ExpandGuardHitbox:OnChanged(function(call)
        if call then
            task.spawn(function()
                repeat
                    local liveFolder = workspace:FindFirstChild("Live")
                    if not Toggles.ExpandGuardHitbox.Value or not liveFolder then return end
                    for _, model in ipairs(liveFolder:GetChildren()) do
                        processModel(model)
                    end
                    for model, head in pairs(processedModels) do
                        if model and model.Parent and head and head.Parent then
                            if head.Size ~= TARGET_SIZE then
                                head.Size = TARGET_SIZE
                                head.CanCollide = false
                            end
                        else
                            processedModels[model] = nil
                        end
                    end
                    task.wait(3)
                until not Toggles.ExpandGuardHitbox.Value or Library.Unloaded
            end)
        else
            cleanup()
        end
    end)
end

local InformationGroup = Tabs.Main:AddRightGroupbox("Information") do
    InformationGroup:AddLabel("Welcome to DYHUB!")
    InformationGroup:AddLabel("Make sure to join our discord \n server for updates!")
    InformationGroup:AddLabel("")
    InformationGroup:AddButton("Join Discord Server", Script.Functions.JoinDiscordServer)
    InformationGroup:AddButton("Unload", function() Library:Unload() end)
end

function Script.Functions.CleanTable(tab)
	local res = {}
	for i,v in pairs(tab) do 
        table.insert(res, tostring(i))
    end
	return res
end

function Script.Functions.GetEmotesMeta()
    local Animations = ReplicatedStorage:WaitForChild("Animations", 10)
    if not Animations then Script.Functions.Warn("[GetEmotesMeta]: Animations folder timeout!"); return end
    local Emotes = Animations:WaitForChild("Emotes", 10)
    if not Emotes then Script.Functions.Warn("[GetEmotesMeta]: Emotes folder timeout!"); return end
    local res = {}
    for i, v in pairs(Emotes:GetChildren()) do
        if v.ClassName ~= "Animation" then continue end
        if not v.AnimationId then continue end

        if res[v.Name] then
            Script.Functions.Warn("[GetEmotesMeta | Resolver]: The emote "..tostring(v.Name).." is duplicated! Overwriting past data...")
        end

        res[v.Name] = {
            anim = v.AnimationId,
            object = v
        }
    end
    Script.Temp.EmoteList = res
    return res
end

function Script.Functions.RefreshEmoteList()
    local w = function(str) Script.Functions.Warn("[RefreshEmoteList]: "..tostring(str)) end
    local res = Script.Functions.GetEmotesMeta()
    if not res then w("res not found!") return end
    if not Options.EmotesList then w("Emotes List Option not found!") return end
    Options.EmotesList:SetValues(Script.Functions.CleanTable(res))
end

function Script.Functions.HookEmotesFolder()
    Script.Functions.RefreshEmoteList()
    local Animations = ReplicatedStorage:WaitForChild("Animations")
    local Emotes = Animations:WaitForChild("Emotes")
    Library:GiveSignal(Emotes.ChildAdded:Connect(Script.Functions.RefreshEmoteList))
    Library:GiveSignal(Emotes.ChildRemoved:Connect(Script.Functions.RefreshEmoteList))
end

function Script.Functions.ValidateEmote(emote : string)
    return Script.Temp.EmoteList ~= nil and Script.Temp.EmoteList[emote]
end

function Script.Functions.PlayEmote(emoteId, emoteObject)
    -- emoteId is AnimationId (string), emoteObject is an Animation instance
    local character = lplr and lplr.Character
    if not character then
        Script.Functions.Alert("[Emote] No character found!", 3)
        return
    end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        Script.Functions.Alert("[Emote] No humanoid found!", 3)
        return
    end

    if Script.Temp.EmoteTrack and typeof(Script.Temp.EmoteTrack) == "Instance" and Script.Temp.EmoteTrack:IsA("AnimationTrack") then
        pcall(function() Script.Temp.EmoteTrack:Stop() end)
        Script.Temp.EmoteTrack = nil
    end

    local animId = emoteId
    if emoteObject and emoteObject.AnimationId then
        animId = emoteObject.AnimationId
    end
    if not animId or animId == "" then
        Script.Functions.Alert("[Emote] Invalid AnimationId!", 3)
        return
    end
    local anim = Instance.new("Animation")
    anim.AnimationId = animId
    local track
    local success, err = pcall(function()
        track = humanoid:LoadAnimation(anim)
        track.Priority = Enum.AnimationPriority.Action
        track:Play()
        Script.Temp.EmoteTrack = track
    end)
    if not success or not track then
        Script.Functions.Alert("[Emote] Failed to play emote!", 3)
        return
    end
end

local MiscGroup = Tabs.Main:AddRightGroupbox("Misc / Dupe") do
    MiscGroup:AddDropdown("EmotesList", { 
        Text = 'Emotes List', 
        Values = {}, 
        AllowNull = true 
    })
    task.spawn(Script.Functions.HookEmotesFolder)
    MiscGroup:AddButton("Play Emote", function()
        if Options.EmotesList.Value then
            local emoteId = Script.Functions.ValidateEmote(Options.EmotesList.Value)
            if emoteId and emoteId.anim and emoteId.object then
                Script.Functions.PlayEmote(emoteId.anim, emoteId.object)
            else
                Script.Functions.Alert("Error! Invalid emote selected")
                Options.EmoteList:SetValue(nil)
                Script.Functions.RefreshEmoteList()
            end
        else
            Script.Functions.Alert("No Emote Selected!", 3)
        end
    end)
    MiscGroup:AddButton("Stop Emoting", function()
        if Script.Temp.EmoteTrack and typeof(Script.Temp.EmoteTrack) == "Instance" and Script.Temp.EmoteTrack:IsA("AnimationTrack") then
            pcall(function() Script.Temp.EmoteTrack:Stop() end)
            Script.Temp.EmoteTrack = nil
        end
    end)
    
    MiscGroup:AddDivider()

    MiscGroup:AddToggle("AntiRagdoll", {
        Text = "Anti Ragdoll + No Stun",
        Default = false
    })

    MiscGroup:AddButton("Remove Ragdoll Effect", Script.Functions.BypassRagdoll)

    MiscGroup:AddDivider()
    MiscGroup:AddToggle("SpectateModeToggler", {
        Text = "Enable Spectator Mode",
        Default = false
    })
    Toggles.SpectateModeToggler:OnChanged(function(call)
        workspace.Values.CanSpectateIfWonGame.Value = call
    end)
    MiscGroup:AddDivider()
    MiscGroup:AddButton("Fix Camera", Script.Functions.FixCamera)
    MiscGroup:AddButton("Skip Cutscene", Script.Functions.FixCamera)
    --MiscGroup:AddDivider()
    MiscGroup:AddButton("Teleport To Safe Place", function()
        if not lplr.Character then
            Script.Functions.Alert("No character found")
            return
        end
        Script.Functions.TeleportSafe()
    end)

    MiscGroup:AddButton("Fix Players Visibility", Script.Functions.CheckPlayersVisibility)
end

Toggles.AntiRagdoll:OnChanged(function()
    if call then
        Script.Functions.Alert("Anti Ragdoll + No Stun Enabled", 3)
        Script.Functions.BypassRagdoll()
        task.spawn(function()
            repeat
                task.wait()
                Script.Functions.BypassRagdoll()
            until not Toggles.AntiRagdoll.Value or Library.Unloaded
        end)
    else
        Script.Functions.Alert("Anti Ragdoll + No Stun Disabled", 3)
    end
end)

Library:GiveSignal(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    if workspace.CurrentCamera then
        camera = workspace.CurrentCamera
    end
end))

Toggles.FOVToggle:OnChanged(function(call)
    if call then
        Script.Temp.OldFOV = camera and camera.FieldOfView or 60
        task.spawn(function()
            repeat 
                if camera then
                    camera.FieldOfView = Options.FOVSlider.Value
                end
                task.wait()
            until not Toggles.FOVToggle.Value or Library.Unloaded
        end)
    end
end)

local PlayerGroupBox = Tabs.Main:AddLeftGroupbox("Player") do
    PlayerGroupBox:AddSlider("SpeedSlider", {
        Text = "Walk Speed",
        Default = 16,
        Min = 0,
        Max = 300,
        Rounding = 1
    })
    
    PlayerGroupBox:AddToggle("SpeedToggle", {
        Text = "Speed",
        Default = false
    }):AddKeyPicker("SpeedKey", {
        Mode = "Toggle",
        Default = "C",
        Text = "Speed",
        SyncToggleState = true
    })

    PlayerGroupBox:AddToggle("Noclip", {
        Text = "Noclip",
        Default = false
    }):AddKeyPicker("NoclipKey", {
        Mode = "Toggle",
        Default = "N",
        Text = "Noclip",
        SyncToggleState = true
    })

    PlayerGroupBox:AddToggle("InfiniteJump", {
        Text = "Infinite Jump",
        Default = false
    })

    PlayerGroupBox:AddToggle("Fly", {
        Text = "Fly",
        Default = false
    })--[[:AddKeyPicker("FlyKey", {
        Mode = "Toggle",
        Default = "F",
        Text = "Fly",
        SyncToggleState = true
    })--]]
    
    PlayerGroupBox:AddSlider("FlySpeed", {
        Text = "Fly Speed",
        Default = 20,
        Min = 10,
        Max = 300,
        Rounding = 1,
        Compact = true,
    })
end

function Script.Functions.HookShittyAntiFlingDetection()
    if not lplr.Character then return end
    if not Toggles.FlingAuraToggle.Value then return end
    if Script.Temp.MainScriptHook then
        pcall(function()
            Script.Temp.MainScriptHook:Disconnect()
        end)
    end
    local Main = lplr.Character:WaitForChild("Main")
    if Main.Enabled then
        Script.Functions.Alert("Patched the Ink Game shitty Anti Fling :omegalul:", 1)
    end
    pcall(function()
        Main.Enabled = false
        Main.Disabled = true
    end)
    Script.Temp.MainScriptHook = Main:GetPropertyChangedSignal("Enabled"):Connect(function()
        Main.Enabled = false
        Main.Disabled = true
    end)
end

Library:GiveSignal(lplr.CharacterAdded:Connect(Script.Functions.HookShittyAntiFlingDetection))
pcall(Script.Functions.HookShittyAntiFlingDetection)

function Script.Functions.RevertAntiFlingDetection()
    if Script.Temp.MainScriptHook then
        pcall(function()
            Script.Temp.MainScriptHook:Disconnect()
        end)
    end
    if not lplr.Character then return end
    local Main = lplr.Character:WaitForChild("Main")
    Main.Enabled = true
    Main.Disabled = false
end

Toggles.FlingAuraToggle:OnChanged(function(enabled)
    local function setNoclip(state)
        if Toggles.Noclip.Value ~= state then
            Toggles.Noclip:SetValue(state)
        end
    end

    local function stopFlingAura()
        Script.Temp.FlingAuraActive = false
        setNoclip(false)
        if Script.Temp.FlingAuraDeathConn then
            Script.Temp.FlingAuraDeathConn:Disconnect()
            Script.Temp.FlingAuraDeathConn = nil
        end
    end

    if enabled then
        Script.Functions.Alert("Fling Aura Enabled", 3)
        Script.Temp.FlingAuraActive = true
        Script.Functions.HookShittyAntiFlingDetection()
        setNoclip(true)
        local player = lplr
        local function getRoot(character)
            return character and (character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso"))
        end
        local humanoid = player.Character and player.Character:FindFirstChildWhichIsA("Humanoid")
        if humanoid then
            Script.Temp.FlingAuraDeathConn = humanoid.Died:Connect(stopFlingAura)
        end
        task.spawn(function()
            local movel = 0.1
            while Script.Temp.FlingAuraActive and not Library.Unloaded do
                local character = player.Character
                local root = getRoot(character)
                if character and character.Parent and root and root.Parent then
                    local originalVel = root.Velocity
                    root.Velocity = originalVel * 10000 + Vector3.new(0, 10000, 0)
                    RunService.RenderStepped:Wait()
                    if character and character.Parent and root and root.Parent then
                        root.Velocity = originalVel
                    end
                    RunService.Stepped:Wait()
                    if character and character.Parent and root and root.Parent then
                        root.Velocity = originalVel + Vector3.new(0, movel, 0)
                        movel = -movel
                    end
                end
                RunService.Heartbeat:Wait()
            end
        end)
    else
        Script.Functions.Alert("Fling Aura Disabled", 3)
        Script.Functions.RevertAntiFlingDetection()
        stopFlingAura()
    end
end)

Toggles.Fly:SetVisible(false)
Options.FlySpeed:SetVisible(false)

Toggles.Noclip:OnChanged(function(call)
    if call then
        Script.Functions.Alert("Noclip Enabled", 3)
        local function NoclipLoop()
            if lplr.Character ~= nil then
                for _, child in pairs(lplr.Character:GetDescendants()) do
                    if child:IsA("BasePart") and child.CanCollide == true then
                        child.CanCollide = false
                    end
                end
            end
        end
        task.spawn(function()
            repeat 
                RunService.Heartbeat:Wait()
                NoclipLoop()
            until not Toggles.Noclip.Value or Library.Unloaded
        end)
    else
        Script.Functions.Alert("Noclip Disabled", 3)
        if lplr.Character ~= nil then
            for _, child in pairs(lplr.Character:GetDescendants()) do
                if child:IsA("BasePart") and child.CanCollide == false then
                    child.CanCollide = true
                end
            end
        end
    end
end)

Options.SpeedSlider:OnChanged(function(val)
    if not Toggles.SpeedToggle.Value then return end
    if not lplr.Character then return end
    if not lplr.Character:FindFirstChild("Humanoid") then return end
    lplr.Character.Humanoid.WalkSpeed = Options.SpeedSlider.Value
end)

Toggles.SpeedToggle:OnChanged(function(call)
    if call then
        Script.Functions.Alert("Speed Enabled", 3)
        Script.Temp.OldSpeed = lplr.Character.Humanoid.WalkSpeed
        task.spawn(function()
            repeat
                task.wait(0.5)
                if not lplr.Character then return end
                if not lplr.Character:FindFirstChild("Humanoid") then return end
                if call then
                    lplr.Character.Humanoid.WalkSpeed = Options.SpeedSlider.Value
                else
                    lplr.Character.Humanoid.WalkSpeed = Script.Temp.OldSpeed or 23
                end
            until not Toggles.SpeedToggle.Value or Library.Unloaded
        end)
    else
        Script.Functions.Alert("Speed Disabled", 3)
        lplr.Character.Humanoid.WalkSpeed = Script.Temp.OldSpeed or 23
    end
end)  

local controlModule

Toggles.Fly:OnChanged(function(value)
    local rootPart = Script.Functions.GetRootPart()
    if not rootPart then return end

    local humanoid = Script.Functions.GetHumanoid()
    if humanoid then
        humanoid.PlatformStand = value
    end

    local flyBody = Script.Temp.FlyBody or Instance.new("BodyVelocity")
    flyBody.Velocity = Vector3.zero
    flyBody.MaxForce = Vector3.one * 9e9
    Script.Temp.FlyBody = flyBody

    Script.Temp.FlyBody.Parent = value and rootPart or nil

    if value then
        controlModule = controlModule or Script.Functions.SafeRequire(lplr:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule"):WaitForChild("ControlModule"))
        Script.Connections["Fly"] = RunService.RenderStepped:Connect(function()
            local moveVector = controlModule:GetMoveVector()
            local velocity = -((camera.CFrame.LookVector * moveVector.Z) - (camera.CFrame.RightVector * moveVector.X)) * Options.FlySpeed.Value

            Script.Temp.FlyBody.Velocity = velocity
        end)
    else
        if Script.Connections["Fly"] then
            Script.Connections["Fly"]:Disconnect()
        end
    end
end)

local SecurityGroupBox = Tabs.Main:AddRightGroupbox("Security") do
    SecurityGroupBox:AddToggle("AntiAfk", {
        Text = "Anti AFK",
        Default = true
    })
    Toggles.AntiAfk:OnChanged(function(call)
        if call then
            local VirtualUser = Services.VirtualUser
            Script.Temp.AntiAfkConnection = lplr.Idled:Connect(function()
                VirtualUser:Button2Down(Vector2.new(0, 0), camera.CFrame)
                wait(1)
                VirtualUser:Button2Up(Vector2.new(0, 0), camera.CFrame)
            end)
        else
            if not Script.Temp.AntiAfkConnection then return end
            pcall(function()
                Script.Temp.AntiAfkConnection:Disconnect()
            end)
        end
    end)
    SecurityGroupBox:AddToggle("StaffDetector", {
        Text = "Anti-Admin",
        Default = true
    })
    Toggles.StaffDetector:OnChanged(function(call)
        if call then
            local STAFF_GROUP_ID = 12398672
            local STAFF_MIN_RANK = 120
            local staffRoles = {
                [120] = "moderator",
                [254] = "dev",
                [255] = "owner"
            }
            Script.Temp.DetectedStaff = Script.Temp.DetectedStaff or {}
            local function checkPlayerStaff(player)
                local success, rank = pcall(function()
                    return player:GetRankInGroup(STAFF_GROUP_ID)
                end)
                if success and rank and rank >= STAFF_MIN_RANK then
                    local roleName = staffRoles[rank] or ("rank " .. tostring(rank))
                    Script.Functions.Alert("[Anti-Admin] Staff detected: " .. player.Name .. " (" .. roleName .. ")", 10)
                    Script.Temp.DetectedStaff[player.UserId] = {Name = player.Name, Role = roleName}
                    return true
                end
                return false
            end
            Script.Temp.StaffDetectorConnections = Script.Temp.StaffDetectorConnections or {}
            for _, player in pairs(Players:GetPlayers()) do
                if player ~= localPlayer then
                    checkPlayerStaff(player)
                end
            end
            Script.Temp.StaffDetectorConnections.PlayerAdded = Players.PlayerAdded:Connect(function(player)
                if player ~= localPlayer then
                    task.wait(1)
                    checkPlayerStaff(player)
                end
            end)
            Script.Temp.StaffDetectorConnections.PlayerRemoving = Players.PlayerRemoving:Connect(function(player)
                local staffInfo = Script.Temp.DetectedStaff and Script.Temp.DetectedStaff[player.UserId]
                if staffInfo then
                    Script.Functions.Alert("[Anti-Admin] Staff left: " .. staffInfo.Name .. " (" .. staffInfo.Role .. ")", 10)
                    Script.Temp.DetectedStaff[player.UserId] = nil
                end
            end)
        else
            if Script.Temp.StaffDetectorConnections then
                for _, conn in pairs(Script.Temp.StaffDetectorConnections) do
                    pcall(function() conn:Disconnect() end)
                end
                Script.Temp.StaffDetectorConnections = nil
            end
            Script.Temp.DetectedStaff = nil
            Script.Functions.Alert("[Anti-Admin] Staff detection disabled.", 3)
        end
    end)
end

local PerformanceGroupBox = Tabs.Main:AddRightGroupbox("Performance") do
    PerformanceGroupBox:AddToggle("LowGFX", {
        Text = "Low GFX",
        Default = false
    })
    PerformanceGroupBox:AddToggle("DisableEffects", {
        Text = "Disable Effects",
        Default = false
    })
    Toggles.DisableEffects:OnChanged(function(call)
        if call then
            local Effects = workspace:WaitForChild("Effects", 15)
            if not Effects then return end
            Effects:ClearAllChildren()
            Script.Temp.DisableEffectsConnection = Effects.ChildAdded:Connect(function(child)
                child:Destroy()
            end)
        else
            if Script.Temp.DisableEffectsConnection then
                pcall(function()
                    Script.Temp.DisableEffectsConnection:Disconnect()
                end)
                Script.Temp.DisableEffectsConnection = nil
            end
        end
    end)
    PerformanceGroupBox:AddButton("Clear Effects Cache", function()
        if workspace:FindFirstChild("Effects") then
            workspace.Effects:ClearAllChildren()
        end
    end)
end

Library:GiveSignal(lplr.CharacterAdded:Connect(function(char)
    if not Toggles.SpeedToggle.Value then return end
    local hum = char:WaitForChild("Humanoid", 10)
    if not hum then return end
    hum.WalkSpeed = Options.SpeedSlider.Value
end))

local lastCleanupFunction = function() end

function Script.Functions.HandleAutowin()
    if lastCleanupFunction then
        pcall(lastCleanupFunction)
    end

    pcall(function()
        Script.GameState = workspace.Values.CurrentGame.Value
    end)

    if States[Script.GameState] then
        Script.Functions.Alert("[Auto Win]: Running on "..tostring(Script.GameState))
        task.spawn(function()
            Script.Functions.EffectsNotification("[Auto Win]: Running on "..tostring(Script.GameState), 10)
        end)
        lastCleanupFunction = States[Script.GameState]()
    else
        task.spawn(function()
            Script.Functions.EffectsNotification("[Auto Win]: Waiting for the next game...", 10)
        end)
        Script.Functions.Alert("[Auto Win]: Waiting for the next game...")
    end
end

States = {
    RedLightGreenLight = function()
        local call = true
        task.spawn(function()
            repeat
                Script.Functions.WinRLGL()
                --Script.Functions.Alert("Teleporting to safe place in 5 seconds to prevent getting pushed out")
                task.wait(5)
                --Script.Functions.TeleportSafe()
            until not call or not Toggles.InkGameAutowin.Value or Script.GameState ~= "RedLightGreenLight"
        end)
        if not Toggles.AntiFlingToggle.Value then
            Toggles.AntiFlingToggle:SetValue(true)
        end
        return function()
            call = false
            if Toggles.AntiFlingToggle.Value then
                Toggles.AntiFlingToggle:SetValue(false)
            end
        end
        --[[if not Toggles.RedLightGodmode.Value then
            Toggles.RedLightGodmode:SetValue(true)
        end
        return function()
            if Toggles.RedLightGodmode.Value then
                Toggles.RedLightGodmode:SetValue(false)
            end
        end--]]
    end,
    Mingle = function()
        if not Toggles.AutoMingleQTE.Value then
            Toggles.AutoMingleQTE:SetValue(true)
        end
        return function()
            if Toggles.AutoMingleQTE.Value then
                Toggles.AutoMingleQTE:SetValue(false)
            end
        end
    end,
    TugOfWar = function()
        if not Toggles.AutoPull.Value then
            Toggles.AutoPull:SetValue(true)
        end
        if not Toggles.PerfectPull.Value then
            Toggles.PerfectPull:SetValue(true)
        end

        return function()
            if Toggles.AutoPull.Value then
                Toggles.AutoPull:SetValue(false)
            end
        end
    end,
    GlassBridge = function()
        Script.Functions.RevealGlassBridge()
        Script.Functions.WinGlassBridge()
    end,
    HideAndSeek = function()
        if lplr:GetAttribute("IsHider") then
            Script.Functions.TeleportSafe()
        else
            Script.Functions.Alert("[Auto Win]: Hide and Seek support for Seekers soon...")
        end
    end,
    LightsOut = Script.Functions.TeleportSafe,
    Dalgona = function()
        task.spawn(function()
            repeat task.wait() until Script.Functions.GetDalgonaRemote() or not Toggles.InkGameAutowin.Value or Library.Unloaded
            if not Toggles.InkGameAutowin.Value then return end
            task.wait(3)
            Script.Functions.CompleteDalgonaGame()
            Script.Functions.BypassDalgonaGame()
            Script.Functions.FixCamera()
        end)

        return function()
            Script.Functions.FixCamera()
            Script.Functions.CheckPlayersVisibility()
        end
    end
}

Library:GiveSignal(workspace:WaitForChild("Values"):WaitForChild("CurrentGame"):GetPropertyChangedSignal("Value"):Connect(function()
    Script.GameState = workspace.Values.CurrentGame.Value
    Script.GameStateChanged:Fire(Script.GameState)

    if not Script.GameState then return end
    Script.GameState = tostring(Script.GameState)

    if Toggles.InkGameAutowin.Value then
        Script.Functions.HandleAutowin()
    end

    if string.find(Script.GameState, "HideAndSeek") then
        for _, meta in pairs(ESP_META) do
            if not Toggles[meta.metaName] then continue end
            if Toggles[meta.metaName].Value then
                Toggles[meta.metaName]:SetValue(false)
                Toggles[meta.metaName]:SetValue(true)
            end
        end
    end
end))

Toggles.AutoPull:OnChanged(function(call)
    if call then
        task.spawn(function()
            repeat
                Script.Functions.PullRope(Toggles.PerfectPull.Value)
                task.wait()
            until not Toggles.AutoPull.Value or Library.Unloaded
        end)
    end
end)

Library:GiveSignal(UserInputService.JumpRequest:Connect(function()
    if Toggles.InfiniteJump.Value then
        if not lplr.Character then return end
        if not lplr.Character:FindFirstChild("Humanoid") then return end
        lplr.Character.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end))

for _, player in pairs(Players:GetPlayers()) do
    if player == localPlayer then continue end
    Script.Functions.SetupOtherPlayerConnection(player)
end

Library:GiveSignal(Players.PlayerAdded:Connect(function(player)
    if player == localPlayer then return end
    Script.Functions.SetupOtherPlayerConnection(player)
end))

task.spawn(function() pcall(Script.Functions.OnLoad) end)

Library:OnUnload(function()
    pcall(function()
        Script.Maid:Clean()
    end)
    for _, conn in pairs(Script.Connections) do
        pcall(function()
            conn:Disconnect()
        end)
    end
    pcall(Script.Functions.RevertAntiFlingDetection)
    SaveManager:Save()
    Library.Unloaded = true
    getgenv().YDC_InkGame_loaded = false
    shared.YDC_InkGame_Library = nil
end)

local MenuGroup = Tabs["UI Settings"]:AddLeftGroupbox("Menu")
local CreditsGroup = Tabs["UI Settings"]:AddRightGroupbox("Credits")

MenuGroup:AddToggle("KeybindMenuOpen", { Default = false, Text = "Open Keybind Menu", Callback = function(value) Library.KeybindFrame.Visible = value end})
MenuGroup:AddToggle("ShowCustomCursor", {Text = "Custom Cursor", Default = true, Callback = function(Value) Library.ShowCustomCursor = Value end})
MenuGroup:AddDivider()
MenuGroup:AddLabel("Menu bind"):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = false, Text = "Menu keybind" })
MenuGroup:AddButton("Join Discord Server", Script.Functions.JoinDiscordServer)
MenuGroup:AddButton("Unload", function() Library:Unload() end)

CreditsGroup:AddLabel("YDC HUB - Python / Dex")
CreditsGroup:AddLabel("YDC HUB SCRIPTER - Feature All")
CreditsGroup:AddLabel("YDC HUB UI - WindUI")
CreditsGroup:AddLabel("YDC HUB - Disable Anti-Cheat All")
CreditsGroup:AddLabel("YDC HUB - Infinite Yield / Dex / Remote Spy")
CreditsGroup:AddLabel("Please notify me if you want to buy \n Premium (@dyumraisgoodguy#6969 on discord)")

Library.ToggleKeybind = Options.MenuKeybind

Toggles.KeybindMenuOpen:OnChanged(function(call)
    if call then
        if Services.UserInputService.TouchEnabled and not Services.UserInputService.KeyboardEnabled and not Services.UserInputService.MouseEnabled then
            Script.Functions.Alert("Keybind Menu Disabled on mobile", 1.5)
            Toggles.KeybindMenuOpen:SetValue(false)
        end
    end
end)

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)

SaveManager:IgnoreThemeSettings()

SaveManager:SetIgnoreIndexes({  })
-- "MenuKeybind"

ThemeManager:SetFolder("YDC_HUB_InkGame")
SaveManager:SetFolder("YDC_HUB_InkGame")

SaveManager:BuildConfigSection(Tabs["UI Settings"])

ThemeManager:ApplyToTab(Tabs["UI Settings"])

SaveManager:LoadAutoloadConfig()