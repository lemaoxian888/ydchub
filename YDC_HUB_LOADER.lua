--========================================
-- YDC HUB LOADER
-- QQ + DEVICE AUTHENTICATION
--========================================

local Players = game:GetService("Players")
local Player = Players.LocalPlayer

local AUTH_URL = "https://ydchub.wbuild.top/api/index.php?action=verify"
local SCRIPT_URL = "https://raw.githubusercontent.com/lemaoxian888/ydchub/b460083fd94f4c0c6f72f6741d79ede1f72b5747/YDC_HUB_%E5%9C%A3%E5%A5%A5%E9%87%8Cyd1.0.lua"

local function notify(title, message, duration)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = title,
            Text = message,
            Duration = duration or 5
        })
    end)
end

local function getHttp()
    return request or http_request or (syn and syn.request)
end

local function getDeviceId()
    local candidates = {
        function() return gethwid and gethwid() end,
        function() return get_device_id and get_device_id() end,
        function() return identifyexecutor and identifyexecutor() end
    }

    for _, getter in ipairs(candidates) do
        local ok, value = pcall(getter)
        if ok and type(value) == "string" and #value >= 8 then
            if getter ~= candidates[3] then
                return value
            end
        end
    end

    if type(writefile) == "function" and type(readfile) == "function" then
        local fileName = "ydc_device_id.txt"
        local ok, value = pcall(readfile, fileName)
        if ok and type(value) == "string" and #value >= 16 then
            return value
        end

        local guid = game:GetService("HttpService"):GenerateGUID(false)
        local saved = pcall(writefile, fileName, guid)
        if saved then
            return guid
        end
    end

    return nil
end

local function promptQQ()
    local value = nil

    local ok = pcall(function()
        local CoreGui = game:GetService("CoreGui")
        local gui = Instance.new("ScreenGui")
        gui.Name = "YDCQQAuth"
        gui.ResetOnSpawn = false
        gui.Parent = CoreGui

        local frame = Instance.new("Frame")
        frame.Size = UDim2.fromOffset(310, 170)
        frame.Position = UDim2.new(0.5, -155, 0.5, -85)
        frame.BackgroundColor3 = Color3.fromRGB(24, 25, 32)
        frame.Parent = gui
        Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)

        local title = Instance.new("TextLabel")
        title.Size = UDim2.new(1, -24, 0, 38)
        title.Position = UDim2.fromOffset(12, 8)
        title.BackgroundTransparency = 1
        title.Text = "YDC HUB - QQ验证"
        title.TextColor3 = Color3.new(1, 1, 1)
        title.TextSize = 18
        title.Font = Enum.Font.GothamBold
        title.Parent = frame

        local input = Instance.new("TextBox")
        input.Size = UDim2.new(1, -32, 0, 42)
        input.Position = UDim2.fromOffset(16, 55)
        input.BackgroundColor3 = Color3.fromRGB(39, 41, 52)
        input.TextColor3 = Color3.new(1, 1, 1)
        input.PlaceholderText = "请输入QQ号"
        input.PlaceholderColor3 = Color3.fromRGB(155, 155, 165)
        input.Text = ""
        input.TextSize = 16
        input.Font = Enum.Font.Gotham
        input.ClearTextOnFocus = false
        input.Parent = frame
        Instance.new("UICorner", input).CornerRadius = UDim.new(0, 8)

        local submit = Instance.new("TextButton")
        submit.Size = UDim2.new(1, -32, 0, 38)
        submit.Position = UDim2.fromOffset(16, 112)
        submit.BackgroundColor3 = Color3.fromRGB(85, 105, 235)
        submit.Text = "验证并进入"
        submit.TextColor3 = Color3.new(1, 1, 1)
        submit.TextSize = 15
        submit.Font = Enum.Font.GothamBold
        submit.Parent = frame
        Instance.new("UICorner", submit).CornerRadius = UDim.new(0, 8)

        submit.MouseButton1Click:Connect(function()
            local qq = input.Text:gsub("%s+", "")
            if not qq:match("^%d%d%d%d%d%d?%d?%d?%d?%d?%d?%d?%d?%d?%d?%d?%d?%d?%d?$") or #qq < 5 or #qq > 20 then
                input.Text = ""
                input.PlaceholderText = "请输入5-20位纯数字QQ号"
                return
            end
            value = qq
            gui:Destroy()
        end)
    end)

    if not ok then
        return nil
    end

    local started = os.clock()
    while value == nil and os.clock() - started < 180 do
        task.wait(0.1)
    end
    return value
end

local http = getHttp()
if type(http) ~= "function" then
    notify("YDC HUB", "当前执行器不支持HTTP请求", 8)
    return
end

local qq = promptQQ()
if not qq then
    notify("YDC HUB", "验证已取消或超时", 5)
    return
end

local deviceId = getDeviceId()
if not deviceId then
    notify("YDC HUB", "无法获取稳定设备标识，请使用支持设备标识或文件读写的执行器", 8)
    return
end

local HttpService = game:GetService("HttpService")
local requestOK, response = pcall(function()
    return http({
        Url = AUTH_URL,
        Method = "POST",
        Headers = {
            ["Content-Type"] = "application/json"
        },
        Body = HttpService:JSONEncode({
            qq = qq,
            device_id = deviceId
        })
    })
end)

if not requestOK or type(response) ~= "table" then
    notify("YDC HUB", "鉴权服务器连接失败", 8)
    return
end

local statusCode = response.StatusCode or response.Status or 0
if statusCode < 200 or statusCode >= 300 then
    notify("YDC HUB", "鉴权请求失败，HTTP " .. tostring(statusCode), 8)
    return
end

local decodedOK, result = pcall(function()
    return HttpService:JSONDecode(response.Body or response.body or "{}")
end)

if not decodedOK or type(result) ~= "table" or result.ok ~= true then
    local message = type(result) == "table" and (result.message or result.error) or nil
    notify("YDC HUB", message or "QQ或设备验证未通过", 8)
    return
end

notify("YDC HUB", "验证成功，正在加载脚本", 5)

local loadOK, source = pcall(function()
    local download = game:HttpGet(SCRIPT_URL)
    if type(download) ~= "string" or #download < 50 then
        error("主脚本内容为空")
    end
    return download
end)

if not loadOK then
    notify("YDC HUB", "主脚本下载失败", 8)
    return
end

local compileOK, compiled = pcall(loadstring, source)
if not compileOK or type(compiled) ~= "function" then
    notify("YDC HUB", "主脚本编译失败", 8)
    return
end

local runOK, runError = pcall(compiled)
if not runOK then
    notify("YDC HUB", "脚本执行失败：" .. tostring(runError), 8)
end
