-- ============================================================
-- MINHDUC HUB V3.4 PRO X DEX EXPLORER — OBSIDIAN GLASS EDITION
-- Nâng cấp từ V3.3:
--   1. [FIX TRIỆT ĐỂ] Lưu đầy đủ trạng thái TẤT CẢ công tắc bật/tắt vào SaveData.Toggles
--      - Khôi phục tự động khi mở lại HUB (kể cả Fullbright, Float, Freecam, Speed, Jump, FOV, ESP, Noclip...)
--      - Hỗ trợ tương thích ngược file lưu V3.3 cũ & kiểm tra kiểu dữ liệu chống lỗi JSON
--      - Đồng bộ công tắc ngay lập tức kể cả trước khi bật "Lưu Cài Đặt"
--      - Tự khôi phục giá trị gốc (WalkSpeed 16 / JumpPower 50 / FOV 70) khi tắt công tắc
--      - Lưu thêm tọa độ "Lưu Vị Trí" (Tua ngược vị trí) qua CFrame serialization
--   2. [GUI MỚI] Phong cách Obsidian Glass hiện đại:
--      - Thẻ tính năng 2 dòng (tiêu đề + mô tả ngắn) dễ nhìn, hiệu ứng hover mượt
--      - Công tắc có viền phát sáng & animation TweenService Quint mượt mà
--      - Thanh hiển thị số tính năng đang bật & trạng thái Lưu ngay trên Sidebar
--      - 6 bộ màu chủ đạo (Emerald, Cyan, Purple, Crimson, Sunset, Glacier)
--      - Thanh âm lượng nhạc trực quan + hiệu ứng rung nhẹ khi sai mật khẩu
--      - Nút "Lưu ngay" & "Tắt tất cả" trong tab Cài Đặt
--   3. [FIX NHỎ] Sửa lỗi stale defaultVal trong ô nhập số & âm thanh nút Rejoin
--   4. Giữ nguyên tối ưu <200 biến local, icon 8443428287, RightShift, DEX Pro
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
local TeleportService = game:GetService("TeleportService")
local StatsService = game:GetService("Stats")
local LocalPlayer = Players.LocalPlayer

-- ==========================================
-- HỆ THỐNG LƯU CÀI ĐẶT & CÔNG TẮC (PERSISTENCE V3.4)
-- ==========================================
local SAVE_FILE = "MinhDucHub_Save.json"
local canFileIO = (typeof(writefile) == "function")
	and (typeof(readfile) == "function")
	and (typeof(isfile) == "function")

local TOGGLE_KEYS = {
	"speedActive",
	"jumpActive",
	"fovActive",
	"isFreecam",
	"floatEnabled",
	"infJumpEnabled",
	"autoStandEnabled",
	"noclipEnabled",
	"respawnEnabled",
	"espEnabled",
	"playerEspEnabled",
	"fullbrightEnabled",
	"antiAfkEnabled",
}

local function makeDefaultToggles()
	local t = {}
	for _, key in ipairs(TOGGLE_KEYS) do
		t[key] = false
	end
	return t
end

local SaveData = {
	Version = "3.4",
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
	SavedPos = nil,
	Toggles = makeDefaultToggles(),
}

local function loadSavedData()
	if not canFileIO then return false end
	local ok, exists = pcall(isfile, SAVE_FILE)
	if not ok or not exists then return false end
	local okRead, raw = pcall(readfile, SAVE_FILE)
	if not okRead or type(raw) ~= "string" or raw == "" then return false end
	local okDec, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
	if not (okDec and type(decoded) == "table" and decoded.SaveEnabled == true) then
		return false
	end

	SaveData.SaveEnabled = true
	if type(decoded.SoundEnabled) == "boolean" then SaveData.SoundEnabled = decoded.SoundEnabled end
	if type(decoded.RGBEnabled) == "boolean" then SaveData.RGBEnabled = decoded.RGBEnabled end
	if type(decoded.ThemeName) == "string" then SaveData.ThemeName = decoded.ThemeName end

	if type(decoded.SpeedVal) == "number" then SaveData.SpeedVal = decoded.SpeedVal end
	if type(decoded.JumpVal) == "number" then SaveData.JumpVal = decoded.JumpVal end
	if type(decoded.FovVal) == "number" then SaveData.FovVal = math.clamp(decoded.FovVal, 30, 120) end
	if type(decoded.FreecamSpeedVal) == "number" then SaveData.FreecamSpeedVal = decoded.FreecamSpeedVal end
	if type(decoded.FloatSpeedVal) == "number" then SaveData.FloatSpeedVal = decoded.FloatSpeedVal end

	if type(decoded.MusicId) == "string" then SaveData.MusicId = decoded.MusicId end
	if type(decoded.MusicVolume) == "number" then SaveData.MusicVolume = math.clamp(decoded.MusicVolume, 0, 2) end
	if type(decoded.MusicLooped) == "boolean" then SaveData.MusicLooped = decoded.MusicLooped end

	if type(decoded.WinW) == "number" then SaveData.WinW = decoded.WinW end
	if type(decoded.WinH) == "number" then SaveData.WinH = decoded.WinH end
	if type(decoded.WinX) == "number" then SaveData.WinX = decoded.WinX end
	if type(decoded.WinY) == "number" then SaveData.WinY = decoded.WinY end

	if type(decoded.SavedPos) == "table"
		and type(decoded.SavedPos.X) == "number"
		and type(decoded.SavedPos.Y) == "number"
		and type(decoded.SavedPos.Z) == "number" then
		SaveData.SavedPos = decoded.SavedPos
	end

	-- Khôi phục toàn bộ trạng thái công tắc bật/tắt (tương thích ngược V3.3)
	if type(decoded.Toggles) == "table" then
		for _, key in ipairs(TOGGLE_KEYS) do
			if type(decoded.Toggles[key]) == "boolean" then
				SaveData.Toggles[key] = decoded.Toggles[key]
			end
		end
	else
		-- Phòng trường hợp người dùng nâng cấp từ JSON có key phẳng
		for _, key in ipairs(TOGGLE_KEYS) do
			if type(decoded[key]) == "boolean" then
				SaveData.Toggles[key] = decoded[key]
			end
		end
	end

	return true
end

local LoadedFromSave = loadSavedData()

local function writeSaveFile(force)
	if not canFileIO then return false end
	if not force and not SaveData.SaveEnabled then return false end
	SaveData.Version = "3.4"
	local ok = pcall(function()
		writefile(SAVE_FILE, HttpService:JSONEncode(SaveData))
	end)
	return ok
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

local function countActiveToggles()
	local n = 0
	for _, key in ipairs(TOGGLE_KEYS) do
		if SaveData.Toggles[key] == true then
			n += 1
		end
	end
	return n
end

-- ==========================================
-- CẤU HÌNH THEME OBSIDIAN GLASS & ÂM THANH UI
-- ==========================================
local PresetThemes = {
	{Name = "Emerald", C1 = Color3.fromRGB(16, 230, 152), C2 = Color3.fromRGB(14, 175, 240)},
	{Name = "Cyan",    C1 = Color3.fromRGB(28, 212, 255), C2 = Color3.fromRGB(92, 130, 255)},
	{Name = "Purple",  C1 = Color3.fromRGB(186, 108, 255), C2 = Color3.fromRGB(255, 96, 184)},
	{Name = "Crimson", C1 = Color3.fromRGB(255, 86, 104), C2 = Color3.fromRGB(255, 156, 68)},
	{Name = "Sunset",  C1 = Color3.fromRGB(255, 168, 52), C2 = Color3.fromRGB(255, 88, 120)},
	{Name = "Glacier", C1 = Color3.fromRGB(160, 224, 255), C2 = Color3.fromRGB(92, 168, 255)},
}

local function getThemeByName(name)
	for _, t in ipairs(PresetThemes) do
		if t.Name == name then return t end
	end
	return PresetThemes[1]
end

local initTheme = getThemeByName(SaveData.ThemeName)

local Theme = {
	Bg = Color3.fromRGB(9, 11, 16),
	BgElevated = Color3.fromRGB(13, 16, 24),
	Sidebar = Color3.fromRGB(7, 9, 13),
	Card = Color3.fromRGB(16, 19, 28),
	CardHover = Color3.fromRGB(23, 28, 41),
	Input = Color3.fromRGB(11, 14, 21),
	BorderSubtle = Color3.fromRGB(48, 56, 78),
	SwitchOff = Color3.fromRGB(36, 42, 58),
	Text = Color3.fromRGB(242, 246, 255),
	SubText = Color3.fromRGB(148, 158, 182),
	Muted = Color3.fromRGB(114, 124, 148),
	Accent = initTheme.C1,
	Accent2 = initTheme.C2,
	Danger = Color3.fromRGB(238, 72, 88),
	Warning = Color3.fromRGB(255, 196, 62),
	Success = Color3.fromRGB(24, 204, 138),
}

local Runtime = {
	SoundEnabled = SaveData.SoundEnabled,
	RGBEnabled = SaveData.RGBEnabled,
	HubAlive = true,
	IsResizing = false,
	LoadedCount = 0,
	CurrentRgbColor = initTheme.C1,
}

local SoundIds = {
	Click = "rbxassetid://6895079853",
	Toggle = "rbxassetid://6042053626",
	Tab = "rbxassetid://6895079853",
	Success = "rbxassetid://4590662766",
	Error = "rbxassetid://4590657391",
	Notify = "rbxassetid://4590662766",
}

local function safeParentGui(gui, displayOrder)
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = displayOrder or 999
	pcall(function() gui.IgnoreGuiInset = true end)
	local ok = pcall(function()
		if gethui then
			gui.Parent = gethui()
		elseif syn and syn.protect_gui then
			syn.protect_gui(gui)
			gui.Parent = CoreGui
		else
			gui.Parent = CoreGui
		end
	end)
	if not ok or not gui.Parent then
		local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
		if pg then gui.Parent = pg end
	end
end

local SoundContainer = Instance.new("Folder")
SoundContainer.Name = "MinhDucHubSounds"
pcall(function() SoundContainer.Parent = CoreGui end)
if not SoundContainer.Parent then
	pcall(function() SoundContainer.Parent = LocalPlayer:WaitForChild("PlayerGui", 5) end)
end

local function playSound(kind, volume, pitch)
	if not Runtime.SoundEnabled or not Runtime.HubAlive then return end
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
local ActiveSwitches = {}
local SwitchControllers = {}
local StatusCallbacks = {}

local function registerStroke(stroke, isSoft)
	table.insert(AllStrokes, {Obj = stroke, Soft = isSoft == true})
end

local function registerAccent(obj, prop)
	table.insert(AccentObjects, {Obj = obj, Prop = prop})
end

local function refreshStatusUI()
	for _, fn in ipairs(StatusCallbacks) do
		pcall(fn)
	end
end

local function applyThemeAccent(color1, color2, themeName)
	Theme.Accent = color1
	Theme.Accent2 = color2 or color1
	if themeName then
		SaveData.ThemeName = themeName
		writeSaveFile()
	end
	for i = #AccentObjects, 1, -1 do
		local item = AccentObjects[i]
		if item.Obj and item.Obj.Parent then
			item.Obj[item.Prop] = color1
		else
			table.remove(AccentObjects, i)
		end
	end
	for i = #ActiveSwitches, 1, -1 do
		local sw = ActiveSwitches[i]
		if sw.Btn and sw.Btn.Parent then
			if sw.IsOn() then
				sw.Btn.BackgroundColor3 = color1
				if sw.Stroke then sw.Stroke.Color = color1 end
			end
		else
			table.remove(ActiveSwitches, i)
		end
	end
	if not Runtime.RGBEnabled then
		for i = #AllStrokes, 1, -1 do
			local entry = AllStrokes[i]
			if entry.Obj and entry.Obj.Parent then
				entry.Obj.Color = entry.Soft and Theme.BorderSubtle or color1
			else
				table.remove(AllStrokes, i)
			end
		end
	end
	refreshStatusUI()
end

task.spawn(function()
	local hue = 0
	while Runtime.HubAlive do
		if Runtime.RGBEnabled then
			hue = (hue + 0.0022) % 1
			local color = Color3.fromHSV(hue, 0.72, 0.96)
			Runtime.CurrentRgbColor = color
			for i = #AllStrokes, 1, -1 do
				local entry = AllStrokes[i]
				if entry.Obj and entry.Obj.Parent then
					entry.Obj.Color = color
				else
					table.remove(AllStrokes, i)
				end
			end
		end
		task.wait(0.025)
	end
end)

local function addCorner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = parent
	return c
end

local function addStroke(parent, thickness, useRgb, color, transparency, isSoft)
	local st = Instance.new("UIStroke")
	st.Thickness = thickness or 1
	st.Color = color or (isSoft and Theme.BorderSubtle or Theme.Accent)
	st.Transparency = transparency or 0.25
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = parent
	if useRgb then registerStroke(st, isSoft) end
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
			TweenService:Create(btn, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundColor3 = hoverColor}):Play()
		end)
		btn.MouseLeave:Connect(function()
			TweenService:Create(btn, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundColor3 = normalColor}):Play()
		end)
	end
	btn.Activated:Connect(function()
		playSound(soundKind or "Click", 0.3, 1.05)
	end)
end

-- ==========================================
-- HỆ THỐNG THÔNG BÁO (OBSIDIAN TOAST)
-- ==========================================
local NotifyGui = Instance.new("ScreenGui")
NotifyGui.Name = "HubNotificationSystem"
safeParentGui(NotifyGui, 1050)

local NotifyStack = Instance.new("Frame", NotifyGui)
NotifyStack.Size = UDim2.new(0, 276, 1, -24)
NotifyStack.Position = UDim2.new(1, -290, 0, 12)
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
	local title = "MinhDuc Hub"
	local glyph = "✓"
	if kind == "error" then
		accent = Theme.Danger
		title = "Thông báo lỗi"
		glyph = "!"
	elseif kind == "info" then
		accent = Theme.Accent2
		title = "Cập nhật"
		glyph = "i"
	end

	local holder = Instance.new("Frame", NotifyStack)
	holder.Size = UDim2.new(1, 0, 0, 56)
	holder.BackgroundTransparency = 1

	local card = Instance.new("Frame", holder)
	card.Size = UDim2.new(1, 0, 1, 0)
	card.Position = UDim2.new(1, 36, 0, 0)
	card.BackgroundColor3 = Theme.BgElevated
	card.BackgroundTransparency = 0.04
	card.BorderSizePixel = 0
	card.ClipsDescendants = true
	addCorner(card, 12)
	addStroke(card, 1.1, kind ~= "error", accent, 0.35, kind ~= "error")

	local badge = Instance.new("TextLabel", card)
	badge.Size = UDim2.new(0, 26, 0, 26)
	badge.Position = UDim2.new(0, 11, 0.5, -13)
	badge.BackgroundColor3 = accent
	badge.BackgroundTransparency = 0.82
	badge.Font = Enum.Font.GothamBlack
	badge.TextSize = 12
	badge.TextColor3 = accent
	badge.Text = glyph
	addCorner(badge, 8)

	local tLbl = Instance.new("TextLabel", card)
	tLbl.Size = UDim2.new(1, -54, 0, 15)
	tLbl.Position = UDim2.new(0, 46, 0, 10)
	tLbl.BackgroundTransparency = 1
	tLbl.Font = Enum.Font.GothamBold
	tLbl.TextSize = 10
	tLbl.TextColor3 = accent
	tLbl.TextXAlignment = Enum.TextXAlignment.Left
	tLbl.Text = title

	local notifyText = Instance.new("TextLabel", card)
	notifyText.Size = UDim2.new(1, -54, 0, 24)
	notifyText.Position = UDim2.new(0, 46, 0, 24)
	notifyText.BackgroundTransparency = 1
	notifyText.Font = Enum.Font.GothamMedium
	notifyText.TextSize = 11
	notifyText.TextColor3 = Theme.Text
	notifyText.TextXAlignment = Enum.TextXAlignment.Left
	notifyText.TextYAlignment = Enum.TextYAlignment.Top
	notifyText.TextTruncate = Enum.TextTruncate.AtEnd
	notifyText.TextWrapped = true
	notifyText.Text = text

	local progress = Instance.new("Frame", card)
	progress.Size = UDim2.new(1, 0, 0, 2)
	progress.Position = UDim2.new(0, 0, 1, -2)
	progress.BackgroundColor3 = accent
	progress.BorderSizePixel = 0

	TweenService:Create(card, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Position = UDim2.new(0, 0, 0, 0)}):Play()
	TweenService:Create(progress, TweenInfo.new(3.2, Enum.EasingStyle.Linear), {Size = UDim2.new(0, 0, 0, 2)}):Play()
	task.delay(3.2, function()
		if not card or not card.Parent then return end
		local t = TweenService:Create(card, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = UDim2.new(1, 36, 0, 0)})
		t:Play()
		t.Completed:Connect(function()
			if holder then holder:Destroy() end
		end)
	end)
end

-- ==========================================
-- PANEL ĐĂNG NHẬP & CHỌN THIẾT BỊ (OBSIDIAN GLASS)
-- ==========================================
local PassGui = Instance.new("ScreenGui")
PassGui.Name = "AdminLoginGUI"
PassGui.Enabled = false
safeParentGui(PassGui, 1020)

local PassFrame = Instance.new("Frame", PassGui)
PassFrame.Size = UDim2.new(0, 316, 0, 252)
PassFrame.Position = UDim2.new(0.5, -158, 0.5, -126)
PassFrame.BackgroundColor3 = Theme.Bg
PassFrame.BorderSizePixel = 0
PassFrame.ClipsDescendants = true
addCorner(PassFrame, 16)
local PassStroke = addStroke(PassFrame, 1.5, false, Theme.Accent, 0.25)

local PassInput, SubmitBtn, DeviceFrame, PcBtn, MobileBtn
do
	local TopAccentLine = Instance.new("Frame", PassFrame)
	TopAccentLine.Size = UDim2.new(1, 0, 0, 3)
	TopAccentLine.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	TopAccentLine.BorderSizePixel = 0
	addGradient(TopAccentLine, Theme.Accent, Theme.Accent2, 0)

	local AvatarRing = Instance.new("Frame", PassFrame)
	AvatarRing.Size = UDim2.new(0, 68, 0, 68)
	AvatarRing.Position = UDim2.new(0.5, -34, 0, 18)
	AvatarRing.BackgroundColor3 = Theme.Card
	AvatarRing.BorderSizePixel = 0
	addCorner(AvatarRing, 34)
	addStroke(AvatarRing, 1.8, true, Theme.Accent, 0.15)

	local FallbackTxt = Instance.new("TextLabel", AvatarRing)
	FallbackTxt.Size = UDim2.new(1, 0, 1, 0)
	FallbackTxt.BackgroundTransparency = 1
	FallbackTxt.Font = Enum.Font.GothamBlack
	FallbackTxt.TextSize = 20
	FallbackTxt.TextColor3 = Theme.Accent
	FallbackTxt.Text = "MD"
	FallbackTxt.ZIndex = 4

	local PassFaceIcon = Instance.new("ImageLabel", AvatarRing)
	PassFaceIcon.Name = "FaceIcon"
	PassFaceIcon.Size = UDim2.new(1, -6, 1, -6)
	PassFaceIcon.Position = UDim2.new(0, 3, 0, 3)
	PassFaceIcon.BackgroundTransparency = 1
	PassFaceIcon.BorderSizePixel = 0
	PassFaceIcon.ImageTransparency = 0
	PassFaceIcon.ZIndex = 5
	PassFaceIcon.ScaleType = Enum.ScaleType.Crop
	addCorner(PassFaceIcon, 31)

	task.spawn(function()
		local candidates = {
			"rbxthumb://type=AvatarHeadShot&id=8443428287&w=150&h=150",
			"rbxthumb://type=Asset&id=8443428287&w=150&h=150",
			"rbxassetid://8443428287",
			"rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=150&h=150",
		}
		for _, url in ipairs(candidates) do
			if not PassFaceIcon or not PassFaceIcon.Parent then break end
			PassFaceIcon.Image = url
			local startWait = tick()
			while tick() - startWait < 1.2 do
				if not PassFaceIcon or not PassFaceIcon.Parent then return end
				if PassFaceIcon.IsLoaded then
					FallbackTxt.Visible = false
					return
				end
				task.wait(0.1)
			end
		end
	end)

	local PassTitle = Instance.new("TextLabel", PassFrame)
	PassTitle.Size = UDim2.new(1, -24, 0, 24)
	PassTitle.Position = UDim2.new(0, 12, 0, 94)
	PassTitle.BackgroundTransparency = 1
	PassTitle.Font = Enum.Font.GothamBlack
	PassTitle.TextColor3 = Theme.Text
	PassTitle.TextSize = 15
	PassTitle.Text = "MinhDuc Hub V3.4"

	local PassSub = Instance.new("TextLabel", PassFrame)
	PassSub.Size = UDim2.new(1, -24, 0, 16)
	PassSub.Position = UDim2.new(0, 12, 0, 118)
	PassSub.BackgroundTransparency = 1
	PassSub.Font = Enum.Font.GothamMedium
	PassSub.TextColor3 = Theme.SubText
	PassSub.TextSize = 11
	PassSub.Text = "Nhập mật khẩu để mở khóa • by mi28egj"

	local PassInputHolder = Instance.new("Frame", PassFrame)
	PassInputHolder.Size = UDim2.new(1, -40, 0, 38)
	PassInputHolder.Position = UDim2.new(0, 20, 0, 146)
	PassInputHolder.BackgroundColor3 = Theme.Input
	PassInputHolder.BorderSizePixel = 0
	addCorner(PassInputHolder, 10)
	local InputStroke = addStroke(PassInputHolder, 1, false, Theme.BorderSubtle, 0.2)

	PassInput = Instance.new("TextBox", PassInputHolder)
	PassInput.Size = UDim2.new(1, -46, 1, 0)
	PassInput.Position = UDim2.new(0, 12, 0, 0)
	PassInput.BackgroundTransparency = 1
	PassInput.TextColor3 = Theme.Text
	PassInput.PlaceholderColor3 = Theme.Muted
	PassInput.Font = Enum.Font.GothamMedium
	PassInput.TextSize = 12
	PassInput.PlaceholderText = "Nhập mật khẩu..."
	PassInput.Text = ""
	PassInput.ClearTextOnFocus = false

	PassInput.Focused:Connect(function()
		InputStroke.Color = Theme.Accent
		InputStroke.Transparency = 0.1
	end)
	PassInput.FocusLost:Connect(function()
		InputStroke.Color = Theme.BorderSubtle
		InputStroke.Transparency = 0.2
	end)

	local EyeBtn = Instance.new("TextButton", PassInputHolder)
	EyeBtn.Size = UDim2.new(0, 30, 0, 30)
	EyeBtn.Position = UDim2.new(1, -34, 0.5, -15)
	EyeBtn.BackgroundTransparency = 1
	EyeBtn.Font = Enum.Font.GothamBold
	EyeBtn.TextSize = 13
	EyeBtn.TextColor3 = Theme.Muted
	EyeBtn.Text = "👁"
	local hiddenMask = false
	local realPassText = ""
	PassInput:GetPropertyChangedSignal("Text"):Connect(function()
		if hiddenMask then
			local cur = PassInput.Text
			if #cur > #realPassText then
				realPassText = realPassText .. cur:sub(#realPassText + 1)
			elseif #cur < #realPassText then
				realPassText = realPassText:sub(1, #cur)
			end
			if PassInput.Text ~= string.rep("•", #realPassText) then
				PassInput.Text = string.rep("•", #realPassText)
			end
		else
			realPassText = PassInput.Text
		end
		PassFrame:SetAttribute("RealPass", realPassText)
	end)
	EyeBtn.Activated:Connect(function()
		playSound("Click", 0.2, 1.15)
		hiddenMask = not hiddenMask
		if hiddenMask then
			EyeBtn.Text = "🙈"
			PassInput.Text = string.rep("•", #realPassText)
		else
			EyeBtn.Text = "👁"
			PassInput.Text = realPassText
		end
	end)
	PassFrame:SetAttribute("RealPass", "")

	SubmitBtn = Instance.new("TextButton", PassFrame)
	SubmitBtn.Size = UDim2.new(1, -40, 0, 38)
	SubmitBtn.Position = UDim2.new(0, 20, 0, 196)
	SubmitBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	SubmitBtn.TextColor3 = Color3.fromRGB(8, 12, 18)
	SubmitBtn.Font = Enum.Font.GothamBlack
	SubmitBtn.TextSize = 12
	SubmitBtn.Text = "MỞ KHÓA DASHBOARD"
	addCorner(SubmitBtn, 10)
	addGradient(SubmitBtn, Theme.Accent, Theme.Accent2, 0)
	addButtonFX(SubmitBtn, nil, nil, "Click")

	DeviceFrame = Instance.new("Frame", PassGui)
	DeviceFrame.Size = UDim2.new(0, 336, 0, 168)
	DeviceFrame.Position = UDim2.new(0.5, -168, 0.5, -84)
	DeviceFrame.BackgroundColor3 = Theme.Bg
	DeviceFrame.BorderSizePixel = 0
	DeviceFrame.Visible = false
	DeviceFrame.ClipsDescendants = true
	addCorner(DeviceFrame, 16)
	addStroke(DeviceFrame, 1.5, true, Theme.Accent, 0.2)

	local DevTopLine = Instance.new("Frame", DeviceFrame)
	DevTopLine.Size = UDim2.new(1, 0, 0, 3)
	DevTopLine.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	DevTopLine.BorderSizePixel = 0
	addGradient(DevTopLine, Theme.Accent, Theme.Accent2, 0)

	local DeviceTitle = Instance.new("TextLabel", DeviceFrame)
	DeviceTitle.Size = UDim2.new(1, -24, 0, 26)
	DeviceTitle.Position = UDim2.new(0, 12, 0, 16)
	DeviceTitle.BackgroundTransparency = 1
	DeviceTitle.Font = Enum.Font.GothamBlack
	DeviceTitle.TextColor3 = Theme.Text
	DeviceTitle.TextSize = 15
	DeviceTitle.Text = "Chọn giao diện thiết bị"

	local DeviceSub = Instance.new("TextLabel", DeviceFrame)
	DeviceSub.Size = UDim2.new(1, -24, 0, 16)
	DeviceSub.Position = UDim2.new(0, 12, 0, 40)
	DeviceSub.BackgroundTransparency = 1
	DeviceSub.Font = Enum.Font.Gotham
	DeviceSub.TextColor3 = Theme.SubText
	DeviceSub.TextSize = 11
	DeviceSub.Text = LoadedFromSave and ("Phát hiện " .. countActiveToggles() .. " công tắc đã lưu sẵn sàng khôi phục") or "Bạn có thể kéo giãn cửa sổ sau khi mở"

	PcBtn = Instance.new("TextButton", DeviceFrame)
	PcBtn.Size = UDim2.new(0.5, -26, 0, 74)
	PcBtn.Position = UDim2.new(0, 18, 0, 74)
	PcBtn.BackgroundColor3 = Theme.Card
	PcBtn.TextColor3 = Theme.Text
	PcBtn.Font = Enum.Font.GothamBold
	PcBtn.TextSize = 12
	PcBtn.Text = "💻 Máy tính\n540 × 350"
	addCorner(PcBtn, 12)
	addStroke(PcBtn, 1.1, false, Theme.Accent2, 0.35)
	addButtonFX(PcBtn, Theme.CardHover, Theme.Card, "Success")

	MobileBtn = Instance.new("TextButton", DeviceFrame)
	MobileBtn.Size = UDim2.new(0.5, -26, 0, 74)
	MobileBtn.Position = UDim2.new(0.5, 8, 0, 74)
	MobileBtn.BackgroundColor3 = Theme.Card
	MobileBtn.TextColor3 = Theme.Accent
	MobileBtn.Font = Enum.Font.GothamBold
	MobileBtn.TextSize = 12
	MobileBtn.Text = "📱 Di động\n360 × 260"
	addCorner(MobileBtn, 12)
	addStroke(MobileBtn, 1.1, false, Theme.Accent, 0.35)
	addButtonFX(MobileBtn, Theme.CardHover, Theme.Card, "Success")
end

-- ==========================================
-- LOADING SCREEN (OBSIDIAN GLASS)
-- ==========================================
do
	local LoadingGui = Instance.new("ScreenGui")
	LoadingGui.Name = "MinhDucHubLoading"
	safeParentGui(LoadingGui, 1040)

	local LoadingFrame = Instance.new("Frame", LoadingGui)
	LoadingFrame.Size = UDim2.new(0, 326, 0, 152)
	LoadingFrame.Position = UDim2.new(0.5, -163, 0.5, -76)
	LoadingFrame.BackgroundColor3 = Theme.Bg
	LoadingFrame.BorderSizePixel = 0
	LoadingFrame.ClipsDescendants = true
	addCorner(LoadingFrame, 16)
	addStroke(LoadingFrame, 1.5, true, Theme.Accent, 0.2)

	local TopBar = Instance.new("Frame", LoadingFrame)
	TopBar.Size = UDim2.new(1, 0, 0, 3)
	TopBar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	TopBar.BorderSizePixel = 0
	addGradient(TopBar, Theme.Accent, Theme.Accent2, 0)

	local LoadingTitle = Instance.new("TextLabel", LoadingFrame)
	LoadingTitle.Size = UDim2.new(1, -24, 0, 32)
	LoadingTitle.Position = UDim2.new(0, 12, 0, 22)
	LoadingTitle.BackgroundTransparency = 1
	LoadingTitle.Font = Enum.Font.GothamBlack
	LoadingTitle.TextColor3 = Theme.Text
	LoadingTitle.TextSize = 19
	LoadingTitle.Text = "MINHDUC HUB V3.4"
	addGradient(LoadingTitle, Theme.Accent, Theme.Accent2, 0)

	local LoadingSub = Instance.new("TextLabel", LoadingFrame)
	LoadingSub.Size = UDim2.new(1, -24, 0, 18)
	LoadingSub.Position = UDim2.new(0, 12, 0, 58)
	LoadingSub.BackgroundTransparency = 1
	LoadingSub.Font = Enum.Font.GothamMedium
	LoadingSub.TextColor3 = Theme.SubText
	LoadingSub.TextSize = 11
	LoadingSub.Text = "Đang khởi tạo hệ thống..."

	local BarBackground = Instance.new("Frame", LoadingFrame)
	BarBackground.Size = UDim2.new(1, -44, 0, 8)
	BarBackground.Position = UDim2.new(0, 22, 0, 96)
	BarBackground.BackgroundColor3 = Theme.Input
	BarBackground.BorderSizePixel = 0
	addCorner(BarBackground, 4)

	local BarFill = Instance.new("Frame", BarBackground)
	BarFill.Size = UDim2.new(0, 0, 1, 0)
	BarFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	BarFill.BorderSizePixel = 0
	addCorner(BarFill, 4)
	addGradient(BarFill, Theme.Accent, Theme.Accent2, 0)

	local PctLbl = Instance.new("TextLabel", LoadingFrame)
	PctLbl.Size = UDim2.new(1, -44, 0, 16)
	PctLbl.Position = UDim2.new(0, 22, 0, 112)
	PctLbl.BackgroundTransparency = 1
	PctLbl.Font = Enum.Font.GothamBold
	PctLbl.TextSize = 10
	PctLbl.TextColor3 = Theme.Muted
	PctLbl.TextXAlignment = Enum.TextXAlignment.Right
	PctLbl.Text = "0%"

	task.spawn(function()
		local steps = {
			{pct = 28, msg = "Đang nạp giao diện Obsidian Glass..."},
			{pct = 58, msg = "Đang kết nối âm thanh & trình phát nhạc..."},
			{pct = 86, msg = LoadedFromSave and ("Đang nạp " .. countActiveToggles() .. " công tắc đã lưu...") or "Đang tích hợp DEX Explorer Pro..."},
			{pct = 100, msg = "Sẵn sàng! Đang mở đăng nhập..."},
		}
		for i = 1, 100 do
			for _, s in ipairs(steps) do
				if i <= s.pct then
					LoadingSub.Text = s.msg
					break
				end
			end
			PctLbl.Text = i .. "%"
			BarFill.Size = UDim2.new(i / 100, 0, 1, 0)
			task.wait(0.008)
		end
		task.wait(0.12)
		if LoadingGui then LoadingGui:Destroy() end
		if PassGui then PassGui.Enabled = true end
	end)
end

-- ==========================================
-- MAIN GUI (OBSIDIAN GLASS DASHBOARD)
-- ==========================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "ModernDashboardHUB"
ScreenGui.Enabled = false
safeParentGui(ScreenGui, 1000)

local SelectionHighlight = Instance.new("Highlight")
SelectionHighlight.Name = "DexSelectionHighlight"
SelectionHighlight.FillColor = Theme.Accent2
SelectionHighlight.FillTransparency = 0.52
SelectionHighlight.OutlineColor = Theme.Accent
SelectionHighlight.OutlineTransparency = 0
SelectionHighlight.Enabled = false
SelectionHighlight.Parent = ScreenGui

local ToggleButton = Instance.new("ImageButton")
ToggleButton.Name = "HUBToggle"
ToggleButton.Size = UDim2.new(0, 50, 0, 50)
ToggleButton.Position = UDim2.new(0, 16, 0, 16)
ToggleButton.BackgroundColor3 = Theme.Bg
ToggleButton.BackgroundTransparency = 0.06
ToggleButton.Image = "rbxassetid://5771949440"
ToggleButton.ZIndex = 20
ToggleButton.Parent = ScreenGui
addCorner(ToggleButton, 25)
addStroke(ToggleButton, 1.8, true, Theme.Accent, 0.1)

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 540, 0, 350)
MainFrame.Position = UDim2.new(0.5, -270, 0.5, -175)
MainFrame.BackgroundColor3 = Theme.Bg
MainFrame.BackgroundTransparency = 0.04
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Visible = false
MainFrame.ClipsDescendants = true
MainFrame.ZIndex = 5
MainFrame.Parent = ScreenGui
addCorner(MainFrame, 14)
addStroke(MainFrame, 1.6, true, Theme.Accent, 0.12)

do
	local MainBackgroundImage = Instance.new("ImageLabel", MainFrame)
	MainBackgroundImage.Name = "BackgroundImage"
	MainBackgroundImage.Size = UDim2.new(1, 0, 1, 0)
	MainBackgroundImage.Image = "rbxassetid://13314371732"
	MainBackgroundImage.ImageTransparency = 0.89
	MainBackgroundImage.ScaleType = Enum.ScaleType.Crop
	MainBackgroundImage.BackgroundTransparency = 1
	MainBackgroundImage.ZIndex = 1

	local TopGlowBar = Instance.new("Frame", MainFrame)
	TopGlowBar.Size = UDim2.new(1, 0, 0, 2)
	TopGlowBar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	TopGlowBar.BorderSizePixel = 0
	TopGlowBar.ZIndex = 10
	addGradient(TopGlowBar, Theme.Accent, Theme.Accent2, 0)
end

local SideBar = Instance.new("Frame", MainFrame)
SideBar.Name = "SideBar"
SideBar.Size = UDim2.new(0, 142, 1, 0)
SideBar.BackgroundColor3 = Theme.Sidebar
SideBar.BackgroundTransparency = 0.08
SideBar.BorderSizePixel = 0
SideBar.ZIndex = 2
addCorner(SideBar, 14)

local FpsLabel, PlayersLabel, PingLabel, ActiveStatLabel, SaveStatLabel, TabContainer
do
	local SmoothPatch = Instance.new("Frame", SideBar)
	SmoothPatch.Size = UDim2.new(0, 16, 1, 0)
	SmoothPatch.Position = UDim2.new(1, -16, 0, 0)
	SmoothPatch.BackgroundColor3 = Theme.Sidebar
	SmoothPatch.BackgroundTransparency = 0.08
	SmoothPatch.BorderSizePixel = 0
	SmoothPatch.ZIndex = 2

	local SideDivider = Instance.new("Frame", SideBar)
	SideDivider.Size = UDim2.new(0, 1, 1, -2)
	SideDivider.Position = UDim2.new(1, -1, 0, 2)
	SideDivider.BackgroundColor3 = Theme.BorderSubtle
	SideDivider.BackgroundTransparency = 0.35
	SideDivider.BorderSizePixel = 0
	SideDivider.ZIndex = 3

	local BrandWrap = Instance.new("Frame", SideBar)
	BrandWrap.Size = UDim2.new(1, -20, 0, 38)
	BrandWrap.Position = UDim2.new(0, 11, 0, 12)
	BrandWrap.BackgroundTransparency = 1
	BrandWrap.ZIndex = 3

	local BrandBadge = Instance.new("TextLabel", BrandWrap)
	BrandBadge.Size = UDim2.new(0, 28, 0, 28)
	BrandBadge.Position = UDim2.new(0, 0, 0, 3)
	BrandBadge.BackgroundColor3 = Theme.Accent
	BrandBadge.BackgroundTransparency = 0.84
	BrandBadge.Font = Enum.Font.GothamBlack
	BrandBadge.TextSize = 11
	BrandBadge.TextColor3 = Theme.Accent
	BrandBadge.Text = "MD"
	BrandBadge.ZIndex = 4
	addCorner(BrandBadge, 8)
	registerAccent(BrandBadge, "BackgroundColor3")
	registerAccent(BrandBadge, "TextColor3")

	local BrandLabel = Instance.new("TextLabel", BrandWrap)
	BrandLabel.Size = UDim2.new(1, -34, 0, 18)
	BrandLabel.Position = UDim2.new(0, 34, 0, 1)
	BrandLabel.BackgroundTransparency = 1
	BrandLabel.Font = Enum.Font.GothamBlack
	BrandLabel.TextColor3 = Theme.Text
	BrandLabel.TextSize = 12
	BrandLabel.TextXAlignment = Enum.TextXAlignment.Left
	BrandLabel.Text = "MINHDUC"
	BrandLabel.ZIndex = 4

	local SubBrand = Instance.new("TextLabel", BrandWrap)
	SubBrand.Size = UDim2.new(1, -34, 0, 13)
	SubBrand.Position = UDim2.new(0, 34, 0, 17)
	SubBrand.BackgroundTransparency = 1
	SubBrand.Font = Enum.Font.GothamMedium
	SubBrand.TextColor3 = Theme.Muted
	SubBrand.TextSize = 9
	SubBrand.TextXAlignment = Enum.TextXAlignment.Left
	SubBrand.Text = "V3.4 • Obsidian"
	SubBrand.ZIndex = 4

	local InfoStatsFrame = Instance.new("Frame", SideBar)
	InfoStatsFrame.Size = UDim2.new(1, -18, 0, 82)
	InfoStatsFrame.Position = UDim2.new(0, 9, 0, 56)
	InfoStatsFrame.BackgroundColor3 = Theme.Card
	InfoStatsFrame.BackgroundTransparency = 0.22
	InfoStatsFrame.ZIndex = 3
	addCorner(InfoStatsFrame, 10)
	addStroke(InfoStatsFrame, 1, false, Theme.BorderSubtle, 0.35)

	local function makeStatRow(yPos, initTxt, col)
		local l = Instance.new("TextLabel", InfoStatsFrame)
		l.Size = UDim2.new(1, -16, 0, 15)
		l.Position = UDim2.new(0, 9, 0, yPos)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBold
		l.TextSize = 9.5
		l.TextColor3 = col
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Text = initTxt
		l.ZIndex = 4
		return l
	end

	FpsLabel = makeStatRow(6, "FPS: --", Theme.Accent)
	registerAccent(FpsLabel, "TextColor3")
	PlayersLabel = makeStatRow(21, "Online: 1/1", Theme.Text)
	PingLabel = makeStatRow(36, "Ping: -- ms", Theme.Accent2)

	local StatDivider = Instance.new("Frame", InfoStatsFrame)
	StatDivider.Size = UDim2.new(1, -16, 0, 1)
	StatDivider.Position = UDim2.new(0, 8, 0, 55)
	StatDivider.BackgroundColor3 = Theme.BorderSubtle
	StatDivider.BackgroundTransparency = 0.4
	StatDivider.BorderSizePixel = 0
	StatDivider.ZIndex = 4

	ActiveStatLabel = makeStatRow(60, "Bật: 0/" .. #TOGGLE_KEYS, Theme.SubText)
	ActiveStatLabel.TextSize = 9

	SaveStatLabel = Instance.new("TextLabel", InfoStatsFrame)
	SaveStatLabel.Size = UDim2.new(0, 52, 0, 15)
	SaveStatLabel.Position = UDim2.new(1, -59, 0, 60)
	SaveStatLabel.BackgroundTransparency = 1
	SaveStatLabel.Font = Enum.Font.GothamBold
	SaveStatLabel.TextSize = 8.5
	SaveStatLabel.TextColor3 = SaveData.SaveEnabled and Theme.Success or Theme.Muted
	SaveStatLabel.TextXAlignment = Enum.TextXAlignment.Right
	SaveStatLabel.Text = SaveData.SaveEnabled and "LƯU: ON" or "LƯU: OFF"
	SaveStatLabel.ZIndex = 4

	TabContainer = Instance.new("ScrollingFrame", SideBar)
	TabContainer.Size = UDim2.new(1, -16, 1, -160)
	TabContainer.Position = UDim2.new(0, 8, 0, 148)
	TabContainer.BackgroundTransparency = 1
	TabContainer.BorderSizePixel = 0
	TabContainer.ScrollBarThickness = 2
	TabContainer.AutomaticCanvasSize = Enum.AutomaticSize.Y
	TabContainer.CanvasSize = UDim2.new(0, 0, 0, 0)
	TabContainer.ZIndex = 3

	local TabListLayout = Instance.new("UIListLayout", TabContainer)
	TabListLayout.Padding = UDim.new(0, 4)

	table.insert(StatusCallbacks, function()
		if ActiveStatLabel and ActiveStatLabel.Parent then
			local c = countActiveToggles()
			ActiveStatLabel.Text = "Bật: " .. c .. "/" .. #TOGGLE_KEYS
			ActiveStatLabel.TextColor3 = c > 0 and Theme.Accent or Theme.SubText
		end
		if SaveStatLabel and SaveStatLabel.Parent then
			SaveStatLabel.Text = SaveData.SaveEnabled and "LƯU: ON" or "LƯU: OFF"
			SaveStatLabel.TextColor3 = SaveData.SaveEnabled and Theme.Success or Theme.Muted
		end
	end)
end

local TopHeader = Instance.new("Frame", MainFrame)
TopHeader.Size = UDim2.new(1, -143, 0, 42)
TopHeader.Position = UDim2.new(0, 143, 0, 2)
TopHeader.BackgroundColor3 = Theme.BgElevated
TopHeader.BackgroundTransparency = 0.45
TopHeader.BorderSizePixel = 0
TopHeader.ZIndex = 3

local HeaderTitle = Instance.new("TextLabel", TopHeader)
HeaderTitle.Size = UDim2.new(1, -60, 0, 18)
HeaderTitle.Position = UDim2.new(0, 14, 0, 6)
HeaderTitle.BackgroundTransparency = 1
HeaderTitle.Font = Enum.Font.GothamBlack
HeaderTitle.TextSize = 13
HeaderTitle.TextColor3 = Theme.Text
HeaderTitle.TextXAlignment = Enum.TextXAlignment.Left
HeaderTitle.Text = "Di Chuyển & Vật Lý"
HeaderTitle.ZIndex = 4

local HeaderSub = Instance.new("TextLabel", TopHeader)
HeaderSub.Size = UDim2.new(1, -60, 0, 13)
HeaderSub.Position = UDim2.new(0, 14, 0, 23)
HeaderSub.BackgroundTransparency = 1
HeaderSub.Font = Enum.Font.Gotham
HeaderSub.TextSize = 9.5
HeaderSub.TextColor3 = Theme.Muted
HeaderSub.TextXAlignment = Enum.TextXAlignment.Left
HeaderSub.Text = "RightShift ẩn/hiện • Tự động đồng bộ công tắc"
HeaderSub.ZIndex = 4

do
	local HeaderLine = Instance.new("Frame", TopHeader)
	HeaderLine.Size = UDim2.new(1, 0, 0, 1)
	HeaderLine.Position = UDim2.new(0, 0, 1, -1)
	HeaderLine.BackgroundColor3 = Theme.BorderSubtle
	HeaderLine.BackgroundTransparency = 0.4
	HeaderLine.BorderSizePixel = 0
	HeaderLine.ZIndex = 4

	local MinBtn = Instance.new("TextButton", TopHeader)
	MinBtn.Size = UDim2.new(0, 26, 0, 26)
	MinBtn.Position = UDim2.new(1, -36, 0.5, -13)
	MinBtn.BackgroundColor3 = Theme.Card
	MinBtn.TextColor3 = Theme.SubText
	MinBtn.Font = Enum.Font.GothamBold
	MinBtn.TextSize = 12
	MinBtn.Text = "—"
	MinBtn.ZIndex = 5
	addCorner(MinBtn, 7)
	addStroke(MinBtn, 1, false, Theme.BorderSubtle, 0.4)
	addButtonFX(MinBtn, Theme.CardHover, Theme.Card, "Click")
	MinBtn.Activated:Connect(function()
		MainFrame.Visible = false
	end)
end

local ContentArea = Instance.new("Frame", MainFrame)
ContentArea.Name = "ContentArea"
ContentArea.Size = UDim2.new(1, -152, 1, -54)
ContentArea.Position = UDim2.new(0, 148, 0, 48)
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
	pad.PaddingLeft = UDim.new(0, 6)
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 14)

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
-- TRẠNG THÁI TÍNH NĂNG (ĐỒNG BỘ TRỰC TIẾP VỚI SaveData.Toggles)
-- ==========================================
local State = {
	SpeedVal = SaveData.SpeedVal,
	JumpVal = SaveData.JumpVal,
	FovVal = SaveData.FovVal,
	FreecamSpeedVal = SaveData.FreecamSpeedVal,
	floatMoveSpeed = SaveData.FloatSpeedVal,
	currentFloatHeight = 0,
	isHoldingUp = false,
	isHoldingDown = false,
	SavedLocation = SaveData.SavedPos and CFrame.new(SaveData.SavedPos.X, SaveData.SavedPos.Y, SaveData.SavedPos.Z) or nil,
}
for _, key in ipairs(TOGGLE_KEYS) do
	State[key] = SaveData.Toggles[key] == true
end

local function setToggleState(key, value)
	local b = value == true
	State[key] = b
	SaveData.Toggles[key] = b
	writeSaveFile()
	refreshStatusUI()
end

local OrigLighting = {
	Brightness = Lighting.Brightness,
	ClockTime = Lighting.ClockTime,
	FogEnd = Lighting.FogEnd,
	GlobalShadows = Lighting.GlobalShadows,
	Ambient = Lighting.Ambient,
}

-- ==========================================
-- BUILDER COMPONENT (OBSIDIAN GLASS)
-- ==========================================
local function makeSectionHeader(parent, text)
	local holder = Instance.new("Frame", parent)
	holder.Size = UDim2.new(1, 0, 0, 20)
	holder.BackgroundTransparency = 1

	local lbl = Instance.new("TextLabel", holder)
	lbl.Size = UDim2.new(1, -4, 1, 0)
	lbl.Position = UDim2.new(0, 2, 0, 2)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 10
	lbl.TextColor3 = Theme.Muted
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Text = text
	return holder
end

local function makeCard(parent, height)
	local frame = Instance.new("Frame", parent)
	frame.Size = UDim2.new(1, 0, 0, height or 46)
	frame.BackgroundColor3 = Theme.Card
	frame.BackgroundTransparency = 0.14
	frame.BorderSizePixel = 0
	addCorner(frame, 10)
	local st = addStroke(frame, 1, true, Theme.BorderSubtle, 0.55, true)

	frame.MouseEnter:Connect(function()
		TweenService:Create(frame, TweenInfo.new(0.14, Enum.EasingStyle.Quad), {BackgroundColor3 = Theme.CardHover}):Play()
	end)
	frame.MouseLeave:Connect(function()
		TweenService:Create(frame, TweenInfo.new(0.14, Enum.EasingStyle.Quad), {BackgroundColor3 = Theme.Card}):Play()
	end)
	return frame, st
end

local function makeSwitch(parent, callback, defaultState, saveKey)
	local state = defaultState == true
	local btn = Instance.new("TextButton", parent)
	btn.Size = UDim2.new(0, 44, 0, 24)
	btn.Position = UDim2.new(1, -54, 0.5, -12)
	btn.BackgroundColor3 = state and Theme.Accent or Theme.SwitchOff
	btn.Text = ""
	btn.AutoButtonColor = false
	addCorner(btn, 12)
	local swStroke = addStroke(btn, 1, false, state and Theme.Accent or Theme.BorderSubtle, state and 0.15 or 0.45)

	local knob = Instance.new("Frame", btn)
	knob.Size = UDim2.new(0, 18, 0, 18)
	knob.Position = state and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
	knob.BackgroundColor3 = state and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(190, 200, 222)
	addCorner(knob, 9)

	local function applyVisual(newVal, instant)
		state = newVal == true
		local bgCol = state and Theme.Accent or Theme.SwitchOff
		local pos = state and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
		local knobCol = state and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(190, 200, 222)
		swStroke.Color = state and Theme.Accent or Theme.BorderSubtle
		swStroke.Transparency = state and 0.15 or 0.45
		if instant then
			btn.BackgroundColor3 = bgCol
			knob.Position = pos
			knob.BackgroundColor3 = knobCol
		else
			TweenService:Create(btn, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {BackgroundColor3 = bgCol}):Play()
			TweenService:Create(knob, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Position = pos, BackgroundColor3 = knobCol}):Play()
		end
	end

	local controller = {
		Button = btn,
		GetState = function() return state end,
		SetState = function(newVal, fireCallback, instant)
			applyVisual(newVal, instant)
			if fireCallback and callback then
				callback(newVal == true)
			end
		end,
	}

	if saveKey then
		SwitchControllers[saveKey] = controller
	end
	table.insert(ActiveSwitches, {
		Btn = btn,
		Stroke = swStroke,
		IsOn = function() return state end,
	})

	btn.Activated:Connect(function()
		local nextVal = not state
		playSound("Toggle", 0.3, nextVal and 1.24 or 0.86)
		applyVisual(nextVal, false)
		if callback then callback(nextVal) end
	end)
	return controller
end

local function createFeatureToggle(parent, text, subText, callback, defaultState, saveKey)
	local hasSub = (subText ~= nil and subText ~= "")
	local frame = makeCard(parent, hasSub and 48 or 42)

	local label = Instance.new("TextLabel", frame)
	label.Size = UDim2.new(1, -76, 0, hasSub and 18 or 42)
	label.Position = UDim2.new(0, 12, 0, hasSub and 7 or 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 11
	label.TextColor3 = Theme.Text
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Text = text

	if hasSub then
		local desc = Instance.new("TextLabel", frame)
		desc.Size = UDim2.new(1, -76, 0, 14)
		desc.Position = UDim2.new(0, 12, 0, 26)
		desc.BackgroundTransparency = 1
		desc.Font = Enum.Font.Gotham
		desc.TextSize = 9.5
		desc.TextColor3 = Theme.Muted
		desc.TextXAlignment = Enum.TextXAlignment.Left
		desc.TextTruncate = Enum.TextTruncate.AtEnd
		desc.Text = subText
	end

	makeSwitch(frame, callback, defaultState, saveKey)
	return frame
end

local function createInputToggle(parent, text, subText, defaultVal, valueColor, onValueChange, onToggle, defaultState, saveKey)
	local frame = makeCard(parent, 50)
	local lastValidVal = defaultVal

	local label = Instance.new("TextLabel", frame)
	label.Size = UDim2.new(1, -134, 0, 18)
	label.Position = UDim2.new(0, 12, 0, 8)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 11
	label.TextColor3 = Theme.Text
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Text = text

	local desc = Instance.new("TextLabel", frame)
	desc.Size = UDim2.new(1, -134, 0, 14)
	desc.Position = UDim2.new(0, 12, 0, 27)
	desc.BackgroundTransparency = 1
	desc.Font = Enum.Font.Gotham
	desc.TextSize = 9.5
	desc.TextColor3 = Theme.Muted
	desc.TextXAlignment = Enum.TextXAlignment.Left
	desc.TextTruncate = Enum.TextTruncate.AtEnd
	desc.Text = subText or ""

	local box = Instance.new("TextBox", frame)
	box.Size = UDim2.new(0, 56, 0, 26)
	box.Position = UDim2.new(1, -118, 0.5, -13)
	box.BackgroundColor3 = Theme.Input
	box.TextColor3 = valueColor or Theme.Accent
	box.Font = Enum.Font.GothamBold
	box.TextSize = 11
	box.Text = tostring(defaultVal)
	box.ClearTextOnFocus = false
	addCorner(box, 7)
	local boxStroke = addStroke(box, 1, false, Theme.BorderSubtle, 0.35)

	box.Focused:Connect(function()
		boxStroke.Color = valueColor or Theme.Accent
		boxStroke.Transparency = 0.1
	end)
	box.FocusLost:Connect(function()
		boxStroke.Color = Theme.BorderSubtle
		boxStroke.Transparency = 0.35
		local num = tonumber(box.Text)
		if num then
			lastValidVal = num
			onValueChange(num)
			playSound("Click", 0.2, 1.2)
		else
			box.Text = tostring(lastValidVal)
		end
	end)

	makeSwitch(frame, onToggle, defaultState == true, saveKey)
	return frame
end

-- ==========================================
-- DEX EXPLORER (TAB WORLD)
-- ==========================================
local StopCameraView, PlayDexLoadingAnimation, RenderFolder
do
	local DexMain = Instance.new("Frame", ContainerWorld)
	DexMain.Size = UDim2.new(1, 0, 1, 0)
	DexMain.BackgroundTransparency = 1

	local DexTitleBar = Instance.new("Frame", DexMain)
	DexTitleBar.Size = UDim2.new(1, 0, 0, 28)
	DexTitleBar.BackgroundColor3 = Theme.Card
	DexTitleBar.BorderSizePixel = 0
	addCorner(DexTitleBar, 9)
	addStroke(DexTitleBar, 1, false, Theme.BorderSubtle, 0.45)

	local PathText = Instance.new("TextLabel", DexTitleBar)
	PathText.Size = UDim2.new(1, -18, 1, 0)
	PathText.Position = UDim2.new(0, 10, 0, 0)
	PathText.BackgroundTransparency = 1
	PathText.Text = "📁 game"
	PathText.TextColor3 = Theme.Text
	PathText.Font = Enum.Font.GothamBold
	PathText.TextSize = 11
	PathText.TextTruncate = Enum.TextTruncate.AtEnd
	PathText.TextXAlignment = Enum.TextXAlignment.Left

	local BackBtn = Instance.new("TextButton", DexMain)
	BackBtn.Size = UDim2.new(0, 72, 0, 28)
	BackBtn.Position = UDim2.new(0, 0, 0, 34)
	BackBtn.BackgroundColor3 = Theme.Card
	BackBtn.TextColor3 = Theme.Text
	BackBtn.Text = "⬅ Trở về"
	BackBtn.Font = Enum.Font.GothamBold
	BackBtn.TextSize = 10
	addCorner(BackBtn, 8)
	addStroke(BackBtn, 1, false, Theme.BorderSubtle, 0.45)
	addButtonFX(BackBtn, Theme.CardHover, Theme.Card, "Click")

	local SearchBox = Instance.new("TextBox", DexMain)
	SearchBox.Size = UDim2.new(1, -78, 0, 28)
	SearchBox.Position = UDim2.new(0, 78, 0, 34)
	SearchBox.BackgroundColor3 = Theme.Input
	SearchBox.TextColor3 = Theme.Text
	SearchBox.Text = ""
	SearchBox.PlaceholderText = "Tìm tên object trong game..."
	SearchBox.PlaceholderColor3 = Theme.Muted
	SearchBox.Font = Enum.Font.Gotham
	SearchBox.TextSize = 11
	SearchBox.ClearTextOnFocus = false
	addCorner(SearchBox, 8)
	addStroke(SearchBox, 1, false, Theme.BorderSubtle, 0.45)

	local ScrollList = Instance.new("ScrollingFrame", DexMain)
	ScrollList.Size = UDim2.new(1, 0, 1, -102)
	ScrollList.Position = UDim2.new(0, 0, 0, 68)
	ScrollList.BackgroundColor3 = Color3.fromRGB(7, 9, 13)
	ScrollList.BackgroundTransparency = 0.25
	ScrollList.BorderSizePixel = 0
	ScrollList.CanvasSize = UDim2.new(0, 0, 0, 0)
	ScrollList.ScrollBarThickness = 3
	ScrollList.ScrollBarImageColor3 = Theme.Accent
	ScrollList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	addCorner(ScrollList, 10)
	addStroke(ScrollList, 1, false, Theme.BorderSubtle, 0.5)

	local ListPad = Instance.new("UIPadding", ScrollList)
	ListPad.PaddingLeft = UDim.new(0, 4)
	ListPad.PaddingRight = UDim.new(0, 4)
	ListPad.PaddingTop = UDim.new(0, 4)
	ListPad.PaddingBottom = UDim.new(0, 4)

	local UIListDex = Instance.new("UIListLayout", ScrollList)
	UIListDex.SortOrder = Enum.SortOrder.LayoutOrder
	UIListDex.Padding = UDim.new(0, 3)

	local ActionFrame = Instance.new("Frame", DexMain)
	ActionFrame.Size = UDim2.new(1, 0, 0, 28)
	ActionFrame.Position = UDim2.new(0, 0, 1, -28)
	ActionFrame.BackgroundTransparency = 1

	local UIListAction = Instance.new("UIListLayout", ActionFrame)
	UIListAction.FillDirection = Enum.FillDirection.Horizontal
	UIListAction.Padding = UDim.new(0, 5)

	local function createActionButton(text, color, widthScale)
		local btn = Instance.new("TextButton", ActionFrame)
		btn.Size = UDim2.new(widthScale, -4, 1, 0)
		btn.BackgroundColor3 = color
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.Text = text
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 10
		btn.Visible = false
		addCorner(btn, 7)
		addButtonFX(btn, nil, nil, "Click")
		return btn
	end

	local BtnCopyName = createActionButton("Copy tên", Color3.fromRGB(190, 128, 12), 0.25)
	local BtnDelete = createActionButton("Xóa", Color3.fromRGB(190, 52, 62), 0.22)
	local BtnTP = createActionButton("TP tới", Color3.fromRGB(0, 132, 218), 0.23)
	local BtnView = createActionButton("Xem Cam", Color3.fromRGB(14, 168, 114), 0.30)

	local DexLoadingFrame = Instance.new("Frame", ContainerWorld)
	DexLoadingFrame.Size = UDim2.new(1, 0, 1, 0)
	DexLoadingFrame.BackgroundColor3 = Theme.Bg
	DexLoadingFrame.BackgroundTransparency = 0.08
	DexLoadingFrame.ZIndex = 10
	DexLoadingFrame.Visible = false
	addCorner(DexLoadingFrame, 12)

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
		BtnCopyName.Visible = false
		BtnDelete.Visible = false
		BtnTP.Visible = false
		BtnView.Visible = false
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
		row.Size = UDim2.new(1, -2, 0, 28)
		row.BackgroundColor3 = (SelectedObject == child) and Color3.fromRGB(0, 108, 205) or Theme.Card
		row.BorderSizePixel = 0
		row.LayoutOrder = 100
		row.Parent = ScrollList
		addCorner(row, 6)

		local selectBtn = Instance.new("TextButton", row)
		selectBtn.Size = UDim2.new(1, -56, 1, 0)
		selectBtn.Position = UDim2.new(0, 4, 0, 0)
		selectBtn.BackgroundTransparency = 1
		selectBtn.TextColor3 = Theme.Text
		selectBtn.TextXAlignment = Enum.TextXAlignment.Left
		selectBtn.Font = Enum.Font.GothamMedium
		selectBtn.TextSize = 10
		selectBtn.TextTruncate = Enum.TextTruncate.AtEnd
		local hasChildren = #child:GetChildren() > 0
		selectBtn.Text = (hasChildren and "📂 " or "📄 ") .. child.Name .. "  ·  " .. child.ClassName

		selectBtn.Activated:Connect(function()
			playSound("Click", 0.25, 1.15)
			if SelectedBtn and SelectedBtn.Parent then SelectedBtn.BackgroundColor3 = Theme.Card end
			SelectedObject = child
			SelectedBtn = row
			row.BackgroundColor3 = Color3.fromRGB(0, 108, 205)
			UpdateActionButtons(child)
		end)

		if hasChildren then
			local openBtn = Instance.new("TextButton", row)
			openBtn.Size = UDim2.new(0, 48, 0, 20)
			openBtn.Position = UDim2.new(1, -52, 0.5, -10)
			openBtn.BackgroundColor3 = Color3.fromRGB(14, 152, 110)
			openBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			openBtn.Text = "Mở →"
			openBtn.Font = Enum.Font.GothamBold
			openBtn.TextSize = 9
			addCorner(openBtn, 5)
			addButtonFX(openBtn, Color3.fromRGB(20, 182, 132), Color3.fromRGB(14, 152, 110), "Click")
			openBtn.Activated:Connect(function()
				PlayDexLoadingAnimation("Đang tải thư mục...", function() RenderFolder(child) end)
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
					if SelectedObject == child then SelectedObject = nil UpdateActionButtons(nil) end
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
		PathText.Text = "🔍 Tìm kiếm: " .. query
		local count = 0
		for _, obj in ipairs(game:GetDescendants()) do
			if count >= 120 then break end
			if obj.Name:lower():find(query, 1, true) then
				count += 1
				local row = Instance.new("Frame", ScrollList)
				row.Size = UDim2.new(1, -2, 0, 27)
				row.BackgroundColor3 = Theme.Card
				row.BorderSizePixel = 0
				addCorner(row, 6)
				local btn = Instance.new("TextButton", row)
				btn.Size = UDim2.new(1, -8, 1, 0)
				btn.Position = UDim2.new(0, 6, 0, 0)
				btn.BackgroundTransparency = 1
				btn.TextColor3 = Theme.Text
				btn.Text = "📄 " .. obj:GetFullName() .. "  ·  " .. obj.ClassName
				btn.TextXAlignment = Enum.TextXAlignment.Left
				btn.Font = Enum.Font.GothamMedium
				btn.TextSize = 10
				btn.TextTruncate = Enum.TextTruncate.AtEnd
				btn.Activated:Connect(function()
					playSound("Click", 0.25, 1.15)
					if SelectedBtn and SelectedBtn.Parent then SelectedBtn.BackgroundColor3 = Theme.Card end
					SelectedObject = obj
					SelectedBtn = row
					row.BackgroundColor3 = Color3.fromRGB(0, 108, 205)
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
		if cam then
			cam.CameraType = Enum.CameraType.Custom
			local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
			if hum then cam.CameraSubject = hum end
		end
		IsViewingCam = false
		BtnView.Text = "Xem Cam"
		BtnView.BackgroundColor3 = Color3.fromRGB(14, 168, 114)
	end

	BtnView.Activated:Connect(function()
		if IsViewingCam then StopCameraView() return end
		if not GetObjectCFrame(SelectedObject) then return end
		IsViewingCam = true
		BtnView.Text = "Tắt Cam"
		BtnView.BackgroundColor3 = Color3.fromRGB(190, 52, 62)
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
					initialPinchDist = dist
					initialCamDist = CamDistance
				else
					CamDistance = math.clamp(initialCamDist * (initialPinchDist / math.max(dist, 1)), 2, 200)
				end
			end
		end)
		TouchConnEnd = UserInputService.TouchEnded:Connect(function(touch)
			if activeTouches[touch] then activeTouches[touch] = nil touchCount = math.max(0, touchCount - 1) end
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
-- ĐIỀU HƯỚNG TABS (OBSIDIAN GLASS)
-- ==========================================
local Tabs = {}
local function createTabBtn(icon, labelText, titleText, subTitle, targetContainer, onFirstOpen)
	local btn = Instance.new("TextButton", TabContainer)
	btn.Size = UDim2.new(1, 0, 0, 32)
	btn.BackgroundColor3 = Theme.Card
	btn.BackgroundTransparency = 1
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.ZIndex = 3
	addCorner(btn, 8)

	local indicator = Instance.new("Frame", btn)
	indicator.Size = UDim2.new(0, 3, 0, 16)
	indicator.Position = UDim2.new(0, 4, 0.5, -8)
	indicator.BackgroundColor3 = Theme.Accent
	indicator.BorderSizePixel = 0
	indicator.Visible = false
	addCorner(indicator, 2)
	registerAccent(indicator, "BackgroundColor3")

	local lbl = Instance.new("TextLabel", btn)
	lbl.Size = UDim2.new(1, -18, 1, 0)
	lbl.Position = UDim2.new(0, 13, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 11
	lbl.TextColor3 = Theme.Muted
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Text = icon .. "  " .. labelText
	lbl.ZIndex = 4

	local tabData = {Btn = btn, Ind = indicator, Lbl = lbl, Container = targetContainer, Title = titleText, Sub = subTitle}
	table.insert(Tabs, tabData)

	btn.MouseEnter:Connect(function()
		if not targetContainer.Visible then
			TweenService:Create(btn, TweenInfo.new(0.12), {BackgroundTransparency = 0.65}):Play()
		end
	end)
	btn.MouseLeave:Connect(function()
		if not targetContainer.Visible then
			TweenService:Create(btn, TweenInfo.new(0.12), {BackgroundTransparency = 1}):Play()
		end
	end)

	btn.Activated:Connect(function()
		playSound("Tab", 0.28, 1.15)
		for _, t in ipairs(Tabs) do
			local active = (t == tabData)
			t.Container.Visible = active
			t.Ind.Visible = active
			TweenService:Create(t.Btn, TweenInfo.new(0.16, Enum.EasingStyle.Quad), {BackgroundTransparency = active and 0.14 or 1}):Play()
			t.Lbl.TextColor3 = active and Theme.Text or Theme.Muted
			t.Lbl.Font = active and Enum.Font.GothamBold or Enum.Font.GothamMedium
		end
		HeaderTitle.Text = titleText
		HeaderSub.Text = subTitle
		if onFirstOpen then onFirstOpen() end
	end)
	return tabData
end

do
	local IsDexLoadedFirstTime = false
	local Tab1 = createTabBtn("🚀", "Di chuyển", "Di Chuyển & Vật Lý", "Tất cả công tắc đều được tự động lưu khi bật chế độ Lưu", Container1)
	createTabBtn("👁", "Hiển thị", "Hiển Thị & Dịch Chuyển", "ESP, Fullbright, góc nhìn FOV và dịch chuyển nhanh", Container2)
	createTabBtn("♪", "Nhạc (ID)", "Trình Phát Nhạc", "Tự động lưu ID bài hát, âm lượng và chế độ lặp", ContainerMusic)
	createTabBtn("⌘", "World DEX", "DEX Explorer Pro", "Duyệt cấu trúc game, tìm kiếm và điều khiển camera", ContainerWorld, function()
		if not IsDexLoadedFirstTime then
			IsDexLoadedFirstTime = true
			PlayDexLoadingAnimation("Khởi tạo DEX Explorer...", function() RenderFolder(game) end)
		end
	end)
	createTabBtn("⚙", "Cài đặt", "Cài Đặt & Lưu Trữ", "Quản lý tiến trình đã lưu, chủ đề màu và tiện ích", ContainerSettings)

	Tab1.Btn.BackgroundTransparency = 0.14
	Tab1.Ind.Visible = true
	Tab1.Lbl.TextColor3 = Theme.Text
	Tab1.Lbl.Font = Enum.Font.GothamBold
end

-- ==========================================
-- FLOAT CONTROLLER WIDGET
-- ==========================================
local FloatExternalGui = Instance.new("ScreenGui")
FloatExternalGui.Name = "FloatControllerExternal"
FloatExternalGui.Enabled = false
safeParentGui(FloatExternalGui, 1010)

local ExtFrame = Instance.new("Frame", FloatExternalGui)
ExtFrame.Size = UDim2.new(0, 50, 0, 102)
ExtFrame.Position = UDim2.new(0.86, 0, 0.56, 0)
ExtFrame.BackgroundColor3 = Theme.Bg
ExtFrame.BackgroundTransparency = 0.08
addCorner(ExtFrame, 12)
addStroke(ExtFrame, 1.4, true, Theme.Accent, 0.2)

do
	local ExtUpBtn = Instance.new("TextButton", ExtFrame)
	ExtUpBtn.Size = UDim2.new(0, 36, 0, 36)
	ExtUpBtn.Position = UDim2.new(0.5, -18, 0, 10)
	ExtUpBtn.BackgroundColor3 = Theme.Card
	ExtUpBtn.Font = Enum.Font.GothamBold
	ExtUpBtn.TextSize = 14
	ExtUpBtn.TextColor3 = Theme.Accent
	ExtUpBtn.Text = "▲"
	addCorner(ExtUpBtn, 8)
	addStroke(ExtUpBtn, 1, false, Theme.BorderSubtle, 0.35)
	registerAccent(ExtUpBtn, "TextColor3")

	local ExtDownBtn = Instance.new("TextButton", ExtFrame)
	ExtDownBtn.Size = UDim2.new(0, 36, 0, 36)
	ExtDownBtn.Position = UDim2.new(0.5, -18, 1, -46)
	ExtDownBtn.BackgroundColor3 = Theme.Card
	ExtDownBtn.Font = Enum.Font.GothamBold
	ExtDownBtn.TextSize = 14
	ExtDownBtn.TextColor3 = Theme.Danger
	ExtDownBtn.Text = "▼"
	addCorner(ExtDownBtn, 8)
	addStroke(ExtDownBtn, 1, false, Theme.BorderSubtle, 0.35)

	ExtUpBtn.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			State.isHoldingUp = true
			playSound("Click", 0.2, 1.2)
		end
	end)
	ExtUpBtn.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			State.isHoldingUp = false
		end
	end)
	ExtDownBtn.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			State.isHoldingDown = true
			playSound("Click", 0.2, 0.9)
		end
	end)
	ExtDownBtn.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			State.isHoldingDown = false
		end
	end)
end

-- ==========================================
-- HÀM ÁP DỤNG TÍNH NĂNG (DÙNG CHUNG KHI BẬT & KHI KHÔI PHỤC SAVE)
-- ==========================================
local triggerOldFreecam
local floatPart = nil

local function applyFullbright(s)
	if s then
		Lighting.Brightness = 2
		Lighting.ClockTime = 14
		Lighting.FogEnd = 100000
		Lighting.GlobalShadows = false
		Lighting.Ambient = Color3.fromRGB(178, 178, 178)
	else
		Lighting.Brightness = OrigLighting.Brightness
		Lighting.ClockTime = OrigLighting.ClockTime
		Lighting.FogEnd = OrigLighting.FogEnd
		Lighting.GlobalShadows = OrigLighting.GlobalShadows
		Lighting.Ambient = OrigLighting.Ambient
	end
end

local function applyFloat(s)
	local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if s and hrp then
		State.currentFloatHeight = hrp.Position.Y - 3.4
	end
	FloatExternalGui.Enabled = s
	if not s and floatPart then
		floatPart:Destroy()
		floatPart = nil
	end
end

local function applySpeed(s)
	local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = s and State.SpeedVal or 16
	end
end

local function applyJump(s)
	local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.UseJumpPower = true
		hum.JumpPower = s and State.JumpVal or 50
	end
end

local function applyFov(s)
	local cam = Workspace.CurrentCamera
	if cam then
		cam.FieldOfView = s and State.FovVal or 70
	end
end

local function applyAllSavedToggles()
	local restored = 0
	for _, key in ipairs(TOGGLE_KEYS) do
		if State[key] then
			restored += 1
		end
	end
	if State.speedActive then applySpeed(true) end
	if State.jumpActive then applyJump(true) end
	if State.fovActive then applyFov(true) end
	if State.fullbrightEnabled then applyFullbright(true) end
	if State.floatEnabled then applyFloat(true) end
	if State.isFreecam and triggerOldFreecam then
		task.defer(function()
			pcall(function() triggerOldFreecam(true) end)
		end)
	end
	Runtime.LoadedCount = restored
	refreshStatusUI()
	return restored
end

-- ==========================================
-- TAB 1: MOVEMENT (CÓ LƯU CÔNG TẮC)
-- ==========================================
do
	makeSectionHeader(Container1, "CHỈ SỐ & DI CHUYỂN")

	createInputToggle(Container1, "Tốc Độ Nhân Vật", "WalkSpeed tùy chỉnh (mặc định 16)", State.SpeedVal, Theme.Accent, function(n)
		State.SpeedVal = n
		SaveData.SpeedVal = n
		writeSaveFile()
		if State.speedActive then applySpeed(true) end
	end, function(s)
		setToggleState("speedActive", s)
		applySpeed(s)
		createNotification(s and ("Đã bật Tốc Độ: " .. State.SpeedVal) or "Đã tắt Tốc Độ (16)", "info")
	end, State.speedActive, "speedActive")

	createInputToggle(Container1, "Độ Cao Nhảy (Jump)", "JumpPower tùy chỉnh (mặc định 50)", State.JumpVal, Theme.Accent2, function(n)
		State.JumpVal = n
		SaveData.JumpVal = n
		writeSaveFile()
		if State.jumpActive then applyJump(true) end
	end, function(s)
		setToggleState("jumpActive", s)
		applyJump(s)
		createNotification(s and ("Đã bật Jump Power: " .. State.JumpVal) or "Đã tắt Jump Power (50)", "info")
	end, State.jumpActive, "jumpActive")

	createInputToggle(Container1, "Xuất Hồn (Freecam)", "Điều khiển tự do bằng WASD + Q/E", State.FreecamSpeedVal, Theme.Warning, function(n)
		State.FreecamSpeedVal = n
		SaveData.FreecamSpeedVal = n
		writeSaveFile()
	end, function(s)
		setToggleState("isFreecam", s)
		if triggerOldFreecam then triggerOldFreecam(s) end
		createNotification(s and "Đã bật Freecam (WASD + Q/E)" or "Đã tắt Freecam", "info")
	end, State.isFreecam, "isFreecam")

	createInputToggle(Container1, "Chế Độ Bay (Float)", "Giữ nhân vật trên không kèm nút ▲/▼", State.floatMoveSpeed, Theme.Accent, function(n)
		State.floatMoveSpeed = n
		SaveData.FloatSpeedVal = n
		writeSaveFile()
	end, function(s)
		setToggleState("floatEnabled", s)
		applyFloat(s)
	end, State.floatEnabled, "floatEnabled")

	makeSectionHeader(Container1, "VỊ TRÍ & VẬT LÝ")

	local RewindCard = makeCard(Container1, 50)
	local RewindLabel = Instance.new("TextLabel", RewindCard)
	RewindLabel.Size = UDim2.new(1, -184, 0, 18)
	RewindLabel.Position = UDim2.new(0, 12, 0, 8)
	RewindLabel.BackgroundTransparency = 1
	RewindLabel.Font = Enum.Font.GothamBold
	RewindLabel.TextSize = 11
	RewindLabel.TextColor3 = Theme.Text
	RewindLabel.TextXAlignment = Enum.TextXAlignment.Left
	RewindLabel.Text = "Tua Ngược Vị Trí"

	local RewindSub = Instance.new("TextLabel", RewindCard)
	RewindSub.Size = UDim2.new(1, -184, 0, 14)
	RewindSub.Position = UDim2.new(0, 12, 0, 27)
	RewindSub.BackgroundTransparency = 1
	RewindSub.Font = Enum.Font.Gotham
	RewindSub.TextSize = 9.5
	RewindSub.TextColor3 = Theme.Muted
	RewindSub.TextXAlignment = Enum.TextXAlignment.Left
	RewindSub.Text = State.SavedLocation and "Đã có tọa độ lưu sẵn" or "Lưu và dịch chuyển về điểm cũ"

	local SavePosBtn = Instance.new("TextButton", RewindCard)
	SavePosBtn.Size = UDim2.new(0, 78, 0, 28)
	SavePosBtn.Position = UDim2.new(1, -168, 0.5, -14)
	SavePosBtn.BackgroundColor3 = Color3.fromRGB(12, 118, 206)
	SavePosBtn.Font = Enum.Font.GothamBold
	SavePosBtn.TextSize = 10
	SavePosBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	SavePosBtn.Text = "Lưu vị trí"
	addCorner(SavePosBtn, 7)
	addButtonFX(SavePosBtn, Color3.fromRGB(22, 142, 236), Color3.fromRGB(12, 118, 206), "Click")

	local TeleportBackBtn = Instance.new("TextButton", RewindCard)
	TeleportBackBtn.Size = UDim2.new(0, 78, 0, 28)
	TeleportBackBtn.Position = UDim2.new(1, -86, 0.5, -14)
	TeleportBackBtn.BackgroundColor3 = Color3.fromRGB(116, 62, 208)
	TeleportBackBtn.Font = Enum.Font.GothamBold
	TeleportBackBtn.TextSize = 10
	TeleportBackBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	TeleportBackBtn.Text = "Quay lại"
	addCorner(TeleportBackBtn, 7)
	addButtonFX(TeleportBackBtn, Color3.fromRGB(142, 84, 236), Color3.fromRGB(116, 62, 208), "Click")

	SavePosBtn.Activated:Connect(function()
		local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			State.SavedLocation = hrp.CFrame
			SaveData.SavedPos = {
				X = math.floor(hrp.Position.X * 100) / 100,
				Y = math.floor(hrp.Position.Y * 100) / 100,
				Z = math.floor(hrp.Position.Z * 100) / 100,
			}
			writeSaveFile()
			RewindSub.Text = string.format("Đã lưu: %.0f, %.0f, %.0f", hrp.Position.X, hrp.Position.Y, hrp.Position.Z)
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

	local CoordCard = makeCard(Container1, 46)
	local CoordLbl = Instance.new("TextLabel", CoordCard)
	CoordLbl.Size = UDim2.new(1, -118, 0, 18)
	CoordLbl.Position = UDim2.new(0, 12, 0, 7)
	CoordLbl.BackgroundTransparency = 1
	CoordLbl.Font = Enum.Font.GothamBold
	CoordLbl.TextSize = 11
	CoordLbl.TextColor3 = Theme.Text
	CoordLbl.TextXAlignment = Enum.TextXAlignment.Left
	CoordLbl.Text = "Sao Chép Tọa Độ XYZ"

	local CoordSub = Instance.new("TextLabel", CoordCard)
	CoordSub.Size = UDim2.new(1, -118, 0, 14)
	CoordSub.Position = UDim2.new(0, 12, 0, 25)
	CoordSub.BackgroundTransparency = 1
	CoordSub.Font = Enum.Font.Gotham
	CoordSub.TextSize = 9.5
	CoordSub.TextColor3 = Theme.Muted
	CoordSub.TextXAlignment = Enum.TextXAlignment.Left
	CoordSub.Text = "Chép vị trí hiện tại vào clipboard"

	local CopyCoordBtn = Instance.new("TextButton", CoordCard)
	CopyCoordBtn.Size = UDim2.new(0, 88, 0, 28)
	CopyCoordBtn.Position = UDim2.new(1, -96, 0.5, -14)
	CopyCoordBtn.BackgroundColor3 = Color3.fromRGB(14, 158, 114)
	CopyCoordBtn.Font = Enum.Font.GothamBold
	CopyCoordBtn.TextSize = 10
	CopyCoordBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	CopyCoordBtn.Text = "Copy XYZ"
	addCorner(CopyCoordBtn, 7)
	addButtonFX(CopyCoordBtn, Color3.fromRGB(20, 188, 136), Color3.fromRGB(14, 158, 114), "Success")
	CopyCoordBtn.Activated:Connect(function()
		local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if not hrp then createNotification("Không tìm thấy nhân vật!", "error") return end
		local p = hrp.Position
		local txt = string.format("%.1f, %.1f, %.1f", p.X, p.Y, p.Z)
		if setclipboard then
			setclipboard(txt)
			createNotification("Đã copy XYZ: " .. txt, "info")
		else
			createNotification("XYZ: " .. txt, "info")
		end
	end)

	createFeatureToggle(Container1, "Nhảy Vô Hạn (Infinite Jump)", "Nhấn nhảy liên tục khi đang trên không", function(s)
		setToggleState("infJumpEnabled", s)
	end, State.infJumpEnabled, "infJumpEnabled")

	createFeatureToggle(Container1, "Tự Động Đứng Dậy", "Chống ngã, ngồi hoặc ragdoll bất ngờ", function(s)
		setToggleState("autoStandEnabled", s)
	end, State.autoStandEnabled, "autoStandEnabled")

	createFeatureToggle(Container1, "Đi Xuyên Tường (Noclip)", "Tắt va chạm các bộ phận nhân vật", function(s)
		setToggleState("noclipEnabled", s)
	end, State.noclipEnabled, "noclipEnabled")
end

-- ==========================================
-- TAB 2: VISUALS / TP (CÓ LƯU CÔNG TẮC)
-- ==========================================
do
	makeSectionHeader(Container2, "HIỂN THỊ & HỖ TRỢ")

	createFeatureToggle(Container2, "Hồi Sinh Tại Chỗ Chết", "Quay lại vị trí vừa mất máu khi respawn", function(s)
		setToggleState("respawnEnabled", s)
	end, State.respawnEnabled, "respawnEnabled")

	createFeatureToggle(Container2, "Định Vị NPC / Sinh Vật (ESP)", "Hiển thị viền cam xung quanh NPC", function(s)
		setToggleState("espEnabled", s)
	end, State.espEnabled, "espEnabled")

	createFeatureToggle(Container2, "Định Vị Người Chơi (ESP)", "Hiển thị viền xanh dương quanh người chơi", function(s)
		setToggleState("playerEspEnabled", s)
	end, State.playerEspEnabled, "playerEspEnabled")

	createFeatureToggle(Container2, "Sáng Toàn Phần (Fullbright)", "Loại bỏ bóng tối và sương mù bản đồ", function(s)
		setToggleState("fullbrightEnabled", s)
		applyFullbright(s)
		createNotification(s and "Đã bật Fullbright!" or "Đã khôi phục ánh sáng gốc.", "info")
	end, State.fullbrightEnabled, "fullbrightEnabled")

	createInputToggle(Container2, "Góc Nhìn Camera (FOV)", "Giới hạn an toàn 30° – 120°", State.FovVal, Theme.Accent2, function(n)
		State.FovVal = math.clamp(n, 30, 120)
		SaveData.FovVal = State.FovVal
		writeSaveFile()
		if State.fovActive then applyFov(true) end
	end, function(s)
		setToggleState("fovActive", s)
		applyFov(s)
	end, State.fovActive, "fovActive")

	createFeatureToggle(Container2, "Chống Kick AFK (Anti-AFK)", "Ngăn hệ thống ngắt kết nối khi treo máy", function(s)
		setToggleState("antiAfkEnabled", s)
		createNotification(s and "Đã bật Anti-AFK!" or "Đã tắt Anti-AFK", "info")
	end, State.antiAfkEnabled, "antiAfkEnabled")

	makeSectionHeader(Container2, "DỊCH CHUYỂN NGƯỜI CHƠI")

	local TpCard = makeCard(Container2, 48)
	local TpInput = Instance.new("TextBox", TpCard)
	TpInput.Size = UDim2.new(1, -112, 0, 30)
	TpInput.Position = UDim2.new(0, 9, 0.5, -15)
	TpInput.BackgroundColor3 = Theme.Input
	TpInput.TextColor3 = Theme.Text
	TpInput.PlaceholderColor3 = Theme.Muted
	TpInput.PlaceholderText = "Nhập tên người chơi cần TP..."
	TpInput.Font = Enum.Font.Gotham
	TpInput.TextSize = 11
	TpInput.Text = ""
	TpInput.ClearTextOnFocus = false
	addCorner(TpInput, 7)
	addStroke(TpInput, 1, false, Theme.BorderSubtle, 0.4)

	local TpGoBtn = Instance.new("TextButton", TpCard)
	TpGoBtn.Size = UDim2.new(0, 88, 0, 30)
	TpGoBtn.Position = UDim2.new(1, -96, 0.5, -15)
	TpGoBtn.BackgroundColor3 = Color3.fromRGB(10, 146, 224)
	TpGoBtn.Font = Enum.Font.GothamBold
	TpGoBtn.TextSize = 10
	TpGoBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	TpGoBtn.Text = "TP ngay"
	addCorner(TpGoBtn, 7)
	addButtonFX(TpGoBtn, Color3.fromRGB(24, 172, 250), Color3.fromRGB(10, 146, 224), "Click")

	TpGoBtn.Activated:Connect(function()
		local q = TpInput.Text:lower()
		if q == "" then createNotification("Hãy nhập tên người chơi!", "error") return end
		local found = nil
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LocalPlayer and (p.Name:lower():find(q, 1, true) or p.DisplayName:lower():find(q, 1, true)) then
				found = p
				break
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
	makeSectionHeader(ContainerMusic, "TRẠNG THÁI & ĐIỀU KHIỂN")

	local MusicStatusCard = makeCard(ContainerMusic, 48)
	local MusicBadge = Instance.new("TextLabel", MusicStatusCard)
	MusicBadge.Size = UDim2.new(0, 30, 0, 30)
	MusicBadge.Position = UDim2.new(0, 9, 0.5, -15)
	MusicBadge.BackgroundColor3 = Theme.Accent
	MusicBadge.BackgroundTransparency = 0.85
	MusicBadge.Font = Enum.Font.GothamBlack
	MusicBadge.TextSize = 14
	MusicBadge.TextColor3 = Theme.Accent
	MusicBadge.Text = "♪"
	addCorner(MusicBadge, 8)
	registerAccent(MusicBadge, "BackgroundColor3")
	registerAccent(MusicBadge, "TextColor3")

	local MusicStatusLabel = Instance.new("TextLabel", MusicStatusCard)
	MusicStatusLabel.Size = UDim2.new(1, -56, 0, 18)
	MusicStatusLabel.Position = UDim2.new(0, 46, 0, 7)
	MusicStatusLabel.BackgroundTransparency = 1
	MusicStatusLabel.Font = Enum.Font.GothamBold
	MusicStatusLabel.TextSize = 11
	MusicStatusLabel.TextColor3 = Theme.Text
	MusicStatusLabel.TextXAlignment = Enum.TextXAlignment.Left
	MusicStatusLabel.TextTruncate = Enum.TextTruncate.AtEnd
	MusicStatusLabel.Text = "Chưa phát nhạc"

	local MusicSubLabel = Instance.new("TextLabel", MusicStatusCard)
	MusicSubLabel.Size = UDim2.new(1, -56, 0, 14)
	MusicSubLabel.Position = UDim2.new(0, 46, 0, 26)
	MusicSubLabel.BackgroundTransparency = 1
	MusicSubLabel.Font = Enum.Font.Gotham
	MusicSubLabel.TextSize = 9.5
	MusicSubLabel.TextColor3 = Theme.Muted
	MusicSubLabel.TextXAlignment = Enum.TextXAlignment.Left
	MusicSubLabel.Text = SaveData.MusicId ~= "" and ("ID đã lưu: " .. SaveData.MusicId) or "Dán ID âm thanh Roblox bên dưới"

	local MusicInputCard = makeCard(ContainerMusic, 72)
	local MusicInputLbl = Instance.new("TextLabel", MusicInputCard)
	MusicInputLbl.Size = UDim2.new(1, -20, 0, 16)
	MusicInputLbl.Position = UDim2.new(0, 12, 0, 8)
	MusicInputLbl.BackgroundTransparency = 1
	MusicInputLbl.Font = Enum.Font.GothamBold
	MusicInputLbl.TextSize = 10
	MusicInputLbl.TextColor3 = Theme.SubText
	MusicInputLbl.TextXAlignment = Enum.TextXAlignment.Left
	MusicInputLbl.Text = "ID âm thanh Roblox (ví dụ: 1848354536)"

	local MusicIdBox = Instance.new("TextBox", MusicInputCard)
	MusicIdBox.Size = UDim2.new(1, -54, 0, 32)
	MusicIdBox.Position = UDim2.new(0, 10, 0, 30)
	MusicIdBox.BackgroundColor3 = Theme.Input
	MusicIdBox.TextColor3 = Theme.Text
	MusicIdBox.PlaceholderColor3 = Theme.Muted
	MusicIdBox.PlaceholderText = "Dán ID nhạc hoặc rbxassetid://..."
	MusicIdBox.Font = Enum.Font.GothamMedium
	MusicIdBox.TextSize = 11
	MusicIdBox.Text = SaveData.MusicId or ""
	MusicIdBox.ClearTextOnFocus = false
	addCorner(MusicIdBox, 8)
	addStroke(MusicIdBox, 1, false, Theme.BorderSubtle, 0.4)

	local ClearMusicBtn = Instance.new("TextButton", MusicInputCard)
	ClearMusicBtn.Size = UDim2.new(0, 32, 0, 32)
	ClearMusicBtn.Position = UDim2.new(1, -40, 0, 30)
	ClearMusicBtn.BackgroundColor3 = Theme.Input
	ClearMusicBtn.Font = Enum.Font.GothamBold
	ClearMusicBtn.TextSize = 12
	ClearMusicBtn.TextColor3 = Theme.Danger
	ClearMusicBtn.Text = "✕"
	addCorner(ClearMusicBtn, 8)
	addStroke(ClearMusicBtn, 1, false, Theme.BorderSubtle, 0.4)
	addButtonFX(ClearMusicBtn, Theme.CardHover, Theme.Input, "Click")
	ClearMusicBtn.Activated:Connect(function()
		MusicIdBox.Text = ""
		SaveData.MusicId = ""
		MusicSubLabel.Text = "Đã xóa ID lưu"
		writeSaveFile()
	end)

	local MusicCtrlCard = makeCard(ContainerMusic, 48)
	local MusicPlayBtn = Instance.new("TextButton", MusicCtrlCard)
	MusicPlayBtn.Size = UDim2.new(0.5, -14, 0, 30)
	MusicPlayBtn.Position = UDim2.new(0, 9, 0.5, -15)
	MusicPlayBtn.BackgroundColor3 = Color3.fromRGB(16, 178, 120)
	MusicPlayBtn.Font = Enum.Font.GothamBold
	MusicPlayBtn.TextSize = 11
	MusicPlayBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	MusicPlayBtn.Text = "▶  Phát nhạc"
	addCorner(MusicPlayBtn, 8)
	addButtonFX(MusicPlayBtn, Color3.fromRGB(24, 206, 140), Color3.fromRGB(16, 178, 120), "Success")

	local MusicStopBtn = Instance.new("TextButton", MusicCtrlCard)
	MusicStopBtn.Size = UDim2.new(0.5, -14, 0, 30)
	MusicStopBtn.Position = UDim2.new(0.5, 5, 0.5, -15)
	MusicStopBtn.BackgroundColor3 = Color3.fromRGB(190, 50, 64)
	MusicStopBtn.Font = Enum.Font.GothamBold
	MusicStopBtn.TextSize = 11
	MusicStopBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	MusicStopBtn.Text = "■  Dừng nhạc"
	addCorner(MusicStopBtn, 8)
	addButtonFX(MusicStopBtn, Color3.fromRGB(224, 68, 82), Color3.fromRGB(190, 50, 64), "Click")

	local VolCard = makeCard(ContainerMusic, 60)
	local VolText = Instance.new("TextLabel", VolCard)
	VolText.Size = UDim2.new(1, -110, 0, 18)
	VolText.Position = UDim2.new(0, 12, 0, 10)
	VolText.BackgroundTransparency = 1
	VolText.Font = Enum.Font.GothamBold
	VolText.TextSize = 11
	VolText.TextColor3 = Theme.Text
	VolText.TextXAlignment = Enum.TextXAlignment.Left
	VolText.Text = "Âm lượng: " .. math.floor(MusicSound.Volume * 100 + 0.5) .. "%"

	local VolBarBg = Instance.new("Frame", VolCard)
	VolBarBg.Size = UDim2.new(1, -118, 0, 6)
	VolBarBg.Position = UDim2.new(0, 12, 0, 38)
	VolBarBg.BackgroundColor3 = Theme.Input
	VolBarBg.BorderSizePixel = 0
	addCorner(VolBarBg, 3)

	local VolBarFill = Instance.new("Frame", VolBarBg)
	VolBarFill.Size = UDim2.new(math.clamp(MusicSound.Volume / 2, 0, 1), 0, 1, 0)
	VolBarFill.BackgroundColor3 = Theme.Accent
	VolBarFill.BorderSizePixel = 0
	addCorner(VolBarFill, 3)
	registerAccent(VolBarFill, "BackgroundColor3")

	local VolMinusBtn = Instance.new("TextButton", VolCard)
	VolMinusBtn.Size = UDim2.new(0, 38, 0, 30)
	VolMinusBtn.Position = UDim2.new(1, -90, 0.5, -15)
	VolMinusBtn.BackgroundColor3 = Theme.Input
	VolMinusBtn.Font = Enum.Font.GothamBlack
	VolMinusBtn.TextSize = 16
	VolMinusBtn.TextColor3 = Theme.Danger
	VolMinusBtn.Text = "−"
	addCorner(VolMinusBtn, 8)
	addStroke(VolMinusBtn, 1, false, Theme.BorderSubtle, 0.4)
	addButtonFX(VolMinusBtn, Theme.CardHover, Theme.Input, "Click")

	local VolPlusBtn = Instance.new("TextButton", VolCard)
	VolPlusBtn.Size = UDim2.new(0, 38, 0, 30)
	VolPlusBtn.Position = UDim2.new(1, -47, 0.5, -15)
	VolPlusBtn.BackgroundColor3 = Theme.Input
	VolPlusBtn.Font = Enum.Font.GothamBlack
	VolPlusBtn.TextSize = 16
	VolPlusBtn.TextColor3 = Theme.Accent
	VolPlusBtn.Text = "+"
	addCorner(VolPlusBtn, 8)
	addStroke(VolPlusBtn, 1, false, Theme.BorderSubtle, 0.4)
	addButtonFX(VolPlusBtn, Theme.CardHover, Theme.Input, "Click")

	local function updateVolumeUI()
		VolText.Text = "Âm lượng: " .. math.floor(MusicSound.Volume * 100 + 0.5) .. "%"
		TweenService:Create(VolBarFill, TweenInfo.new(0.14), {Size = UDim2.new(math.clamp(MusicSound.Volume / 2, 0, 1), 0, 1, 0)}):Play()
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
			MusicStatusLabel.Text = "ID nhạc không hợp lệ"
			createNotification("Vui lòng nhập ID nhạc hợp lệ!", "error")
			return
		end
		SaveData.MusicId = id
		writeSaveFile()
		MusicStatusLabel.Text = "Đang tải ID: " .. id .. "..."
		MusicSubLabel.Text = "Đợi Roblox nạp dữ liệu âm thanh"
		pcall(function()
			MusicSound:Stop()
			MusicSound.SoundId = "rbxassetid://" .. id
			MusicSound.TimePosition = 0
			MusicSound:Play()
		end)
		task.delay(2, function()
			if not MusicStatusLabel or not MusicStatusLabel.Parent then return end
			if MusicSound.SoundId == "rbxassetid://" .. id and not MusicSound.IsLoaded then
				MusicStatusLabel.Text = "Không tải được ID: " .. id
				MusicSubLabel.Text = "Âm thanh bị chặn quyền hoặc sai ID"
			elseif MusicSound.SoundId == "rbxassetid://" .. id and MusicSound.IsPlaying then
				MusicStatusLabel.Text = "Đang phát: " .. id
				MusicSubLabel.Text = MusicSound.Looped and "Chế độ lặp đang bật" or "Phát một lần"
			end
		end)
		createNotification("Đang phát nhạc ID: " .. id)
	end

	MusicPlayBtn.Activated:Connect(playMusicFromInput)
	MusicIdBox.FocusLost:Connect(function(enterPressed) if enterPressed then playMusicFromInput() end end)
	MusicStopBtn.Activated:Connect(function()
		pcall(function() MusicSound:Stop() end)
		MusicStatusLabel.Text = "Đã dừng nhạc"
		MusicSubLabel.Text = SaveData.MusicId ~= "" and ("ID đã lưu: " .. SaveData.MusicId) or "Sẵn sàng phát"
		createNotification("Đã tắt nhạc.", "info")
	end)

	createFeatureToggle(ContainerMusic, "Lặp Lại Bài Hát (Loop)", "Tự động phát lại khi kết thúc", function(s)
		MusicSound.Looped = s
		SaveData.MusicLooped = s
		writeSaveFile()
	end, SaveData.MusicLooped)
end

-- ==========================================
-- TAB 5: SETTINGS (LƯU TIẾN TRÌNH + CÔNG TẮC, 6 THEME, TIỆN ÍCH)
-- ==========================================
do
	makeSectionHeader(ContainerSettings, "LƯU TRỮ & TIẾN TRÌNH")

	createFeatureToggle(ContainerSettings, "Lưu Cài Đặt & Công Tắc", "Tự lưu toàn bộ nút bật/tắt, số liệu và giao diện", function(s)
		SaveData.SaveEnabled = s
		refreshStatusUI()
		if s then
			if canFileIO then
				local ok = writeSaveFile(true)
				if ok then
					createNotification("Đã lưu " .. countActiveToggles() .. "/" .. #TOGGLE_KEYS .. " công tắc & cài đặt!")
				else
					createNotification("Không ghi được file lưu!", "error")
				end
			else
				createNotification("Executor không hỗ trợ lưu file!", "error")
			end
		else
			deleteSaveFile()
			createNotification("Đã tắt lưu & xóa dữ liệu cũ.", "info")
		end
	end, SaveData.SaveEnabled, "__saveEnabled")

	local SaveInfoCard = makeCard(ContainerSettings, 48)
	local SaveInfoTitle = Instance.new("TextLabel", SaveInfoCard)
	SaveInfoTitle.Size = UDim2.new(1, -184, 0, 18)
	SaveInfoTitle.Position = UDim2.new(0, 12, 0, 7)
	SaveInfoTitle.BackgroundTransparency = 1
	SaveInfoTitle.Font = Enum.Font.GothamBold
	SaveInfoTitle.TextSize = 10.5
	SaveInfoTitle.TextColor3 = Theme.Text
	SaveInfoTitle.TextXAlignment = Enum.TextXAlignment.Left
	SaveInfoTitle.Text = "Đồng bộ ngay: " .. countActiveToggles() .. "/" .. #TOGGLE_KEYS .. " bật"

	local SaveInfoSub = Instance.new("TextLabel", SaveInfoCard)
	SaveInfoSub.Size = UDim2.new(1, -184, 0, 14)
	SaveInfoSub.Position = UDim2.new(0, 12, 0, 26)
	SaveInfoSub.BackgroundTransparency = 1
	SaveInfoSub.Font = Enum.Font.Gotham
	SaveInfoSub.TextSize = 9.5
	SaveInfoSub.TextColor3 = Theme.Muted
	SaveInfoSub.TextXAlignment = Enum.TextXAlignment.Left
	SaveInfoSub.Text = SAVE_FILE

	table.insert(StatusCallbacks, function()
		if SaveInfoTitle and SaveInfoTitle.Parent then
			SaveInfoTitle.Text = "Đồng bộ ngay: " .. countActiveToggles() .. "/" .. #TOGGLE_KEYS .. " bật"
		end
	end)

	local ForceSaveBtn = Instance.new("TextButton", SaveInfoCard)
	ForceSaveBtn.Size = UDim2.new(0, 78, 0, 28)
	ForceSaveBtn.Position = UDim2.new(1, -168, 0.5, -14)
	ForceSaveBtn.BackgroundColor3 = Color3.fromRGB(14, 158, 114)
	ForceSaveBtn.Font = Enum.Font.GothamBold
	ForceSaveBtn.TextSize = 10
	ForceSaveBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	ForceSaveBtn.Text = "Lưu ngay"
	addCorner(ForceSaveBtn, 7)
	addButtonFX(ForceSaveBtn, Color3.fromRGB(22, 188, 138), Color3.fromRGB(14, 158, 114), "Success")
	ForceSaveBtn.Activated:Connect(function()
		if not canFileIO then
			createNotification("Executor không hỗ trợ writefile!", "error")
			return
		end
		if not SaveData.SaveEnabled then
			SaveData.SaveEnabled = true
			if SwitchControllers["__saveEnabled"] then
				SwitchControllers["__saveEnabled"].SetState(true, false, false)
			end
			refreshStatusUI()
		end
		writeSaveFile(true)
		createNotification("Đã lưu thủ công " .. countActiveToggles() .. " công tắc đang bật!")
	end)

	local ResetTogglesBtn = Instance.new("TextButton", SaveInfoCard)
	ResetTogglesBtn.Size = UDim2.new(0, 78, 0, 28)
	ResetTogglesBtn.Position = UDim2.new(1, -86, 0.5, -14)
	ResetTogglesBtn.BackgroundColor3 = Theme.Input
	ResetTogglesBtn.Font = Enum.Font.GothamBold
	ResetTogglesBtn.TextSize = 10
	ResetTogglesBtn.TextColor3 = Theme.Warning
	ResetTogglesBtn.Text = "Tắt hết"
	addCorner(ResetTogglesBtn, 7)
	addStroke(ResetTogglesBtn, 1, false, Theme.BorderSubtle, 0.4)
	addButtonFX(ResetTogglesBtn, Theme.CardHover, Theme.Input, "Click")
	ResetTogglesBtn.Activated:Connect(function()
		for _, key in ipairs(TOGGLE_KEYS) do
			if SwitchControllers[key] then
				SwitchControllers[key].SetState(false, true, false)
			else
				setToggleState(key, false)
			end
		end
		createNotification("Đã tắt toàn bộ công tắc tính năng.", "info")
	end)

	makeSectionHeader(ContainerSettings, "GIAO DIỆN & ÂM THANH")

	createFeatureToggle(ContainerSettings, "Âm Thanh Khi Bấm", "Phát tiếng click, bật/tắt và thông báo", function(s)
		Runtime.SoundEnabled = s
		SaveData.SoundEnabled = s
		writeSaveFile()
	end, Runtime.SoundEnabled)

	local ThemeCard
	createFeatureToggle(ContainerSettings, "Viền Cầu Vồng (RGB)", "Tắt để chọn 1 trong 6 bộ màu cố định", function(s)
		Runtime.RGBEnabled = s
		SaveData.RGBEnabled = s
		writeSaveFile()
		if ThemeCard then ThemeCard.Visible = not s end
		if not s then applyThemeAccent(Theme.Accent, Theme.Accent2) end
	end, Runtime.RGBEnabled)

	ThemeCard = makeCard(ContainerSettings, 90)
	ThemeCard.Visible = not Runtime.RGBEnabled

	local ThemeLbl = Instance.new("TextLabel", ThemeCard)
	ThemeLbl.Size = UDim2.new(1, -20, 0, 18)
	ThemeLbl.Position = UDim2.new(0, 12, 0, 7)
	ThemeLbl.BackgroundTransparency = 1
	ThemeLbl.Font = Enum.Font.GothamBold
	ThemeLbl.TextSize = 10
	ThemeLbl.TextColor3 = Theme.SubText
	ThemeLbl.TextXAlignment = Enum.TextXAlignment.Left
	ThemeLbl.Text = "Màu chủ đạo Obsidian Glass (6 bộ màu)"

	local ThemeGridHolder = Instance.new("Frame", ThemeCard)
	ThemeGridHolder.Size = UDim2.new(1, -20, 0, 56)
	ThemeGridHolder.Position = UDim2.new(0, 10, 0, 26)
	ThemeGridHolder.BackgroundTransparency = 1

	local ThemeGrid = Instance.new("UIGridLayout", ThemeGridHolder)
	ThemeGrid.CellSize = UDim2.new(0.333, -4, 0, 25)
	ThemeGrid.CellPadding = UDim2.new(0, 6, 0, 6)

	for _, t in ipairs(PresetThemes) do
		local tb = Instance.new("TextButton", ThemeGridHolder)
		tb.BackgroundColor3 = t.C1
		tb.Text = t.Name
		tb.Font = Enum.Font.GothamBold
		tb.TextSize = 10
		tb.TextColor3 = Color3.fromRGB(10, 14, 22)
		addCorner(tb, 7)
		addGradient(tb, t.C1, t.C2, 15)
		addButtonFX(tb, nil, nil, "Click")
		tb.Activated:Connect(function()
			applyThemeAccent(t.C1, t.C2, t.Name)
			createNotification("Đã đổi màu chủ đạo: " .. t.Name, "info")
		end)
	end

	makeSectionHeader(ContainerSettings, "TIỆN ÍCH NHANH")

	local UtilCard = makeCard(ContainerSettings, 48)
	local ResetCharBtn = Instance.new("TextButton", UtilCard)
	ResetCharBtn.Size = UDim2.new(0.333, -8, 0, 30)
	ResetCharBtn.Position = UDim2.new(0, 8, 0.5, -15)
	ResetCharBtn.BackgroundColor3 = Color3.fromRGB(192, 132, 12)
	ResetCharBtn.Font = Enum.Font.GothamBold
	ResetCharBtn.TextSize = 10
	ResetCharBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	ResetCharBtn.Text = "Reset NV"
	addCorner(ResetCharBtn, 7)
	addButtonFX(ResetCharBtn, Color3.fromRGB(222, 156, 20), Color3.fromRGB(192, 132, 12), "Click")
	ResetCharBtn.Activated:Connect(function()
		local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum.Health = 0 end
	end)

	local RejoinBtn = Instance.new("TextButton", UtilCard)
	RejoinBtn.Size = UDim2.new(0.333, -8, 0, 30)
	RejoinBtn.Position = UDim2.new(0.333, 4, 0.5, -15)
	RejoinBtn.BackgroundColor3 = Color3.fromRGB(12, 134, 218)
	RejoinBtn.Font = Enum.Font.GothamBold
	RejoinBtn.TextSize = 10
	RejoinBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	RejoinBtn.Text = "Rejoin"
	addCorner(RejoinBtn, 7)
	addButtonFX(RejoinBtn, Color3.fromRGB(24, 162, 248), Color3.fromRGB(12, 134, 218), "Notify")
	RejoinBtn.Activated:Connect(function()
		writeSaveFile()
		createNotification("Đang kết nối lại server...", "info")
		pcall(function()
			TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
		end)
	end)

	local CenterWinBtn = Instance.new("TextButton", UtilCard)
	CenterWinBtn.Size = UDim2.new(0.334, -10, 0, 30)
	CenterWinBtn.Position = UDim2.new(0.666, 2, 0.5, -15)
	CenterWinBtn.BackgroundColor3 = Color3.fromRGB(102, 68, 208)
	CenterWinBtn.Font = Enum.Font.GothamBold
	CenterWinBtn.TextSize = 10
	CenterWinBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	CenterWinBtn.Text = "Căn giữa"
	addCorner(CenterWinBtn, 7)
	addButtonFX(CenterWinBtn, Color3.fromRGB(128, 92, 236), Color3.fromRGB(102, 68, 208), "Click")
	CenterWinBtn.Activated:Connect(function()
		MainFrame.Size = UDim2.new(0, 540, 0, 350)
		MainFrame.Position = UDim2.new(0.5, -270, 0.5, -175)
		SaveData.WinW, SaveData.WinH, SaveData.WinX, SaveData.WinY = nil, nil, nil, nil
		writeSaveFile()
		createNotification("Đã đặt lại vị trí & kích thước HUB.", "info")
	end)

	local DestroyCard = makeCard(ContainerSettings, 48)
	local DestroyBtn = Instance.new("TextButton", DestroyCard)
	DestroyBtn.Size = UDim2.new(1, -16, 0, 30)
	DestroyBtn.Position = UDim2.new(0, 8, 0.5, -15)
	DestroyBtn.BackgroundColor3 = Color3.fromRGB(186, 46, 62)
	DestroyBtn.Font = Enum.Font.GothamBold
	DestroyBtn.TextSize = 11
	DestroyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	DestroyBtn.Text = "Đóng hoàn toàn MinhDuc Hub"
	addCorner(DestroyBtn, 8)
	addButtonFX(DestroyBtn, Color3.fromRGB(220, 62, 78), Color3.fromRGB(186, 46, 62), "Error")

	DestroyBtn.Activated:Connect(function()
		if StopCameraView then StopCameraView() end
		if triggerOldFreecam then pcall(function() triggerOldFreecam(false) end) end
		if floatPart then floatPart:Destroy() floatPart = nil end
		pcall(function() MusicSound:Stop() end)
		Runtime.HubAlive = false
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
-- LOGIN & MỞ DASHBOARD (KHÔI PHỤC ĐẦY ĐỦ CÔNG TẮC)
-- ==========================================
do
	local basePassPos = PassFrame.Position
	local function shakeLogin()
		task.spawn(function()
			for _, offset in ipairs({-8, 8, -5, 5, -2, 0}) do
				if not PassFrame or not PassFrame.Parent then return end
				PassFrame.Position = UDim2.new(basePassPos.X.Scale, basePassPos.X.Offset + offset, basePassPos.Y.Scale, basePassPos.Y.Offset)
				task.wait(0.03)
			end
		end)
	end

	local function tryLogin()
		local rawPass = PassFrame:GetAttribute("RealPass")
		if rawPass == nil or rawPass == "" then rawPass = PassInput.Text end
		local trimmedPass = string.match(rawPass or "", "^%s*(.-)%s*$")
		if trimmedPass == "MINHDUCHUB" then
			playSound("Success", 0.35, 1.1)
			PassFrame.Visible = false
			DeviceFrame.Visible = true
		else
			playSound("Error", 0.35, 0.9)
			PassInput.Text = ""
			PassFrame:SetAttribute("RealPass", "")
			PassInput.PlaceholderText = "Mật khẩu sai! Thử lại..."
			PassStroke.Color = Theme.Danger
			shakeLogin()
			task.delay(0.85, function()
				if PassStroke and PassStroke.Parent then PassStroke.Color = Theme.Accent end
			end)
		end
	end

	SubmitBtn.Activated:Connect(tryLogin)
	PassInput.FocusLost:Connect(function(enterPressed) if enterPressed then tryLogin() end end)

	local function initDashboard(defaultW, defaultH)
		if PassGui then PassGui:Destroy() end
		local cam = Workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		local w = math.clamp((LoadedFromSave and SaveData.WinW) or defaultW, 300, math.max(330, vp.X - 24))
		local h = math.clamp((LoadedFromSave and SaveData.WinH) or defaultH, 210, math.max(230, vp.Y - 24))
		MainFrame.Size = UDim2.new(0, w, 0, h)

		if LoadedFromSave and SaveData.WinX and SaveData.WinY
			and SaveData.WinX >= 0 and SaveData.WinX <= (vp.X - 80)
			and SaveData.WinY >= 0 and SaveData.WinY <= (vp.Y - 60) then
			MainFrame.Position = UDim2.new(0, SaveData.WinX, 0, SaveData.WinY)
		else
			MainFrame.Position = UDim2.new(0.5, -w/2, 0.5, -h/2)
		end

		ScreenGui.Enabled = true
		MainFrame.Visible = true

		-- Áp dụng toàn bộ công tắc đã lưu ngay khi mở dashboard
		local restored = applyAllSavedToggles()
		if LoadedFromSave then
			createNotification("Đã khôi phục cài đặt & " .. restored .. " công tắc đã lưu!")
		else
			createNotification("MINHDUC HUB V3.4 sẵn sàng! (RightShift ẩn/hiện)")
		end
	end

	PcBtn.Activated:Connect(function() initDashboard(540, 350) end)
	MobileBtn.Activated:Connect(function() initDashboard(360, 260) end)
end

-- ==========================================
-- PHÍM TẮT ẨN / HIỆN HUB (RIGHT SHIFT)
-- ==========================================
UserInputService.InputBegan:Connect(function(input, gp)
	if gp or not Runtime.HubAlive or not ScreenGui.Enabled then return end
	if input.KeyCode == Enum.KeyCode.RightShift then
		playSound("Click", 0.25, MainFrame.Visible and 0.9 or 1.15)
		MainFrame.Visible = not MainFrame.Visible
	end
end)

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
		if not Runtime.HubAlive then return end
		frameCount += 1
		local now = tick()
		if now - lastUpdate >= 1 then
			FpsLabel.Text = "FPS: " .. math.floor(frameCount / (now - lastUpdate))
			PlayersLabel.Text = "Online: " .. #Players:GetPlayers() .. "/" .. Players.MaxPlayers
			local okPing, pingStr = pcall(function()
				return math.floor(StatsService.Network.ServerStatsItem["Data Ping"]:GetValue())
			end)
			PingLabel.Text = "Ping: " .. (okPing and (pingStr .. " ms") or "-- ms")
			frameCount = 0
			lastUpdate = now
		end

		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and not State.isFreecam then
			if State.speedActive then hum.WalkSpeed = State.SpeedVal end
			if State.jumpActive then hum.UseJumpPower = true; hum.JumpPower = State.JumpVal end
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
	while Runtime.HubAlive do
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
	if not Runtime.HubAlive or not State.infJumpEnabled then return end
	local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

LocalPlayer.Idled:Connect(function()
	if Runtime.HubAlive and State.antiAfkEnabled then
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end
end)

task.spawn(function()
	while Runtime.HubAlive do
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
	if Runtime.HubAlive and State.noclipEnabled and not State.isFreecam and LocalPlayer.Character then
		for _, part in ipairs(LocalPlayer.Character:GetDescendants()) do
			if part:IsA("BasePart") then part.CanCollide = false end
		end
	end
end)

RunService.Heartbeat:Connect(function()
	if not Runtime.HubAlive then return end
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
		floatPart:Destroy()
		floatPart = nil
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
	while Runtime.HubAlive do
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
			if isMainDrag and Runtime.IsResizing then return end
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true; moved = false
				dragStart = input.Position
				startPos = targetFrame.Position
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if isMainDrag and Runtime.IsResizing then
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
		BottomRight = {Pos = UDim2.new(1, -3, 1, -3), Anchor = Vector2.new(1, 1), FaceX = 1, FaceY = 1, Text = "◢"},
		BottomLeft = {Pos = UDim2.new(0, 3, 1, -3), Anchor = Vector2.new(0, 1), FaceX = -1, FaceY = 1, Text = "◣"},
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
		handle.TextSize = 12
		handle.AutoButtonColor = false
		handle.ZIndex = 60
		addCorner(handle, 6)
		addStroke(handle, 1, true, Theme.BorderSubtle, 0.35, true)
		registerAccent(handle, "TextColor3")

		handle.MouseEnter:Connect(function()
			TweenService:Create(handle, TweenInfo.new(0.12), {BackgroundTransparency = 0, BackgroundColor3 = Theme.CardHover}):Play()
		end)
		handle.MouseLeave:Connect(function()
			if not Runtime.IsResizing then
				TweenService:Create(handle, TweenInfo.new(0.12), {BackgroundTransparency = 0.25, BackgroundColor3 = Theme.Card}):Play()
			end
		end)
		handle.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				activeResizeHandle = info
				Runtime.IsResizing = true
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
		if Runtime.IsResizing and activeResizeHandle and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - startMousePos
			local newW = math.clamp(startAbsSize.X + delta.X * activeResizeHandle.FaceX, 300, 860)
			local newH = math.clamp(startAbsSize.Y + delta.Y * activeResizeHandle.FaceY, 210, 640)
			local posX = startAbsPos.X
			if activeResizeHandle.FaceX == -1 then posX = startAbsPos.X + (startAbsSize.X - newW) end
			MainFrame.Position = UDim2.new(0, posX, 0, startAbsPos.Y)
			MainFrame.Size = UDim2.new(0, newW, 0, newH)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if Runtime.IsResizing and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			Runtime.IsResizing = false
			activeResizeHandle = nil
			SaveData.WinW = math.floor(MainFrame.AbsoluteSize.X)
			SaveData.WinH = math.floor(MainFrame.AbsoluteSize.Y)
			SaveData.WinX = math.floor(MainFrame.AbsolutePosition.X)
			SaveData.WinY = math.floor(MainFrame.AbsolutePosition.Y)
			writeSaveFile()
		end
	end)
end
