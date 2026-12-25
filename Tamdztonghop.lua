local ID = "85111312994800"
local LOGO = "rbxassetid://" .. ID
local CFG = "TamdzHub_Settings.json"

local UIS = game:GetService("UserInputService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local ContentProvider = game:GetService("ContentProvider")
local LocalPlayer = Players.LocalPlayer

local Settings = {
    UltraFixLag = false,
    DeleteMapKeepSea = false,
    VirtualHud = false,
    AutoRunTamdzHub = false,
    AutoRunCheckedScripts = false,
    CheckedScripts = {}
}

local function saveCfg()
    if writefile then pcall(function() writefile(CFG, HttpService:JSONEncode(Settings)) end) end
end

if readfile and isfile and isfile(CFG) then
    pcall(function()
        local d = HttpService:JSONDecode(readfile(CFG))
        if type(d) == "table" then
            for k, v in pairs(d) do Settings[k] = v end
        end
    end)
end

local parentGui = (pcall(function()
    local cg = game:GetService("CoreGui")
    local f = Instance.new("Folder"); f.Parent = cg; f:Destroy()
    return cg
end) and game:GetService("CoreGui")) or LocalPlayer:WaitForChild("PlayerGui")

if parentGui:FindFirstChild("TamdzHub_UI") then parentGui.TamdzHub_UI:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "TamdzHub_UI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999999
gui.Parent = parentGui

local function corner(p, r) Instance.new("UICorner", p).CornerRadius = UDim.new(0, r) end
local function stroke(p, c, t)
    local s = Instance.new("UIStroke", p); s.Color = c; s.Thickness = t; return s
end

local function applyLogo(img)
    img.Image = LOGO
    task.spawn(function()
        pcall(function() ContentProvider:PreloadAsync({img}) end)
        task.wait(0.8)
        if not img.IsLoaded then
            img.Image = "rbxthumb://type=Asset&id=" .. ID .. "&w=420&h=420"
        end
    end)
end

local function notify(title, text, err)
    local toast = Instance.new("Frame")
    toast.Size = UDim2.fromOffset(260, 50)
    toast.Position = UDim2.new(1, 20, 1, -68)
    toast.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
    toast.Parent = gui
    corner(toast, 9)
    stroke(toast, err and Color3.fromRGB(220, 70, 85) or Color3.fromRGB(0, 210, 225), 1.3)

    local t1 = Instance.new("TextLabel")
    t1.Size = UDim2.new(1, -14, 0, 16); t1.Position = UDim2.fromOffset(8, 5)
    t1.BackgroundTransparency = 1; t1.Text = title
    t1.TextColor3 = err and Color3.fromRGB(255, 110, 125) or Color3.fromRGB(0, 210, 225)
    t1.TextXAlignment = Enum.TextXAlignment.Left; t1.Font = Enum.Font.GothamBold; t1.TextSize = 11; t1.Parent = toast

    local t2 = Instance.new("TextLabel")
    t2.Size = UDim2.new(1, -14, 0, 20); t2.Position = UDim2.fromOffset(8, 23)
    t2.BackgroundTransparency = 1; t2.Text = text; t2.TextColor3 = Color3.new(1, 1, 1)
    t2.TextTruncate = Enum.TextTruncate.AtEnd; t2.TextXAlignment = Enum.TextXAlignment.Left
    t2.Font = Enum.Font.Gotham; t2.TextSize = 10; t2.Parent = toast

    TweenService:Create(toast, TweenInfo.new(0.2), {Position = UDim2.new(1, -272, 1, -68)}):Play()
    task.delay(2.8, function()
        if toast.Parent then
            local tw = TweenService:Create(toast, TweenInfo.new(0.2), {Position = UDim2.new(1, 20, 1, -68)})
            tw:Play(); tw.Completed:Wait(); toast:Destroy()
        end
    end)
end

local function drag(handle, target)
    local dragging, startPos, startInput, moved
    handle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, startPos, startInput, moved = true, target.Position, i.Position, false
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - startInput
            if d.Magnitude > 6 then moved = true end
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end)
    return function() return moved end
end

local function isProtectedObj(obj)
    if not obj then return true end
    if obj:IsA("Terrain") or obj:IsA("Camera") or obj:IsA("WorldModel") then return true end
    if obj.Name == "Characters" or obj.Name == "Workspace" then return true end
    for _, plr in ipairs(Players:GetPlayers()) do
        local char = plr.Character
        if char and (obj == char or obj:IsDescendantOf(char) or char:IsDescendantOf(obj)) then
            return true
        end
        if obj.Name == plr.Name then
            return true
        end
    end
    if obj:IsA("Model") and obj:FindFirstChildOfClass("Humanoid") then
        return true
    end
    return false
end

local function getPing()
    local ping = 0
    pcall(function()
        local net = Stats.Network
        if net and net.ServerStatsItem and net.ServerStatsItem["Data Ping"] then
            ping = math.floor(net.ServerStatsItem["Data Ping"]:GetValue())
        end
    end)
    return ping
end

local function applyUltraFixLag()
    pcall(function()
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 9e9
        Lighting.Brightness = 1
        Lighting.EnvironmentDiffuseScale = 0
        Lighting.EnvironmentSpecularScale = 0
        for _, v in ipairs(Lighting:GetChildren()) do
            if v:IsA("PostEffect") or v:IsA("Atmosphere") or v:IsA("Sky") then v:Destroy() end
        end
        local t = workspace:FindFirstChildOfClass("Terrain")
        if t then
            t.WaterWaveSize, t.WaterWaveSpeed, t.WaterReflectance, t.WaterTransparency = 0, 0, 0, 0
        end
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
    end)

    local flat = Color3.fromRGB(165, 165, 165)
    local function simp(obj)
        if isProtectedObj(obj) then return end
        if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Fire")
            or obj:IsA("Smoke") or obj:IsA("Sparkles") or obj:IsA("Explosion") or obj:IsA("Highlight")
            or obj:IsA("SurfaceAppearance") or obj:IsA("Decal") or obj:IsA("Texture")
            or obj:IsA("WrapLayer") or obj:IsA("Accessory") or obj:IsA("Clothing") then
            obj:Destroy()
            return
        end
        if obj:IsA("SpecialMesh") then
            obj.TextureId = ""
        elseif obj:IsA("BasePart") then
            obj.Material = Enum.Material.SmoothPlastic
            obj.Reflectance, obj.CastShadow, obj.Color = 0, false, flat
            if obj:IsA("MeshPart") then obj.TextureID = "" end
        end
    end

    for _, o in ipairs(workspace:GetDescendants()) do pcall(simp, o) end
    local cam = workspace.CurrentCamera
    if cam then
        for _, o in ipairs(cam:GetDescendants()) do
            if o:IsA("ParticleEmitter") or o:IsA("Beam") or o:IsA("Trail") then
                pcall(function() o:Destroy() end)
            end
        end
    end

    workspace.DescendantAdded:Connect(function(o)
        if Settings.UltraFixLag then pcall(simp, o) end
    end)
    notify("TamdzHub", "Đã bật Fix Lag")
end

local function applyDeleteMapKeepSea()
    local terrain = workspace:FindFirstChildOfClass("Terrain")
    local cam = workspace.CurrentCamera

    local function cleanItem(obj)
        if not obj or not obj.Parent then return end
        if obj == terrain or obj == cam then return end
        if isProtectedObj(obj) then return end
        if obj:IsA("Model") or obj:IsA("Folder") or obj:IsA("BasePart") then
            pcall(function() obj:Destroy() end)
        end
    end

    for _, obj in ipairs(workspace:GetChildren()) do
        cleanItem(obj)
    end

    workspace.ChildAdded:Connect(function(obj)
        if Settings.DeleteMapKeepSea then
            task.defer(function() cleanItem(obj) end)
        end
    end)
    notify("TamdzHub", "Đã xóa map (giữ biển + nhân vật)")
end

-- HUD Virtual nổi ngoài màn hình
local hudFrame = Instance.new("Frame")
hudFrame.Size = UDim2.fromOffset(152, 28)
hudFrame.Position = UDim2.fromOffset(80, 96)
hudFrame.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
hudFrame.BackgroundTransparency = 0.12
hudFrame.Visible = Settings.VirtualHud
hudFrame.Parent = gui
corner(hudFrame, 8)
stroke(hudFrame, Color3.fromRGB(0, 210, 225), 1.2)

local hudLbl = Instance.new("TextLabel")
hudLbl.Size = UDim2.new(1, -10, 1, 0)
hudLbl.Position = UDim2.fromOffset(5, 0)
hudLbl.BackgroundTransparency = 1
hudLbl.Text = "FPS: -- | Ping: -- ms"
hudLbl.TextColor3 = Color3.new(1, 1, 1)
hudLbl.Font = Enum.Font.GothamBold
hudLbl.TextSize = 11
hudLbl.Parent = hudFrame
drag(hudFrame, hudFrame)

local toggleWrap = Instance.new("Frame")
toggleWrap.Size = UDim2.fromOffset(50, 50); toggleWrap.Position = UDim2.fromOffset(18, 84)
toggleWrap.BackgroundColor3 = Color3.fromRGB(16, 17, 22); toggleWrap.Parent = gui
corner(toggleWrap, 25); stroke(toggleWrap, Color3.fromRGB(0, 210, 225), 1.8)

local logoBtn = Instance.new("ImageButton")
logoBtn.Size = UDim2.new(1, -6, 1, -6); logoBtn.Position = UDim2.fromOffset(3, 3)
logoBtn.BackgroundTransparency = 1; logoBtn.ScaleType = Enum.ScaleType.Fit; logoBtn.Parent = toggleWrap
corner(logoBtn, 22); applyLogo(logoBtn)

local main = Instance.new("Frame")
main.Size = UDim2.fromOffset(470, 285); main.Position = UDim2.new(0.5, -235, 0.5, -142)
main.BackgroundColor3 = Color3.fromRGB(14, 15, 19); main.ClipsDescendants = true; main.Parent = gui
corner(main, 11); stroke(main, Color3.fromRGB(0, 210, 225), 1.4)

local top = Instance.new("Frame")
top.Size = UDim2.new(1, 0, 0, 36); top.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
top.BorderSizePixel = 0; top.Parent = main

local topLogo = Instance.new("ImageLabel")
topLogo.Size = UDim2.fromOffset(22, 22); topLogo.Position = UDim2.fromOffset(10, 7)
topLogo.BackgroundTransparency = 1; topLogo.ScaleType = Enum.ScaleType.Fit; topLogo.Parent = top
corner(topLogo, 11); applyLogo(topLogo)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -80, 1, 0); title.Position = UDim2.fromOffset(38, 0)
title.BackgroundTransparency = 1; title.Text = "TamdzHub"; title.TextColor3 = Color3.new(1, 1, 1)
title.TextXAlignment = Enum.TextXAlignment.Left; title.Font = Enum.Font.GothamBold; title.TextSize = 13; title.Parent = top

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(24, 22); close.Position = UDim2.new(1, -31, 0.5, -11)
close.BackgroundColor3 = Color3.fromRGB(205, 65, 80); close.Text = "×"; close.TextColor3 = Color3.new(1, 1, 1)
close.Font = Enum.Font.GothamBold; close.TextSize = 15; close.Parent = top
corner(close, 6)

local side = Instance.new("Frame")
side.Size = UDim2.new(0, 122, 1, -36); side.Position = UDim2.fromOffset(0, 36)
side.BackgroundColor3 = Color3.fromRGB(18, 20, 26); side.BorderSizePixel = 0; side.Parent = main

local sideLogoWrap = Instance.new("Frame")
sideLogoWrap.Size = UDim2.fromOffset(50, 50); sideLogoWrap.Position = UDim2.new(0.5, -25, 0, 10)
sideLogoWrap.BackgroundColor3 = Color3.fromRGB(24, 27, 35); sideLogoWrap.Parent = side
corner(sideLogoWrap, 25); stroke(sideLogoWrap, Color3.fromRGB(0, 210, 225), 1.6)

local sideLogo = Instance.new("ImageLabel")
sideLogo.Size = UDim2.new(1, -4, 1, -4); sideLogo.Position = UDim2.fromOffset(2, 2)
sideLogo.BackgroundTransparency = 1; sideLogo.ScaleType = Enum.ScaleType.Fit; sideLogo.Parent = sideLogoWrap
corner(sideLogo, 23); applyLogo(sideLogo)

local tabHolder = Instance.new("Frame")
tabHolder.Size = UDim2.new(1, -12, 1, -72); tabHolder.Position = UDim2.fromOffset(6, 68)
tabHolder.BackgroundTransparency = 1; tabHolder.Parent = side
Instance.new("UIListLayout", tabHolder).Padding = UDim.new(0, 4)

local contentHolder = Instance.new("Frame")
contentHolder.Size = UDim2.new(1, -134, 1, -48); contentHolder.Position = UDim2.fromOffset(128, 42)
contentHolder.BackgroundColor3 = Color3.fromRGB(24, 27, 35); contentHolder.Parent = main
corner(contentHolder, 9); stroke(contentHolder, Color3.fromRGB(45, 50, 64), 1)

local pages, tabBtns = {}, {}
local function createTab(name)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 28); b.BackgroundColor3 = Color3.fromRGB(34, 39, 50)
    b.BackgroundTransparency = 1; b.Text = "  " .. name; b.TextColor3 = Color3.fromRGB(160, 166, 180)
    b.TextXAlignment = Enum.TextXAlignment.Left; b.Font = Enum.Font.GothamSemibold; b.TextSize = 11; b.Parent = tabHolder
    corner(b, 6)

    local p = Instance.new("Frame")
    p.Size = UDim2.new(1, -12, 1, -12); p.Position = UDim2.fromOffset(6, 6)
    p.BackgroundTransparency = 1; p.Visible = false; p.Parent = contentHolder

    b.MouseButton1Click:Connect(function()
        for _, pg in pairs(pages) do pg.Visible = false end
        for _, tb in pairs(tabBtns) do tb.BackgroundTransparency = 1; tb.TextColor3 = Color3.fromRGB(160, 166, 180) end
        p.Visible = true; b.BackgroundTransparency = 0; b.TextColor3 = Color3.new(1, 1, 1)
    end)

    table.insert(pages, p); table.insert(tabBtns, b)
    return p
end

local function addToggle(parent, y, text, def, cb)
    local st = def or false
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, 0, 0, 32); row.Position = UDim2.fromOffset(0, y)
    row.BackgroundColor3 = Color3.fromRGB(18, 20, 26); row.Text = ""; row.AutoButtonColor = false; row.Parent = parent
    corner(row, 7)
    local s = stroke(row, st and Color3.fromRGB(0, 210, 225) or Color3.fromRGB(45, 50, 64), 1)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -60, 1, 0); lbl.Position = UDim2.fromOffset(8, 0)
    lbl.BackgroundTransparency = 1; lbl.Text = text; lbl.TextColor3 = Color3.new(1, 1, 1)
    lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Font = Enum.Font.GothamSemibold; lbl.TextSize = 11; lbl.Parent = row

    local pill = Instance.new("Frame")
    pill.Size = UDim2.fromOffset(34, 18); pill.Position = UDim2.new(1, -42, 0.5, -9)
    pill.BackgroundColor3 = st and Color3.fromRGB(0, 210, 225) or Color3.fromRGB(55, 60, 75); pill.Parent = row
    corner(pill, 9)

    local dot = Instance.new("Frame")
    dot.Size = UDim2.fromOffset(12, 12); dot.Position = st and UDim2.new(1, -15, 0.5, -6) or UDim2.fromOffset(3, 3)
    dot.BackgroundColor3 = Color3.new(1, 1, 1); dot.Parent = pill
    corner(dot, 6)

    row.MouseButton1Click:Connect(function()
        st = not st
        pill.BackgroundColor3 = st and Color3.fromRGB(0, 210, 225) or Color3.fromRGB(55, 60, 75)
        dot.Position = st and UDim2.new(1, -15, 0.5, -6) or UDim2.fromOffset(3, 3)
        s.Color = st and Color3.fromRGB(0, 210, 225) or Color3.fromRGB(45, 50, 64)
        cb(st)
    end)
    return row
end

-- 1. Thông Tin
local infoPage = createTab("Thông Tin")
local infoLbl = Instance.new("TextLabel")
infoLbl.Size = UDim2.new(1, -6, 1, -6); infoLbl.Position = UDim2.fromOffset(3, 3)
infoLbl.BackgroundTransparency = 1; infoLbl.Text = "TamdzHub\nPlayer: " .. LocalPlayer.Name
infoLbl.TextColor3 = Color3.new(1, 1, 1); infoLbl.TextXAlignment = Enum.TextXAlignment.Left; infoLbl.TextYAlignment = Enum.TextYAlignment.Top
infoLbl.Font = Enum.Font.Gotham; infoLbl.TextSize = 12; infoLbl.Parent = infoPage

-- 2. Blox Fruit
local bfPage = createTab("Blox Fruit")
local registry = {}

local listFrame = Instance.new("ScrollingFrame")
listFrame.Size = UDim2.new(1, 0, 1, -74); listFrame.BackgroundTransparency = 1
listFrame.ScrollBarThickness = 2; listFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y; listFrame.Parent = bfPage
Instance.new("UIListLayout", listFrame).Padding = UDim.new(0, 4)

local function runChecked()
    local n = 0
    for _, item in ipairs(registry) do
        if Settings.CheckedScripts[item.name] then
            n += 1
            task.spawn(function()
                notify("TamdzHub", "Đang chạy: " .. item.name)
                local ok, err = pcall(item.fn)
                notify("TamdzHub", ok and ("Đã chạy: " .. item.name) or tostring(err), not ok)
            end)
        end
    end
    if n == 0 then notify("TamdzHub", "Chưa tích script nào", true) end
end

local function addScript(name, fn)
    local ch = Settings.CheckedScripts[name] == true
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, -4, 0, 28)
    row.BackgroundColor3 = ch and Color3.fromRGB(28, 38, 52) or Color3.fromRGB(18, 20, 26)
    row.Text = ""; row.AutoButtonColor = false; row.Parent = listFrame
    corner(row, 6)
    local s = stroke(row, ch and Color3.fromRGB(0, 210, 225) or Color3.fromRGB(45, 50, 64), 1)

    local box = Instance.new("Frame")
    box.Size = UDim2.fromOffset(16, 16); box.Position = UDim2.new(0, 7, 0.5, -8)
    box.BackgroundColor3 = ch and Color3.fromRGB(0, 210, 225) or Color3.fromRGB(32, 36, 46); box.Parent = row
    corner(box, 4)

    local mark = Instance.new("TextLabel")
    mark.Size = UDim2.new(1, 0, 1, 0); mark.BackgroundTransparency = 1
    mark.Text = ch and "✓" or ""; mark.TextColor3 = Color3.fromRGB(10, 12, 16)
    mark.Font = Enum.Font.GothamBold; mark.TextSize = 12; mark.Parent = box

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -30, 1, 0); lbl.Position = UDim2.fromOffset(28, 0)
    lbl.BackgroundTransparency = 1; lbl.Text = name; lbl.TextColor3 = Color3.new(1, 1, 1)
    lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Font = Enum.Font.GothamSemibold; lbl.TextSize = 11; lbl.Parent = row

    row.MouseButton1Click:Connect(function()
        ch = not ch; Settings.CheckedScripts[name] = ch; saveCfg()
        mark.Text = ch and "✓" or ""
        box.BackgroundColor3 = ch and Color3.fromRGB(0, 210, 225) or Color3.fromRGB(32, 36, 46)
        row.BackgroundColor3 = ch and Color3.fromRGB(28, 38, 52) or Color3.fromRGB(18, 20, 26)
        s.Color = ch and Color3.fromRGB(0, 210, 225) or Color3.fromRGB(45, 50, 64)
    end)
    table.insert(registry, {name = name, fn = fn})
end

addScript("Banana Hub V2", function()
    getgenv().Key = "balalahubisthebest"
    getgenv().__BANANA_SCRIPT_ROUTE = "mainbf"
    loadstring(http_request({Url="https://api.luaw.dev/files/v2/loaders/2fjgshkp97ydh9x546qfax2ytxywuvqx.lua",Method="GET"}).Body)()
end)
addScript("Teddy Hub Main", function()
    loadstring(game:HttpGet("https://raw.githubusercontent.com/teddyhubdev/diepvy/refs/heads/main/TeddyHub.lua"))()
end)
addScript("Teddy Hub Kaitun V4", function()
    repeat task.wait() until game:IsLoaded() and game.Players.LocalPlayer
    getgenv().TeddyHubV4 = {
        ["Account Up Gear"] = {"", ""},
        ["Account Help"] = {"", ""},
        ["Method Upgrade Ghoul V3 "] = "Kill Account Helper ",
        ["Auto Hop FullMoon"] = true,
        ["Auto Join"] = true,
        ["choose Gear"] = "A-B-B",
        ["Auto Change Race"] = {["Enabled"] = false, ["Race"] = {""}},
        ["Webhook"] = {["url"] = "", ["Done Train"] = false, ["Done Trial"] = false}
    }
    loadstring(game:HttpGet("https://raw.githubusercontent.com/teddyhubdev/diepvy/refs/heads/main/TeddyHub-KaitunV4.lua"))()
end)
addScript("Teddy Hub Kaitun Leviathan", function()
    loadstring(game:HttpGet("https://raw.githubusercontent.com/teddyhubdev/diepvy/refs/heads/main/TeddyHub-KaitunLeviathan.luau"))()
end)
addScript("Teddy Hub Kaitun BF", function()
    repeat task.wait() until game:IsLoaded() and game.Players.LocalPlayer
    getgenv().Team = "Pirates"
    getgenv().SettingFarm = {
        ["Fruits"] = {["Fruit"] = {["EatFruitFromStorage"] = false, ["FruitEat"] = {[1] = {"", "", ""}, [2] = {}}}},
        ["White Screen"] = false,
        ["Boost FPS"] = {["FpsBoost"] = true},
        ["Lock Fps"] = {["Enabled"] = false, ["FpsCap"] = 60},
        ["Settings"] = {["TweenSpeed"] =180, ["TripleQuest"] = true, ["AutoAddStats"] = true, ["RedeemCode"] = true, ["Sea2KeyHop"] = true, ["HopIfFoundNearExploiter"] = true, ["Mastery"] = false},
        ["Farm"] = {["Get Items"] = {["FarmPole"] = false, ["FarmItems"] = false, ["CDK"] = true, ["Saber"] = true, ["SoulGuita"] = true, ["SoulGuitaHop"] = true, ["SwanFruitHop"] = true}}
    }
    loadstring(game:HttpGet("https://raw.githubusercontent.com/teddyhubdev/diepvy/refs/heads/main/TeddyHub-kaitunBF.lua"))()
end)
addScript("Secret Quest", function()
    loadstring(game:HttpGet("https://raw.githubusercontent.com/teddyhubdev/diepvy/refs/heads/main/SecretQuest.lua"))()
end)
addScript("Hop Boss", function()
    loadstring(game:HttpGet("https://raw.githubusercontent.com/teddyhubdev/diepvy/refs/heads/main/HopBoss.lua"))()
end)
addScript("Auto Bounty Bluetooth", function()
    loadstring(game:HttpGet("https://raw.githubusercontent.com/teddyhubdev/diepvy/refs/heads/main/TeddyHub-AutoBounty-Ezz"))()
end)
addScript("Auto Pull Lever", function()
    repeat wait() until game:IsLoaded() and game.Players.LocalPlayer
    loadstring(game:HttpGet("https://raw.githubusercontent.com/teddyhubdev/diepvy/refs/heads/main/AutoPullLever.lua"))()
end)

local runBtn = Instance.new("TextButton")
runBtn.Size = UDim2.new(1, 0, 0, 30); runBtn.Position = UDim2.new(0, 0, 1, -68)
runBtn.BackgroundColor3 = Color3.fromRGB(0, 160, 180); runBtn.Text = "Kích hoạt script đã tích"
runBtn.TextColor3 = Color3.new(1, 1, 1); runBtn.Font = Enum.Font.GothamBold; runBtn.TextSize = 11; runBtn.Parent = bfPage
corner(runBtn, 7)
runBtn.MouseButton1Click:Connect(runChecked)

local autoTgl = addToggle(bfPage, 0, "Auto chạy script đã tích", Settings.AutoRunCheckedScripts, function(st)
    Settings.AutoRunCheckedScripts = st; saveCfg()
end)
autoTgl.Position = UDim2.new(0, 0, 1, -33)

-- 3. Virtual (ngay trước Setting)
local virtualPage = createTab("Virtual")

addToggle(virtualPage, 0, "Hiện FPS + Ping ngoài màn hình", Settings.VirtualHud, function(st)
    Settings.VirtualHud = st
    hudFrame.Visible = st
    saveCfg()
end)

local fpsCard = Instance.new("Frame")
fpsCard.Size = UDim2.new(1, 0, 0, 50); fpsCard.Position = UDim2.fromOffset(0, 38)
fpsCard.BackgroundColor3 = Color3.fromRGB(18, 20, 26); fpsCard.Parent = virtualPage
corner(fpsCard, 8); stroke(fpsCard, Color3.fromRGB(0, 210, 225), 1)

local fpsTitle = Instance.new("TextLabel")
fpsTitle.Size = UDim2.new(1, -12, 0, 16); fpsTitle.Position = UDim2.fromOffset(10, 5)
fpsTitle.BackgroundTransparency = 1; fpsTitle.Text = "FPS GAME"; fpsTitle.TextColor3 = Color3.fromRGB(150, 160, 175)
fpsTitle.TextXAlignment = Enum.TextXAlignment.Left; fpsTitle.Font = Enum.Font.GothamBold; fpsTitle.TextSize = 10; fpsTitle.Parent = fpsCard

local fpsVal = Instance.new("TextLabel")
fpsVal.Size = UDim2.new(1, -12, 0, 24); fpsVal.Position = UDim2.fromOffset(10, 22)
fpsVal.BackgroundTransparency = 1; fpsVal.Text = "-- FPS"; fpsVal.TextColor3 = Color3.fromRGB(0, 210, 225)
fpsVal.TextXAlignment = Enum.TextXAlignment.Left; fpsVal.Font = Enum.Font.GothamBold; fpsVal.TextSize = 17; fpsVal.Parent = fpsCard

local pingCard = Instance.new("Frame")
pingCard.Size = UDim2.new(1, 0, 0, 50); pingCard.Position = UDim2.fromOffset(0, 94)
pingCard.BackgroundColor3 = Color3.fromRGB(18, 20, 26); pingCard.Parent = virtualPage
corner(pingCard, 8); stroke(pingCard, Color3.fromRGB(45, 50, 64), 1)

local pingTitle = Instance.new("TextLabel")
pingTitle.Size = UDim2.new(1, -12, 0, 16); pingTitle.Position = UDim2.fromOffset(10, 5)
pingTitle.BackgroundTransparency = 1; pingTitle.Text = "PING GAME"; pingTitle.TextColor3 = Color3.fromRGB(150, 160, 175)
pingTitle.TextXAlignment = Enum.TextXAlignment.Left; pingTitle.Font = Enum.Font.GothamBold; pingTitle.TextSize = 10; pingTitle.Parent = pingCard

local pingVal = Instance.new("TextLabel")
pingVal.Size = UDim2.new(1, -12, 0, 24); pingVal.Position = UDim2.fromOffset(10, 22)
pingVal.BackgroundTransparency = 1; pingVal.Text = "-- ms"; pingVal.TextColor3 = Color3.new(1, 1, 1)
pingVal.TextXAlignment = Enum.TextXAlignment.Left; pingVal.Font = Enum.Font.GothamBold; pingVal.TextSize = 17; pingVal.Parent = pingCard

-- 4. Setting
local settingPage = createTab("Setting")
addToggle(settingPage, 0, "Fix Lag cực mạnh (1 màu)", Settings.UltraFixLag, function(st)
    Settings.UltraFixLag = st; saveCfg()
    if st then applyUltraFixLag() end
end)
addToggle(settingPage, 38, "Fix Lag xóa map (giữ biển + nhân vật)", Settings.DeleteMapKeepSea, function(st)
    Settings.DeleteMapKeepSea = st; saveCfg()
    if st then applyDeleteMapKeepSea() end
end)
addToggle(settingPage, 76, "Auto chạy TamdzHub", Settings.AutoRunTamdzHub, function(st)
    Settings.AutoRunTamdzHub = st; saveCfg()
end)

pages[1].Visible = true
tabBtns[1].BackgroundTransparency = 0; tabBtns[1].TextColor3 = Color3.new(1, 1, 1)

local moved = drag(logoBtn, toggleWrap)
drag(top, main)
logoBtn.MouseButton1Click:Connect(function() if not moved() then main.Visible = not main.Visible end end)
close.MouseButton1Click:Connect(function() main.Visible = false end)

local frames, lastTick = 0, os.clock()
RunService.RenderStepped:Connect(function()
    frames += 1
    local now = os.clock()
    if now - lastTick >= 0.5 then
        local fps = math.floor(frames / (now - lastTick) + 0.5)
        frames = 0
        lastTick = now
        local ping = getPing()
        local count = #Players:GetPlayers()
        local maxP = Players.MaxPlayers

        infoLbl.Text = string.format(
            "TamdzHub\nPlayer: %s\nServer: %d/%d người chơi\nFPS: %d\nPing: %d ms",
            LocalPlayer.Name, count, maxP, fps, ping
        )
        fpsVal.Text = fps .. " FPS"
        pingVal.Text = ping .. " ms"
        hudLbl.Text = string.format("FPS: %d | Ping: %d ms", fps, ping)
    end
end)

task.spawn(function()
    task.wait(0.5)
    if Settings.UltraFixLag then applyUltraFixLag() end
    if Settings.DeleteMapKeepSea then applyDeleteMapKeepSea() end
    if Settings.AutoRunCheckedScripts then runChecked() end
end)
