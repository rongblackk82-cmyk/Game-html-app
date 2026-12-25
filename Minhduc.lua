-- ============================================================
-- MINHDUC HUB V3.2 PRO X DEX EXPLORER
-- Sửa lỗi >200 biến local | Thêm icon khuôn mặt GUI mật khẩu (8443428287)
-- Sửa padding viền trái | Ẩn màu khi bật RGB | Resize đứng im | Lưu cài đặt
-- Pass mặc định: MINHDUCHUB
-- ============================================================

local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")
local LocalPlayer = Players.LocalPlayer

-- ==========================================
-- HỆ THỐNG LƯU CÀI ĐẶT (PERSISTENCE)
-- ==========================================
local SAVE_FILE = "MinhDucHub_Save.json"
local canFileIO = (typeof(writefile) == "function") and (typeof(readfile) == "function") and (typeof(isfile) == "function")

local SaveData = {
    SaveEnabled = false,
    SoundEnabled = true,
    RGBEnabled = true,
    ThemeName = "Emerald",
    SpeedVal = 16,
    JumpVal = 50,
    FovVal = 90,
    FreecamSpeedVal = 50,
    FloatSpeedVal = 0.8,
    MusicId = "",
    MusicVolume = 0.5,
    MusicLooped = true,
    WinW = nil,
    WinH = nil,
    WinX = nil,
    WinY = nil,
}

local function loadSavedData()
    if not canFileIO then return false end
    local ok, exists = pcall(isfile, SAVE_FILE)
    if not ok or not exists then return false end
    local okRead, raw = pcall(readfile, SAVE_FILE)
    if not okRead or not raw or raw == "" then return false end
    local okDec, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
    if okDec and type(decoded) == "table" and decoded.SaveEnabled == true then
        for k, v in pairs(decoded) do
            if SaveData[k] ~= nil or k == "WinW" or k == "WinH" or k == "WinX" or k == "WinY" then
                SaveData[k] = v
            end
        end
        return true
    end
    return false
end

local LoadedFromSave = loadSavedData()

local function writeSaveFile()
    if not canFileIO or not SaveData.SaveEnabled then return end
    pcall(function()
        writefile(SAVE_FILE, HttpService:JSONEncode(SaveData))
    end)
end

local function deleteSaveFile()
    if not canFileIO then return end
    pcall(function()
        if typeof(delfile) == "function" and isfile(SAVE_FILE) then
            delfile(SAVE_FILE)
        else
            writefile(SAVE_FILE, "")
        end
    end)
end

-- ==========================================
-- CẤU HÌNH THEME & ÂM THANH UI
-- ==========================================
local PresetThemes = {
    {Name = "Emerald", C1 = Color3.fromRGB(0, 235, 155), C2 = Color3.fromRGB(0, 170, 255)},
    {Name = "Cyan",    C1 = Color3.fromRGB(0, 210, 255), C2 = Color3.fromRGB(80, 120, 255)},
    {Name = "Purple",  C1 = Color3.fromRGB(180, 90, 255), C2 = Color3.fromRGB(255, 80, 180)},
    {Name = "Crimson", C1 = Color3.fromRGB(255, 75, 95),  C2 = Color3.fromRGB(255, 150, 50)},
}

local function getThemeByName(name)
    for _, t in ipairs(PresetThemes) do
        if t.Name == name then return t end
    end
    return PresetThemes[1]
end

local initTheme = getThemeByName(SaveData.ThemeName)

local Theme = {
    Bg = Color3.fromRGB(11, 12, 18),
    Sidebar = Color3.fromRGB(8, 9, 14),
    Card = Color3.fromRGB(18, 20, 29),
    CardHover = Color3.fromRGB(26, 29, 42),
    Input = Color3.fromRGB(24, 26, 36),
    Text = Color3.fromRGB(240, 244, 255),
    Muted = Color3.fromRGB(140, 148, 168),
    Accent = initTheme.C1,
    Accent2 = initTheme.C2,
    Danger = Color3.fromRGB(235, 65, 80),
    Warning = Color3.fromRGB(255, 195, 45),
}

local SoundEnabled = SaveData.SoundEnabled
local RGBEnabled = SaveData.RGBEnabled
local HubAlive = true
local isResizingGlobal = false

local SoundIds = {
    Click   = "rbxassetid://6895079853",
    Toggle  = "rbxassetid://6042053626",
    Tab     = "rbxassetid://6895079853",
    Success = "rbxassetid://4590662766",
    Error   = "rbxassetid://4590657391",
    Notify  = "rbxassetid://4590662766",
}

local function safeParentGui(gui)
    pcall(function() gui.Parent = CoreGui end)
    if not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end
end

local SoundContainer = Instance.new("Folder")
SoundContainer.Name = "MinhDucHubSounds"
safeParentGui(SoundContainer)

local function playSound(kind, volume, pitch)
    if not SoundEnabled or not HubAlive then return end
    local s = Instance.new("Sound")
    s.SoundId = SoundIds[kind] or SoundIds.Click
    s.Volume = volume or 0.35
    s.PlaybackSpeed = pitch or 1
    s.Parent = SoundContainer
    pcall(function() s:Play() end)
    Debris:AddItem(s, 2.5)
end

local MusicSound = Instance.new("Sound")
MusicSound.Name = "MinhDucMusicPlayer"
MusicSound.Volume = SaveData.MusicVolume
MusicSound.Looped = SaveData.MusicLooped
MusicSound.Parent = SoundContainer

local AllStrokes = {}
local AccentObjects = {}
local function registerStroke(stroke)
    table.insert(AllStrokes, stroke)
end
local function registerAccent(obj, prop)
    table.insert(AccentObjects, {Obj = obj, Prop = prop})
end

local function applyThemeAccent(color1, color2, themeName)
    Theme.Accent = color1
    Theme.Accent2 = color2 or color1
    if themeName then
        SaveData.ThemeName = themeName
        writeSaveFile()
    end
    for _, item in ipairs(AccentObjects) do
        if item.Obj and item.Obj.Parent then
            item.Obj[item.Prop] = color1
        end
    end
    if not RGBEnabled then
        for _, stroke in ipairs(AllStrokes) do
            if stroke and stroke.Parent then
                stroke.Color = color1
            end
        end
    end
end

task.spawn(function()
    local hue = 0
    while HubAlive do
        if RGBEnabled then
            hue = (hue + 0.0025) % 1
            local color = Color3.fromHSV(hue, 0.8, 0.95)
            for i = #AllStrokes, 1, -1 do
                local stroke = AllStrokes[i]
                if stroke and stroke.Parent then
                    stroke.Color = color
                else
                    table.remove(AllStrokes, i)
                end
            end
        end
        task.wait(0.02)
    end
end)

local function addCorner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 8)
    c.Parent = parent
    return c
end

local function addStroke(parent, thickness, useRgb, color, transparency)
    local st = Instance.new("UIStroke")
    st.Thickness = thickness or 1.2
    st.Color = color or Theme.Accent
    st.Transparency = transparency or 0.15
    st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    st.Parent = parent
    if useRgb then registerStroke(st) end
    return st
end

local function addGradient(parent, c1, c2, rotation)
    local g = Instance.new("UIGradient")
    g.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, c1),
        ColorSequenceKeypoint.new(1, c2),
    })
    g.Rotation = rotation or 0
    g.Parent = parent
    return g
end

local function addButtonFX(btn, hoverColor, normalColor, soundKind)
    btn.AutoButtonColor = false
    if normalColor and hoverColor then
        btn.MouseEnter:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.14, Enum.EasingStyle.Quad), {BackgroundColor3 = hoverColor}):Play()
        end)
        btn.MouseLeave:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.14, Enum.EasingStyle.Quad), {BackgroundColor3 = normalColor}):Play()
        end)
    end
    btn.Activated:Connect(function()
        playSound(soundKind or "Click", 0.3, 1.05)
    end)
end

-- ==========================================
-- HỆ THỐNG THÔNG BÁO (MODERN TOAST)
-- ==========================================
local NotifyGui = Instance.new("ScreenGui")
NotifyGui.Name = "HubNotificationSystem"
NotifyGui.ResetOnSpawn = false
safeParentGui(NotifyGui)

local NotifyStack = Instance.new("Frame", NotifyGui)
NotifyStack.Size = UDim2.new(0, 260, 1, -24)
NotifyStack.Position = UDim2.new(1, -274, 0, 12)
NotifyStack.BackgroundTransparency = 1
do
    local NotifyLayout = Instance.new("UIListLayout", NotifyStack)
    NotifyLayout.Padding = UDim.new(0, 8)
    NotifyLayout.VerticalAlignment = Enum.VerticalAlignment.Top
    NotifyLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
end

local function createNotification(text, kind)
    playSound(kind == "error" and "Error" or "Notify", 0.28, kind == "error" and 0.95 or 1.1)

    local accent = Theme.Accent
    local icon = "🔔"
    if kind == "error" then accent = Theme.Danger; icon = "⚠️"
    elseif kind == "info" then accent = Theme.Accent2; icon = "ℹ️" end

    local holder = Instance.new("Frame", NotifyStack)
    holder.Size = UDim2.new(1, 0, 0, 50)
    holder.BackgroundTransparency = 1

    local card = Instance.new("Frame", holder)
    card.Size = UDim2.new(1, 0, 1, 0)
    card.Position = UDim2.new(1, 30, 0, 0)
    card.BackgroundColor3 = Theme.Bg
    card.BackgroundTransparency = 0.08
    card.BorderSizePixel = 0
    addCorner(card, 10)
    addStroke(card, 1.3, kind ~= "error", accent, 0.2)

    local bar = Instance.new("Frame", card)
    bar.Size = UDim2.new(0, 3, 1, -14)
    bar.Position = UDim2.new(0, 6, 0, 7)
    bar.BackgroundColor3 = accent
    bar.BorderSizePixel = 0
    addCorner(bar, 2)

    local iconLabel = Instance.new("TextLabel", card)
    iconLabel.Size = UDim2.new(0, 26, 1, 0)
    iconLabel.Position = UDim2.new(0, 13, 0, 0)
    iconLabel.BackgroundTransparency = 1
    iconLabel.Font = Enum.Font.GothamBold
    iconLabel.TextSize = 15
    iconLabel.TextColor3 = accent
    iconLabel.Text = icon

    local notifyText = Instance.new("TextLabel", card)
    notifyText.Size = UDim2.new(1, -46, 1, -6)
    notifyText.Position = UDim2.new(0, 40, 0, 3)
    notifyText.BackgroundTransparency = 1
    notifyText.Font = Enum.Font.GothamMedium
    notifyText.TextSize = 11
    notifyText.TextColor3 = Theme.Text
    notifyText.TextXAlignment = Enum.TextXAlignment.Left
    notifyText.TextWrapped = true
    notifyText.Text = text

    TweenService:Create(card, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Position = UDim2.new(0, 0, 0, 0)
    }):Play()

    task.delay(3.2, function()
        if not card or not card.Parent then return end
        local t = TweenService:Create(card, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            Position = UDim2.new(1, 30, 0, 0)
        })
        t:Play()
        t.Completed:Connect(function()
            if holder then holder:Destroy() end
        end)
    end)
end

-- ==========================================
-- PANEL ĐĂNG NHẬP (CÓ ICON KHUÔN MẶT 8443428287) & CHỌN THIẾT BỊ
-- ==========================================
local PassGui = Instance.new("ScreenGui")
PassGui.Name = "AdminLoginGUI"
PassGui.ResetOnSpawn = false
PassGui.Enabled = false
safeParentGui(PassGui)

local PassFrame = Instance.new("Frame", PassGui)
PassFrame.Size = UDim2.new(0, 290, 0, 218)
PassFrame.Position = UDim2.new(0.5, -145, 0.5, -109)
PassFrame.BackgroundColor3 = Theme.Bg
PassFrame.BorderSizePixel = 0
addCorner(PassFrame, 14)
local PassStroke = addStroke(PassFrame, 1.8, false, Theme.Accent, 0.1)

local PassInput, SubmitBtn, DeviceFrame, PcBtn, MobileBtn
do
    local PassFaceIcon = Instance.new("ImageLabel", PassFrame)
    PassFaceIcon.Name = "FaceIcon"
    PassFaceIcon.Size = UDim2.new(0, 56, 0, 56)
    PassFaceIcon.Position = UDim2.new(0.5, -28, 0, 14)
    PassFaceIcon.BackgroundColor3 = Theme.Card
    PassFaceIcon.BorderSizePixel = 0
    PassFaceIcon.Image = "rbxassetid://8443428287"
    PassFaceIcon.ScaleType = Enum.ScaleType.Crop
    addCorner(PassFaceIcon, 28)
    addStroke(PassFaceIcon, 1.6, true, Theme.Accent, 0.15)

    local PassTitle = Instance.new("TextLabel", PassFrame)
    PassTitle.Size = UDim2.new(1, 0, 0, 24)
    PassTitle.Position = UDim2.new(0, 0, 0, 76)
    PassTitle.BackgroundTransparency = 1
    PassTitle.Font = Enum.Font.GothamBlack
    PassTitle.TextColor3 = Theme.Text
    PassTitle.TextSize = 14
    PassTitle.Text = "🔐 XÁC THỰC MINHDUC HUB"

    local PassSub = Instance.new("TextLabel", PassFrame)
    PassSub.Size = UDim2.new(1, 0, 0, 16)
    PassSub.Position = UDim2.new(0, 0, 0, 100)
    PassSub.BackgroundTransparency = 1
    PassSub.Font = Enum.Font.Gotham
    PassSub.TextColor3 = Theme.Muted
    PassSub.TextSize = 10
    PassSub.Text = "Nhập mật khẩu truy cập để tiếp tục"

    PassInput = Instance.new("TextBox", PassFrame)
    PassInput.Size = UDim2.new(0.86, 0, 0, 36)
    PassInput.Position = UDim2.new(0.07, 0, 0, 124)
    PassInput.BackgroundColor3 = Theme.Input
    PassInput.TextColor3 = Theme.Text
    PassInput.PlaceholderColor3 = Theme.Muted
    PassInput.Font = Enum.Font.GothamMedium
    PassInput.TextSize = 12
    PassInput.PlaceholderText = "Nhập mật khẩu..."
    PassInput.Text = ""
    addCorner(PassInput, 8)
    addStroke(PassInput, 1, false, Color3.fromRGB(50, 56, 75), 0.3)

    SubmitBtn = Instance.new("TextButton", PassFrame)
    SubmitBtn.Size = UDim2.new(0.86, 0, 0, 36)
    SubmitBtn.Position = UDim2.new(0.07, 0, 0, 168)
    SubmitBtn.BackgroundColor3 = Color3.fromRGB(0, 145, 220)
    SubmitBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    SubmitBtn.Font = Enum.Font.GothamBold
    SubmitBtn.TextSize = 12
    SubmitBtn.Text = "XÁC NHẬN ĐĂNG NHẬP"
    addCorner(SubmitBtn, 8)
    addGradient(SubmitBtn, Color3.fromRGB(0, 190, 145), Color3.fromRGB(0, 140, 240), 0)
    addButtonFX(SubmitBtn, nil, nil, "Click")

    DeviceFrame = Instance.new("Frame", PassGui)
    DeviceFrame.Size = UDim2.new(0, 300, 0, 145)
    DeviceFrame.Position = UDim2.new(0.5, -150, 0.5, -72)
    DeviceFrame.BackgroundColor3 = Theme.Bg
    DeviceFrame.BorderSizePixel = 0
    DeviceFrame.Visible = false
    addCorner(DeviceFrame, 14)
    addStroke(DeviceFrame, 1.8, true)

    local DeviceTitle = Instance.new("TextLabel", DeviceFrame)
    DeviceTitle.Size = UDim2.new(1, 0, 0, 42)
    DeviceTitle.BackgroundTransparency = 1
    DeviceTitle.Font = Enum.Font.GothamBlack
    DeviceTitle.TextColor3 = Theme.Text
    DeviceTitle.TextSize = 14
    DeviceTitle.Text = "CHỌN GIAO DIỆN THIẾT BỊ"

    PcBtn = Instance.new("TextButton", DeviceFrame)
    PcBtn.Size = UDim2.new(0.42, 0, 0, 56)
    PcBtn.Position = UDim2.new(0.06, 0, 0.42, 0)
    PcBtn.BackgroundColor3 = Theme.Card
    PcBtn.TextColor3 = Theme.Text
    PcBtn.Font = Enum.Font.GothamBold
    PcBtn.TextSize = 12
    PcBtn.Text = "💻 MÁY TÍNH\n(490 x 315)"
    addCorner(PcBtn, 10)
    addStroke(PcBtn, 1.2, false, Theme.Accent2, 0.3)
    addButtonFX(PcBtn, Theme.CardHover, Theme.Card, "Success")

    MobileBtn = Instance.new("TextButton", DeviceFrame)
    MobileBtn.Size = UDim2.new(0.42, 0, 0, 56)
    MobileBtn.Position = UDim2.new(0.52, 0, 0.42, 0)
    MobileBtn.BackgroundColor3 = Theme.Card
    MobileBtn.TextColor3 = Theme.Accent
    MobileBtn.Font = Enum.Font.GothamBold
    MobileBtn.TextSize = 12
    MobileBtn.Text = "📱 DI ĐỘNG\n(350 x 240)"
    addCorner(MobileBtn, 10)
    addStroke(MobileBtn, 1.2, false, Theme.Accent, 0.3)
    addButtonFX(MobileBtn, Theme.CardHover, Theme.Card, "Success")
end

-- ==========================================
-- LOADING SCREEN
-- ==========================================
do
    local LoadingGui = Instance.new("ScreenGui")
    LoadingGui.Name = "MinhDucHubLoading"
    LoadingGui.ResetOnSpawn = false
    safeParentGui(LoadingGui)

    local LoadingFrame = Instance.new("Frame", LoadingGui)
    LoadingFrame.Size = UDim2.new(0, 310, 0, 145)
    LoadingFrame.Position = UDim2.new(0.5, -155, 0.5, -72)
    LoadingFrame.BackgroundColor3 = Theme.Bg
    LoadingFrame.BorderSizePixel = 0
    addCorner(LoadingFrame, 14)
    addStroke(LoadingFrame, 1.8, true)

    local LoadingTitle = Instance.new("TextLabel", LoadingFrame)
    LoadingTitle.Size = UDim2.new(1, 0, 0, 36)
    LoadingTitle.Position = UDim2.new(0, 0, 0, 14)
    LoadingTitle.BackgroundTransparency = 1
    LoadingTitle.Font = Enum.Font.GothamBlack
    LoadingTitle.TextColor3 = Theme.Text
    LoadingTitle.TextSize = 18
    LoadingTitle.Text = "MINHDUC HUB V3.2"
    addGradient(LoadingTitle, Theme.Accent, Theme.Accent2, 0)

    local LoadingSub = Instance.new("TextLabel", LoadingFrame)
    LoadingSub.Size = UDim2.new(1, 0, 0, 20)
    LoadingSub.Position = UDim2.new(0, 0, 0, 52)
    LoadingSub.BackgroundTransparency = 1
    LoadingSub.Font = Enum.Font.GothamMedium
    LoadingSub.TextColor3 = Theme.Muted
    LoadingSub.TextSize = 11
    LoadingSub.Text = "Đang khởi tạo hệ thống..."

    local BarBackground = Instance.new("Frame", LoadingFrame)
    BarBackground.Size = UDim2.new(0.84, 0, 0, 10)
    BarBackground.Position = UDim2.new(0.08, 0, 0.72, 0)
    BarBackground.BackgroundColor3 = Theme.Input
    BarBackground.BorderSizePixel = 0
    addCorner(BarBackground, 5)

    local BarFill = Instance.new("Frame", BarBackground)
    BarFill.Size = UDim2.new(0, 0, 1, 0)
    BarFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    BarFill.BorderSizePixel = 0
    addCorner(BarFill, 5)
    addGradient(BarFill, Theme.Accent, Theme.Accent2, 0)

    task.spawn(function()
        local steps = {
            {pct = 25, msg = "Đang nạp giao diện Dark Glass..."},
            {pct = 55, msg = "Đang khởi tạo âm thanh & trình phát nhạc..."},
            {pct = 82, msg = LoadedFromSave and "Đang khôi phục tiến trình đã lưu..." or "Đang tích hợp DEX Explorer Pro..."},
            {pct = 100, msg = "Hoàn tất! Đang mở đăng nhập..."},
        }
        for i = 1, 100 do
            for _, s in ipairs(steps) do
                if i <= s.pct then
                    LoadingSub.Text = s.msg .. " (" .. i .. "%)"
                    break
                end
            end
            TweenService:Create(BarFill, TweenInfo.new(0.02, Enum.EasingStyle.Linear), {
                Size = UDim2.new(i / 100, 0, 1, 0)
            }):Play()
            task.wait(0.014)
        end
        task.wait(0.15)
        LoadingGui:Destroy()
        PassGui.Enabled = true
    end)
end

-- ==========================================
-- MAIN GUI
-- ==========================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "ModernDashboardHUB"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Enabled = false
safeParentGui(ScreenGui)

local SelectionHighlight = Instance.new("Highlight")
SelectionHighlight.Name = "DexSelectionHighlight"
SelectionHighlight.FillColor = Color3.fromRGB(0, 180, 255)
SelectionHighlight.FillTransparency = 0.5
SelectionHighlight.OutlineColor = Color3.fromRGB(0, 255, 170)
SelectionHighlight.OutlineTransparency = 0
SelectionHighlight.Enabled = false
SelectionHighlight.Parent = ScreenGui

local ToggleButton = Instance.new("ImageButton")
ToggleButton.Name = "HUBToggle"
ToggleButton.Size = UDim2.new(0, 50, 0, 50)
ToggleButton.Position = UDim2.new(0, 16, 0, 16)
ToggleButton.BackgroundColor3 = Theme.Bg
ToggleButton.BackgroundTransparency = 0.08
ToggleButton.Image = "rbxassetid://5771949440"
ToggleButton.Parent = ScreenGui
addCorner(ToggleButton, 25)
addStroke(ToggleButton, 2, true)

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.BackgroundColor3 = Theme.Bg
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Visible = false
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui
addCorner(MainFrame, 12)
addStroke(MainFrame, 2, true)

do
    local MainBackgroundImage = Instance.new("ImageLabel", MainFrame)
    MainBackgroundImage.Name = "BackgroundImage"
    MainBackgroundImage.Size = UDim2.new(1, 0, 1, 0)
    MainBackgroundImage.Image = "rbxassetid://13314371732"
    MainBackgroundImage.ImageTransparency = 0.84
    MainBackgroundImage.ScaleType = Enum.ScaleType.Crop
    MainBackgroundImage.BackgroundTransparency = 1
    MainBackgroundImage.ZIndex = 0
end

local SideBar = Instance.new("Frame", MainFrame)
SideBar.Name = "SideBar"
SideBar.Size = UDim2.new(0, 122, 1, 0)
SideBar.BackgroundColor3 = Theme.Sidebar
SideBar.BackgroundTransparency = 0.12
SideBar.BorderSizePixel = 0
SideBar.ZIndex = 2
addCorner(SideBar, 12)

local FpsLabel, PlayersLabel, TabContainer
do
    local SmoothPatch = Instance.new("Frame", SideBar)
    SmoothPatch.Size = UDim2.new(0, 14, 1, 0)
    SmoothPatch.Position = UDim2.new(1, -14, 0, 0)
    SmoothPatch.BackgroundColor3 = Theme.Sidebar
    SmoothPatch.BackgroundTransparency = 0.12
    SmoothPatch.BorderSizePixel = 0
    SmoothPatch.ZIndex = 2

    local SideDivider = Instance.new("Frame", SideBar)
    SideDivider.Size = UDim2.new(0, 1, 1, -16)
    SideDivider.Position = UDim2.new(1, -1, 0, 8)
    SideDivider.BackgroundColor3 = Color3.fromRGB(45, 50, 70)
    SideDivider.BackgroundTransparency = 0.4
    SideDivider.BorderSizePixel = 0
    SideDivider.ZIndex = 3

    local BrandLabel = Instance.new("TextLabel", SideBar)
    BrandLabel.Size = UDim2.new(1, -10, 0, 26)
    BrandLabel.Position = UDim2.new(0, 8, 0, 8)
    BrandLabel.BackgroundTransparency = 1
    BrandLabel.Font = Enum.Font.GothamBlack
    BrandLabel.TextColor3 = Theme.Accent
    BrandLabel.TextSize = 13
    BrandLabel.TextXAlignment = Enum.TextXAlignment.Left
    BrandLabel.Text = "MINHDUC HUB"
    BrandLabel.ZIndex = 3
    registerAccent(BrandLabel, "TextColor3")

    local SubBrand = Instance.new("TextLabel", SideBar)
    SubBrand.Size = UDim2.new(1, -10, 0, 14)
    SubBrand.Position = UDim2.new(0, 8, 0, 29)
    SubBrand.BackgroundTransparency = 1
    SubBrand.Font = Enum.Font.GothamMedium
    SubBrand.TextColor3 = Theme.Muted
    SubBrand.TextSize = 9
    SubBrand.TextXAlignment = Enum.TextXAlignment.Left
    SubBrand.Text = "v3.2 • Pro Edition"
    SubBrand.ZIndex = 3

    local InfoStatsFrame = Instance.new("Frame", SideBar)
    InfoStatsFrame.Size = UDim2.new(1, -14, 0, 44)
    InfoStatsFrame.Position = UDim2.new(0, 7, 0, 46)
    InfoStatsFrame.BackgroundColor3 = Theme.Card
    InfoStatsFrame.BackgroundTransparency = 0.15
    InfoStatsFrame.ZIndex = 3
    addCorner(InfoStatsFrame, 8)
    addStroke(InfoStatsFrame, 1, true, nil, 0.35)

    FpsLabel = Instance.new("TextLabel", InfoStatsFrame)
    FpsLabel.Size = UDim2.new(1, -10, 0, 18)
    FpsLabel.Position = UDim2.new(0, 8, 0, 4)
    FpsLabel.BackgroundTransparency = 1
    FpsLabel.Font = Enum.Font.GothamBold
    FpsLabel.TextSize = 10
    FpsLabel.TextColor3 = Theme.Accent
    FpsLabel.TextXAlignment = Enum.TextXAlignment.Left
    FpsLabel.Text = "⚡ FPS: 60"
    FpsLabel.ZIndex = 4
    registerAccent(FpsLabel, "TextColor3")

    PlayersLabel = Instance.new("TextLabel", InfoStatsFrame)
    PlayersLabel.Size = UDim2.new(1, -10, 0, 18)
    PlayersLabel.Position = UDim2.new(0, 8, 0, 22)
    PlayersLabel.BackgroundTransparency = 1
    PlayersLabel.Font = Enum.Font.GothamBold
    PlayersLabel.TextSize = 10
    PlayersLabel.TextColor3 = Theme.Warning
    PlayersLabel.TextXAlignment = Enum.TextXAlignment.Left
    PlayersLabel.Text = "👥 Online: 1/1"
    PlayersLabel.ZIndex = 4

    TabContainer = Instance.new("ScrollingFrame", SideBar)
    TabContainer.Size = UDim2.new(1, -12, 1, -102)
    TabContainer.Position = UDim2.new(0, 6, 0, 96)
    TabContainer.BackgroundTransparency = 1
    TabContainer.BorderSizePixel = 0
    TabContainer.ScrollBarThickness = 2
    TabContainer.AutomaticCanvasSize = Enum.AutomaticSize.Y
    TabContainer.CanvasSize = UDim2.new(0, 0, 0, 0)
    TabContainer.ZIndex = 3
    local TabListLayout = Instance.new("UIListLayout", TabContainer)
    TabListLayout.Padding = UDim.new(0, 4)
end

local TopHeader = Instance.new("Frame", MainFrame)
TopHeader.Size = UDim2.new(1, -132, 0, 28)
TopHeader.Position = UDim2.new(0, 128, 0, 6)
TopHeader.BackgroundTransparency = 1
TopHeader.ZIndex = 3

local HeaderTitle = Instance.new("TextLabel", TopHeader)
HeaderTitle.Size = UDim2.new(1, -40, 1, 0)
HeaderTitle.Position = UDim2.new(0, 4, 0, 0)
HeaderTitle.BackgroundTransparency = 1
HeaderTitle.Font = Enum.Font.GothamBold
HeaderTitle.TextSize = 12
HeaderTitle.TextColor3 = Theme.Text
HeaderTitle.TextXAlignment = Enum.TextXAlignment.Left
HeaderTitle.Text = "🚀 Di Chuyển & Vật Lý"
HeaderTitle.ZIndex = 3

do
    local MinBtn = Instance.new("TextButton", TopHeader)
    MinBtn.Size = UDim2.new(0, 24, 0, 24)
    MinBtn.Position = UDim2.new(1, -28, 0.5, -12)
    MinBtn.BackgroundColor3 = Theme.Card
    MinBtn.TextColor3 = Theme.Muted
    MinBtn.Font = Enum.Font.GothamBold
    MinBtn.TextSize = 13
    MinBtn.Text = "—"
    MinBtn.ZIndex = 4
    addCorner(MinBtn, 6)
    addButtonFX(MinBtn, Theme.CardHover, Theme.Card, "Click")
    MinBtn.Activated:Connect(function()
        MainFrame.Visible = false
    end)
end

local ContentArea = Instance.new("Frame", MainFrame)
ContentArea.Name = "ContentArea"
ContentArea.Size = UDim2.new(1, -134, 1, -46)
ContentArea.Position = UDim2.new(0, 128, 0, 36)
ContentArea.BackgroundTransparency = 1
ContentArea.ZIndex = 2

local function makeScrollContainer()
    local sf = Instance.new("ScrollingFrame", ContentArea)
    sf.Size = UDim2.new(1, 0, 1, 0)
    sf.BackgroundTransparency = 1
    sf.BorderSizePixel = 0
    sf.ScrollBarThickness = 3
    sf.ScrollBarImageColor3 = Theme.Accent
    sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
    sf.CanvasSize = UDim2.new(0, 0, 0, 0)
    sf.Visible = false

    local layout = Instance.new("UIListLayout", sf)
    layout.Padding = UDim.new(0, 7)
    layout.SortOrder = Enum.SortOrder.LayoutOrder

    local pad = Instance.new("UIPadding", sf)
    pad.PaddingLeft = UDim.new(0, 4)
    pad.PaddingTop = UDim.new(0, 4)
    pad.PaddingRight = UDim.new(0, 8)
    pad.PaddingBottom = UDim.new(0, 8)

    registerAccent(sf, "ScrollBarImageColor3")
    return sf
end

local Container1 = makeScrollContainer()
Container1.Visible = true
local Container2 = makeScrollContainer()
local ContainerMusic = makeScrollContainer()
local ContainerWorld = Instance.new("Frame", ContentArea)
ContainerWorld.Size = UDim2.new(1, 0, 1, 0)
ContainerWorld.BackgroundTransparency = 1
ContainerWorld.Visible = false
local ContainerSettings = makeScrollContainer()

-- ==========================================
-- DEX EXPLORER (TAB WORLD)
-- ==========================================
local StopCameraView, PlayDexLoadingAnimation, RenderFolder
do
    local DexMain = Instance.new("Frame", ContainerWorld)
    DexMain.Size = UDim2.new(1, 0, 1, 0)
    DexMain.BackgroundTransparency = 1

    local DexTitleBar = Instance.new("Frame", DexMain)
    DexTitleBar.Size = UDim2.new(1, 0, 0, 26)
    DexTitleBar.BackgroundColor3 = Theme.Card
    DexTitleBar.BorderSizePixel = 0
    addCorner(DexTitleBar, 8)

    local PathText = Instance.new("TextLabel", DexTitleBar)
    PathText.Size = UDim2.new(1, -14, 1, 0)
    PathText.Position = UDim2.new(0, 10, 0, 0)
    PathText.BackgroundTransparency = 1
    PathText.Text = "📁 game"
    PathText.TextColor3 = Theme.Text
    PathText.Font = Enum.Font.GothamBold
    PathText.TextSize = 11
    PathText.TextTruncate = Enum.TextTruncate.AtEnd
    PathText.TextXAlignment = Enum.TextXAlignment.Left

    local BackBtn = Instance.new("TextButton", DexMain)
    BackBtn.Size = UDim2.new(0, 66, 0, 26)
    BackBtn.Position = UDim2.new(0, 0, 0, 32)
    BackBtn.BackgroundColor3 = Theme.Card
    BackBtn.TextColor3 = Theme.Text
    BackBtn.Text = "⬅ Trở về"
    BackBtn.Font = Enum.Font.GothamBold
    BackBtn.TextSize = 10
    addCorner(BackBtn, 6)
    addButtonFX(BackBtn, Theme.CardHover, Theme.Card, "Click")

    local SearchBox = Instance.new("TextBox", DexMain)
    SearchBox.Size = UDim2.new(1, -72, 0, 26)
    SearchBox.Position = UDim2.new(0, 72, 0, 32)
    SearchBox.BackgroundColor3 = Theme.Input
    SearchBox.TextColor3 = Theme.Text
    SearchBox.Text = ""
    SearchBox.PlaceholderText = "🔍 Tìm tên object..."
    SearchBox.PlaceholderColor3 = Theme.Muted
    SearchBox.Font = Enum.Font.Gotham
    SearchBox.TextSize = 11
    SearchBox.ClearTextOnFocus = false
    addCorner(SearchBox, 6)

    local ScrollList = Instance.new("ScrollingFrame", DexMain)
    ScrollList.Size = UDim2.new(1, 0, 1, -96)
    ScrollList.Position = UDim2.new(0, 0, 0, 64)
    ScrollList.BackgroundColor3 = Color3.fromRGB(9, 10, 14)
    ScrollList.BackgroundTransparency = 0.4
    ScrollList.BorderSizePixel = 0
    ScrollList.CanvasSize = UDim2.new(0, 0, 0, 0)
    ScrollList.ScrollBarThickness = 3
    ScrollList.ScrollBarImageColor3 = Theme.Accent
    ScrollList.AutomaticCanvasSize = Enum.AutomaticSize.Y
    addCorner(ScrollList, 8)
    local UIListDex = Instance.new("UIListLayout", ScrollList)
    UIListDex.SortOrder = Enum.SortOrder.LayoutOrder
    UIListDex.Padding = UDim.new(0, 3)

    local ActionFrame = Instance.new("Frame", DexMain)
    ActionFrame.Size = UDim2.new(1, 0, 0, 26)
    ActionFrame.Position = UDim2.new(0, 0, 1, -26)
    ActionFrame.BackgroundTransparency = 1
    local UIListAction = Instance.new("UIListLayout", ActionFrame)
    UIListAction.FillDirection = Enum.FillDirection.Horizontal
    UIListAction.Padding = UDim.new(0, 4)

    local function createActionButton(text, color, widthScale)
        local btn = Instance.new("TextButton", ActionFrame)
        btn.Size = UDim2.new(widthScale, -3, 1, 0)
        btn.BackgroundColor3 = color
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.Text = text
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 10
        btn.Visible = false
        addCorner(btn, 6)
        addButtonFX(btn, nil, nil, "Click")
        return btn
    end

    local BtnCopyName = createActionButton("⭐ Copy", Color3.fromRGB(195, 130, 0), 0.25)
    local BtnDelete   = createActionButton("🗑 Xóa", Color3.fromRGB(175, 48, 55), 0.22)
    local BtnTP       = createActionButton("⚡ TP", Color3.fromRGB(0, 135, 215), 0.23)
    local BtnView     = createActionButton("🎥 Cam", Color3.fromRGB(0, 165, 110), 0.30)

    local DexLoadingFrame = Instance.new("Frame", ContainerWorld)
    DexLoadingFrame.Size = UDim2.new(1, 0, 1, 0)
    DexLoadingFrame.BackgroundColor3 = Theme.Bg
    DexLoadingFrame.BackgroundTransparency = 0.15
    DexLoadingFrame.ZIndex = 10
    DexLoadingFrame.Visible = false
    addCorner(DexLoadingFrame, 10)

    local DexLoadingText = Instance.new("TextLabel", DexLoadingFrame)
    DexLoadingText.Size = UDim2.new(1, 0, 0, 26)
    DexLoadingText.Position = UDim2.new(0, 0, 0.4, 0)
    DexLoadingText.BackgroundTransparency = 1
    DexLoadingText.Text = "Đang tải cấu trúc..."
    DexLoadingText.TextColor3 = Theme.Text
    DexLoadingText.Font = Enum.Font.GothamBold
    DexLoadingText.TextSize = 12
    DexLoadingText.ZIndex = 11

    local DexLoadingBarBg = Instance.new("Frame", DexLoadingFrame)
    DexLoadingBarBg.Size = UDim2.new(0.6, 0, 0, 6)
    DexLoadingBarBg.Position = UDim2.new(0.2, 0, 0.56, 0)
    DexLoadingBarBg.BackgroundColor3 = Theme.Input
    DexLoadingBarBg.BorderSizePixel = 0
    DexLoadingBarBg.ZIndex = 11
    addCorner(DexLoadingBarBg, 3)

    local DexLoadingBarFill = Instance.new("Frame", DexLoadingBarBg)
    DexLoadingBarFill.Size = UDim2.new(0, 0, 1, 0)
    DexLoadingBarFill.BackgroundColor3 = Theme.Accent
    DexLoadingBarFill.BorderSizePixel = 0
    DexLoadingBarFill.ZIndex = 12
    addCorner(DexLoadingBarFill, 3)
    registerAccent(DexLoadingBarFill, "BackgroundColor3")

    PlayDexLoadingAnimation = function(text, callback)
        DexLoadingText.Text = text or "Đang tải dữ liệu..."
        DexLoadingFrame.Visible = true
        DexLoadingBarFill.Size = UDim2.new(0, 0, 1, 0)
        local tween = TweenService:Create(DexLoadingBarFill, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(1, 0, 1, 0)})
        tween:Play()
        tween.Completed:Connect(function()
            DexLoadingFrame.Visible = false
            if callback then callback() end
        end)
    end

    local CurrentFolder = game
    local SelectedObject, SelectedBtn = nil, nil
    local IsViewingCam = false
    local ChildAddedConn, ChildRemovedConn = nil, nil
    local CamConn, TouchConnStart, TouchConnMove, TouchConnEnd, MouseConnWheel = nil, nil, nil, nil, nil
    local CamAngleX, CamAngleY, CamDistance = 0, 0, 12

    local function GetObjectCFrame(obj)
        if not obj then return nil end
        if obj:IsA("BasePart") then return obj.CFrame end
        if obj:IsA("Model") then
            if obj.PrimaryPart then return obj.PrimaryPart.CFrame end
            local p = obj:FindFirstChildOfClass("BasePart") or obj:FindFirstChildWhichIsA("BasePart", true)
            if p then return p.CFrame end
        end
        if obj:IsA("Tool") or obj:IsA("Accoutrement") then
            local handle = obj:FindFirstChild("Handle")
            if handle and handle:IsA("BasePart") then return handle.CFrame end
        end
        local d = obj:FindFirstChildWhichIsA("BasePart", true)
        return d and d.CFrame or nil
    end

    local function HighlightObject(obj)
        if obj and (obj:IsA("BasePart") or obj:IsA("Model") or obj:IsA("Tool")) then
            SelectionHighlight.Adornee = obj
            SelectionHighlight.Enabled = true
        else
            SelectionHighlight.Adornee = nil
            SelectionHighlight.Enabled = false
        end
    end

    local function UpdateActionButtons(obj)
        BtnCopyName.Visible = false; BtnDelete.Visible = false
        BtnTP.Visible = false; BtnView.Visible = false
        if not obj then HighlightObject(nil) return end
        HighlightObject(obj)
        local isService = obj:IsA("DataModel") or obj:IsA("Workspace") or obj == Players or obj == Lighting or obj == game:GetService("ReplicatedStorage")
        BtnCopyName.Visible = true
        BtnDelete.Visible = not isService
        if not isService and GetObjectCFrame(obj) then
            BtnTP.Visible = true
            BtnView.Visible = true
        end
    end

    local function CreateItemRow(child)
        if child.Name == "ModernDashboardHUB" or child.Name == "MinhDucHubSounds" or child == SelectionHighlight then return nil end
        local row = Instance.new("Frame")
        row.Name = pcall(function() return child:GetDebugId() end) and child:GetDebugId() or child.Name
        row.Size = UDim2.new(1, -4, 0, 27)
        row.BackgroundColor3 = (SelectedObject == child) and Color3.fromRGB(0, 110, 210) or Theme.Card
        row.BorderSizePixel = 0
        row.LayoutOrder = 100
        row.Parent = ScrollList
        addCorner(row, 6)

        local selectBtn = Instance.new("TextButton", row)
        selectBtn.Size = UDim2.new(0.76, 0, 1, 0)
        selectBtn.BackgroundTransparency = 1
        selectBtn.TextColor3 = Theme.Text
        selectBtn.TextXAlignment = Enum.TextXAlignment.Left
        selectBtn.Font = Enum.Font.GothamMedium
        selectBtn.TextSize = 10
        selectBtn.TextTruncate = Enum.TextTruncate.AtEnd

        local hasChildren = #child:GetChildren() > 0
        selectBtn.Text = "  " .. (hasChildren and "📂 " or "📄 ") .. child.Name .. " [" .. child.ClassName .. "]"

        selectBtn.Activated:Connect(function()
            playSound("Click", 0.25, 1.15)
            if SelectedBtn and SelectedBtn.Parent then SelectedBtn.BackgroundColor3 = Theme.Card end
            SelectedObject = child
            SelectedBtn = row
            row.BackgroundColor3 = Color3.fromRGB(0, 110, 210)
            UpdateActionButtons(child)
        end)

        if hasChildren then
            local openBtn = Instance.new("TextButton", row)
            openBtn.Size = UDim2.new(0, 46, 0, 20)
            openBtn.Position = UDim2.new(1, -50, 0.5, -10)
            openBtn.BackgroundColor3 = Color3.fromRGB(0, 155, 115)
            openBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
            openBtn.Text = "Vào ➔"
            openBtn.Font = Enum.Font.GothamBold
            openBtn.TextSize = 9
            addCorner(openBtn, 5)
            addButtonFX(openBtn, Color3.fromRGB(0, 185, 135), Color3.fromRGB(0, 155, 115), "Click")
            openBtn.Activated:Connect(function()
                PlayDexLoadingAnimation("Đang tải thư mục...", function()
                    RenderFolder(child)
                end)
            end)
        end
        return row
    end

    RenderFolder = function(targetParent)
        CurrentFolder = targetParent
        PathText.Text = "📁 " .. targetParent:GetFullName()
        if ChildAddedConn then ChildAddedConn:Disconnect() end
        if ChildRemovedConn then ChildRemovedConn:Disconnect() end
        for _, item in ipairs(ScrollList:GetChildren()) do
            if item:IsA("Frame") or item:IsA("TextButton") then item:Destroy() end
        end
        for _, child in ipairs(targetParent:GetChildren()) do
            CreateItemRow(child)
        end
        UpdateActionButtons(SelectedObject)
        ChildAddedConn = targetParent.ChildAdded:Connect(function(child)
            if SearchBox.Text == "" and MainFrame.Visible and ContainerWorld.Visible then
                CreateItemRow(child)
            end
        end)
        ChildRemovedConn = targetParent.ChildRemoved:Connect(function(child)
            if MainFrame.Visible and ContainerWorld.Visible then
                local id = pcall(function() return child:GetDebugId() end) and child:GetDebugId() or child.Name
                local row = ScrollList:FindFirstChild(id)
                if row then
                    if SelectedObject == child then
                        SelectedObject = nil
                        UpdateActionButtons(nil)
                    end
                    row:Destroy()
                end
            end
        end)
    end

    SearchBox.FocusLost:Connect(function()
        if SearchBox.Text == "" then RenderFolder(CurrentFolder) return end
        if ChildAddedConn then ChildAddedConn:Disconnect() end
        if ChildRemovedConn then ChildRemovedConn:Disconnect() end
        local query = SearchBox.Text:lower()
        for _, item in ipairs(ScrollList:GetChildren()) do
            if item:IsA("Frame") or item:IsA("TextButton") then item:Destroy() end
        end
        PathText.Text = "🔍 KQ: " .. query
        local count = 0
        for _, obj in ipairs(game:GetDescendants()) do
            if count >= 120 then break end
            if obj.Name:lower():find(query, 1, true) then
                count += 1
                local row = Instance.new("Frame", ScrollList)
                row.Size = UDim2.new(1, -4, 0, 26)
                row.BackgroundColor3 = Theme.Card
                row.BorderSizePixel = 0
                addCorner(row, 6)
                local btn = Instance.new("TextButton", row)
                btn.Size = UDim2.new(1, 0, 1, 0)
                btn.BackgroundTransparency = 1
                btn.TextColor3 = Theme.Text
                btn.Text = "  📄 " .. obj:GetFullName() .. " [" .. obj.ClassName .. "]"
                btn.TextXAlignment = Enum.TextXAlignment.Left
                btn.Font = Enum.Font.GothamMedium
                btn.TextSize = 10
                btn.TextTruncate = Enum.TextTruncate.AtEnd
                btn.Activated:Connect(function()
                    playSound("Click", 0.25, 1.15)
                    if SelectedBtn and SelectedBtn.Parent then SelectedBtn.BackgroundColor3 = Theme.Card end
                    SelectedObject = obj
                    SelectedBtn = row
                    row.BackgroundColor3 = Color3.fromRGB(0, 110, 210)
                    UpdateActionButtons(obj)
                end)
            end
        end
    end)

    BackBtn.Activated:Connect(function()
        if CurrentFolder ~= game and CurrentFolder.Parent then
            PlayDexLoadingAnimation("Đang trở về...", function() RenderFolder(CurrentFolder.Parent) end)
        end
    end)

    BtnCopyName.Activated:Connect(function()
        if SelectedObject then
            if setclipboard then
                setclipboard(SelectedObject.Name)
                createNotification("Đã chép tên: " .. SelectedObject.Name, "info")
            else
                createNotification("Executor không hỗ trợ setclipboard!", "error")
            end
        end
    end)

    BtnDelete.Activated:Connect(function()
        if SelectedObject then
            pcall(function() SelectedObject:Destroy() end)
            SelectedObject = nil
            HighlightObject(nil)
            createNotification("Đã xóa object đã chọn.")
        end
    end)

    BtnTP.Activated:Connect(function()
        local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        local cf = GetObjectCFrame(SelectedObject)
        if hrp and cf then
            hrp.CFrame = cf + Vector3.new(0, 3, 0)
            createNotification("Đã dịch chuyển tới " .. SelectedObject.Name)
        end
    end)

    StopCameraView = function()
        if CamConn then CamConn:Disconnect() CamConn = nil end
        if TouchConnStart then TouchConnStart:Disconnect() TouchConnStart = nil end
        if TouchConnMove then TouchConnMove:Disconnect() TouchConnMove = nil end
        if TouchConnEnd then TouchConnEnd:Disconnect() TouchConnEnd = nil end
        if MouseConnWheel then MouseConnWheel:Disconnect() MouseConnWheel = nil end
        local cam = Workspace.CurrentCamera
        cam.CameraType = Enum.CameraType.Custom
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then cam.CameraSubject = hum end
        IsViewingCam = false
        BtnView.Text = "🎥 Cam"
        BtnView.BackgroundColor3 = Color3.fromRGB(0, 165, 110)
    end

    BtnView.Activated:Connect(function()
        if IsViewingCam then StopCameraView() return end
        if not GetObjectCFrame(SelectedObject) then return end
        IsViewingCam = true
        BtnView.Text = "❌ Tắt"
        BtnView.BackgroundColor3 = Color3.fromRGB(185, 48, 55)
        local cam = Workspace.CurrentCamera
        cam.CameraType = Enum.CameraType.Scriptable
        CamAngleX, CamAngleY, CamDistance = 0, math.rad(-15), 12

        CamConn = RunService.RenderStepped:Connect(function()
            local targetCF = GetObjectCFrame(SelectedObject)
            if not targetCF then StopCameraView() return end
            local rotCF = CFrame.Angles(0, CamAngleX, 0) * CFrame.Angles(CamAngleY, 0, 0)
            cam.CFrame = CFrame.new(targetCF.Position + (rotCF * Vector3.new(0, 0, CamDistance)), targetCF.Position)
        end)

        local activeTouches, touchCount = {}, 0
        local initialPinchDist, initialCamDist = nil, nil
        TouchConnStart = UserInputService.TouchStarted:Connect(function(touch, gp)
            if gp then return end
            if not activeTouches[touch] then touchCount += 1 end
            activeTouches[touch] = touch.Position
        end)
        TouchConnMove = UserInputService.TouchMoved:Connect(function(touch, gp)
            if gp then return end
            if activeTouches[touch] then activeTouches[touch] = touch.Position end
            local list = {}
            for _, pos in pairs(activeTouches) do table.insert(list, pos) end
            if #list == 1 then
                CamAngleX -= touch.Delta.X * 0.006
                CamAngleY = math.clamp(CamAngleY - touch.Delta.Y * 0.006, math.rad(-80), math.rad(80))
                initialPinchDist = nil
            elseif #list >= 2 then
                local dist = (list[1] - list[2]).Magnitude
                if not initialPinchDist then
                    initialPinchDist = dist; initialCamDist = CamDistance
                else
                    CamDistance = math.clamp(initialCamDist * (initialPinchDist / math.max(dist, 1)), 2, 200)
                end
            end
        end)
        TouchConnEnd = UserInputService.TouchEnded:Connect(function(touch)
            if activeTouches[touch] then
                activeTouches[touch] = nil
                touchCount = math.max(0, touchCount - 1)
            end
            if touchCount < 2 then initialPinchDist = nil end
        end)
        MouseConnWheel = UserInputService.InputChanged:Connect(function(input, gp)
            if gp then return end
            if input.UserInputType == Enum.UserInputType.MouseWheel then
                CamDistance = math.clamp(CamDistance - input.Position.Z * 3, 2, 200)
            end
        end)
    end)
end

-- ==========================================
-- ĐIỀU HƯỚNG TABS
-- ==========================================
local Tabs = {}
local function createTabBtn(icon, labelText, titleText, targetContainer, onFirstOpen)
    local btn = Instance.new("TextButton", TabContainer)
    btn.Size = UDim2.new(1, 0, 0, 30)
    btn.BackgroundColor3 = Theme.Card
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.ZIndex = 3
    addCorner(btn, 7)

    local indicator = Instance.new("Frame", btn)
    indicator.Size = UDim2.new(0, 3, 0, 16)
    indicator.Position = UDim2.new(0, 3, 0.5, -8)
    indicator.BackgroundColor3 = Theme.Accent
    indicator.BorderSizePixel = 0
    indicator.Visible = false
    addCorner(indicator, 2)
    registerAccent(indicator, "BackgroundColor3")

    local lbl = Instance.new("TextLabel", btn)
    lbl.Size = UDim2.new(1, -14, 1, 0)
    lbl.Position = UDim2.new(0, 11, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 11
    lbl.TextColor3 = Theme.Muted
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Text = icon .. "  " .. labelText
    lbl.ZIndex = 4

    local tabData = {Btn = btn, Ind = indicator, Lbl = lbl, Container = targetContainer, Title = titleText}
    table.insert(Tabs, tabData)

    btn.Activated:Connect(function()
        playSound("Tab", 0.28, 1.15)
        for _, t in ipairs(Tabs) do
            local active = (t == tabData)
            t.Container.Visible = active
            t.Ind.Visible = active
            TweenService:Create(t.Btn, TweenInfo.new(0.15), {BackgroundTransparency = active and 0.15 or 1}):Play()
            t.Lbl.TextColor3 = active and Theme.Text or Theme.Muted
            t.Lbl.Font = active and Enum.Font.GothamBold or Enum.Font.GothamMedium
        end
        HeaderTitle.Text = titleText
        if onFirstOpen then onFirstOpen() end
    end)

    return tabData
end

do
    local IsDexLoadedFirstTime = false
    local Tab1 = createTabBtn("🚀", "Movement", "🚀 Di Chuyển & Vật Lý", Container1)
    createTabBtn("👁️", "Visuals / TP", "👁️ Hiển Thị & Dịch Chuyển", Container2)
    createTabBtn("🎵", "Nhạc (ID)", "🎵 Trình Phát Nhạc", ContainerMusic)
    createTabBtn("🌍", "World DEX", "🌍 DEX Explorer Pro", ContainerWorld, function()
        if not IsDexLoadedFirstTime then
            IsDexLoadedFirstTime = true
            PlayDexLoadingAnimation("Khởi tạo DEX Explorer...", function() RenderFolder(game) end)
        end
    end)
    createTabBtn("⚙️", "Settings", "⚙️ Cài Đặt Giao Diện", ContainerSettings)

    Tab1.Btn.BackgroundTransparency = 0.15
    Tab1.Ind.Visible = true
    Tab1.Lbl.TextColor3 = Theme.Text
    Tab1.Lbl.Font = Enum.Font.GothamBold
end

-- ==========================================
-- BUILDER COMPONENT
-- ==========================================
local function makeCard(parent, height)
    local frame = Instance.new("Frame", parent)
    frame.Size = UDim2.new(1, 0, 0, height or 42)
    frame.BackgroundColor3 = Theme.Card
    frame.BackgroundTransparency = 0.18
    frame.BorderSizePixel = 0
    addCorner(frame, 8)
    addStroke(frame, 1.1, true, nil, 0.35)
    return frame
end

local function makeSwitch(parent, callback, defaultState)
    local state = defaultState == true
    local btn = Instance.new("TextButton", parent)
    btn.Size = UDim2.new(0, 42, 0, 22)
    btn.Position = UDim2.new(1, -52, 0.5, -11)
    btn.BackgroundColor3 = state and Theme.Accent or Color3.fromRGB(40, 44, 58)
    btn.Text = ""
    btn.AutoButtonColor = false
    addCorner(btn, 11)

    local knob = Instance.new("Frame", btn)
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.Position = state and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    addCorner(knob, 8)

    btn.Activated:Connect(function()
        state = not state
        playSound("Toggle", 0.3, state and 1.25 or 0.85)
        TweenService:Create(btn, TweenInfo.new(0.15), {
            BackgroundColor3 = state and Theme.Accent or Color3.fromRGB(40, 44, 58)
        }):Play()
        knob:TweenPosition(state and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8), "Out", "Quad", 0.14, true)
        callback(state)
    end)
    return btn
end

local function createFeatureToggle(parent, text, callback, defaultState)
    local frame = makeCard(parent, 40)
    local label = Instance.new("TextLabel", frame)
    label.Size = UDim2.new(1, -72, 1, 0)
    label.Position = UDim2.new(0, 11, 0, 0)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamMedium
    label.TextSize = 11
    label.TextColor3 = Theme.Text
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Text = text
    makeSwitch(frame, callback, defaultState)
    return frame
end

local function createInputToggle(parent, text, defaultVal, valueColor, onValueChange, onToggle)
    local frame = makeCard(parent, 40)
    local label = Instance.new("TextLabel", frame)
    label.Size = UDim2.new(0.5, -8, 1, 0)
    label.Position = UDim2.new(0, 11, 0, 0)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamMedium
    label.TextSize = 11
    label.TextColor3 = Theme.Text
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextTruncate = Enum.TextTruncate.AtEnd
    label.Text = text

    local box = Instance.new("TextBox", frame)
    box.Size = UDim2.new(0, 52, 0, 24)
    box.Position = UDim2.new(1, -112, 0.5, -12)
    box.BackgroundColor3 = Theme.Input
    box.TextColor3 = valueColor or Theme.Accent
    box.Font = Enum.Font.GothamBold
    box.TextSize = 11
    box.Text = tostring(defaultVal)
    addCorner(box, 6)
    box.FocusLost:Connect(function()
        local num = tonumber(box.Text)
        if num then
            onValueChange(num)
            playSound("Click", 0.2, 1.2)
        else
            box.Text = tostring(defaultVal)
        end
    end)

    makeSwitch(frame, onToggle, false)
    return frame
end

-- ==========================================
-- TRẠNG THÁI TÍNH NĂNG (GOM VÀO BẢNG STATE)
-- ==========================================
local State = {
    SpeedVal = SaveData.SpeedVal,
    speedActive = false,
    JumpVal = SaveData.JumpVal,
    jumpActive = false,
    FovVal = SaveData.FovVal,
    fovActive = false,
    FreecamSpeedVal = SaveData.FreecamSpeedVal,
    isFreecam = false,
    currentFloatHeight = 0,
    floatMoveSpeed = SaveData.FloatSpeedVal,
    isHoldingUp = false,
    isHoldingDown = false,
    SavedLocation = nil,
    autoStandEnabled = false,
    noclipEnabled = false,
    floatEnabled = false,
    infJumpEnabled = false,
    respawnEnabled = false,
    espEnabled = false,
    playerEspEnabled = false,
    fullbrightEnabled = false,
    antiAfkEnabled = false,
}

local OrigLighting = {
    Brightness = Lighting.Brightness,
    ClockTime = Lighting.ClockTime,
    FogEnd = Lighting.FogEnd,
    GlobalShadows = Lighting.GlobalShadows,
    Ambient = Lighting.Ambient,
}

-- ==========================================
-- FLOAT CONTROLLER WIDGET
-- ==========================================
local FloatExternalGui = Instance.new("ScreenGui")
FloatExternalGui.Name = "FloatControllerExternal"
FloatExternalGui.ResetOnSpawn = false
FloatExternalGui.Enabled = false
safeParentGui(FloatExternalGui)

local ExtFrame = Instance.new("Frame", FloatExternalGui)
ExtFrame.Size = UDim2.new(0, 48, 0, 96)
ExtFrame.Position = UDim2.new(0.86, 0, 0.58, 0)
ExtFrame.BackgroundColor3 = Theme.Bg
ExtFrame.BackgroundTransparency = 0.15
addCorner(ExtFrame, 10)
addStroke(ExtFrame, 1.5, true)

do
    local ExtUpBtn = Instance.new("TextButton", ExtFrame)
    ExtUpBtn.Size = UDim2.new(0, 34, 0, 34)
    ExtUpBtn.Position = UDim2.new(0.5, -17, 0, 9)
    ExtUpBtn.BackgroundColor3 = Theme.Card
    ExtUpBtn.Font = Enum.Font.GothamBold
    ExtUpBtn.TextSize = 14
    ExtUpBtn.TextColor3 = Theme.Accent
    ExtUpBtn.Text = "▲"
    addCorner(ExtUpBtn, 7)
    addStroke(ExtUpBtn, 1, true)

    local ExtDownBtn = Instance.new("TextButton", ExtFrame)
    ExtDownBtn.Size = UDim2.new(0, 34, 0, 34)
    ExtDownBtn.Position = UDim2.new(0.5, -17, 1, -43)
    ExtDownBtn.BackgroundColor3 = Theme.Card
    ExtDownBtn.Font = Enum.Font.GothamBold
    ExtDownBtn.TextSize = 14
    ExtDownBtn.TextColor3 = Theme.Danger
    ExtDownBtn.Text = "▼"
    addCorner(ExtDownBtn, 7)
    addStroke(ExtDownBtn, 1, true)

    ExtUpBtn.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            State.isHoldingUp = true; playSound("Click", 0.2, 1.2)
        end
    end)
    ExtUpBtn.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then State.isHoldingUp = false end
    end)
    ExtDownBtn.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            State.isHoldingDown = true; playSound("Click", 0.2, 0.9)
        end
    end)
    ExtDownBtn.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then State.isHoldingDown = false end
    end)
end

-- ==========================================
-- TAB 1: MOVEMENT
-- ==========================================
local triggerOldFreecam
do
    createInputToggle(Container1, "Tốc Độ Nhân Vật", State.SpeedVal, Theme.Accent, function(n)
        State.SpeedVal = n; SaveData.SpeedVal = n; writeSaveFile()
    end, function(s)
        State.speedActive = s
        createNotification(s and ("Đã bật Tốc Độ: " .. State.SpeedVal) or "Đã tắt Tốc Độ", "info")
    end)

    createInputToggle(Container1, "Độ Cao Nhảy (Jump)", State.JumpVal, Theme.Accent2, function(n)
        State.JumpVal = n; SaveData.JumpVal = n; writeSaveFile()
    end, function(s)
        State.jumpActive = s
        createNotification(s and ("Đã bật Jump Power: " .. State.JumpVal) or "Đã tắt Jump Power", "info")
    end)

    createInputToggle(Container1, "Xuất Hồn (Freecam)", State.FreecamSpeedVal, Theme.Warning, function(n)
        State.FreecamSpeedVal = n; SaveData.FreecamSpeedVal = n; writeSaveFile()
    end, function(s)
        State.isFreecam = s
        if triggerOldFreecam then triggerOldFreecam(s) end
        createNotification(s and "Đã bật Freecam (WASD + Q/E)" or "Đã tắt Freecam", "info")
    end)

    createInputToggle(Container1, "Chế Độ Bay (Float)", State.floatMoveSpeed, Theme.Accent, function(n)
        State.floatMoveSpeed = n; SaveData.FloatSpeedVal = n; writeSaveFile()
    end, function(s)
        State.floatEnabled = s
        local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if s and hrp then State.currentFloatHeight = hrp.Position.Y - 3.4 end
        FloatExternalGui.Enabled = s
    end)

    local RewindCard = makeCard(Container1, 42)
    local RewindLabel = Instance.new("TextLabel", RewindCard)
    RewindLabel.Size = UDim2.new(0.42, 0, 1, 0)
    RewindLabel.Position = UDim2.new(0, 11, 0, 0)
    RewindLabel.BackgroundTransparency = 1
    RewindLabel.Font = Enum.Font.GothamMedium
    RewindLabel.TextSize = 11
    RewindLabel.TextColor3 = Theme.Text
    RewindLabel.TextXAlignment = Enum.TextXAlignment.Left
    RewindLabel.Text = "Tua Ngược Vị Trí"

    local SavePosBtn = Instance.new("TextButton", RewindCard)
    SavePosBtn.Size = UDim2.new(0, 82, 0, 26)
    SavePosBtn.Position = UDim2.new(1, -172, 0.5, -13)
    SavePosBtn.BackgroundColor3 = Color3.fromRGB(0, 115, 200)
    SavePosBtn.Font = Enum.Font.GothamBold
    SavePosBtn.TextSize = 10
    SavePosBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    SavePosBtn.Text = "LƯU VỊ TRÍ"
    addCorner(SavePosBtn, 6)
    addButtonFX(SavePosBtn, Color3.fromRGB(0, 140, 235), Color3.fromRGB(0, 115, 200), "Click")

    local TeleportBackBtn = Instance.new("TextButton", RewindCard)
    TeleportBackBtn.Size = UDim2.new(0, 80, 0, 26)
    TeleportBackBtn.Position = UDim2.new(1, -86, 0.5, -13)
    TeleportBackBtn.BackgroundColor3 = Color3.fromRGB(115, 55, 205)
    TeleportBackBtn.Font = Enum.Font.GothamBold
    TeleportBackBtn.TextSize = 10
    TeleportBackBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    TeleportBackBtn.Text = "QUAY LẠI"
    addCorner(TeleportBackBtn, 6)
    addButtonFX(TeleportBackBtn, Color3.fromRGB(140, 75, 235), Color3.fromRGB(115, 55, 205), "Click")

    SavePosBtn.Activated:Connect(function()
        local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            State.SavedLocation = hrp.CFrame
            createNotification("Đã lưu tọa độ hiện tại!")
        end
    end)
    TeleportBackBtn.Activated:Connect(function()
        local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp and State.SavedLocation then
            hrp.CFrame = State.SavedLocation
            createNotification("Đã dịch chuyển về vị trí lưu!")
        else
            createNotification("Chưa có vị trí nào được lưu!", "error")
        end
    end)

    createFeatureToggle(Container1, "Nhảy Vô Hạn (Infinite Jump)", function(s) State.infJumpEnabled = s end)
    createFeatureToggle(Container1, "Tự Động Đứng Dậy (Chống Ngã)", function(s) State.autoStandEnabled = s end)
    createFeatureToggle(Container1, "Đi Xuyên Tường (Noclip)", function(s) State.noclipEnabled = s end)
end

-- ==========================================
-- TAB 2: VISUALS / TP
-- ==========================================
do
    createFeatureToggle(Container2, "Hồi Sinh Ngay Tại Chỗ Chết", function(s) State.respawnEnabled = s end)
    createFeatureToggle(Container2, "Định Vị Sinh Vật / NPC (ESP)", function(s) State.espEnabled = s end)
    createFeatureToggle(Container2, "Định Vị Người Chơi (ESP)", function(s) State.playerEspEnabled = s end)

    createFeatureToggle(Container2, "Sáng Toàn Phần (Fullbright)", function(s)
        State.fullbrightEnabled = s
        if s then
            Lighting.Brightness = 2
            Lighting.ClockTime = 14
            Lighting.FogEnd = 100000
            Lighting.GlobalShadows = false
            Lighting.Ambient = Color3.fromRGB(178, 178, 178)
            createNotification("Đã bật Fullbright!", "info")
        else
            Lighting.Brightness = OrigLighting.Brightness
            Lighting.ClockTime = OrigLighting.ClockTime
            Lighting.FogEnd = OrigLighting.FogEnd
            Lighting.GlobalShadows = OrigLighting.GlobalShadows
            Lighting.Ambient = OrigLighting.Ambient
            createNotification("Đã khôi phục ánh sáng gốc.", "info")
        end
    end)

    createInputToggle(Container2, "Góc Nhìn Camera (FOV)", State.FovVal, Theme.Accent2, function(n)
        State.FovVal = math.clamp(n, 30, 120)
        SaveData.FovVal = State.FovVal; writeSaveFile()
    end, function(s)
        State.fovActive = s
        local cam = Workspace.CurrentCamera
        if not s and cam then cam.FieldOfView = 70 end
    end)

    createFeatureToggle(Container2, "Chống Kick AFK (Anti-AFK)", function(s)
        State.antiAfkEnabled = s
        createNotification(s and "Đã bật Anti-AFK!" or "Đã tắt Anti-AFK", "info")
    end)

    local TpCard = makeCard(Container2, 42)
    local TpInput = Instance.new("TextBox", TpCard)
    TpInput.Size = UDim2.new(1, -104, 0, 26)
    TpInput.Position = UDim2.new(0, 8, 0.5, -13)
    TpInput.BackgroundColor3 = Theme.Input
    TpInput.TextColor3 = Theme.Text
    TpInput.PlaceholderColor3 = Theme.Muted
    TpInput.PlaceholderText = "Nhập tên người chơi cần TP..."
    TpInput.Font = Enum.Font.Gotham
    TpInput.TextSize = 11
    TpInput.Text = ""
    TpInput.ClearTextOnFocus = false
    addCorner(TpInput, 6)

    local TpGoBtn = Instance.new("TextButton", TpCard)
    TpGoBtn.Size = UDim2.new(0, 84, 0, 26)
    TpGoBtn.Position = UDim2.new(1, -92, 0.5, -13)
    TpGoBtn.BackgroundColor3 = Color3.fromRGB(0, 150, 220)
    TpGoBtn.Font = Enum.Font.GothamBold
    TpGoBtn.TextSize = 10
    TpGoBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    TpGoBtn.Text = "TP NGƯỜI CHƠI"
    addCorner(TpGoBtn, 6)
    addButtonFX(TpGoBtn, Color3.fromRGB(0, 175, 250), Color3.fromRGB(0, 150, 220), "Click")

    TpGoBtn.Activated:Connect(function()
        local q = TpInput.Text:lower()
        if q == "" then createNotification("Hãy nhập tên người chơi!", "error") return end
        local found = nil
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and (p.Name:lower():find(q, 1, true) or p.DisplayName:lower():find(q, 1, true)) then
                found = p; break
            end
        end
        local myHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        local targetHrp = found and found.Character and found.Character:FindFirstChild("HumanoidRootPart")
        if myHrp and targetHrp then
            myHrp.CFrame = targetHrp.CFrame + Vector3.new(0, 3, 0)
            createNotification("Đã TP tới " .. found.DisplayName)
        else
            createNotification("Không tìm thấy người chơi phù hợp!", "error")
        end
    end)
end

-- ==========================================
-- TAB 3: TRÌNH PHÁT NHẠC
-- ==========================================
do
    local MusicStatusCard = makeCard(ContainerMusic, 42)
    local MusicStatusLabel = Instance.new("TextLabel", MusicStatusCard)
    MusicStatusLabel.Size = UDim2.new(1, -20, 1, 0)
    MusicStatusLabel.Position = UDim2.new(0, 10, 0, 0)
    MusicStatusLabel.BackgroundTransparency = 1
    MusicStatusLabel.Font = Enum.Font.GothamBold
    MusicStatusLabel.TextSize = 11
    MusicStatusLabel.TextColor3 = Theme.Accent
    MusicStatusLabel.TextXAlignment = Enum.TextXAlignment.Left
    MusicStatusLabel.TextTruncate = Enum.TextTruncate.AtEnd
    MusicStatusLabel.Text = "🎵 Trạng thái: Chưa phát nhạc"
    registerAccent(MusicStatusLabel, "TextColor3")

    local MusicInputCard = makeCard(ContainerMusic, 66)
    local MusicInputLbl = Instance.new("TextLabel", MusicInputCard)
    MusicInputLbl.Size = UDim2.new(1, -16, 0, 18)
    MusicInputLbl.Position = UDim2.new(0, 10, 0, 5)
    MusicInputLbl.BackgroundTransparency = 1
    MusicInputLbl.Font = Enum.Font.GothamMedium
    MusicInputLbl.TextSize = 10
    MusicInputLbl.TextColor3 = Theme.Muted
    MusicInputLbl.TextXAlignment = Enum.TextXAlignment.Left
    MusicInputLbl.Text = "Nhập ID âm thanh Roblox (ví dụ: 1848354536)"

    local MusicIdBox = Instance.new("TextBox", MusicInputCard)
    MusicIdBox.Size = UDim2.new(1, -16, 0, 28)
    MusicIdBox.Position = UDim2.new(0, 8, 0, 28)
    MusicIdBox.BackgroundColor3 = Theme.Input
    MusicIdBox.TextColor3 = Theme.Text
    MusicIdBox.PlaceholderColor3 = Theme.Muted
    MusicIdBox.PlaceholderText = "Dán ID nhạc hoặc rbxassetid://..."
    MusicIdBox.Font = Enum.Font.GothamMedium
    MusicIdBox.TextSize = 11
    MusicIdBox.Text = SaveData.MusicId or ""
    MusicIdBox.ClearTextOnFocus = false
    addCorner(MusicIdBox, 6)

    local MusicCtrlCard = makeCard(ContainerMusic, 44)
    local MusicPlayBtn = Instance.new("TextButton", MusicCtrlCard)
    MusicPlayBtn.Size = UDim2.new(0.5, -12, 0, 28)
    MusicPlayBtn.Position = UDim2.new(0, 8, 0.5, -14)
    MusicPlayBtn.BackgroundColor3 = Color3.fromRGB(0, 175, 115)
    MusicPlayBtn.Font = Enum.Font.GothamBold
    MusicPlayBtn.TextSize = 11
    MusicPlayBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    MusicPlayBtn.Text = "▶ PHÁT NHẠC"
    addCorner(MusicPlayBtn, 6)
    addButtonFX(MusicPlayBtn, Color3.fromRGB(0, 205, 135), Color3.fromRGB(0, 175, 115), "Success")

    local MusicStopBtn = Instance.new("TextButton", MusicCtrlCard)
    MusicStopBtn.Size = UDim2.new(0.5, -12, 0, 28)
    MusicStopBtn.Position = UDim2.new(0.5, 4, 0.5, -14)
    MusicStopBtn.BackgroundColor3 = Color3.fromRGB(190, 50, 62)
    MusicStopBtn.Font = Enum.Font.GothamBold
    MusicStopBtn.TextSize = 11
    MusicStopBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    MusicStopBtn.Text = "⏹ TẮT NHẠC"
    addCorner(MusicStopBtn, 6)
    addButtonFX(MusicStopBtn, Color3.fromRGB(225, 65, 78), Color3.fromRGB(190, 50, 62), "Click")

    local VolCard = makeCard(ContainerMusic, 44)
    local VolText = Instance.new("TextLabel", VolCard)
    VolText.Size = UDim2.new(1, -110, 1, 0)
    VolText.Position = UDim2.new(0, 11, 0, 0)
    VolText.BackgroundTransparency = 1
    VolText.Font = Enum.Font.GothamBold
    VolText.TextSize = 11
    VolText.TextColor3 = Theme.Text
    VolText.TextXAlignment = Enum.TextXAlignment.Left
    VolText.Text = "🔊 Âm lượng: " .. math.floor(MusicSound.Volume * 100 + 0.5) .. "%"

    local VolMinusBtn = Instance.new("TextButton", VolCard)
    VolMinusBtn.Size = UDim2.new(0, 38, 0, 26)
    VolMinusBtn.Position = UDim2.new(1, -88, 0.5, -13)
    VolMinusBtn.BackgroundColor3 = Theme.Input
    VolMinusBtn.Font = Enum.Font.GothamBlack
    VolMinusBtn.TextSize = 16
    VolMinusBtn.TextColor3 = Theme.Danger
    VolMinusBtn.Text = "−"
    addCorner(VolMinusBtn, 6)
    addButtonFX(VolMinusBtn, Theme.CardHover, Theme.Input, "Click")

    local VolPlusBtn = Instance.new("TextButton", VolCard)
    VolPlusBtn.Size = UDim2.new(0, 38, 0, 26)
    VolPlusBtn.Position = UDim2.new(1, -46, 0.5, -13)
    VolPlusBtn.BackgroundColor3 = Theme.Input
    VolPlusBtn.Font = Enum.Font.GothamBlack
    VolPlusBtn.TextSize = 16
    VolPlusBtn.TextColor3 = Theme.Accent
    VolPlusBtn.Text = "+"
    addCorner(VolPlusBtn, 6)
    addButtonFX(VolPlusBtn, Theme.CardHover, Theme.Input, "Click")

    local function updateVolumeUI()
        VolText.Text = "🔊 Âm lượng: " .. math.floor(MusicSound.Volume * 100 + 0.5) .. "%"
        SaveData.MusicVolume = MusicSound.Volume
        writeSaveFile()
    end

    VolMinusBtn.Activated:Connect(function()
        MusicSound.Volume = math.clamp(math.floor((MusicSound.Volume - 0.1) * 10 + 0.5) / 10, 0, 2)
        updateVolumeUI()
    end)
    VolPlusBtn.Activated:Connect(function()
        MusicSound.Volume = math.clamp(math.floor((MusicSound.Volume + 0.1) * 10 + 0.5) / 10, 0, 2)
        updateVolumeUI()
    end)

    local function playMusicFromInput()
        local raw = string.gsub(MusicIdBox.Text or "", "%s+", "")
        local id = string.match(raw, "%d+")
        if not id then
            MusicStatusLabel.Text = "🎵 Trạng thái: ID nhạc không hợp lệ!"
            createNotification("Vui lòng nhập ID nhạc hợp lệ!", "error")
            return
        end
        SaveData.MusicId = id
        writeSaveFile()
        pcall(function()
            MusicSound:Stop()
            MusicSound.SoundId = "rbxassetid://" .. id
            MusicSound.TimePosition = 0
            MusicSound:Play()
        end)
        MusicStatusLabel.Text = "🎵 Đang phát ID: " .. id
        createNotification("Đang phát nhạc ID: " .. id)
    end

    MusicPlayBtn.Activated:Connect(playMusicFromInput)
    MusicIdBox.FocusLost:Connect(function(enterPressed)
        if enterPressed then playMusicFromInput() end
    end)
    MusicStopBtn.Activated:Connect(function()
        pcall(function() MusicSound:Stop() end)
        MusicStatusLabel.Text = "🎵 Trạng thái: Đã tắt nhạc"
        createNotification("Đã tắt nhạc.", "info")
    end)

    createFeatureToggle(ContainerMusic, "Lặp Lại Bài Hát (Loop)", function(s)
        MusicSound.Looped = s
        SaveData.MusicLooped = s
        writeSaveFile()
    end, SaveData.MusicLooped)
end

-- ==========================================
-- TAB 5: SETTINGS (LƯU TIẾN TRÌNH & ẨN MÀU KHI BẬT RGB)
-- ==========================================
local floatPart = nil
do
    createFeatureToggle(ContainerSettings, "💾 Lưu Cài Đặt & Tiến Trình", function(s)
        SaveData.SaveEnabled = s
        if s then
            if canFileIO then
                writeSaveFile()
                createNotification("Đã bật tự động lưu cài đặt!")
            else
                createNotification("Executor không hỗ trợ lưu file!", "error")
            end
        else
            deleteSaveFile()
            createNotification("Đã tắt lưu & xóa tiến trình cũ.", "info")
        end
    end, SaveData.SaveEnabled)

    createFeatureToggle(ContainerSettings, "Âm Thanh Khi Bấm (UI Sound)", function(s)
        SoundEnabled = s
        SaveData.SoundEnabled = s
        writeSaveFile()
    end, SoundEnabled)

    local ThemeCard

    createFeatureToggle(ContainerSettings, "Hiệu Ứng Viền Cầu Vồng (RGB)", function(s)
        RGBEnabled = s
        SaveData.RGBEnabled = s
        writeSaveFile()
        if ThemeCard then
            ThemeCard.Visible = not s
        end
        if not s then
            applyThemeAccent(Theme.Accent, Theme.Accent2)
        end
    end, RGBEnabled)

    ThemeCard = makeCard(ContainerSettings, 58)
    ThemeCard.Visible = not RGBEnabled

    local ThemeLbl = Instance.new("TextLabel", ThemeCard)
    ThemeLbl.Size = UDim2.new(1, -16, 0, 18)
    ThemeLbl.Position = UDim2.new(0, 11, 0, 4)
    ThemeLbl.BackgroundTransparency = 1
    ThemeLbl.Font = Enum.Font.GothamMedium
    ThemeLbl.TextSize = 10
    ThemeLbl.TextColor3 = Theme.Muted
    ThemeLbl.TextXAlignment = Enum.TextXAlignment.Left
    ThemeLbl.Text = "🎨 Màu Chủ Đạo Riêng"

    local ThemeRow = Instance.new("Frame", ThemeCard)
    ThemeRow.Size = UDim2.new(1, -18, 0, 26)
    ThemeRow.Position = UDim2.new(0, 9, 0, 26)
    ThemeRow.BackgroundTransparency = 1
    local ThemeLayout = Instance.new("UIListLayout", ThemeRow)
    ThemeLayout.FillDirection = Enum.FillDirection.Horizontal
    ThemeLayout.Padding = UDim.new(0, 6)

    for _, t in ipairs(PresetThemes) do
        local tb = Instance.new("TextButton", ThemeRow)
        tb.Size = UDim2.new(0.25, -5, 1, 0)
        tb.BackgroundColor3 = t.C1
        tb.Text = t.Name
        tb.Font = Enum.Font.GothamBold
        tb.TextSize = 10
        tb.TextColor3 = Color3.fromRGB(15, 18, 25)
        addCorner(tb, 6)
        addButtonFX(tb, nil, nil, "Click")
        tb.Activated:Connect(function()
            applyThemeAccent(t.C1, t.C2, t.Name)
            createNotification("Đã đổi màu chủ đạo: " .. t.Name, "info")
        end)
    end

    local DestroyCard = makeCard(ContainerSettings, 44)
    local DestroyBtn = Instance.new("TextButton", DestroyCard)
    DestroyBtn.Size = UDim2.new(1, -16, 0, 28)
    DestroyBtn.Position = UDim2.new(0, 8, 0.5, -14)
    DestroyBtn.BackgroundColor3 = Color3.fromRGB(185, 45, 58)
    DestroyBtn.Font = Enum.Font.GothamBold
    DestroyBtn.TextSize = 11
    DestroyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    DestroyBtn.Text = "✖ ĐÓNG HOÀN TOÀN MINHDUC HUB"
    addCorner(DestroyBtn, 6)
    addButtonFX(DestroyBtn, Color3.fromRGB(220, 60, 75), Color3.fromRGB(185, 45, 58), "Error")

    DestroyBtn.Activated:Connect(function()
        if StopCameraView then StopCameraView() end
        if triggerOldFreecam then pcall(function() triggerOldFreecam(false) end) end
        if floatPart then floatPart:Destroy() floatPart = nil end
        pcall(function() MusicSound:Stop() end)
        HubAlive = false
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj.Name == "EspHl" and obj:IsA("Highlight") then obj:Destroy() end
        end
        NotifyGui:Destroy()
        FloatExternalGui:Destroy()
        SoundContainer:Destroy()
        ScreenGui:Destroy()
    end)
end

-- ==========================================
-- LOGIN & MỞ DASHBOARD
-- ==========================================
do
    local function tryLogin()
        local trimmedPass = string.match(PassInput.Text or "", "^%s*(.-)%s*$")
        if trimmedPass == "MINHDUCHUB" then
            playSound("Success", 0.35, 1.1)
            PassFrame.Visible = false
            DeviceFrame.Visible = true
        else
            playSound("Error", 0.35, 0.9)
            PassInput.Text = ""
            PassInput.PlaceholderText = "Mật khẩu sai! Thử lại..."
            PassStroke.Color = Theme.Danger
            task.delay(0.8, function()
                if PassStroke and PassStroke.Parent then PassStroke.Color = Theme.Accent end
            end)
        end
    end

    SubmitBtn.Activated:Connect(tryLogin)
    PassInput.FocusLost:Connect(function(enterPressed)
        if enterPressed then tryLogin() end
    end)

    local function initDashboard(defaultW, defaultH)
        PassGui:Destroy()
        local w = (LoadedFromSave and SaveData.WinW) or defaultW
        local h = (LoadedFromSave and SaveData.WinH) or defaultH
        MainFrame.Size = UDim2.new(0, w, 0, h)
        if LoadedFromSave and SaveData.WinX and SaveData.WinY then
            MainFrame.Position = UDim2.new(0, SaveData.WinX, 0, SaveData.WinY)
        else
            MainFrame.Position = UDim2.new(0.5, -w/2, 0.5, -h/2)
        end
        ScreenGui.Enabled = true
        MainFrame.Visible = true
        if LoadedFromSave then
            createNotification("Đã khôi phục cài đặt đã lưu!")
        else
            createNotification("MINHDUC HUB V3.2 sẵn sàng!")
        end
    end

    PcBtn.Activated:Connect(function() initDashboard(490, 315) end)
    MobileBtn.Activated:Connect(function() initDashboard(350, 240) end)
end

-- ==========================================
-- VÒNG LẶP CORE & TỐI ƯU HIỆU NĂNG
-- ==========================================
do
    local freecamPart, freecamCFrame = nil, CFrame.new()

    triggerOldFreecam = function(state)
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if state and hrp then
            freecamCFrame = hrp.CFrame
            if not freecamPart then
                freecamPart = Instance.new("Part")
                freecamPart.Size = Vector3.new(1, 1, 1)
                freecamPart.Transparency = 1
                freecamPart.Anchored = true
                freecamPart.CanCollide = false
                freecamPart.Parent = Workspace
            end
            freecamPart.CFrame = freecamCFrame
            Workspace.CurrentCamera.CameraSubject = freecamPart
            hrp.Anchored = true
        else
            if hrp then hrp.Anchored = false end
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then Workspace.CurrentCamera.CameraSubject = hum end
            if freecamPart then freecamPart:Destroy() freecamPart = nil end
        end
    end

    local lastUpdate = tick()
    local frameCount = 0
    RunService.RenderStepped:Connect(function()
        if not HubAlive then return end
        frameCount += 1
        local now = tick()
        if now - lastUpdate >= 1 then
            FpsLabel.Text = "⚡ FPS: " .. math.floor(frameCount / (now - lastUpdate))
            PlayersLabel.Text = "👥 Online: " .. #Players:GetPlayers() .. "/" .. Players.MaxPlayers
            frameCount = 0
            lastUpdate = now
        end

        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and not State.isFreecam then
            if State.speedActive then hum.WalkSpeed = State.SpeedVal end
            if State.jumpActive then
                hum.UseJumpPower = true
                hum.JumpPower = State.JumpVal
            end
        end
        if State.fovActive and Workspace.CurrentCamera then
            Workspace.CurrentCamera.FieldOfView = State.FovVal
        end

        if State.isFreecam and freecamPart then
            local camCF = Workspace.CurrentCamera.CFrame
            local move = Vector3.zero
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then move += camCF.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then move -= camCF.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then move += camCF.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then move -= camCF.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.E) then move += Vector3.new(0, 1, 0) end
            if UserInputService:IsKeyDown(Enum.KeyCode.Q) then move -= Vector3.new(0, 1, 0) end
            if hum and hum.MoveDirection.Magnitude > 0 and move.Magnitude == 0 then
                local localDir = camCF:VectorToObjectSpace(hum.MoveDirection)
                move = (camCF.LookVector * -localDir.Z) + (camCF.RightVector * localDir.X)
            end
            if move.Magnitude > 0 then
                freecamCFrame += move.Unit * (State.FreecamSpeedVal * 0.016)
            end
            freecamPart.CFrame = freecamCFrame
        end
    end)
end

task.spawn(function()
    while HubAlive do
        task.wait(0.03)
        if State.floatEnabled then
            if State.isHoldingUp then
                State.currentFloatHeight += State.floatMoveSpeed
                local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if hrp then hrp.CFrame += Vector3.new(0, State.floatMoveSpeed, 0) end
            elseif State.isHoldingDown then
                State.currentFloatHeight -= State.floatMoveSpeed
            end
        end
    end
end)

UserInputService.JumpRequest:Connect(function()
    if not HubAlive or not State.infJumpEnabled then return end
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

LocalPlayer.Idled:Connect(function()
    if HubAlive and State.antiAfkEnabled then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end
end)

task.spawn(function()
    while HubAlive do
        task.wait(0.8)
        if State.autoStandEnabled and not State.isFreecam and LocalPlayer.Character then
            local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if hum and (hum.PlatformStand or hum.Sit or hum:GetState() == Enum.HumanoidStateType.Ragdoll) then
                hum:ChangeState(Enum.HumanoidStateType.GettingUp)
                hum.PlatformStand = false
                hum.Sit = false
            end
        end
    end
end)

RunService.Stepped:Connect(function()
    if HubAlive and State.noclipEnabled and not State.isFreecam and LocalPlayer.Character then
        for _, part in ipairs(LocalPlayer.Character:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = false end
        end
    end
end)

RunService.Heartbeat:Connect(function()
    if not HubAlive then return end
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hrp or (hum and hum.Health <= 0) then
        if floatPart then floatPart:Destroy() floatPart = nil end
        return
    end
    if State.floatEnabled and not State.isFreecam then
        if not floatPart or not floatPart.Parent then
            floatPart = Instance.new("Part")
            floatPart.Size = Vector3.new(5, 0.5, 5)
            floatPart.Transparency = 1
            floatPart.Anchored = true
            floatPart.CanCollide = true
            floatPart.Parent = Workspace
            State.currentFloatHeight = hrp.Position.Y - 3.4
        end
        floatPart.CFrame = CFrame.new(hrp.Position.X, State.currentFloatHeight, hrp.Position.Z)
    elseif floatPart then
        floatPart:Destroy(); floatPart = nil
    end
end)

do
    local lastDeathPos = nil
    local function listenDeath(char)
        local hum = char:WaitForChild("Humanoid", 5)
        if hum then
            hum.Died:Connect(function()
                if State.respawnEnabled and char:FindFirstChild("HumanoidRootPart") then
                    lastDeathPos = char.HumanoidRootPart.CFrame
                end
            end)
        end
    end
    if LocalPlayer.Character then listenDeath(LocalPlayer.Character) end
    LocalPlayer.CharacterAdded:Connect(function(char)
        listenDeath(char)
        local hum = char:WaitForChild("Humanoid", 5)
        if hum then
            if State.speedActive then hum.WalkSpeed = State.SpeedVal end
            if State.jumpActive then hum.UseJumpPower = true; hum.JumpPower = State.JumpVal end
        end
        if State.respawnEnabled and lastDeathPos then
            task.wait(0.45)
            local hrp = char:WaitForChild("HumanoidRootPart", 5)
            if hrp then
                hrp.CFrame = lastDeathPos
                createNotification("Đã hồi sinh tại điểm chết!")
            end
        end
    end)
end

task.spawn(function()
    while HubAlive do
        if State.espEnabled or State.playerEspEnabled then
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if obj:IsA("Model") and obj:FindFirstChildOfClass("Humanoid") and obj ~= LocalPlayer.Character then
                    local isPlayer = Players:GetPlayerFromCharacter(obj) ~= nil
                    local shouldShow = (State.espEnabled and not isPlayer) or (State.playerEspEnabled and isPlayer)
                    local hl = obj:FindFirstChild("EspHl")
                    if shouldShow and obj:FindFirstChild("HumanoidRootPart") then
                        if not hl then
                            hl = Instance.new("Highlight", obj)
                            hl.Name = "EspHl"
                            hl.FillTransparency = 0.62
                            hl.OutlineTransparency = 0
                            hl.FillColor = isPlayer and Color3.fromRGB(0, 165, 255) or Color3.fromRGB(255, 160, 0)
                            hl.OutlineColor = hl.FillColor
                        end
                    elseif hl then
                        hl:Destroy()
                    end
                end
            end
        else
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if obj.Name == "EspHl" and obj:IsA("Highlight") then
                    obj:Destroy()
                end
            end
        end
        task.wait(0.5)
    end
end)

-- ==========================================
-- DRAG (KHÓA KHI ĐANG RESIZE) & RESIZE ĐỨNG IM
-- ==========================================
do
    local function makeDraggable(dragHandle, targetFrame, onClickOnly, isMainDrag)
        local dragging, moved, dragStart, startPos = false, false, nil, nil
        dragHandle.InputBegan:Connect(function(input)
            if isMainDrag and isResizingGlobal then return end
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true; moved = false
                dragStart = input.Position
                startPos = targetFrame.Position
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if isMainDrag and isResizingGlobal then
                dragging = false
                return
            end
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                local delta = input.Position - dragStart
                if delta.Magnitude > 5 then moved = true end
                targetFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            end
        end)
        UserInputService.InputEnded:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
                dragging = false
                if moved and isMainDrag then
                    SaveData.WinX = math.floor(targetFrame.AbsolutePosition.X)
                    SaveData.WinY = math.floor(targetFrame.AbsolutePosition.Y)
                    writeSaveFile()
                elseif not moved and onClickOnly then
                    onClickOnly()
                end
            end
        end)
    end

    makeDraggable(SideBar, MainFrame, nil, true)
    makeDraggable(TopHeader, MainFrame, nil, true)
    makeDraggable(ExtFrame, ExtFrame, nil, false)
    makeDraggable(ToggleButton, ToggleButton, function()
        if ScreenGui.Enabled then
            playSound("Click", 0.3, MainFrame.Visible and 0.9 or 1.15)
            MainFrame.Visible = not MainFrame.Visible
        end
    end, false)

    local activeResizeHandle = nil
    local startMousePos, startAbsPos, startAbsSize

    local resizeHandles = {
        BottomRight = {
            Pos = UDim2.new(1, -2, 1, -2),
            Anchor = Vector2.new(1, 1),
            FaceX = 1,
            FaceY = 1,
            Text = "◢",
        },
        BottomLeft = {
            Pos = UDim2.new(0, 2, 1, -2),
            Anchor = Vector2.new(0, 1),
            FaceX = -1,
            FaceY = 1,
            Text = "◣",
        },
    }

    for name, info in pairs(resizeHandles) do
        local handle = Instance.new("TextButton", MainFrame)
        handle.Name = name .. "_ResizeGrip"
        handle.Size = UDim2.new(0, 22, 0, 22)
        handle.Position = info.Pos
        handle.AnchorPoint = info.Anchor
        handle.BackgroundColor3 = Theme.Card
        handle.BackgroundTransparency = 0.25
        handle.Text = info.Text
        handle.TextColor3 = Theme.Accent
        handle.Font = Enum.Font.GothamBold
        handle.TextSize = 13
        handle.AutoButtonColor = false
        handle.ZIndex = 60
        addCorner(handle, 6)
        addStroke(handle, 1, true, nil, 0.3)
        registerAccent(handle, "TextColor3")

        handle.MouseEnter:Connect(function()
            TweenService:Create(handle, TweenInfo.new(0.12), {BackgroundTransparency = 0, BackgroundColor3 = Theme.CardHover}):Play()
        end)
        handle.MouseLeave:Connect(function()
            if not isResizingGlobal then
                TweenService:Create(handle, TweenInfo.new(0.12), {BackgroundTransparency = 0.25, BackgroundColor3 = Theme.Card}):Play()
            end
        end)

        handle.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                activeResizeHandle = info
                isResizingGlobal = true
                startMousePos = input.Position
                startAbsPos = MainFrame.AbsolutePosition
                startAbsSize = MainFrame.AbsoluteSize
                MainFrame.Position = UDim2.new(0, startAbsPos.X, 0, startAbsPos.Y)
                MainFrame.Size = UDim2.new(0, startAbsSize.X, 0, startAbsSize.Y)
                playSound("Click", 0.2, 1.1)
            end
        end)
    end

    UserInputService.InputChanged:Connect(function(input)
        if isResizingGlobal and activeResizeHandle and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - startMousePos
            local newW = math.clamp(startAbsSize.X + delta.X * activeResizeHandle.FaceX, 290, 820)
            local newH = math.clamp(startAbsSize.Y + delta.Y * activeResizeHandle.FaceY, 195, 620)
            local posX = startAbsPos.X
            if activeResizeHandle.FaceX == -1 then
                posX = startAbsPos.X + (startAbsSize.X - newW)
            end
            MainFrame.Position = UDim2.new(0, posX, 0, startAbsPos.Y)
            MainFrame.Size = UDim2.new(0, newW, 0, newH)
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if isResizingGlobal and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            isResizingGlobal = false
            activeResizeHandle = nil
            SaveData.WinW = math.floor(MainFrame.AbsoluteSize.X)
            SaveData.WinH = math.floor(MainFrame.AbsoluteSize.Y)
            SaveData.WinX = math.floor(MainFrame.AbsolutePosition.X)
            SaveData.WinY = math.floor(MainFrame.AbsolutePosition.Y)
            writeSaveFile()
        end
    end)
end
