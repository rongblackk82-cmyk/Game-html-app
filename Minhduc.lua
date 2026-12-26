-- ============================================================
-- MINHDUC HUB V3.7.2 CRYSTAL ROUND • DELTA SMOOTH & SINGLE-INSTANCE
-- Fix Freecam (Xuất hồn) xuyên tường mượt KHÔNG giật (Scriptable + BindToRenderStep)
-- Fix nhảy liên tục (Infinite Jump) khi đổi nhân vật / morph / điều khiển người khác
-- Nâng cấp nút kéo giãn góc (Resize Grip) 3 vạch chéo Aurora Glass dễ kéo hơn
-- Chạy lặp sẽ TỰ HỦY bản mới & giữ nguyên 1 GUI cũ duy nhất
-- Nhập mật khẩu có chứa MINHDUCHUB (kể cả cách ra / chữ thường) đều hợp lệ
-- Bo góc kín 4 góc, KHÔNG che chữ trên mobile, đổi chữ nút 5 giây
-- Pass mặc định: chỉ cần chứa MINHDUCHUB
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
local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()

-- ============================================================
-- QUẢN LÝ PHIÊN & CHỐNG LẶP: HỦY BẢN MỚI, CHỈ GIỮ 1 BẢN CŨ
-- ============================================================
local _bootEnv = nil
pcall(function()
	if (typeof and typeof(getgenv) == "function") or (type and type(getgenv) == "function") then
		_bootEnv = getgenv()
	end
end)
do
	local roots = {}
	local seenRoots = {}
	local function addRoot(r)
		if r and not seenRoots[r] then
			seenRoots[r] = true
			table.insert(roots, r)
		end
	end
	pcall(function()
		if gethui then
			addRoot(gethui())
		end
	end)
	addRoot(CoreGui)
	pcall(function()
		addRoot(LocalPlayer:FindFirstChildOfClass("PlayerGui"))
	end)

	-- Tìm tất cả bản GUI chính đang tồn tại (khử trùng instance nếu gethui == CoreGui)
	local primaryNames = {"ModernDashboardHUB", "AdminLoginGUI", "MinhDucHubLoading"}
	local foundByName = {}
	local hasExistingGui = false
	for _, gName in ipairs(primaryNames) do
		local list = {}
		local seenGuis = {}
		for _, root in ipairs(roots) do
			local okKids, kids = pcall(function() return root:GetChildren() end)
			if okKids and type(kids) == "table" then
				for _, child in ipairs(kids) do
					if child and not seenGuis[child] and child.Name == gName and child:IsA("ScreenGui") then
						seenGuis[child] = true
						table.insert(list, child)
					end
				end
			end
		end
		if #list > 0 then
			hasExistingGui = true
			-- Nếu vô tình còn bản trùng cũ hơn thì chỉ giữ lại cái đầu tiên, xóa các cái thừa
			for i = 2, #list do
				pcall(function() list[i]:Destroy() end)
			end
			foundByName[gName] = list[1]
		end
	end

	-- Nếu ĐÃ CÓ GUI đang chạy: HỦY NGAY bản mới này, giữ nguyên đúng 1 GUI cũ!
	if hasExistingGui then
		local calledBring = false
		if _bootEnv and type(_bootEnv.MinhDucHub_BringToFront) == "function" then
			calledBring = pcall(_bootEnv.MinhDucHub_BringToFront)
		elseif _G and type(_G.MinhDucHub_BringToFront) == "function" then
			calledBring = pcall(_G.MinhDucHub_BringToFront)
		end
		if not calledBring then
			local existingHub = foundByName["ModernDashboardHUB"]
			if existingHub and existingHub.Enabled then
				local mf = existingHub:FindFirstChild("MainFrame")
				if mf then mf.Visible = true end
			end
		end
		return
	end

	-- Chưa có GUI chính: dọn nốt các phần thừa mồ côi nếu bản trước bị tắt ngang
	local orphanNames = {"HubNotificationSystem", "FloatControllerExternal", "MinhDucHubSounds"}
	for _, root in ipairs(roots) do
		for _, oName in ipairs(orphanNames) do
			local okKids, kids = pcall(function() return root:GetChildren() end)
			if okKids and type(kids) == "table" then
				for _, child in ipairs(kids) do
					if child and child.Name == oName then
						pcall(function() child:Destroy() end)
					end
				end
			end
		end
	end
	if _bootEnv and type(_bootEnv.MinhDucHub_Cleanup) == "function" then
		pcall(_bootEnv.MinhDucHub_Cleanup)
	end
	if _G and type(_G.MinhDucHub_Cleanup) == "function" and (not _bootEnv or _G.MinhDucHub_Cleanup ~= _bootEnv.MinhDucHub_Cleanup) then
		pcall(_G.MinhDucHub_Cleanup)
	end
end

local Runtime = {
	token = "",
	alive = true,
	env = _bootEnv,
	conns = {},
	guis = {},
	tempParts = {},
	activeEsp = {},
	cleanedCount = 0,
	hadPrevCleanup = false,
	screenGui = nil,
	mainFrame = nil,
	loadingGui = nil,
	dexCleanup = nil,
	char = nil,
	hum = nil,
	hrp = nil,
}
do
	local okGuid, guid = pcall(function() return HttpService:GenerateGUID(false) end)
	Runtime.token = (okGuid and guid and guid ~= "") and guid or (tostring(tick()) .. "_" .. tostring(math.random(100000, 999999)))

	local env = Runtime.env
	if env then
		env.MinhDucHub_RunId = Runtime.token
		env.MinhDucHub_TempParts = Runtime.tempParts
		env.MinhDucHub_ActiveEsp = Runtime.activeEsp
	end
	if _G then
		_G.MinhDucHub_RunId = Runtime.token
		_G.MinhDucHub_TempParts = Runtime.tempParts
		_G.MinhDucHub_ActiveEsp = Runtime.activeEsp
	end

	Runtime.isCurrent = function()
		if not Runtime.alive then return false end
		if Runtime.env and Runtime.env.MinhDucHub_RunId ~= Runtime.token then return false end
		if _G and _G.MinhDucHub_RunId ~= Runtime.token then return false end
		return true
	end

	Runtime.trackConn = function(conn)
		if conn then table.insert(Runtime.conns, conn) end
		return conn
	end

	Runtime.trackPart = function(part)
		if part then Runtime.tempParts[part] = part end
		return part
	end

	Runtime.disconnectAll = function()
		for i = #Runtime.conns, 1, -1 do
			local c = Runtime.conns[i]
			if c then pcall(function() c:Disconnect() end) end
			Runtime.conns[i] = nil
		end
	end

	Runtime.destroyGuis = function()
		for i = #Runtime.guis, 1, -1 do
			local g = Runtime.guis[i]
			if g then pcall(function() g:Destroy() end) end
			Runtime.guis[i] = nil
		end
	end

	local function earlyCleanup()
		Runtime.alive = false
		pcall(function() RunService:UnbindFromRenderStep("MinhDucFreecam") end)
		if Runtime.dexCleanup then pcall(Runtime.dexCleanup) end
		Runtime.disconnectAll()
		for k, p in pairs(Runtime.tempParts) do
			if p then pcall(function() p:Destroy() end) end
			Runtime.tempParts[k] = nil
		end
		for k, hl in pairs(Runtime.activeEsp) do
			if hl then pcall(function() hl:Destroy() end) end
			Runtime.activeEsp[k] = nil
		end
		Runtime.destroyGuis()
		if env and env.MinhDucHub_RunId == Runtime.token then
			env.MinhDucHub_RunId = nil
			env.MinhDucHub_Cleanup = nil
			env.MinhDucHub_BringToFront = nil
		end
		if _G and _G.MinhDucHub_RunId == Runtime.token then
			_G.MinhDucHub_RunId = nil
			_G.MinhDucHub_Cleanup = nil
			_G.MinhDucHub_BringToFront = nil
		end
	end
	if env then env.MinhDucHub_Cleanup = earlyCleanup end
	if _G then _G.MinhDucHub_Cleanup = earlyCleanup end

	Runtime.refreshChar = function(c)
		local char = c or LocalPlayer.Character
		Runtime.char = char
		if char then
			Runtime.hum = char:FindFirstChildOfClass("Humanoid")
			Runtime.hrp = char:FindFirstChild("HumanoidRootPart")
		else
			Runtime.hum = nil
			Runtime.hrp = nil
		end
		return Runtime.char, Runtime.hum, Runtime.hrp
	end
	Runtime.refreshChar(LocalPlayer.Character)

	-- Lấy đúng Humanoid đang điều khiển (hỗ trợ cả đổi nhân vật, morph hoặc điều khiển người/NPC khác qua CameraSubject)
	Runtime.getControlledHumanoid = function()
		local cam = Workspace.CurrentCamera
		if cam and cam.CameraSubject then
			local subj = cam.CameraSubject
			if subj:IsA("Humanoid") and subj.Parent and subj.Health > 0 then
				local model = subj.Parent
				local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
				return subj, root, model
			elseif subj:IsA("BasePart") and subj.Parent then
				local model = subj.Parent
				local subHum = model:FindFirstChildOfClass("Humanoid")
				if subHum and subHum.Health > 0 then
					local root = model:FindFirstChild("HumanoidRootPart") or subj
					return subHum, root, model
				end
			end
		end
		local char = LocalPlayer.Character
		if char ~= Runtime.char or not Runtime.hum or not Runtime.hum.Parent or Runtime.hum.Health <= 0 then
			Runtime.refreshChar(char)
		end
		return Runtime.hum, Runtime.hrp, Runtime.char
	end
end

-- ==========================================
-- HỆ THỐNG LƯU CÀI ĐẶT & CÔNG TẮC (PERSISTENCE V3.5)
-- ==========================================
local SAVE_FILE = "MinhDucHub_Save.json"
local FileIO = {
	write = nil,
	read = nil,
	isfile = nil,
	del = nil,
	env = nil,
	lastStatus = "idle",
}
do
	local function getFn(name)
		local env = nil
		pcall(function()
			if (typeof and typeof(getgenv) == "function") or (type and type(getgenv) == "function") then
				env = getgenv()
			end
		end)
		FileIO.env = env
		if env and type(env[name]) == "function" then return env[name] end
		local g = _G and _G[name]
		if type(g) == "function" then return g end
		local ok, val = pcall(function()
			if name == "writefile" then return writefile end
			if name == "readfile" then return readfile end
			if name == "isfile" then return isfile end
			if name == "delfile" then return delfile end
			return nil
		end)
		if ok and type(val) == "function" then return val end
		return nil
	end
	FileIO.write = getFn("writefile")
	FileIO.read = getFn("readfile")
	FileIO.isfile = getFn("isfile")
	FileIO.del = getFn("delfile")
end
local canFileIO = (FileIO.write ~= nil) and (FileIO.read ~= nil)

local DEFAULT_TOGGLES = {
	speedActive = false,
	jumpActive = false,
	isFreecam = false,
	floatEnabled = false,
	infJumpEnabled = false,
	autoStandEnabled = false,
	noclipEnabled = false,
	respawnEnabled = false,
	espEnabled = false,
	playerEspEnabled = false,
	fullbrightEnabled = false,
	fovActive = false,
	antiAfkEnabled = false,
}

local function cloneBoolTable(src)
	local out = {}
	for k, v in pairs(src) do
		out[k] = (v == true)
	end
	return out
end

local SaveData = {
	Version = "3.7",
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
	Toggles = cloneBoolTable(DEFAULT_TOGGLES),
}

local function toBool(v)
	if v == true or v == "true" or v == 1 then return true end
	return false
end

local function applyDecodedConfig(decoded)
	if type(decoded) ~= "table" then return false end
	if not toBool(decoded.SaveEnabled) then return false end

	local allowedSimple = {
		"SoundEnabled", "RGBEnabled", "ThemeName",
		"SpeedVal", "JumpVal", "FovVal", "FreecamSpeedVal", "FloatSpeedVal",
		"MusicId", "MusicVolume", "MusicLooped",
		"WinW", "WinH", "WinX", "WinY",
	}
	SaveData.SaveEnabled = true
	for _, key in ipairs(allowedSimple) do
		if decoded[key] ~= nil then
			if key == "SoundEnabled" or key == "RGBEnabled" or key == "MusicLooped" then
				SaveData[key] = toBool(decoded[key])
			else
				SaveData[key] = decoded[key]
			end
		end
	end

	-- Khôi phục toàn bộ bảng công tắc tính năng (tương thích file V3.3 - V3.7)
	if type(decoded.Toggles) == "table" then
		for k in pairs(DEFAULT_TOGGLES) do
			if decoded.Toggles[k] ~= nil then
				SaveData.Toggles[k] = toBool(decoded.Toggles[k])
			end
		end
	else
		for k in pairs(DEFAULT_TOGGLES) do
			if decoded[k] ~= nil then
				SaveData.Toggles[k] = toBool(decoded[k])
			end
		end
	end
	return true
end

local function loadSavedData()
	-- 1. Thử đọc file JSON trên executor (không phụ thuộc cứng vào isfile)
	if canFileIO then
		local shouldTryRead = true
		if FileIO.isfile then
			local okEx, exists = pcall(FileIO.isfile, SAVE_FILE)
			-- Chỉ bỏ qua khi isfile thành công rõ ràng và trả về false? Không: một số executor báo false sai nên vẫn đọc thử bằng pcall!
			if okEx and exists == true then
				shouldTryRead = true
			end
		end
		if shouldTryRead then
			local okRead, raw = pcall(FileIO.read, SAVE_FILE)
			if okRead and type(raw) == "string" and raw ~= "" then
				-- Loại bỏ UTF-8 BOM & khoảng trắng thừa
				raw = string.gsub(raw, "^\239\187\191", "")
				raw = string.match(raw, "^%s*(.-)%s*$") or ""
				if raw ~= "" then
					local okDec, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
					if okDec and applyDecodedConfig(decoded) then
						FileIO.lastStatus = "file_loaded"
						return true
					end
				end
			end
		end
	end
	-- 2. Dự phòng bộ nhớ getgenv() khi chạy lại script trong cùng phiên hoặc executor chặn file I/O
	if FileIO.env and type(FileIO.env.MinhDucHub_SavedConfig) == "table" then
		if applyDecodedConfig(FileIO.env.MinhDucHub_SavedConfig) then
			FileIO.lastStatus = "mem_loaded"
			return true
		end
	end
	return false
end

local LoadedFromSave = loadSavedData()

local State = {
	SpeedVal = tonumber(SaveData.SpeedVal) or 16,
	JumpVal = tonumber(SaveData.JumpVal) or 50,
	FovVal = tonumber(SaveData.FovVal) or 90,
	FreecamSpeedVal = tonumber(SaveData.FreecamSpeedVal) or 50,
	floatMoveSpeed = tonumber(SaveData.FloatSpeedVal) or 0.8,
	currentFloatHeight = 0,
	isHoldingUp = false,
	isHoldingDown = false,
	SavedLocation = nil,
	-- Khôi phục tất cả công tắc nếu đã lưu trước đó
	speedActive = LoadedFromSave and SaveData.Toggles.speedActive == true or false,
	jumpActive = LoadedFromSave and SaveData.Toggles.jumpActive == true or false,
	isFreecam = LoadedFromSave and SaveData.Toggles.isFreecam == true or false,
	floatEnabled = LoadedFromSave and SaveData.Toggles.floatEnabled == true or false,
	infJumpEnabled = LoadedFromSave and SaveData.Toggles.infJumpEnabled == true or false,
	autoStandEnabled = LoadedFromSave and SaveData.Toggles.autoStandEnabled == true or false,
	noclipEnabled = LoadedFromSave and SaveData.Toggles.noclipEnabled == true or false,
	respawnEnabled = LoadedFromSave and SaveData.Toggles.respawnEnabled == true or false,
	espEnabled = LoadedFromSave and SaveData.Toggles.espEnabled == true or false,
	playerEspEnabled = LoadedFromSave and SaveData.Toggles.playerEspEnabled == true or false,
	fullbrightEnabled = LoadedFromSave and SaveData.Toggles.fullbrightEnabled == true or false,
	fovActive = LoadedFromSave and SaveData.Toggles.fovActive == true or false,
	antiAfkEnabled = LoadedFromSave and SaveData.Toggles.antiAfkEnabled == true or false,
}

local function countActiveFeatures()
	local n = 0
	for k in pairs(DEFAULT_TOGGLES) do
		if State[k] == true then n += 1 end
	end
	return n
end

local function syncStateToSaveData()
	SaveData.Version = "3.7"
	SaveData.SpeedVal = State.SpeedVal
	SaveData.JumpVal = State.JumpVal
	SaveData.FovVal = State.FovVal
	SaveData.FreecamSpeedVal = State.FreecamSpeedVal
	SaveData.FloatSpeedVal = State.floatMoveSpeed
	for k in pairs(DEFAULT_TOGGLES) do
		SaveData.Toggles[k] = (State[k] == true)
	end
end

local function makeSaveSnapshot()
	local snap = {
		Version = SaveData.Version,
		SaveEnabled = SaveData.SaveEnabled,
		SoundEnabled = SaveData.SoundEnabled,
		RGBEnabled = SaveData.RGBEnabled,
		ThemeName = SaveData.ThemeName,
		SpeedVal = SaveData.SpeedVal,
		JumpVal = SaveData.JumpVal,
		FovVal = SaveData.FovVal,
		FreecamSpeedVal = SaveData.FreecamSpeedVal,
		FloatSpeedVal = SaveData.FloatSpeedVal,
		MusicId = SaveData.MusicId,
		MusicVolume = SaveData.MusicVolume,
		MusicLooped = SaveData.MusicLooped,
		WinW = SaveData.WinW,
		WinH = SaveData.WinH,
		WinX = SaveData.WinX,
		WinY = SaveData.WinY,
		Toggles = cloneBoolTable(SaveData.Toggles),
	}
	return snap
end

local updateSaveUI = function() end
local updateActiveCountUI = function() end
local SwitchRegistry = {}

local function writeSaveFile()
	syncStateToSaveData()
	if not SaveData.SaveEnabled then
		FileIO.lastStatus = "off"
		updateSaveUI()
		updateActiveCountUI()
		return false
	end
	local snapshot = makeSaveSnapshot()
	-- Lưu dự phòng trong bộ nhớ phiên executor
	if FileIO.env then
		FileIO.env.MinhDucHub_SavedConfig = snapshot
	end
	local okFile = false
	if canFileIO then
		local okEnc, encoded = pcall(function() return HttpService:JSONEncode(snapshot) end)
		if okEnc and type(encoded) == "string" then
			okFile = pcall(FileIO.write, SAVE_FILE, encoded)
		end
		FileIO.lastStatus = okFile and "file_ok" or "file_err"
	else
		FileIO.lastStatus = FileIO.env and "mem_ok" or "no_io"
	end
	updateSaveUI()
	updateActiveCountUI()
	return okFile or (FileIO.env ~= nil)
end

local function deleteSaveFile()
	if FileIO.env then
		FileIO.env.MinhDucHub_SavedConfig = nil
	end
	FileIO.lastStatus = "off"
	if not canFileIO then return false end
	local ok = pcall(function()
		if FileIO.del then
			FileIO.del(SAVE_FILE)
		else
			FileIO.write(SAVE_FILE, "")
		end
	end)
	return ok
end

-- ==========================================
-- CẤU HÌNH THEME, ÂM THANH & HIỆU ỨNG DECOR
-- ==========================================
local PresetThemes = {
	{Name = "Emerald", C1 = Color3.fromRGB(0, 235, 155), C2 = Color3.fromRGB(0, 175, 255)},
	{Name = "Cyan",    C1 = Color3.fromRGB(0, 212, 255), C2 = Color3.fromRGB(95, 125, 255)},
	{Name = "Purple",  C1 = Color3.fromRGB(185, 95, 255), C2 = Color3.fromRGB(255, 85, 185)},
	{Name = "Crimson", C1 = Color3.fromRGB(255, 78, 98),  C2 = Color3.fromRGB(255, 155, 58)},
	{Name = "Amber",   C1 = Color3.fromRGB(255, 195, 45), C2 = Color3.fromRGB(255, 115, 45)},
	{Name = "Rose",    C1 = Color3.fromRGB(255, 105, 180), C2 = Color3.fromRGB(165, 95, 255)},
}

local function getThemeByName(name)
	for _, t in ipairs(PresetThemes) do
		if t.Name == name then return t end
	end
	return PresetThemes[1]
end

local initTheme = getThemeByName(SaveData.ThemeName)

local Theme = {
	Bg = Color3.fromRGB(10, 12, 19),
	Sidebar = Color3.fromRGB(8, 9, 15),
	Card = Color3.fromRGB(17, 20, 30),
	CardHover = Color3.fromRGB(25, 29, 43),
	Input = Color3.fromRGB(22, 25, 37),
	Divider = Color3.fromRGB(44, 50, 72),
	Text = Color3.fromRGB(241, 245, 255),
	Muted = Color3.fromRGB(142, 152, 176),
	Accent = initTheme.C1,
	Accent2 = initTheme.C2,
	Danger = Color3.fromRGB(240, 72, 88),
	Warning = Color3.fromRGB(255, 196, 54),
	SwitchOff = Color3.fromRGB(38, 43, 58),
}

local SoundEnabled = SaveData.SoundEnabled ~= false
local RGBEnabled = SaveData.RGBEnabled ~= false
local HubAlive = true
local isResizingGlobal = false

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
	pcall(function() gui:SetAttribute("RunToken", Runtime.token) end)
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
	table.insert(Runtime.guis, gui)
end

local SoundContainer = Instance.new("Folder")
SoundContainer.Name = "MinhDucHubSounds"
pcall(function() SoundContainer:SetAttribute("RunToken", Runtime.token) end)
pcall(function() SoundContainer.Parent = CoreGui end)
if not SoundContainer.Parent then
	pcall(function() SoundContainer.Parent = LocalPlayer:WaitForChild("PlayerGui", 5) end)
end
table.insert(Runtime.guis, SoundContainer)

local function playSound(kind, volume, pitch)
	if not SoundEnabled or not Runtime.isCurrent() then return end
	local s = Instance.new("Sound")
	s.SoundId = SoundIds[kind] or SoundIds.Click
	s.Volume = volume or 0.32
	s.PlaybackSpeed = pitch or 1
	s.Parent = SoundContainer
	pcall(function() s:Play() end)
	Debris:AddItem(s, 2.5)
end

local MusicSound = Instance.new("Sound")
MusicSound.Name = "MinhDucMusicPlayer"
MusicSound.Volume = tonumber(SaveData.MusicVolume) or 0.5
MusicSound.Looped = (SaveData.MusicLooped ~= false)
MusicSound.Parent = SoundContainer

local AllStrokes = {}
local AccentObjects = {}
local AccentGradients = {}
local ActiveSwitchTracks = {}
local ThemeButtons = {}

local function registerStroke(stroke)
	table.insert(AllStrokes, stroke)
end
local function registerAccent(obj, prop)
	table.insert(AccentObjects, {Obj = obj, Prop = prop})
end
local function registerGradient(grad)
	table.insert(AccentGradients, grad)
end
local function registerSwitchTrack(btn, getState)
	table.insert(ActiveSwitchTracks, {Btn = btn, GetState = getState})
end

local function updateThemeButtonHighlights()
	for name, stroke in pairs(ThemeButtons) do
		if stroke and stroke.Parent then
			stroke.Transparency = (name == SaveData.ThemeName) and 0 or 0.85
			stroke.Thickness = (name == SaveData.ThemeName) and 2.2 or 1
		end
	end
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
	for _, grad in ipairs(AccentGradients) do
		if grad and grad.Parent then
			grad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, color1),
				ColorSequenceKeypoint.new(1, color2 or color1),
			})
		end
	end
	for _, sw in ipairs(ActiveSwitchTracks) do
		if sw.Btn and sw.Btn.Parent and sw.GetState() then
			sw.Btn.BackgroundColor3 = color1
		end
	end
	if not RGBEnabled then
		for _, stroke in ipairs(AllStrokes) do
			if stroke and stroke.Parent then
				stroke.Color = color1
			end
		end
	end
	updateThemeButtonHighlights()
end

task.spawn(function()
	local hue = 0
	while Runtime.isCurrent() do
		local mf = Runtime.mainFrame
		local sg = Runtime.screenGui
		local shouldAnimate = RGBEnabled and (not sg or not sg.Enabled or (mf and mf.Visible))
		if shouldAnimate then
			hue = (hue + 0.007) % 1
			local color = Color3.fromHSV(hue, 0.78, 0.96)
			for i = #AllStrokes, 1, -1 do
				local stroke = AllStrokes[i]
				if stroke and stroke.Parent then
					stroke.Color = color
				else
					table.remove(AllStrokes, i)
				end
			end
			task.wait(0.08)
		else
			task.wait(0.28)
		end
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
	st.Thickness = thickness or 1.1
	st.Color = color or Theme.Accent
	st.Transparency = transparency or 0.25
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = parent
	if useRgb then registerStroke(st) end
	return st
end

local function addGradient(parent, c1, c2, rotation, trackAccent)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, c1),
		ColorSequenceKeypoint.new(1, c2),
	})
	g.Rotation = rotation or 0
	g.Parent = parent
	if trackAccent then registerGradient(g) end
	return g
end

local function addTopAccentLine(parent)
	local line = Instance.new("Frame", parent)
	line.Name = "TopAccentLine"
	line.Size = UDim2.new(0.76, 0, 0, 2)
	line.Position = UDim2.new(0.12, 0, 0, 1)
	line.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	line.BorderSizePixel = 0
	line.Active = false
	line.ZIndex = 12
	addCorner(line, 2)
	local grad = addGradient(line, Theme.Accent, Theme.Accent2, 0, true)
	grad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0),
		NumberSequenceKeypoint.new(0.8, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	return line
end

local function addGlassBevel(parent, radius)
	local bevel = Instance.new("Frame", parent)
	bevel.Name = "GlassBevel"
	bevel.Size = UDim2.new(1, -2, 1, -2)
	bevel.Position = UDim2.new(0, 1, 0, 1)
	bevel.BackgroundTransparency = 1
	bevel.BorderSizePixel = 0
	bevel.Active = false
	bevel.ZIndex = math.min((parent.ZIndex or 1) + 1, 9)
	addCorner(bevel, math.max(6, (radius or 16) - 1))
	addStroke(bevel, 1, false, Color3.fromRGB(255, 255, 255), 0.90)
	return bevel
end

local function isPasswordValid(raw)
	local s = tostring(raw or "")
	s = string.gsub(s, "\194\160", "")
	s = string.gsub(s, "\226\128\139", "")
	local cleaned = string.upper(string.gsub(s, "%s+", ""))
	return string.find(cleaned, "MINHDUCHUB", 1, true) ~= nil
end

local function popInFrame(frame, startScale)
	pcall(function()
		local sc = frame:FindFirstChildOfClass("UIScale")
		if not sc then
			sc = Instance.new("UIScale", frame)
		end
		sc.Scale = startScale or 0.93
		TweenService:Create(sc, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	end)
end

local ButtonFlashState = {}
local function flashButtonText(btn, tempText, tempColor, duration)
	if not btn or not btn.Parent then return end
	local info = ButtonFlashState[btn]
	if not info then
		info = {
			origText = btn.Text,
			origColor = btn.BackgroundColor3,
			token = 0,
			active = false,
		}
		ButtonFlashState[btn] = info
	end
	info.token += 1
	info.active = true
	local myToken = info.token
	btn.Text = tempText
	if tempColor then
		pcall(function()
			TweenService:Create(btn, TweenInfo.new(0.14, Enum.EasingStyle.Quad), {BackgroundColor3 = tempColor}):Play()
		end)
	end
	task.delay(duration or 5, function()
		if not Runtime.isCurrent() or not btn or not btn.Parent then return end
		if info.token ~= myToken then return end
		info.active = false
		btn.Text = info.origText
		pcall(function()
			TweenService:Create(btn, TweenInfo.new(0.2, Enum.EasingStyle.Quad), {BackgroundColor3 = info.origColor}):Play()
		end)
	end)
end

local function addButtonFX(btn, hoverColor, normalColor, soundKind)
	btn.AutoButtonColor = false
	if normalColor and hoverColor then
		btn.MouseEnter:Connect(function()
			local fs = ButtonFlashState[btn]
			if fs and fs.active then return end
			TweenService:Create(btn, TweenInfo.new(0.14, Enum.EasingStyle.Quad), {BackgroundColor3 = hoverColor}):Play()
		end)
		btn.MouseLeave:Connect(function()
			local fs = ButtonFlashState[btn]
			if fs and fs.active then return end
			TweenService:Create(btn, TweenInfo.new(0.14, Enum.EasingStyle.Quad), {BackgroundColor3 = normalColor}):Play()
		end)
	end
	btn.Activated:Connect(function()
		playSound(soundKind or "Click", 0.28, 1.05)
	end)
end

-- ==========================================
-- HỆ THỐNG THÔNG BÁO (MODERN TOAST V3.5)
-- ==========================================
local NotifyGui = Instance.new("ScreenGui")
NotifyGui.Name = "HubNotificationSystem"
safeParentGui(NotifyGui, 1050)

local NotifyStack = Instance.new("Frame", NotifyGui)
NotifyStack.Size = UDim2.new(0, 272, 1, -24)
NotifyStack.Position = UDim2.new(1, -286, 0, 12)
NotifyStack.BackgroundTransparency = 1
do
	local NotifyLayout = Instance.new("UIListLayout", NotifyStack)
	NotifyLayout.Padding = UDim.new(0, 8)
	NotifyLayout.VerticalAlignment = Enum.VerticalAlignment.Top
	NotifyLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
end

local function createNotification(text, kind)
	playSound(kind == "error" and "Error" or "Notify", 0.26, kind == "error" and 0.95 or 1.1)
	local accent = Theme.Accent
	local icon = "✓"
	if kind == "error" then
		accent = Theme.Danger
		icon = "!"
	elseif kind == "info" then
		accent = Theme.Accent2
		icon = "i"
	end

	local duration = 3.2
	local holder = Instance.new("Frame", NotifyStack)
	holder.Size = UDim2.new(1, 0, 0, 52)
	holder.BackgroundTransparency = 1

	local card = Instance.new("Frame", holder)
	card.Size = UDim2.new(1, 0, 1, 0)
	card.Position = UDim2.new(1, 36, 0, 0)
	card.BackgroundColor3 = Theme.Bg
	card.BackgroundTransparency = 0.06
	card.BorderSizePixel = 0
	card.ClipsDescendants = true
	addCorner(card, 11)
	addStroke(card, 1.2, kind ~= "error", accent, 0.28)

	local iconBox = Instance.new("Frame", card)
	iconBox.Size = UDim2.new(0, 24, 0, 24)
	iconBox.Position = UDim2.new(0, 10, 0.5, -13)
	iconBox.BackgroundColor3 = accent
	iconBox.BackgroundTransparency = 0.82
	iconBox.BorderSizePixel = 0
	addCorner(iconBox, 12)

	local iconLabel = Instance.new("TextLabel", iconBox)
	iconLabel.Size = UDim2.new(1, 0, 1, 0)
	iconLabel.BackgroundTransparency = 1
	iconLabel.Font = Enum.Font.GothamBlack
	iconLabel.TextSize = 12
	iconLabel.TextColor3 = accent
	iconLabel.Text = icon

	local notifyText = Instance.new("TextLabel", card)
	notifyText.Size = UDim2.new(1, -50, 1, -8)
	notifyText.Position = UDim2.new(0, 42, 0, 2)
	notifyText.BackgroundTransparency = 1
	notifyText.Font = Enum.Font.GothamMedium
	notifyText.TextSize = 11
	notifyText.TextColor3 = Theme.Text
	notifyText.TextXAlignment = Enum.TextXAlignment.Left
	notifyText.TextWrapped = true
	notifyText.Text = text

	local progBg = Instance.new("Frame", card)
	progBg.Size = UDim2.new(1, -20, 0, 2)
	progBg.Position = UDim2.new(0, 10, 1, -4)
	progBg.BackgroundColor3 = Theme.Input
	progBg.BorderSizePixel = 0
	addCorner(progBg, 1)

	local progFill = Instance.new("Frame", progBg)
	progFill.Size = UDim2.new(1, 0, 1, 0)
	progFill.BackgroundColor3 = accent
	progFill.BorderSizePixel = 0
	addCorner(progFill, 1)

	TweenService:Create(card, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = UDim2.new(0, 0, 0, 0)}):Play()
	TweenService:Create(progFill, TweenInfo.new(duration, Enum.EasingStyle.Linear), {Size = UDim2.new(0, 0, 1, 0)}):Play()

	task.delay(duration, function()
		if not card or not card.Parent then return end
		local t = TweenService:Create(card, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = UDim2.new(1, 36, 0, 0)})
		t:Play()
		t.Completed:Connect(function()
			if holder then holder:Destroy() end
		end)
	end)
end

-- ==========================================
-- PANEL ĐĂNG NHẬP & CHỌN THIẾT BỊ
-- ==========================================
local PassGui = Instance.new("ScreenGui")
PassGui.Name = "AdminLoginGUI"
PassGui.Enabled = false
safeParentGui(PassGui, 1020)

local PassFrame = Instance.new("Frame", PassGui)
PassFrame.Size = UDim2.new(0, 316, 0, 262)
PassFrame.Position = UDim2.new(0.5, -158, 0.5, -131)
PassFrame.BackgroundColor3 = Theme.Bg
PassFrame.BorderSizePixel = 0
PassFrame.ClipsDescendants = true
addCorner(PassFrame, 16)
local PassStroke = addStroke(PassFrame, 1.5, false, Theme.Accent, 0.18)
addGlassBevel(PassFrame, 16)
addTopAccentLine(PassFrame)

local PassInput, SubmitBtn, DeviceFrame, PcBtn, MobileBtn
do
	local AvatarRing = Instance.new("Frame", PassFrame)
	AvatarRing.Size = UDim2.new(0, 68, 0, 68)
	AvatarRing.Position = UDim2.new(0.5, -34, 0, 16)
	AvatarRing.BackgroundColor3 = Theme.Card
	AvatarRing.BorderSizePixel = 0
	addCorner(AvatarRing, 34)
	addStroke(AvatarRing, 2, true, Theme.Accent, 0.08)

	local PassFaceIcon = Instance.new("ImageLabel", AvatarRing)
	PassFaceIcon.Name = "FaceIcon"
	PassFaceIcon.Size = UDim2.new(1, -6, 1, -6)
	PassFaceIcon.Position = UDim2.new(0, 3, 0, 3)
	PassFaceIcon.BackgroundColor3 = Theme.Input
	PassFaceIcon.BorderSizePixel = 0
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
				if PassFaceIcon.IsLoaded then return end
				task.wait(0.1)
			end
		end
	end)

	local PassTitle = Instance.new("TextLabel", PassFrame)
	PassTitle.Size = UDim2.new(1, -24, 0, 22)
	PassTitle.Position = UDim2.new(0, 12, 0, 90)
	PassTitle.BackgroundTransparency = 1
	PassTitle.Font = Enum.Font.GothamBlack
	PassTitle.TextColor3 = Theme.Text
	PassTitle.TextSize = 15
	PassTitle.Text = "MINHDUC HUB V3.7"

	local PassSub = Instance.new("TextLabel", PassFrame)
	PassSub.Size = UDim2.new(1, -24, 0, 16)
	PassSub.Position = UDim2.new(0, 12, 0, 113)
	PassSub.BackgroundTransparency = 1
	PassSub.Font = Enum.Font.GothamMedium
	PassSub.TextColor3 = Theme.Muted
	PassSub.TextSize = 10
	PassSub.Text = LoadedFromSave and ("Đã nhớ " .. countActiveFeatures() .. " công tắc • Nhập mật khẩu") or "Aurora Glass Edition • by mi28egj"

	local PassInputHolder = Instance.new("Frame", PassFrame)
	PassInputHolder.Size = UDim2.new(0.86, 0, 0, 38)
	PassInputHolder.Position = UDim2.new(0.07, 0, 0, 138)
	PassInputHolder.BackgroundColor3 = Theme.Input
	PassInputHolder.BorderSizePixel = 0
	PassInputHolder.ZIndex = 4
	addCorner(PassInputHolder, 10)
	local PassInputStroke = addStroke(PassInputHolder, 1.1, false, Theme.Divider, 0.25)

	PassInput = Instance.new("TextBox", PassInputHolder)
	PassInput.Size = UDim2.new(1, -56, 1, 0)
	PassInput.Position = UDim2.new(0, 12, 0, 0)
	PassInput.BackgroundTransparency = 1
	PassInput.TextColor3 = Theme.Text
	PassInput.PlaceholderColor3 = Theme.Muted
	PassInput.Font = Enum.Font.GothamMedium
	PassInput.TextSize = 12
	PassInput.PlaceholderText = "Nhập mật khẩu có MINHDUCHUB..."
	PassInput.Text = ""
	PassInput.ClearTextOnFocus = false
	PassInput.ZIndex = 5

	local EyeBtn = Instance.new("TextButton", PassInputHolder)
	EyeBtn.Size = UDim2.new(0, 38, 0, 26)
	EyeBtn.Position = UDim2.new(1, -43, 0.5, -13)
	EyeBtn.BackgroundColor3 = Theme.Card
	EyeBtn.Font = Enum.Font.GothamBold
	EyeBtn.TextSize = 9.5
	EyeBtn.TextColor3 = Theme.Muted
	EyeBtn.Text = "Ẩn"
	EyeBtn.ZIndex = 5
	addCorner(EyeBtn, 6)

	local PassHint = Instance.new("TextLabel", PassFrame)
	PassHint.Size = UDim2.new(0.86, 0, 0, 16)
	PassHint.Position = UDim2.new(0.07, 0, 0, 180)
	PassHint.BackgroundTransparency = 1
	PassHint.Font = Enum.Font.GothamMedium
	PassHint.TextSize = 9.5
	PassHint.TextXAlignment = Enum.TextXAlignment.Left
	PassHint.TextColor3 = Theme.Muted
	PassHint.Text = "Có dấu cách hoặc chữ thường đều được"
	PassHint.ZIndex = 4

	-- Chế độ ẩn/hiện dùng ký tự ASCII '*' để tránh lỗi cắt byte UTF-8 trên mobile/executor
	local hiddenMask = false
	local realPassText = ""
	local updatingMask = false

	local function refreshPassHint(val)
		if isPasswordValid(val) then
			PassHint.Text = "✓ Hợp lệ: đã nhận diện MINHDUCHUB"
			PassHint.TextColor3 = Theme.Accent
			PassInputStroke.Color = Theme.Accent
			PassInputStroke.Transparency = 0.2
		elseif #val > 0 then
			PassHint.Text = "Chưa thấy từ khóa MINHDUCHUB"
			PassHint.TextColor3 = Theme.Warning
			PassInputStroke.Color = Theme.Divider
			PassInputStroke.Transparency = 0.25
		else
			PassHint.Text = "Có dấu cách hoặc chữ thường đều được"
			PassHint.TextColor3 = Theme.Muted
			PassInputStroke.Color = Theme.Divider
			PassInputStroke.Transparency = 0.25
		end
	end

	PassInput:GetPropertyChangedSignal("Text"):Connect(function()
		if updatingMask then return end
		if hiddenMask then
			local cur = PassInput.Text
			if #cur > #realPassText then
				realPassText = realPassText .. string.sub(cur, #realPassText + 1)
			elseif #cur < #realPassText then
				realPassText = string.sub(realPassText, 1, #cur)
			end
			local masked = string.rep("*", #realPassText)
			if PassInput.Text ~= masked then
				updatingMask = true
				PassInput.Text = masked
				updatingMask = false
			end
		else
			realPassText = PassInput.Text
		end
		PassFrame:SetAttribute("RealPass", realPassText)
		refreshPassHint(realPassText)
	end)
	EyeBtn.Activated:Connect(function()
		playSound("Click", 0.2, 1.15)
		hiddenMask = not hiddenMask
		updatingMask = true
		if hiddenMask then
			EyeBtn.Text = "Hiện"
			PassInput.Text = string.rep("*", #realPassText)
		else
			EyeBtn.Text = "Ẩn"
			PassInput.Text = realPassText
		end
		updatingMask = false
	end)
	PassFrame:SetAttribute("RealPass", "")

	SubmitBtn = Instance.new("TextButton", PassFrame)
	SubmitBtn.Size = UDim2.new(0.86, 0, 0, 40)
	SubmitBtn.Position = UDim2.new(0.07, 0, 0, 204)
	SubmitBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	SubmitBtn.TextColor3 = Color3.fromRGB(10, 14, 22)
	SubmitBtn.Font = Enum.Font.GothamBlack
	SubmitBtn.TextSize = 12
	SubmitBtn.Text = "XÁC NHẬN ĐĂNG NHẬP"
	SubmitBtn.ZIndex = 5
	addCorner(SubmitBtn, 10)
	addGradient(SubmitBtn, Theme.Accent, Theme.Accent2, 0, true)
	addButtonFX(SubmitBtn, nil, nil, "Click")

	DeviceFrame = Instance.new("Frame", PassGui)
	DeviceFrame.Size = UDim2.new(0, 326, 0, 166)
	DeviceFrame.Position = UDim2.new(0.5, -163, 0.5, -83)
	DeviceFrame.BackgroundColor3 = Theme.Bg
	DeviceFrame.BorderSizePixel = 0
	DeviceFrame.Visible = false
	DeviceFrame.ClipsDescendants = true
	addCorner(DeviceFrame, 16)
	addStroke(DeviceFrame, 1.5, true, nil, 0.18)
	addGlassBevel(DeviceFrame, 16)
	addTopAccentLine(DeviceFrame)

	local DeviceTitle = Instance.new("TextLabel", DeviceFrame)
	DeviceTitle.Size = UDim2.new(1, 0, 0, 28)
	DeviceTitle.Position = UDim2.new(0, 0, 0, 14)
	DeviceTitle.BackgroundTransparency = 1
	DeviceTitle.Font = Enum.Font.GothamBlack
	DeviceTitle.TextColor3 = Theme.Text
	DeviceTitle.TextSize = 14
	DeviceTitle.Text = "CHỌN GIAO DIỆN THIẾT BỊ"

	local DeviceSub = Instance.new("TextLabel", DeviceFrame)
	DeviceSub.Size = UDim2.new(1, -20, 0, 16)
	DeviceSub.Position = UDim2.new(0, 10, 0, 39)
	DeviceSub.BackgroundTransparency = 1
	DeviceSub.Font = Enum.Font.Gotham
	DeviceSub.TextColor3 = Theme.Muted
	DeviceSub.TextSize = 10
	DeviceSub.Text = "Kéo góc dưới để thay đổi kích thước bất kỳ lúc nào"

	PcBtn = Instance.new("TextButton", DeviceFrame)
	PcBtn.Size = UDim2.new(0.43, 0, 0, 72)
	PcBtn.Position = UDim2.new(0.05, 0, 0, 72)
	PcBtn.BackgroundColor3 = Theme.Card
	PcBtn.TextColor3 = Theme.Text
	PcBtn.Font = Enum.Font.GothamBold
	PcBtn.TextSize = 12
	PcBtn.Text = "💻 MÁY TÍNH\n(520 x 344)"
	PcBtn.ZIndex = 4
	addCorner(PcBtn, 11)
	addStroke(PcBtn, 1.1, false, Theme.Accent2, 0.35)
	addButtonFX(PcBtn, Theme.CardHover, Theme.Card, "Success")

	MobileBtn = Instance.new("TextButton", DeviceFrame)
	MobileBtn.Size = UDim2.new(0.43, 0, 0, 72)
	MobileBtn.Position = UDim2.new(0.52, 0, 0, 72)
	MobileBtn.BackgroundColor3 = Theme.Card
	MobileBtn.TextColor3 = Theme.Accent
	MobileBtn.Font = Enum.Font.GothamBold
	MobileBtn.TextSize = 12
	MobileBtn.Text = "📱 DI ĐỘNG\n(360 x 256)"
	MobileBtn.ZIndex = 4
	addCorner(MobileBtn, 11)
	addStroke(MobileBtn, 1.1, false, Theme.Accent, 0.35)
	addButtonFX(MobileBtn, Theme.CardHover, Theme.Card, "Success")
	registerAccent(MobileBtn, "TextColor3")
end

-- ==========================================
-- LOADING SCREEN
-- ==========================================
do
	local LoadingGui = Instance.new("ScreenGui")
	LoadingGui.Name = "MinhDucHubLoading"
	safeParentGui(LoadingGui, 1040)
	Runtime.loadingGui = LoadingGui

	local LoadingFrame = Instance.new("Frame", LoadingGui)
	LoadingFrame.Size = UDim2.new(0, 332, 0, 156)
	LoadingFrame.Position = UDim2.new(0.5, -166, 0.5, -78)
	LoadingFrame.BackgroundColor3 = Theme.Bg
	LoadingFrame.BorderSizePixel = 0
	LoadingFrame.ClipsDescendants = true
	addCorner(LoadingFrame, 16)
	addStroke(LoadingFrame, 1.5, true, nil, 0.18)
	addGlassBevel(LoadingFrame, 16)
	addTopAccentLine(LoadingFrame)
	popInFrame(LoadingFrame, 0.92)

	local LoadingTitle = Instance.new("TextLabel", LoadingFrame)
	LoadingTitle.Size = UDim2.new(1, 0, 0, 32)
	LoadingTitle.Position = UDim2.new(0, 0, 0, 22)
	LoadingTitle.BackgroundTransparency = 1
	LoadingTitle.Font = Enum.Font.GothamBlack
	LoadingTitle.TextColor3 = Theme.Text
	LoadingTitle.TextSize = 19
	LoadingTitle.Text = "MINHDUC HUB V3.7"
	addGradient(LoadingTitle, Theme.Accent, Theme.Accent2, 0, true)

	local LoadingEdition = Instance.new("TextLabel", LoadingFrame)
	LoadingEdition.Size = UDim2.new(1, 0, 0, 14)
	LoadingEdition.Position = UDim2.new(0, 0, 0, 53)
	LoadingEdition.BackgroundTransparency = 1
	LoadingEdition.Font = Enum.Font.GothamBold
	LoadingEdition.TextColor3 = Theme.Accent
	LoadingEdition.TextSize = 9
	LoadingEdition.Text = "CRYSTAL ROUND • DELTA SMOOTH • DEX PRO"
	registerAccent(LoadingEdition, "TextColor3")

	local LoadingSub = Instance.new("TextLabel", LoadingFrame)
	LoadingSub.Size = UDim2.new(1, -24, 0, 20)
	LoadingSub.Position = UDim2.new(0, 12, 0, 79)
	LoadingSub.BackgroundTransparency = 1
	LoadingSub.Font = Enum.Font.GothamMedium
	LoadingSub.TextColor3 = Theme.Muted
	LoadingSub.TextSize = 11
	LoadingSub.Text = (Runtime.cleanedCount > 0 or Runtime.hadPrevCleanup) and "Đã dọn bản cũ • Chỉ giữ 1 bản duy nhất..." or "Đang khởi tạo hệ thống..."

	local BarBackground = Instance.new("Frame", LoadingFrame)
	BarBackground.Size = UDim2.new(0.84, 0, 0, 8)
	BarBackground.Position = UDim2.new(0.08, 0, 0, 110)
	BarBackground.BackgroundColor3 = Theme.Input
	BarBackground.BorderSizePixel = 0
	addCorner(BarBackground, 4)

	local BarFill = Instance.new("Frame", BarBackground)
	BarFill.Size = UDim2.new(0, 0, 1, 0)
	BarFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	BarFill.BorderSizePixel = 0
	addCorner(BarFill, 4)
	addGradient(BarFill, Theme.Accent, Theme.Accent2, 0, true)

	task.spawn(function()
		pcall(function()
			local restoredCount = countActiveFeatures()
			local steps = {
				{pct = 32, msg = (Runtime.cleanedCount > 0 or Runtime.hadPrevCleanup) and "Đã xóa bản trùng • Giữ 1 bản..." or "Đang nạp Crystal Round V3.7..."},
				{pct = 64, msg = "Đang tối ưu vòng lặp chống lag..."},
				{pct = 88, msg = LoadedFromSave and ("Khôi phục " .. restoredCount .. " công tắc đã lưu...") or "Đang tích hợp DEX Explorer Pro..."},
				{pct = 100, msg = "Sẵn sàng! Đang mở đăng nhập..."},
			}
			for i = 4, 100, 4 do
				if not Runtime.isCurrent() then break end
				for _, s in ipairs(steps) do
					if i <= s.pct then
						LoadingSub.Text = s.msg .. " (" .. i .. "%)"
						break
					end
				end
				BarFill.Size = UDim2.new(i / 100, 0, 1, 0)
				task.wait(0.01)
			end
		end)
		task.wait(0.05)
		pcall(function() if LoadingGui and LoadingGui.Parent then LoadingGui:Destroy() end end)
		if Runtime.isCurrent() and PassGui and PassGui.Parent then
			PassGui.Enabled = true
			popInFrame(PassFrame, 0.92)
		end
	end)
end

-- ==========================================
-- MAIN GUI (GLASS EDITION V3.5)
-- ==========================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "ModernDashboardHUB"
ScreenGui.Enabled = false
safeParentGui(ScreenGui, 1000)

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
ToggleButton.Size = UDim2.new(0, 48, 0, 48)
ToggleButton.Position = UDim2.new(0, 16, 0, 16)
ToggleButton.BackgroundColor3 = Theme.Bg
ToggleButton.BackgroundTransparency = 0.04
ToggleButton.Image = "rbxassetid://5771949440"
ToggleButton.ZIndex = 20
ToggleButton.Parent = ScreenGui
addCorner(ToggleButton, 24)
addStroke(ToggleButton, 2, true)
do
	local ToggleDot = Instance.new("Frame", ToggleButton)
	ToggleDot.Size = UDim2.new(0, 10, 0, 10)
	ToggleDot.Position = UDim2.new(1, -10, 1, -10)
	ToggleDot.BackgroundColor3 = Theme.Accent
	ToggleDot.BorderSizePixel = 0
	ToggleDot.Active = false
	ToggleDot.ZIndex = 21
	addCorner(ToggleDot, 5)
	addStroke(ToggleDot, 1.5, false, Theme.Bg, 0)
	registerAccent(ToggleDot, "BackgroundColor3")
end

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 520, 0, 344)
MainFrame.Position = UDim2.new(0.5, -260, 0.5, -172)
MainFrame.BackgroundColor3 = Theme.Bg
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Visible = false
MainFrame.ClipsDescendants = true
MainFrame.ZIndex = 5
MainFrame.Parent = ScreenGui
Runtime.screenGui = ScreenGui
Runtime.mainFrame = MainFrame
addCorner(MainFrame, 16)
addStroke(MainFrame, 1.6, true, nil, 0.14)
addGlassBevel(MainFrame, 16)
addTopAccentLine(MainFrame)

do
	-- Bo góc đồng bộ cho nền & overlay vì ClipsDescendants trong Roblox KHÔNG cắt theo UICorner của cha
	local MainBackgroundImage = Instance.new("ImageLabel", MainFrame)
	MainBackgroundImage.Name = "BackgroundImage"
	MainBackgroundImage.Size = UDim2.new(1, -2, 1, -2)
	MainBackgroundImage.Position = UDim2.new(0, 1, 0, 1)
	MainBackgroundImage.Image = "rbxassetid://13314371732"
	MainBackgroundImage.ImageTransparency = 0.94
	MainBackgroundImage.ScaleType = Enum.ScaleType.Crop
	MainBackgroundImage.BackgroundTransparency = 1
	MainBackgroundImage.Active = false
	MainBackgroundImage.ZIndex = 1
	addCorner(MainBackgroundImage, 15)

	-- Lớp gradient phủ tạo chiều sâu aurora glass
	local BgOverlay = Instance.new("Frame", MainFrame)
	BgOverlay.Size = UDim2.new(1, -2, 1, -2)
	BgOverlay.Position = UDim2.new(0, 1, 0, 1)
	BgOverlay.BackgroundColor3 = Theme.Bg
	BgOverlay.BackgroundTransparency = 0.24
	BgOverlay.BorderSizePixel = 0
	BgOverlay.Active = false
	BgOverlay.ZIndex = 1
	addCorner(BgOverlay, 15)
	addGradient(BgOverlay, Color3.fromRGB(20, 26, 44), Color3.fromRGB(8, 10, 17), 135)

	-- 2 quầng sáng ambient dịu mắt bên trong khung bo tròn
	local GlowTop = Instance.new("Frame", MainFrame)
	GlowTop.Size = UDim2.new(0, 140, 0, 140)
	GlowTop.Position = UDim2.new(1, -135, 0, -35)
	GlowTop.BackgroundColor3 = Theme.Accent
	GlowTop.BackgroundTransparency = 0.93
	GlowTop.BorderSizePixel = 0
	GlowTop.Active = false
	GlowTop.ZIndex = 1
	addCorner(GlowTop, 70)
	registerAccent(GlowTop, "BackgroundColor3")

	local GlowBottom = Instance.new("Frame", MainFrame)
	GlowBottom.Size = UDim2.new(0, 120, 0, 120)
	GlowBottom.Position = UDim2.new(0, -25, 1, -95)
	GlowBottom.BackgroundColor3 = Theme.Accent2
	GlowBottom.BackgroundTransparency = 0.94
	GlowBottom.BorderSizePixel = 0
	GlowBottom.Active = false
	GlowBottom.ZIndex = 1
	addCorner(GlowBottom, 60)

	-- Dải phản quang kính mờ tinh tế ở sát mép trên
	local GlassSheen = Instance.new("Frame", MainFrame)
	GlassSheen.Size = UDim2.new(0.84, 0, 0, 18)
	GlassSheen.Position = UDim2.new(0.08, 0, 0, 3)
	GlassSheen.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	GlassSheen.BackgroundTransparency = 0.95
	GlassSheen.BorderSizePixel = 0
	GlassSheen.Active = false
	GlassSheen.ZIndex = 2
	addCorner(GlassSheen, 9)
	local sg = addGradient(GlassSheen, Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 255, 255), 90, false)
	sg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
end

local SideBar = Instance.new("Frame", MainFrame)
SideBar.Name = "SideBar"
SideBar.Size = UDim2.new(0, 134, 1, -2)
SideBar.Position = UDim2.new(0, 1, 0, 1)
SideBar.BackgroundColor3 = Theme.Sidebar
SideBar.BackgroundTransparency = 0.08
SideBar.BorderSizePixel = 0
SideBar.ZIndex = 2
addCorner(SideBar, 15)

local FpsLabel, PlayersLabel, PingLabel, ActiveBadgeLabel, TabContainer
do
	-- Nối thẳng cạnh phải của sidebar vào vùng nội dung, giữ nguyên bo tròn cạnh trái
	local SmoothPatch = Instance.new("Frame", SideBar)
	SmoothPatch.Size = UDim2.new(0, 18, 1, 0)
	SmoothPatch.Position = UDim2.new(1, -18, 0, 0)
	SmoothPatch.BackgroundColor3 = Theme.Sidebar
	SmoothPatch.BackgroundTransparency = 0.08
	SmoothPatch.BorderSizePixel = 0
	SmoothPatch.ZIndex = 2

	local SideDivider = Instance.new("Frame", SideBar)
	SideDivider.Size = UDim2.new(0, 1, 1, -24)
	SideDivider.Position = UDim2.new(1, -1, 0, 12)
	SideDivider.BackgroundColor3 = Theme.Divider
	SideDivider.BackgroundTransparency = 0.35
	SideDivider.BorderSizePixel = 0
	SideDivider.ZIndex = 3

	local BrandBadge = Instance.new("Frame", SideBar)
	BrandBadge.Size = UDim2.new(0, 26, 0, 26)
	BrandBadge.Position = UDim2.new(0, 9, 0, 10)
	BrandBadge.BackgroundColor3 = Theme.Accent
	BrandBadge.BackgroundTransparency = 0.84
	BrandBadge.BorderSizePixel = 0
	BrandBadge.ZIndex = 3
	addCorner(BrandBadge, 8)
	addStroke(BrandBadge, 1, false, Theme.Accent, 0.45)

	local BrandBadgeTxt = Instance.new("TextLabel", BrandBadge)
	BrandBadgeTxt.Size = UDim2.new(1, 0, 1, 0)
	BrandBadgeTxt.BackgroundTransparency = 1
	BrandBadgeTxt.Font = Enum.Font.GothamBlack
	BrandBadgeTxt.TextSize = 10
	BrandBadgeTxt.TextColor3 = Theme.Accent
	BrandBadgeTxt.Text = "MD"
	BrandBadgeTxt.ZIndex = 4
	registerAccent(BrandBadgeTxt, "TextColor3")

	local BrandLabel = Instance.new("TextLabel", SideBar)
	BrandLabel.Size = UDim2.new(1, -44, 0, 16)
	BrandLabel.Position = UDim2.new(0, 40, 0, 9)
	BrandLabel.BackgroundTransparency = 1
	BrandLabel.Font = Enum.Font.GothamBlack
	BrandLabel.TextColor3 = Theme.Text
	BrandLabel.TextSize = 12
	BrandLabel.TextXAlignment = Enum.TextXAlignment.Left
	BrandLabel.TextTruncate = Enum.TextTruncate.AtEnd
	BrandLabel.Text = "MINHDUC"
	BrandLabel.ZIndex = 3

	local SubBrand = Instance.new("TextLabel", SideBar)
	SubBrand.Size = UDim2.new(1, -44, 0, 12)
	SubBrand.Position = UDim2.new(0, 40, 0, 25)
	SubBrand.BackgroundTransparency = 1
	SubBrand.Font = Enum.Font.GothamMedium
	SubBrand.TextColor3 = Theme.Accent
	SubBrand.TextSize = 8.5
	SubBrand.TextXAlignment = Enum.TextXAlignment.Left
	SubBrand.Text = "v3.7 • Crystal"
	SubBrand.ZIndex = 3
	registerAccent(SubBrand, "TextColor3")

	local InfoStatsFrame = Instance.new("Frame", SideBar)
	InfoStatsFrame.Size = UDim2.new(1, -14, 0, 54)
	InfoStatsFrame.Position = UDim2.new(0, 7, 0, 44)
	InfoStatsFrame.BackgroundColor3 = Theme.Card
	InfoStatsFrame.BackgroundTransparency = 0.14
	InfoStatsFrame.ZIndex = 3
	addCorner(InfoStatsFrame, 10)
	addStroke(InfoStatsFrame, 1, false, Theme.Divider, 0.35)

	FpsLabel = Instance.new("TextLabel", InfoStatsFrame)
	FpsLabel.Size = UDim2.new(1, -12, 0, 15)
	FpsLabel.Position = UDim2.new(0, 8, 0, 4)
	FpsLabel.BackgroundTransparency = 1
	FpsLabel.Font = Enum.Font.GothamBold
	FpsLabel.TextSize = 9.5
	FpsLabel.TextColor3 = Theme.Accent
	FpsLabel.TextXAlignment = Enum.TextXAlignment.Left
	FpsLabel.Text = "FPS: 60"
	FpsLabel.ZIndex = 4
	registerAccent(FpsLabel, "TextColor3")

	PlayersLabel = Instance.new("TextLabel", InfoStatsFrame)
	PlayersLabel.Size = UDim2.new(1, -12, 0, 15)
	PlayersLabel.Position = UDim2.new(0, 8, 0, 19)
	PlayersLabel.BackgroundTransparency = 1
	PlayersLabel.Font = Enum.Font.GothamBold
	PlayersLabel.TextSize = 9.5
	PlayersLabel.TextColor3 = Theme.Warning
	PlayersLabel.TextXAlignment = Enum.TextXAlignment.Left
	PlayersLabel.Text = "Online: 1/1"
	PlayersLabel.ZIndex = 4

	PingLabel = Instance.new("TextLabel", InfoStatsFrame)
	PingLabel.Size = UDim2.new(1, -12, 0, 15)
	PingLabel.Position = UDim2.new(0, 8, 0, 34)
	PingLabel.BackgroundTransparency = 1
	PingLabel.Font = Enum.Font.GothamBold
	PingLabel.TextSize = 9.5
	PingLabel.TextColor3 = Theme.Accent2
	PingLabel.TextXAlignment = Enum.TextXAlignment.Left
	PingLabel.Text = "Ping: -- ms"
	PingLabel.ZIndex = 4

	-- Chừa khoảng dưới rộng hơn để nút Resize bo góc không bao giờ che tab World DEX / Cài đặt
	TabContainer = Instance.new("ScrollingFrame", SideBar)
	TabContainer.Size = UDim2.new(1, -12, 1, -162)
	TabContainer.Position = UDim2.new(0, 6, 0, 106)
	TabContainer.BackgroundTransparency = 1
	TabContainer.BorderSizePixel = 0
	TabContainer.ScrollBarThickness = 2
	TabContainer.ScrollBarImageColor3 = Theme.Accent
	TabContainer.AutomaticCanvasSize = Enum.AutomaticSize.Y
	TabContainer.CanvasSize = UDim2.new(0, 0, 0, 0)
	TabContainer.ZIndex = 3
	registerAccent(TabContainer, "ScrollBarImageColor3")

	local TabListLayout = Instance.new("UIListLayout", TabContainer)
	TabListLayout.Padding = UDim.new(0, 3)

	local TabPad = Instance.new("UIPadding", TabContainer)
	TabPad.PaddingBottom = UDim.new(0, 10)

	-- Thẻ hồ sơ người chơi ở cuối sidebar (nâng gọn tránh nút kéo giãn 24x24 góc trái dưới)
	local ProfileCard = Instance.new("Frame", SideBar)
	ProfileCard.Size = UDim2.new(1, -32, 0, 32)
	ProfileCard.Position = UDim2.new(0, 26, 1, -40)
	ProfileCard.BackgroundColor3 = Theme.Card
	ProfileCard.BackgroundTransparency = 0.14
	ProfileCard.ZIndex = 3
	addCorner(ProfileCard, 10)
	addStroke(ProfileCard, 1, false, Theme.Divider, 0.35)

	local AvatarImg = Instance.new("ImageLabel", ProfileCard)
	AvatarImg.Size = UDim2.new(0, 22, 0, 22)
	AvatarImg.Position = UDim2.new(0, 6, 0.5, -11)
	AvatarImg.BackgroundColor3 = Theme.Input
	AvatarImg.BorderSizePixel = 0
	AvatarImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=100&h=100"
	AvatarImg.ZIndex = 4
	addCorner(AvatarImg, 11)
	addStroke(AvatarImg, 1, true, Theme.Accent, 0.25)

	local ProfileName = Instance.new("TextLabel", ProfileCard)
	ProfileName.Size = UDim2.new(1, -36, 0, 13)
	ProfileName.Position = UDim2.new(0, 32, 0, 5)
	ProfileName.BackgroundTransparency = 1
	ProfileName.Font = Enum.Font.GothamBold
	ProfileName.TextSize = 9.5
	ProfileName.TextColor3 = Theme.Text
	ProfileName.TextXAlignment = Enum.TextXAlignment.Left
	ProfileName.TextTruncate = Enum.TextTruncate.AtEnd
	ProfileName.Text = LocalPlayer.DisplayName
	ProfileName.ZIndex = 4

	local ProfileUser = Instance.new("TextLabel", ProfileCard)
	ProfileUser.Size = UDim2.new(1, -36, 0, 11)
	ProfileUser.Position = UDim2.new(0, 32, 0, 18)
	ProfileUser.BackgroundTransparency = 1
	ProfileUser.Font = Enum.Font.Gotham
	ProfileUser.TextSize = 8.5
	ProfileUser.TextColor3 = Theme.Muted
	ProfileUser.TextXAlignment = Enum.TextXAlignment.Left
	ProfileUser.TextTruncate = Enum.TextTruncate.AtEnd
	ProfileUser.Text = "@" .. LocalPlayer.Name
	ProfileUser.ZIndex = 4
end

-- Bo tròn góc trên phải cho TopHeader để khớp hoàn toàn với MainFrame
local TopHeader = Instance.new("Frame", MainFrame)
TopHeader.Size = UDim2.new(1, -142, 0, 36)
TopHeader.Position = UDim2.new(0, 137, 0, 4)
TopHeader.BackgroundColor3 = Theme.Sidebar
TopHeader.BackgroundTransparency = 0.44
TopHeader.BorderSizePixel = 0
TopHeader.ZIndex = 3
addCorner(TopHeader, 12)

local HeaderAccentPill = Instance.new("Frame", TopHeader)
HeaderAccentPill.Size = UDim2.new(0, 3, 0, 16)
HeaderAccentPill.Position = UDim2.new(0, 8, 0.5, -8)
HeaderAccentPill.BackgroundColor3 = Theme.Accent
HeaderAccentPill.BorderSizePixel = 0
HeaderAccentPill.ZIndex = 4
addCorner(HeaderAccentPill, 2)
registerAccent(HeaderAccentPill, "BackgroundColor3")

local HeaderTitle = Instance.new("TextLabel", TopHeader)
HeaderTitle.Size = UDim2.new(1, -138, 1, 0)
HeaderTitle.Position = UDim2.new(0, 16, 0, 0)
HeaderTitle.BackgroundTransparency = 1
HeaderTitle.Font = Enum.Font.GothamBlack
HeaderTitle.TextSize = 12
HeaderTitle.TextColor3 = Theme.Text
HeaderTitle.TextXAlignment = Enum.TextXAlignment.Left
HeaderTitle.TextTruncate = Enum.TextTruncate.AtEnd
HeaderTitle.Text = "Di Chuyển & Vật Lý"
HeaderTitle.ZIndex = 4

ActiveBadgeLabel = Instance.new("TextLabel", TopHeader)
ActiveBadgeLabel.Size = UDim2.new(0, 82, 0, 22)
ActiveBadgeLabel.Position = UDim2.new(1, -116, 0.5, -11)
ActiveBadgeLabel.BackgroundColor3 = Theme.Card
ActiveBadgeLabel.BackgroundTransparency = 0.16
ActiveBadgeLabel.Font = Enum.Font.GothamBold
ActiveBadgeLabel.TextSize = 9.5
ActiveBadgeLabel.TextColor3 = Theme.Accent
ActiveBadgeLabel.Text = "0 đang bật"
ActiveBadgeLabel.ZIndex = 4
addCorner(ActiveBadgeLabel, 7)
addStroke(ActiveBadgeLabel, 1, false, Theme.Divider, 0.3)
registerAccent(ActiveBadgeLabel, "TextColor3")

updateActiveCountUI = function()
	if ActiveBadgeLabel and ActiveBadgeLabel.Parent then
		local count = countActiveFeatures()
		ActiveBadgeLabel.Text = count > 0 and ("● " .. count .. " đang bật") or "0 đang bật"
	end
end

do
	local MinBtn = Instance.new("TextButton", TopHeader)
	MinBtn.Size = UDim2.new(0, 24, 0, 24)
	MinBtn.Position = UDim2.new(1, -30, 0.5, -12)
	MinBtn.BackgroundColor3 = Theme.Card
	MinBtn.TextColor3 = Theme.Muted
	MinBtn.Font = Enum.Font.GothamBold
	MinBtn.TextSize = 13
	MinBtn.Text = "—"
	MinBtn.ZIndex = 4
	addCorner(MinBtn, 8)
	addStroke(MinBtn, 1, false, Theme.Divider, 0.35)
	addButtonFX(MinBtn, Theme.CardHover, Theme.Card, "Click")
	MinBtn.Activated:Connect(function()
		MainFrame.Visible = false
	end)

	local HeaderLine = Instance.new("Frame", MainFrame)
	HeaderLine.Size = UDim2.new(1, -156, 0, 1)
	HeaderLine.Position = UDim2.new(0, 144, 0, 42)
	HeaderLine.BackgroundColor3 = Theme.Divider
	HeaderLine.BackgroundTransparency = 0.45
	HeaderLine.BorderSizePixel = 0
	HeaderLine.ZIndex = 2
end

local ContentArea = Instance.new("Frame", MainFrame)
ContentArea.Name = "ContentArea"
ContentArea.Size = UDim2.new(1, -146, 1, -54)
ContentArea.Position = UDim2.new(0, 140, 0, 45)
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
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder

	local pad = Instance.new("UIPadding", sf)
	pad.PaddingLeft = UDim.new(0, 4)
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingRight = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 22)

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
	addStroke(DexTitleBar, 1, false, Theme.Divider, 0.35)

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
	addStroke(BackBtn, 1, false, Theme.Divider, 0.35)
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
	addStroke(SearchBox, 1, false, Theme.Divider, 0.4)

	local ScrollList = Instance.new("ScrollingFrame", DexMain)
	ScrollList.Size = UDim2.new(1, 0, 1, -96)
	ScrollList.Position = UDim2.new(0, 0, 0, 64)
	ScrollList.BackgroundColor3 = Color3.fromRGB(9, 10, 15)
	ScrollList.BackgroundTransparency = 0.35
	ScrollList.BorderSizePixel = 0
	ScrollList.CanvasSize = UDim2.new(0, 0, 0, 0)
	ScrollList.ScrollBarThickness = 3
	ScrollList.ScrollBarImageColor3 = Theme.Accent
	ScrollList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	addCorner(ScrollList, 8)
	addStroke(ScrollList, 1, false, Theme.Divider, 0.45)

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
	local BtnDelete = createActionButton("🗑 Xóa", Color3.fromRGB(175, 48, 55), 0.22)
	local BtnTP = createActionButton("⚡ TP", Color3.fromRGB(0, 135, 215), 0.23)
	local BtnView = createActionButton("🎥 Cam", Color3.fromRGB(0, 165, 110), 0.30)

	local DexLoadingFrame = Instance.new("Frame", ContainerWorld)
	DexLoadingFrame.Size = UDim2.new(1, 0, 1, 0)
	DexLoadingFrame.BackgroundColor3 = Theme.Bg
	DexLoadingFrame.BackgroundTransparency = 0.12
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

	local function getDebugKey(inst)
		local okId, id = pcall(function() return inst:GetDebugId() end)
		return (okId and id) or inst.Name
	end

	local function CreateItemRow(child)
		if child.Name == "ModernDashboardHUB" or child.Name == "MinhDucHubSounds" or child == SelectionHighlight then return nil end
		local row = Instance.new("Frame")
		row.Name = getDebugKey(child)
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
		selectBtn.Text = " " .. (hasChildren and "📂 " or "📄 ") .. child.Name .. " [" .. child.ClassName .. "]"

		selectBtn.Activated:Connect(function()
			playSound("Click", 0.24, 1.15)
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
				PlayDexLoadingAnimation("Đang tải thư mục...", function() RenderFolder(child) end)
			end)
		end
		return row
	end

	local renderToken, searchToken = 0, 0

	RenderFolder = function(targetParent)
		renderToken += 1
		searchToken += 1
		local myToken = renderToken
		CurrentFolder = targetParent
		PathText.Text = "📁 " .. targetParent:GetFullName()
		if ChildAddedConn then ChildAddedConn:Disconnect() ChildAddedConn = nil end
		if ChildRemovedConn then ChildRemovedConn:Disconnect() ChildRemovedConn = nil end
		for _, item in ipairs(ScrollList:GetChildren()) do
			if item:IsA("Frame") or item:IsA("TextButton") then item:Destroy() end
		end
		UpdateActionButtons(SelectedObject)

		local children = targetParent:GetChildren()
		task.spawn(function()
			for i, child in ipairs(children) do
				if myToken ~= renderToken or not Runtime.isCurrent() then return end
				CreateItemRow(child)
				if i % 35 == 0 then task.wait() end
			end
		end)

		ChildAddedConn = targetParent.ChildAdded:Connect(function(child)
			if not Runtime.isCurrent() then return end
			if SearchBox.Text == "" and MainFrame.Visible and ContainerWorld.Visible then
				CreateItemRow(child)
			end
		end)
		ChildRemovedConn = targetParent.ChildRemoved:Connect(function(child)
			if not Runtime.isCurrent() then return end
			if MainFrame.Visible and ContainerWorld.Visible then
				local row = ScrollList:FindFirstChild(getDebugKey(child))
				if row then
					if SelectedObject == child then SelectedObject = nil UpdateActionButtons(nil) end
					row:Destroy()
				end
			end
		end)
	end

	SearchBox.FocusLost:Connect(function()
		if not Runtime.isCurrent() then return end
		if SearchBox.Text == "" then RenderFolder(CurrentFolder) return end
		renderToken += 1
		searchToken += 1
		local mySearch = searchToken
		if ChildAddedConn then ChildAddedConn:Disconnect() ChildAddedConn = nil end
		if ChildRemovedConn then ChildRemovedConn:Disconnect() ChildRemovedConn = nil end
		local query = SearchBox.Text:lower()
		for _, item in ipairs(ScrollList:GetChildren()) do
			if item:IsA("Frame") or item:IsA("TextButton") then item:Destroy() end
		end
		PathText.Text = "🔍 Đang tìm: " .. query

		-- Quét BFS chia lô theo service (KHÔNG gọi game:GetDescendants() để tránh đơ Delta mobile)
		task.spawn(function()
			local queue = {Workspace, Players, Lighting, game:GetService("ReplicatedStorage")}
			pcall(function() table.insert(queue, game:GetService("StarterGui")) end)
			pcall(function() table.insert(queue, game:GetService("StarterPack")) end)
			local head, count, scanned = 1, 0, 0
			local maxResults, maxScanned = 100, 5000
			while head <= #queue and count < maxResults and scanned < maxScanned do
				if mySearch ~= searchToken or not Runtime.isCurrent() then return end
				local current = queue[head]
				head += 1
				local okChildren, kids = pcall(function() return current:GetChildren() end)
				if okChildren and kids then
					for _, obj in ipairs(kids) do
						scanned += 1
						if obj.Name ~= "ModernDashboardHUB" and obj.Name ~= "MinhDucHubSounds" then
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
								btn.Text = " 📄 " .. obj:GetFullName() .. " [" .. obj.ClassName .. "]"
								btn.TextXAlignment = Enum.TextXAlignment.Left
								btn.Font = Enum.Font.GothamMedium
								btn.TextSize = 10
								btn.TextTruncate = Enum.TextTruncate.AtEnd
								btn.Activated:Connect(function()
									playSound("Click", 0.24, 1.15)
									if SelectedBtn and SelectedBtn.Parent then SelectedBtn.BackgroundColor3 = Theme.Card end
									SelectedObject = obj
									SelectedBtn = row
									row.BackgroundColor3 = Color3.fromRGB(0, 110, 210)
									UpdateActionButtons(obj)
								end)
								if count >= maxResults then break end
							end
							if #queue < maxScanned then
								table.insert(queue, obj)
							end
						end
						if scanned % 200 == 0 then
							task.wait()
							if mySearch ~= searchToken or not Runtime.isCurrent() then return end
						end
					end
				end
			end
			if mySearch == searchToken and Runtime.isCurrent() then
				PathText.Text = "🔍 KQ (" .. count .. "): " .. query
			end
		end)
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
				flashButtonText(BtnCopyName, "✓ Đã chép!", Color3.fromRGB(0, 165, 115), 5)
				createNotification("Đã chép tên: " .. SelectedObject.Name, "info")
			else
				flashButtonText(BtnCopyName, "! Lỗi copy", Color3.fromRGB(185, 50, 60), 5)
				createNotification("Executor không hỗ trợ setclipboard!", "error")
			end
		end
	end)

	BtnDelete.Activated:Connect(function()
		if SelectedObject then
			pcall(function() SelectedObject:Destroy() end)
			SelectedObject = nil
			HighlightObject(nil)
			flashButtonText(BtnDelete, "✓ Đã xóa!", Color3.fromRGB(0, 155, 115), 5)
			createNotification("Đã xóa object đã chọn.")
		end
	end)

	BtnTP.Activated:Connect(function()
		local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		local cf = GetObjectCFrame(SelectedObject)
		if hrp and cf then
			hrp.CFrame = cf + Vector3.new(0, 3, 0)
			flashButtonText(BtnTP, "✓ Đã TP!", Color3.fromRGB(0, 165, 115), 5)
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

	Runtime.dexCleanup = function()
		if ChildAddedConn then ChildAddedConn:Disconnect() ChildAddedConn = nil end
		if ChildRemovedConn then ChildRemovedConn:Disconnect() ChildRemovedConn = nil end
		if StopCameraView then pcall(StopCameraView) end
	end
end

-- ==========================================
-- ĐIỀU HƯỚNG TABS
-- ==========================================
local Tabs = {}
local function createTabBtn(icon, labelText, titleText, targetContainer, onFirstOpen)
	local btn = Instance.new("TextButton", TabContainer)
	btn.Size = UDim2.new(1, 0, 0, 28)
	btn.BackgroundColor3 = Theme.Card
	btn.BackgroundTransparency = 1
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.ZIndex = 3
	addCorner(btn, 8)

	local indicator = Instance.new("Frame", btn)
	indicator.Size = UDim2.new(0, 3, 0, 16)
	indicator.Position = UDim2.new(0, 3, 0.5, -8)
	indicator.BackgroundColor3 = Theme.Accent
	indicator.BorderSizePixel = 0
	indicator.Visible = false
	addCorner(indicator, 2)
	registerAccent(indicator, "BackgroundColor3")

	local lbl = Instance.new("TextLabel", btn)
	lbl.Size = UDim2.new(1, -16, 1, 0)
	lbl.Position = UDim2.new(0, 11, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 11
	lbl.TextColor3 = Theme.Muted
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Text = icon .. "  " .. labelText
	lbl.ZIndex = 4

	local tabData = {Btn = btn, Ind = indicator, Lbl = lbl, Container = targetContainer, Title = titleText}
	table.insert(Tabs, tabData)

	btn.Activated:Connect(function()
		playSound("Tab", 0.25, 1.15)
		for _, t in ipairs(Tabs) do
			local active = (t == tabData)
			t.Container.Visible = active
			t.Ind.Visible = active
			TweenService:Create(t.Btn, TweenInfo.new(0.16), {BackgroundTransparency = active and 0.14 or 1}):Play()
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
	local Tab1 = createTabBtn("🚀", "Movement", "Di Chuyển & Vật Lý", Container1)
	createTabBtn("👁️", "Visuals / TP", "Hiển Thị & Dịch Chuyển", Container2)
	createTabBtn("🎵", "Nhạc (ID)", "Trình Phát Nhạc", ContainerMusic)
	createTabBtn("🌍", "World DEX", "DEX Explorer Pro", ContainerWorld, function()
		if not IsDexLoadedFirstTime then
			IsDexLoadedFirstTime = true
			PlayDexLoadingAnimation("Khởi tạo DEX Explorer...", function() RenderFolder(game) end)
		end
	end)
	createTabBtn("⚙️", "Settings", "Cài Đặt & Lưu Tiến Trình", ContainerSettings)

	Tab1.Btn.BackgroundTransparency = 0.14
	Tab1.Ind.Visible = true
	Tab1.Lbl.TextColor3 = Theme.Text
	Tab1.Lbl.Font = Enum.Font.GothamBold
end

-- ==========================================
-- BUILDER COMPONENT (V3.5 ĐỒNG BỘ MÀU & TRẠNG THÁI)
-- ==========================================
local function createSectionHeader(parent, text)
	local row = Instance.new("Frame", parent)
	row.Size = UDim2.new(1, 0, 0, 22)
	row.BackgroundTransparency = 1

	local lbl = Instance.new("TextLabel", row)
	lbl.Size = UDim2.new(1, 0, 1, -3)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 10
	lbl.TextColor3 = Theme.Muted
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Text = text

	local line = Instance.new("Frame", row)
	line.Size = UDim2.new(1, 0, 0, 1)
	line.Position = UDim2.new(0, 0, 1, -1)
	line.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	line.BorderSizePixel = 0
	line.Active = false
	local lg = addGradient(line, Theme.Accent, Theme.Divider, 0, true)
	lg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(0.45, 0.72),
		NumberSequenceKeypoint.new(1, 1),
	})
	return row
end

local function makeCard(parent, height)
	local frame = Instance.new("Frame", parent)
	frame.Size = UDim2.new(1, 0, 0, height or 44)
	frame.BackgroundColor3 = Theme.Card
	frame.BackgroundTransparency = 0.14
	frame.BorderSizePixel = 0
	addCorner(frame, 10)
	local st = addStroke(frame, 1, false, Theme.Divider, 0.35)
	pcall(function()
		frame.MouseEnter:Connect(function()
			TweenService:Create(frame, TweenInfo.new(0.14), {BackgroundColor3 = Theme.CardHover}):Play()
			TweenService:Create(st, TweenInfo.new(0.14), {Color = Theme.Accent, Transparency = 0.45}):Play()
		end)
		frame.MouseLeave:Connect(function()
			TweenService:Create(frame, TweenInfo.new(0.14), {BackgroundColor3 = Theme.Card}):Play()
			TweenService:Create(st, TweenInfo.new(0.14), {Color = Theme.Divider, Transparency = 0.35}):Play()
		end)
	end)
	return frame
end

local function makeSwitch(parent, callback, defaultState)
	local state = (defaultState == true)
	local btn = Instance.new("TextButton", parent)
	btn.Size = UDim2.new(0, 44, 0, 24)
	btn.Position = UDim2.new(1, -54, 0.5, -12)
	btn.BackgroundColor3 = state and Theme.Accent or Theme.SwitchOff
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.ZIndex = 6
	addCorner(btn, 12)
	local swStroke = addStroke(btn, 1.2, false, state and Theme.Accent or Color3.fromRGB(255, 255, 255), state and 0.45 or 0.88)

	local knob = Instance.new("Frame", btn)
	knob.Size = UDim2.new(0, 18, 0, 18)
	knob.Position = state and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.Active = false
	knob.ZIndex = 7
	addCorner(knob, 9)

	local function setVisual(newState, animate)
		state = (newState == true)
		local targetColor = state and Theme.Accent or Theme.SwitchOff
		local targetPos = state and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
		swStroke.Color = state and Theme.Accent or Color3.fromRGB(255, 255, 255)
		swStroke.Transparency = state and 0.42 or 0.88
		if animate then
			TweenService:Create(btn, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {BackgroundColor3 = targetColor}):Play()
			TweenService:Create(knob, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {Position = targetPos}):Play()
		else
			btn.BackgroundColor3 = targetColor
			knob.Position = targetPos
		end
	end

	registerSwitchTrack(btn, function() return state end)

	btn.Activated:Connect(function()
		setVisual(not state, true)
		playSound("Toggle", 0.28, state and 1.25 or 0.85)
		callback(state)
		updateActiveCountUI()
	end)

	return {
		Button = btn,
		SetState = function(v, animate) setVisual(v, animate ~= false) end,
		GetState = function() return state end,
	}
end

local function createFeatureToggle(parent, text, subText, callback, defaultState, stateKey)
	local hasSub = (subText ~= nil and subText ~= "")
	local frame = makeCard(parent, hasSub and 48 or 42)

	local label = Instance.new("TextLabel", frame)
	label.Size = UDim2.new(1, -72, 0, hasSub and 18 or 24)
	label.Position = UDim2.new(0, 12, 0, hasSub and 8 or 9)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 11
	label.TextColor3 = Theme.Text
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Text = text

	if hasSub then
		local sub = Instance.new("TextLabel", frame)
		sub.Size = UDim2.new(1, -72, 0, 14)
		sub.Position = UDim2.new(0, 12, 0, 26)
		sub.BackgroundTransparency = 1
		sub.Font = Enum.Font.Gotham
		sub.TextSize = 9.5
		sub.TextColor3 = Theme.Muted
		sub.TextXAlignment = Enum.TextXAlignment.Left
		sub.TextTruncate = Enum.TextTruncate.AtEnd
		sub.Text = subText
	end

	local sw = makeSwitch(frame, callback, defaultState)
	if stateKey then SwitchRegistry[stateKey] = sw end
	return frame, sw
end

local function createInputToggle(parent, text, subText, defaultVal, valueColor, defaultState, onValueChange, onToggle, stateKey)
	local hasSub = (subText ~= nil and subText ~= "")
	local lastValid = defaultVal
	local frame = makeCard(parent, hasSub and 48 or 42)

	local label = Instance.new("TextLabel", frame)
	label.Size = UDim2.new(1, -130, 0, hasSub and 18 or 24)
	label.Position = UDim2.new(0, 12, 0, hasSub and 8 or 9)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 11
	label.TextColor3 = Theme.Text
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Text = text

	if hasSub then
		local sub = Instance.new("TextLabel", frame)
		sub.Size = UDim2.new(1, -130, 0, 14)
		sub.Position = UDim2.new(0, 12, 0, 26)
		sub.BackgroundTransparency = 1
		sub.Font = Enum.Font.Gotham
		sub.TextSize = 9.5
		sub.TextColor3 = Theme.Muted
		sub.TextXAlignment = Enum.TextXAlignment.Left
		sub.TextTruncate = Enum.TextTruncate.AtEnd
		sub.Text = subText
	end

	local box = Instance.new("TextBox", frame)
	box.Size = UDim2.new(0, 52, 0, 24)
	box.Position = UDim2.new(1, -114, 0.5, -12)
	box.BackgroundColor3 = Theme.Input
	box.TextColor3 = valueColor or Theme.Accent
	box.Font = Enum.Font.GothamBold
	box.TextSize = 11
	box.Text = tostring(defaultVal)
	box.ZIndex = 6
	addCorner(box, 6)
	addStroke(box, 1, false, Theme.Divider, 0.35)
	box.FocusLost:Connect(function()
		local num = tonumber(box.Text)
		if num then
			lastValid = num
			onValueChange(num)
			playSound("Click", 0.2, 1.2)
		else
			box.Text = tostring(lastValid)
		end
	end)

	local sw = makeSwitch(frame, onToggle, defaultState)
	if stateKey then SwitchRegistry[stateKey] = sw end
	return frame, sw, box
end

local OrigLighting = {
	Brightness = Lighting.Brightness,
	ClockTime = Lighting.ClockTime,
	FogEnd = Lighting.FogEnd,
	GlobalShadows = Lighting.GlobalShadows,
	Ambient = Lighting.Ambient,
}

local function applyFullbright(enabled)
	if enabled then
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

-- ==========================================
-- FLOAT CONTROLLER WIDGET
-- ==========================================
local FloatExternalGui = Instance.new("ScreenGui")
FloatExternalGui.Name = "FloatControllerExternal"
FloatExternalGui.Enabled = false
safeParentGui(FloatExternalGui, 1010)

local ExtFrame = Instance.new("Frame", FloatExternalGui)
ExtFrame.Size = UDim2.new(0, 52, 0, 114)
ExtFrame.Position = UDim2.new(0.86, 0, 0.58, 0)
ExtFrame.BackgroundColor3 = Theme.Bg
ExtFrame.BackgroundTransparency = 0.08
addCorner(ExtFrame, 14)
addStroke(ExtFrame, 1.5, true)

do
	local DragBar = Instance.new("Frame", ExtFrame)
	DragBar.Size = UDim2.new(0, 22, 0, 3)
	DragBar.Position = UDim2.new(0.5, -11, 0, 7)
	DragBar.BackgroundColor3 = Theme.Divider
	DragBar.BorderSizePixel = 0
	DragBar.Active = false
	addCorner(DragBar, 2)

	local ExtUpBtn = Instance.new("TextButton", ExtFrame)
	ExtUpBtn.Size = UDim2.new(0, 36, 0, 36)
	ExtUpBtn.Position = UDim2.new(0.5, -18, 0, 16)
	ExtUpBtn.BackgroundColor3 = Theme.Card
	ExtUpBtn.Font = Enum.Font.GothamBold
	ExtUpBtn.TextSize = 14
	ExtUpBtn.TextColor3 = Theme.Accent
	ExtUpBtn.Text = "▲"
	addCorner(ExtUpBtn, 9)
	addStroke(ExtUpBtn, 1, true)
	registerAccent(ExtUpBtn, "TextColor3")

	local ExtDiv = Instance.new("Frame", ExtFrame)
	ExtDiv.Size = UDim2.new(0, 28, 0, 1)
	ExtDiv.Position = UDim2.new(0.5, -14, 0, 59)
	ExtDiv.BackgroundColor3 = Theme.Divider
	ExtDiv.BackgroundTransparency = 0.45
	ExtDiv.BorderSizePixel = 0
	ExtDiv.Active = false

	local ExtDownBtn = Instance.new("TextButton", ExtFrame)
	ExtDownBtn.Size = UDim2.new(0, 36, 0, 36)
	ExtDownBtn.Position = UDim2.new(0.5, -18, 1, -46)
	ExtDownBtn.BackgroundColor3 = Theme.Card
	ExtDownBtn.Font = Enum.Font.GothamBold
	ExtDownBtn.TextSize = 14
	ExtDownBtn.TextColor3 = Theme.Danger
	ExtDownBtn.Text = "▼"
	addCorner(ExtDownBtn, 8)
	addStroke(ExtDownBtn, 1, true)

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
-- TAB 1: MOVEMENT
-- ==========================================
local triggerOldFreecam
do
	createSectionHeader(Container1, "DI CHUYỂN CHÍNH")

	createInputToggle(Container1, "Tốc Độ Nhân Vật", "Tự giữ WalkSpeed sau khi hồi sinh", State.SpeedVal, Theme.Accent, State.speedActive, function(n)
		State.SpeedVal = n; writeSaveFile()
	end, function(s)
		State.speedActive = s
		writeSaveFile()
		createNotification(s and ("Đã bật Tốc Độ: " .. State.SpeedVal) or "Đã tắt Tốc Độ", "info")
	end, "speedActive")

	createInputToggle(Container1, "Độ Cao Nhảy (Jump)", "Điều chỉnh lực bật JumpPower", State.JumpVal, Theme.Accent2, State.jumpActive, function(n)
		State.JumpVal = n; writeSaveFile()
	end, function(s)
		State.jumpActive = s
		writeSaveFile()
		createNotification(s and ("Đã bật Jump Power: " .. State.JumpVal) or "Đã tắt Jump Power", "info")
	end, "jumpActive")

	createInputToggle(Container1, "Xuất Hồn (Freecam)", "WASD di chuyển • Q/E lên xuống", State.FreecamSpeedVal, Theme.Warning, State.isFreecam, function(n)
		State.FreecamSpeedVal = n; writeSaveFile()
	end, function(s)
		State.isFreecam = s
		writeSaveFile()
		if triggerOldFreecam then triggerOldFreecam(s) end
		createNotification(s and "Đã bật Freecam (WASD + Q/E)" or "Đã tắt Freecam", "info")
	end, "isFreecam")

	createInputToggle(Container1, "Chế Độ Bay (Float)", "Tạo sàn vô hình + nút ▲/▼ nổi", State.floatMoveSpeed, Theme.Accent, State.floatEnabled, function(n)
		State.floatMoveSpeed = n; writeSaveFile()
	end, function(s)
		State.floatEnabled = s
		local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if s and hrp then State.currentFloatHeight = hrp.Position.Y - 3.4 end
		FloatExternalGui.Enabled = s
		writeSaveFile()
	end, "floatEnabled")

	createSectionHeader(Container1, "HỖ TRỢ VẬT LÝ")

	createFeatureToggle(Container1, "Nhảy Vô Hạn (Infinite Jump)", "Nhấn Space liên tục trên không", function(s)
		State.infJumpEnabled = s; writeSaveFile()
	end, State.infJumpEnabled, "infJumpEnabled")

	createFeatureToggle(Container1, "Tự Động Đứng Dậy", "Chống ngã, Ragdoll và ngồi ghế", function(s)
		State.autoStandEnabled = s; writeSaveFile()
	end, State.autoStandEnabled, "autoStandEnabled")

	createFeatureToggle(Container1, "Đi Xuyên Tường (Noclip)", "Tắt va chạm các bộ phận cơ thể", function(s)
		State.noclipEnabled = s; writeSaveFile()
	end, State.noclipEnabled, "noclipEnabled")

	createSectionHeader(Container1, "TỌA ĐỘ & DỊCH CHUYỂN")

	-- Thẻ 2 tầng: tiêu đề rộng full phía trên, 2 nút bên dưới => KHÔNG BAO GIỜ che chữ trên điện thoại
	local RewindCard = makeCard(Container1, 70)
	local RewindLabel = Instance.new("TextLabel", RewindCard)
	RewindLabel.Size = UDim2.new(1, -24, 0, 16)
	RewindLabel.Position = UDim2.new(0, 12, 0, 7)
	RewindLabel.BackgroundTransparency = 1
	RewindLabel.Font = Enum.Font.GothamBold
	RewindLabel.TextSize = 11
	RewindLabel.TextColor3 = Theme.Text
	RewindLabel.TextXAlignment = Enum.TextXAlignment.Left
	RewindLabel.TextTruncate = Enum.TextTruncate.AtEnd
	RewindLabel.Text = "Tua Ngược Vị Trí"

	local RewindSub = Instance.new("TextLabel", RewindCard)
	RewindSub.Size = UDim2.new(1, -24, 0, 13)
	RewindSub.Position = UDim2.new(0, 12, 0, 22)
	RewindSub.BackgroundTransparency = 1
	RewindSub.Font = Enum.Font.Gotham
	RewindSub.TextSize = 9.5
	RewindSub.TextColor3 = Theme.Muted
	RewindSub.TextXAlignment = Enum.TextXAlignment.Left
	RewindSub.TextTruncate = Enum.TextTruncate.AtEnd
	RewindSub.Text = "Lưu và dịch chuyển về vị trí đã đánh dấu"

	local SavePosBtn = Instance.new("TextButton", RewindCard)
	SavePosBtn.Size = UDim2.new(0.5, -13, 0, 26)
	SavePosBtn.Position = UDim2.new(0, 10, 0, 38)
	SavePosBtn.BackgroundColor3 = Color3.fromRGB(0, 115, 200)
	SavePosBtn.Font = Enum.Font.GothamBold
	SavePosBtn.TextSize = 10
	SavePosBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	SavePosBtn.Text = "Lưu vị trí"
	addCorner(SavePosBtn, 7)
	addButtonFX(SavePosBtn, Color3.fromRGB(0, 140, 235), Color3.fromRGB(0, 115, 200), "Click")

	local TeleportBackBtn = Instance.new("TextButton", RewindCard)
	TeleportBackBtn.Size = UDim2.new(0.5, -13, 0, 26)
	TeleportBackBtn.Position = UDim2.new(0.5, 3, 0, 38)
	TeleportBackBtn.BackgroundColor3 = Color3.fromRGB(115, 55, 205)
	TeleportBackBtn.Font = Enum.Font.GothamBold
	TeleportBackBtn.TextSize = 10
	TeleportBackBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	TeleportBackBtn.Text = "Quay lại"
	addCorner(TeleportBackBtn, 7)
	addButtonFX(TeleportBackBtn, Color3.fromRGB(140, 75, 235), Color3.fromRGB(115, 55, 205), "Click")

	SavePosBtn.Activated:Connect(function()
		local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			State.SavedLocation = hrp.CFrame
			local p = hrp.Position
			RewindSub.Text = string.format("Đã lưu: %.1f, %.1f, %.1f", p.X, p.Y, p.Z)
			flashButtonText(SavePosBtn, "✓ Đã lưu!", Color3.fromRGB(0, 165, 115), 5)
			createNotification("Đã lưu tọa độ hiện tại!")
		else
			flashButtonText(SavePosBtn, "! Lỗi NV", Color3.fromRGB(185, 50, 60), 5)
			createNotification("Không tìm thấy nhân vật!", "error")
		end
	end)
	TeleportBackBtn.Activated:Connect(function()
		local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if hrp and State.SavedLocation then
			hrp.CFrame = State.SavedLocation
			flashButtonText(TeleportBackBtn, "✓ Đã quay lại!", Color3.fromRGB(0, 165, 115), 5)
			createNotification("Đã dịch chuyển về vị trí lưu!")
		else
			flashButtonText(TeleportBackBtn, "! Chưa lưu", Color3.fromRGB(185, 50, 60), 5)
			createNotification("Chưa có vị trí nào được lưu!", "error")
		end
	end)

	local CoordCard = makeCard(Container1, 68)
	local CoordLbl = Instance.new("TextLabel", CoordCard)
	CoordLbl.Size = UDim2.new(1, -24, 0, 16)
	CoordLbl.Position = UDim2.new(0, 12, 0, 7)
	CoordLbl.BackgroundTransparency = 1
	CoordLbl.Font = Enum.Font.GothamBold
	CoordLbl.TextSize = 11
	CoordLbl.TextColor3 = Theme.Text
	CoordLbl.TextXAlignment = Enum.TextXAlignment.Left
	CoordLbl.TextTruncate = Enum.TextTruncate.AtEnd
	CoordLbl.Text = "Sao Chép Tọa Độ XYZ"

	local CoordSub = Instance.new("TextLabel", CoordCard)
	CoordSub.Size = UDim2.new(1, -24, 0, 13)
	CoordSub.Position = UDim2.new(0, 12, 0, 22)
	CoordSub.BackgroundTransparency = 1
	CoordSub.Font = Enum.Font.Gotham
	CoordSub.TextSize = 9.5
	CoordSub.TextColor3 = Theme.Muted
	CoordSub.TextXAlignment = Enum.TextXAlignment.Left
	CoordSub.TextTruncate = Enum.TextTruncate.AtEnd
	CoordSub.Text = "Chép vị trí hiện tại vào clipboard"

	local CopyCoordBtn = Instance.new("TextButton", CoordCard)
	CopyCoordBtn.Size = UDim2.new(1, -20, 0, 26)
	CopyCoordBtn.Position = UDim2.new(0, 10, 0, 37)
	CopyCoordBtn.BackgroundColor3 = Color3.fromRGB(0, 155, 115)
	CopyCoordBtn.Font = Enum.Font.GothamBold
	CopyCoordBtn.TextSize = 10
	CopyCoordBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	CopyCoordBtn.Text = "📋 Copy tọa độ XYZ"
	addCorner(CopyCoordBtn, 7)
	addButtonFX(CopyCoordBtn, Color3.fromRGB(0, 185, 135), Color3.fromRGB(0, 155, 115), "Success")
	CopyCoordBtn.Activated:Connect(function()
		local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if not hrp then
			flashButtonText(CopyCoordBtn, "! Lỗi NV", Color3.fromRGB(185, 50, 60), 5)
			createNotification("Không tìm thấy nhân vật!", "error")
			return
		end
		local p = hrp.Position
		local txt = string.format("%.1f, %.1f, %.1f", p.X, p.Y, p.Z)
		CoordSub.Text = "Vừa lấy: " .. txt
		if setclipboard then
			setclipboard(txt)
			flashButtonText(CopyCoordBtn, "✓ Đã copy XYZ!", Color3.fromRGB(0, 135, 200), 5)
			createNotification("Đã copy XYZ: " .. txt, "info")
		else
			flashButtonText(CopyCoordBtn, "✓ Đã hiện XYZ!", Color3.fromRGB(0, 135, 200), 5)
			createNotification("XYZ: " .. txt, "info")
		end
	end)
end

-- ==========================================
-- TAB 2: VISUALS / TP
-- ==========================================
do
	createSectionHeader(Container2, "HIỂN THỊ & ĐỊNH VỊ (ESP)")

	createFeatureToggle(Container2, "Định Vị Sinh Vật / NPC", "Viền Highlight màu cam cho NPC", function(s)
		State.espEnabled = s; writeSaveFile()
	end, State.espEnabled, "espEnabled")

	createFeatureToggle(Container2, "Định Vị Người Chơi", "Viền Highlight xanh dương cho player", function(s)
		State.playerEspEnabled = s; writeSaveFile()
	end, State.playerEspEnabled, "playerEspEnabled")

	createFeatureToggle(Container2, "Sáng Toàn Phần (Fullbright)", "Loại bỏ bóng tối và sương mù", function(s)
		State.fullbrightEnabled = s
		applyFullbright(s)
		writeSaveFile()
		createNotification(s and "Đã bật Fullbright!" or "Đã khôi phục ánh sáng gốc.", "info")
	end, State.fullbrightEnabled, "fullbrightEnabled")

	createInputToggle(Container2, "Góc Nhìn Camera (FOV)", "Giới hạn mượt từ 30 đến 120", State.FovVal, Theme.Accent2, State.fovActive, function(n)
		State.FovVal = math.clamp(n, 30, 120); writeSaveFile()
	end, function(s)
		State.fovActive = s
		local cam = Workspace.CurrentCamera
		if not s and cam then cam.FieldOfView = 70 end
		writeSaveFile()
	end, "fovActive")

	createSectionHeader(Container2, "TIỆN ÍCH NHANH")

	createFeatureToggle(Container2, "Hồi Sinh Tại Chỗ Chết", "Tự đưa bạn về điểm vừa chết", function(s)
		State.respawnEnabled = s; writeSaveFile()
	end, State.respawnEnabled, "respawnEnabled")

	createFeatureToggle(Container2, "Chống Kick AFK (Anti-AFK)", "Ngăn hệ thống ngắt kết nối sau 20 phút", function(s)
		State.antiAfkEnabled = s
		writeSaveFile()
		createNotification(s and "Đã bật Anti-AFK!" or "Đã tắt Anti-AFK", "info")
	end, State.antiAfkEnabled, "antiAfkEnabled")

	createSectionHeader(Container2, "DỊCH CHUYỂN TỚI NGƯỜI CHƠI")

	local TpCard = makeCard(Container2, 72)
	local TpInput = Instance.new("TextBox", TpCard)
	TpInput.Size = UDim2.new(1, -20, 0, 26)
	TpInput.Position = UDim2.new(0, 10, 0, 9)
	TpInput.BackgroundColor3 = Theme.Input
	TpInput.TextColor3 = Theme.Text
	TpInput.PlaceholderColor3 = Theme.Muted
	TpInput.PlaceholderText = "Nhập tên người chơi cần TP..."
	TpInput.Font = Enum.Font.Gotham
	TpInput.TextSize = 11
	TpInput.Text = ""
	TpInput.ClearTextOnFocus = false
	addCorner(TpInput, 7)
	addStroke(TpInput, 1, false, Theme.Divider, 0.4)

	local TpGoBtn = Instance.new("TextButton", TpCard)
	TpGoBtn.Size = UDim2.new(1, -20, 0, 26)
	TpGoBtn.Position = UDim2.new(0, 10, 0, 39)
	TpGoBtn.BackgroundColor3 = Color3.fromRGB(0, 145, 225)
	TpGoBtn.Font = Enum.Font.GothamBold
	TpGoBtn.TextSize = 10
	TpGoBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	TpGoBtn.Text = "TP tới người chơi"
	addCorner(TpGoBtn, 7)
	addButtonFX(TpGoBtn, Color3.fromRGB(0, 175, 250), Color3.fromRGB(0, 145, 225), "Click")

	TpGoBtn.Activated:Connect(function()
		local q = TpInput.Text:lower()
		if q == "" then
			flashButtonText(TpGoBtn, "! Hãy nhập tên", Color3.fromRGB(185, 50, 60), 5)
			createNotification("Hãy nhập tên người chơi!", "error")
			return
		end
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
			flashButtonText(TpGoBtn, "✓ Đã TP tới " .. found.DisplayName, Color3.fromRGB(0, 165, 115), 5)
			createNotification("Đã TP tới " .. found.DisplayName)
		else
			flashButtonText(TpGoBtn, "! Không tìm thấy", Color3.fromRGB(185, 50, 60), 5)
			createNotification("Không tìm thấy người chơi phù hợp!", "error")
		end
	end)
end

-- ==========================================
-- TAB 3: TRÌNH PHÁT NHẠC (CÓ EQUALIZER ĐỘNG)
-- ==========================================
do
	local MusicStatusCard = makeCard(ContainerMusic, 50)
	local MusicStatusLabel = Instance.new("TextLabel", MusicStatusCard)
	MusicStatusLabel.Size = UDim2.new(1, -68, 0, 18)
	MusicStatusLabel.Position = UDim2.new(0, 12, 0, 8)
	MusicStatusLabel.BackgroundTransparency = 1
	MusicStatusLabel.Font = Enum.Font.GothamBold
	MusicStatusLabel.TextSize = 11
	MusicStatusLabel.TextColor3 = Theme.Accent
	MusicStatusLabel.TextXAlignment = Enum.TextXAlignment.Left
	MusicStatusLabel.TextTruncate = Enum.TextTruncate.AtEnd
	MusicStatusLabel.Text = "Trạng thái: Chưa phát nhạc"
	registerAccent(MusicStatusLabel, "TextColor3")

	local MusicSubLabel = Instance.new("TextLabel", MusicStatusCard)
	MusicSubLabel.Size = UDim2.new(1, -68, 0, 14)
	MusicSubLabel.Position = UDim2.new(0, 12, 0, 27)
	MusicSubLabel.BackgroundTransparency = 1
	MusicSubLabel.Font = Enum.Font.Gotham
	MusicSubLabel.TextSize = 9.5
	MusicSubLabel.TextColor3 = Theme.Muted
	MusicSubLabel.TextXAlignment = Enum.TextXAlignment.Left
	MusicSubLabel.Text = (SaveData.MusicId ~= "" and ("ID đã lưu: " .. SaveData.MusicId) or "Dán ID âm thanh Roblox để phát")

	-- 5 cột Equalizer trang trí động
	local EqFrame = Instance.new("Frame", MusicStatusCard)
	EqFrame.Size = UDim2.new(0, 42, 0, 22)
	EqFrame.Position = UDim2.new(1, -54, 0.5, -11)
	EqFrame.BackgroundTransparency = 1
	local eqBars = {}
	for i = 1, 5 do
		local bar = Instance.new("Frame", EqFrame)
		bar.Size = UDim2.new(0, 5, 0, 6)
		bar.AnchorPoint = Vector2.new(0, 1)
		bar.Position = UDim2.new(0, (i - 1) * 9, 1, 0)
		bar.BackgroundColor3 = Theme.Accent
		bar.BorderSizePixel = 0
		addCorner(bar, 2)
		registerAccent(bar, "BackgroundColor3")
		table.insert(eqBars, bar)
	end
	task.spawn(function()
		local wasPlaying = false
		while Runtime.isCurrent() do
			local visible = (not Runtime.mainFrame) or Runtime.mainFrame.Visible
			if MusicSound.IsPlaying and visible then
				wasPlaying = true
				for _, bar in ipairs(eqBars) do
					if bar and bar.Parent then
						TweenService:Create(bar, TweenInfo.new(0.18), {Size = UDim2.new(0, 5, 0, math.random(6, 22))}):Play()
					end
				end
				task.wait(0.22)
			else
				if wasPlaying then
					wasPlaying = false
					for _, bar in ipairs(eqBars) do
						if bar and bar.Parent then
							TweenService:Create(bar, TweenInfo.new(0.16), {Size = UDim2.new(0, 5, 0, 4)}):Play()
						end
					end
				end
				task.wait(0.55)
			end
		end
	end)

	local MusicInputCard = makeCard(ContainerMusic, 66)
	local MusicInputLbl = Instance.new("TextLabel", MusicInputCard)
	MusicInputLbl.Size = UDim2.new(1, -18, 0, 16)
	MusicInputLbl.Position = UDim2.new(0, 12, 0, 6)
	MusicInputLbl.BackgroundTransparency = 1
	MusicInputLbl.Font = Enum.Font.GothamMedium
	MusicInputLbl.TextSize = 10
	MusicInputLbl.TextColor3 = Theme.Muted
	MusicInputLbl.TextXAlignment = Enum.TextXAlignment.Left
	MusicInputLbl.Text = "ID âm thanh Roblox (ví dụ: 1848354536)"

	local MusicIdBox = Instance.new("TextBox", MusicInputCard)
	MusicIdBox.Size = UDim2.new(1, -50, 0, 28)
	MusicIdBox.Position = UDim2.new(0, 10, 0, 28)
	MusicIdBox.BackgroundColor3 = Theme.Input
	MusicIdBox.TextColor3 = Theme.Text
	MusicIdBox.PlaceholderColor3 = Theme.Muted
	MusicIdBox.PlaceholderText = "Dán ID nhạc hoặc rbxassetid://..."
	MusicIdBox.Font = Enum.Font.GothamMedium
	MusicIdBox.TextSize = 11
	MusicIdBox.Text = SaveData.MusicId or ""
	MusicIdBox.ClearTextOnFocus = false
	addCorner(MusicIdBox, 6)
	addStroke(MusicIdBox, 1, false, Theme.Divider, 0.4)

	local ClearMusicBtn = Instance.new("TextButton", MusicInputCard)
	ClearMusicBtn.Size = UDim2.new(0, 28, 0, 28)
	ClearMusicBtn.Position = UDim2.new(1, -36, 0, 28)
	ClearMusicBtn.BackgroundColor3 = Theme.Input
	ClearMusicBtn.Font = Enum.Font.GothamBold
	ClearMusicBtn.TextSize = 12
	ClearMusicBtn.TextColor3 = Theme.Danger
	ClearMusicBtn.Text = "✕"
	addCorner(ClearMusicBtn, 6)
	addButtonFX(ClearMusicBtn, Theme.CardHover, Theme.Input, "Click")
	ClearMusicBtn.Activated:Connect(function()
		MusicIdBox.Text = ""
		SaveData.MusicId = ""
		MusicSubLabel.Text = "Dán ID âm thanh Roblox để phát"
		writeSaveFile()
		flashButtonText(ClearMusicBtn, "✓", Color3.fromRGB(0, 155, 115), 5)
	end)

	local MusicCtrlCard = makeCard(ContainerMusic, 46)
	local MusicPlayBtn = Instance.new("TextButton", MusicCtrlCard)
	MusicPlayBtn.Size = UDim2.new(0.5, -13, 0, 28)
	MusicPlayBtn.Position = UDim2.new(0, 9, 0.5, -14)
	MusicPlayBtn.BackgroundColor3 = Color3.fromRGB(0, 175, 115)
	MusicPlayBtn.Font = Enum.Font.GothamBold
	MusicPlayBtn.TextSize = 11
	MusicPlayBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	MusicPlayBtn.Text = "▶ PHÁT NHẠC"
	addCorner(MusicPlayBtn, 6)
	addButtonFX(MusicPlayBtn, Color3.fromRGB(0, 205, 135), Color3.fromRGB(0, 175, 115), "Success")

	local MusicStopBtn = Instance.new("TextButton", MusicCtrlCard)
	MusicStopBtn.Size = UDim2.new(0.5, -13, 0, 28)
	MusicStopBtn.Position = UDim2.new(0.5, 4, 0.5, -14)
	MusicStopBtn.BackgroundColor3 = Color3.fromRGB(190, 50, 62)
	MusicStopBtn.Font = Enum.Font.GothamBold
	MusicStopBtn.TextSize = 11
	MusicStopBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	MusicStopBtn.Text = "⏹ TẮT NHẠC"
	addCorner(MusicStopBtn, 6)
	addButtonFX(MusicStopBtn, Color3.fromRGB(225, 65, 78), Color3.fromRGB(190, 50, 62), "Click")

	local VolCard = makeCard(ContainerMusic, 46)
	local VolText = Instance.new("TextLabel", VolCard)
	VolText.Size = UDim2.new(1, -110, 1, 0)
	VolText.Position = UDim2.new(0, 12, 0, 0)
	VolText.BackgroundTransparency = 1
	VolText.Font = Enum.Font.GothamBold
	VolText.TextSize = 11
	VolText.TextColor3 = Theme.Text
	VolText.TextXAlignment = Enum.TextXAlignment.Left
	VolText.Text = "🔊 Âm lượng: " .. math.floor(MusicSound.Volume * 100 + 0.5) .. "%"

	local VolMinusBtn = Instance.new("TextButton", VolCard)
	VolMinusBtn.Size = UDim2.new(0, 38, 0, 26)
	VolMinusBtn.Position = UDim2.new(1, -90, 0.5, -13)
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
	registerAccent(VolPlusBtn, "TextColor3")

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
			MusicStatusLabel.Text = "Trạng thái: ID nhạc không hợp lệ!"
			flashButtonText(MusicPlayBtn, "! ID sai", Color3.fromRGB(185, 50, 60), 5)
			createNotification("Vui lòng nhập ID nhạc hợp lệ!", "error")
			return
		end
		SaveData.MusicId = id
		MusicSubLabel.Text = "ID đã lưu: " .. id
		writeSaveFile()
		MusicStatusLabel.Text = "Đang tải ID: " .. id .. "..."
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
			elseif MusicSound.SoundId == "rbxassetid://" .. id and MusicSound.IsPlaying then
				MusicStatusLabel.Text = "Đang phát: " .. id
			end
		end)
		flashButtonText(MusicPlayBtn, "✓ Đã phát!", Color3.fromRGB(0, 145, 200), 5)
		createNotification("Đang phát nhạc ID: " .. id)
	end

	MusicPlayBtn.Activated:Connect(playMusicFromInput)
	MusicIdBox.FocusLost:Connect(function(enterPressed) if enterPressed then playMusicFromInput() end end)
	MusicStopBtn.Activated:Connect(function()
		pcall(function() MusicSound:Stop() end)
		MusicStatusLabel.Text = "Trạng thái: Đã tắt nhạc"
		flashButtonText(MusicStopBtn, "✓ Đã tắt!", Color3.fromRGB(75, 85, 110), 5)
		createNotification("Đã tắt nhạc.", "info")
	end)

	createFeatureToggle(ContainerMusic, "Lặp Lại Bài Hát (Loop)", "Tự động phát lại khi hết bài", function(s)
		MusicSound.Looped = s
		SaveData.MusicLooped = s
		writeSaveFile()
	end, SaveData.MusicLooped)
end

-- ==========================================
-- TAB 5: SETTINGS (LƯU TIẾN TRÌNH ĐẦY ĐỦ + 6 THEME)
-- ==========================================
local floatPart = nil
do
	createSectionHeader(ContainerSettings, "LƯU TRỮ & TỰ ĐỘNG KHÔI PHỤC")

	-- Thẻ 2 tầng: tiêu đề trạng thái full-width phía trên, 2 nút Lưu ngay / Xóa lưu bên dưới => KHÔNG che chữ
	local SaveStatusCard = makeCard(ContainerSettings, 74)
	local SaveStatusTitle = Instance.new("TextLabel", SaveStatusCard)
	SaveStatusTitle.Size = UDim2.new(1, -24, 0, 17)
	SaveStatusTitle.Position = UDim2.new(0, 12, 0, 7)
	SaveStatusTitle.BackgroundTransparency = 1
	SaveStatusTitle.Font = Enum.Font.GothamBold
	SaveStatusTitle.TextSize = 11
	SaveStatusTitle.TextColor3 = Theme.Accent
	SaveStatusTitle.TextXAlignment = Enum.TextXAlignment.Left
	SaveStatusTitle.TextTruncate = Enum.TextTruncate.AtEnd
	registerAccent(SaveStatusTitle, "TextColor3")

	local SaveStatusSub = Instance.new("TextLabel", SaveStatusCard)
	SaveStatusSub.Size = UDim2.new(1, -24, 0, 14)
	SaveStatusSub.Position = UDim2.new(0, 12, 0, 24)
	SaveStatusSub.BackgroundTransparency = 1
	SaveStatusSub.Font = Enum.Font.Gotham
	SaveStatusSub.TextSize = 9.5
	SaveStatusSub.TextColor3 = Theme.Muted
	SaveStatusSub.TextXAlignment = Enum.TextXAlignment.Left
	SaveStatusSub.TextTruncate = Enum.TextTruncate.AtEnd

	local SaveNowBtn = Instance.new("TextButton", SaveStatusCard)
	SaveNowBtn.Size = UDim2.new(0.5, -13, 0, 26)
	SaveNowBtn.Position = UDim2.new(0, 10, 0, 41)
	SaveNowBtn.BackgroundColor3 = Color3.fromRGB(0, 145, 115)
	SaveNowBtn.Font = Enum.Font.GothamBold
	SaveNowBtn.TextSize = 10
	SaveNowBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	SaveNowBtn.Text = "Lưu ngay"
	addCorner(SaveNowBtn, 7)
	addButtonFX(SaveNowBtn, Color3.fromRGB(0, 175, 138), Color3.fromRGB(0, 145, 115), "Success")

	local ClearSaveBtn = Instance.new("TextButton", SaveStatusCard)
	ClearSaveBtn.Size = UDim2.new(0.5, -13, 0, 26)
	ClearSaveBtn.Position = UDim2.new(0.5, 3, 0, 41)
	ClearSaveBtn.BackgroundColor3 = Theme.Input
	ClearSaveBtn.Font = Enum.Font.GothamBold
	ClearSaveBtn.TextSize = 10
	ClearSaveBtn.TextColor3 = Theme.Danger
	ClearSaveBtn.Text = "Xóa lưu"
	addCorner(ClearSaveBtn, 7)
	addButtonFX(ClearSaveBtn, Theme.CardHover, Theme.Input, "Click")

	updateSaveUI = function()
		if not SaveStatusTitle or not SaveStatusTitle.Parent then return end
		local count = countActiveFeatures()
		if not SaveData.SaveEnabled then
			SaveStatusTitle.Text = "Tự động lưu: ĐANG TẮT"
			SaveStatusSub.Text = "Bật công tắc bên dưới để nhớ trạng thái"
		elseif FileIO.lastStatus == "file_ok" or FileIO.lastStatus == "file_loaded" then
			SaveStatusTitle.Text = "Tự động lưu: ĐÃ GHI FILE"
			SaveStatusSub.Text = count .. " công tắc • " .. SAVE_FILE
		elseif FileIO.lastStatus == "file_err" then
			SaveStatusTitle.Text = "Lưu tạm bộ nhớ (lỗi ghi file)"
			SaveStatusSub.Text = count .. " công tắc • Giữ trong phiên hiện tại"
		elseif FileIO.lastStatus == "mem_ok" or FileIO.lastStatus == "mem_loaded" then
			SaveStatusTitle.Text = "Lưu tạm bộ nhớ (getgenv)"
			SaveStatusSub.Text = count .. " công tắc • Executor không có writefile"
		elseif not canFileIO and not FileIO.env then
			SaveStatusTitle.Text = "Không hỗ trợ lưu file"
			SaveStatusSub.Text = "Executor thiếu writefile/readfile"
		else
			SaveStatusTitle.Text = "Tự động lưu: ĐANG BẬT"
			SaveStatusSub.Text = count .. " công tắc đang bật • " .. SAVE_FILE
		end
	end
	updateSaveUI()

	local _, saveSwitch = createFeatureToggle(ContainerSettings, "Lưu Cài Đặt & Tất Cả Công Tắc", "Ghi nhớ trạng thái bật/tắt khi thoát ra vào lại", function(s)
		SaveData.SaveEnabled = s
		if s then
			local ok = writeSaveFile()
			if ok then
				local mode = (FileIO.lastStatus == "file_ok") and "vào file JSON" or "vào bộ nhớ tạm"
				createNotification("Đã lưu " .. countActiveFeatures() .. " công tắc " .. mode .. "!")
			else
				createNotification("Executor không hỗ trợ lưu file!", "error")
			end
		else
			deleteSaveFile()
			updateSaveUI()
			createNotification("Đã tắt lưu & xóa tiến trình cũ.", "info")
		end
	end, SaveData.SaveEnabled)

	SaveNowBtn.Activated:Connect(function()
		if not canFileIO and not FileIO.env then
			flashButtonText(SaveNowBtn, "! Lỗi lưu", Color3.fromRGB(185, 50, 60), 5)
			createNotification("Executor không hỗ trợ writefile!", "error")
			return
		end
		if not SaveData.SaveEnabled then
			SaveData.SaveEnabled = true
			saveSwitch.SetState(true)
		end
		if writeSaveFile() then
			local mode = (FileIO.lastStatus == "file_ok") and SAVE_FILE or "bộ nhớ tạm"
			flashButtonText(SaveNowBtn, "✓ Đã lưu!", Color3.fromRGB(0, 145, 200), 5)
			createNotification("Đã lưu " .. countActiveFeatures() .. " công tắc (" .. mode .. ")!")
		else
			flashButtonText(SaveNowBtn, "! Lỗi ghi", Color3.fromRGB(185, 50, 60), 5)
			createNotification("Không ghi được file trên executor này!", "error")
		end
	end)

	ClearSaveBtn.Activated:Connect(function()
		SaveData.SaveEnabled = false
		saveSwitch.SetState(false)
		deleteSaveFile()
		updateSaveUI()
		flashButtonText(ClearSaveBtn, "✓ Đã xóa!", Color3.fromRGB(145, 48, 60), 5)
		createNotification("Đã xóa tiến trình lưu.", "info")
	end)

	createSectionHeader(ContainerSettings, "GIAO DIỆN & ÂM THANH")

	createFeatureToggle(ContainerSettings, "Âm Thanh Khi Bấm (UI Sound)", "Phát hiệu ứng click và chuyển tab", function(s)
		SoundEnabled = s; SaveData.SoundEnabled = s; writeSaveFile()
	end, SoundEnabled)

	local ThemeCard
	createFeatureToggle(ContainerSettings, "Viền Cầu Vồng Tự Động (RGB)", "Tắt để chọn màu chủ đạo cố định", function(s)
		RGBEnabled = s; SaveData.RGBEnabled = s; writeSaveFile()
		if ThemeCard then ThemeCard.Visible = not s end
		if not s then applyThemeAccent(Theme.Accent, Theme.Accent2) end
	end, RGBEnabled)

	ThemeCard = makeCard(ContainerSettings, 90)
	ThemeCard.Visible = not RGBEnabled

	local ThemeLbl = Instance.new("TextLabel", ThemeCard)
	ThemeLbl.Size = UDim2.new(1, -20, 0, 18)
	ThemeLbl.Position = UDim2.new(0, 12, 0, 6)
	ThemeLbl.BackgroundTransparency = 1
	ThemeLbl.Font = Enum.Font.GothamBold
	ThemeLbl.TextSize = 10
	ThemeLbl.TextColor3 = Theme.Muted
	ThemeLbl.TextXAlignment = Enum.TextXAlignment.Left
	ThemeLbl.Text = "Bảng Màu Chủ Đạo (6 Theme)"

	local ThemeGrid = Instance.new("Frame", ThemeCard)
	ThemeGrid.Size = UDim2.new(1, -20, 0, 56)
	ThemeGrid.Position = UDim2.new(0, 10, 0, 26)
	ThemeGrid.BackgroundTransparency = 1

	local GridLayout = Instance.new("UIGridLayout", ThemeGrid)
	GridLayout.CellSize = UDim2.new(0.333, -5, 0, 24)
	GridLayout.CellPadding = UDim2.new(0, 6, 0, 6)

	for _, t in ipairs(PresetThemes) do
		local tb = Instance.new("TextButton", ThemeGrid)
		tb.BackgroundColor3 = t.C1
		tb.Text = t.Name
		tb.Font = Enum.Font.GothamBlack
		tb.TextSize = 10
		tb.TextColor3 = Color3.fromRGB(12, 16, 24)
		addCorner(tb, 6)
		local selStroke = addStroke(tb, 2, false, Color3.fromRGB(255, 255, 255), 0.85)
		ThemeButtons[t.Name] = selStroke
		addButtonFX(tb, nil, nil, "Click")
		tb.Activated:Connect(function()
			applyThemeAccent(t.C1, t.C2, t.Name)
			createNotification("Đã đổi màu chủ đạo: " .. t.Name, "info")
		end)
	end
	updateThemeButtonHighlights()

	createSectionHeader(ContainerSettings, "HỆ THỐNG")

	local UtilCard = makeCard(ContainerSettings, 44)
	local ResetCharBtn = Instance.new("TextButton", UtilCard)
	ResetCharBtn.Size = UDim2.new(0.33, -6, 0, 28)
	ResetCharBtn.Position = UDim2.new(0, 6, 0.5, -14)
	ResetCharBtn.BackgroundColor3 = Color3.fromRGB(195, 130, 0)
	ResetCharBtn.Font = Enum.Font.GothamBold
	ResetCharBtn.TextSize = 10
	ResetCharBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	ResetCharBtn.Text = "🔄 Reset"
	addCorner(ResetCharBtn, 6)
	addButtonFX(ResetCharBtn, Color3.fromRGB(220, 150, 0), Color3.fromRGB(195, 130, 0), "Click")
	ResetCharBtn.Activated:Connect(function()
		flashButtonText(ResetCharBtn, "✓ Đã reset!", Color3.fromRGB(0, 155, 115), 5)
		local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum.Health = 0 end
	end)

	local RejoinBtn = Instance.new("TextButton", UtilCard)
	RejoinBtn.Size = UDim2.new(0.33, -6, 0, 28)
	RejoinBtn.Position = UDim2.new(0.33, 3, 0.5, -14)
	RejoinBtn.BackgroundColor3 = Color3.fromRGB(0, 135, 215)
	RejoinBtn.Font = Enum.Font.GothamBold
	RejoinBtn.TextSize = 10
	RejoinBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	RejoinBtn.Text = "🔁 Rejoin"
	addCorner(RejoinBtn, 6)
	addButtonFX(RejoinBtn, Color3.fromRGB(0, 160, 245), Color3.fromRGB(0, 135, 215), "Notify")
	RejoinBtn.Activated:Connect(function()
		flashButtonText(RejoinBtn, "⟳ Đang vào", Color3.fromRGB(0, 165, 115), 5)
		createNotification("Đang kết nối lại server...", "info")
		pcall(function()
			TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
		end)
	end)

	local CenterWinBtn = Instance.new("TextButton", UtilCard)
	CenterWinBtn.Size = UDim2.new(0.34, -8, 0, 28)
	CenterWinBtn.Position = UDim2.new(0.66, 2, 0.5, -14)
	CenterWinBtn.BackgroundColor3 = Color3.fromRGB(95, 65, 200)
	CenterWinBtn.Font = Enum.Font.GothamBold
	CenterWinBtn.TextSize = 10
	CenterWinBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	CenterWinBtn.Text = "⌖ Căn giữa"
	addCorner(CenterWinBtn, 6)
	addButtonFX(CenterWinBtn, Color3.fromRGB(120, 85, 230), Color3.fromRGB(95, 65, 200), "Click")
	CenterWinBtn.Activated:Connect(function()
		MainFrame.Size = UDim2.new(0, 520, 0, 344)
		MainFrame.Position = UDim2.new(0.5, -260, 0.5, -172)
		SaveData.WinW, SaveData.WinH, SaveData.WinX, SaveData.WinY = nil, nil, nil, nil
		writeSaveFile()
		flashButtonText(CenterWinBtn, "✓ Đã căn!", Color3.fromRGB(0, 155, 115), 5)
		createNotification("Đã đặt lại vị trí & kích thước HUB.", "info")
	end)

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

	local EspHighlights = Runtime.activeEsp
	local function clearAllEsp()
		for model, hl in pairs(EspHighlights) do
			if hl and hl.Parent then pcall(function() hl:Destroy() end) end
			EspHighlights[model] = nil
		end
	end

	local function shutdownHub()
		if not Runtime.alive and not HubAlive then return end
		Runtime.alive = false
		HubAlive = false
		State.isHoldingUp = false
		State.isHoldingDown = false
		isResizingGlobal = false
		if Runtime.dexCleanup then pcall(Runtime.dexCleanup) end
		if StopCameraView then pcall(StopCameraView) end
		pcall(function() RunService:UnbindFromRenderStep("MinhDucFreecam") end)
		if triggerOldFreecam then pcall(function() triggerOldFreecam(false) end) end
		if floatPart then pcall(function() floatPart:Destroy() end) floatPart = nil end
		for k, p in pairs(Runtime.tempParts) do
			if p then pcall(function() p:Destroy() end) end
			Runtime.tempParts[k] = nil
		end
		Runtime.disconnectAll()
		pcall(function() MusicSound:Stop() end)
		pcall(function() applyFullbright(false) end)
		clearAllEsp()
		pcall(function() if NotifyGui then NotifyGui:Destroy() end end)
		pcall(function() if FloatExternalGui then FloatExternalGui:Destroy() end end)
		pcall(function() if SoundContainer then SoundContainer:Destroy() end end)
		pcall(function() if PassGui then PassGui:Destroy() end end)
		pcall(function() if Runtime.loadingGui then Runtime.loadingGui:Destroy() end end)
		pcall(function() if ScreenGui then ScreenGui:Destroy() end end)
		Runtime.destroyGuis()
		-- Chỉ xóa hook nếu vẫn là phiên hiện tại (tránh bản cũ xóa nhầm hook của bản mới)
		if Runtime.env and Runtime.env.MinhDucHub_RunId == Runtime.token then
			Runtime.env.MinhDucHub_RunId = nil
			Runtime.env.MinhDucHub_Cleanup = nil
			Runtime.env.MinhDucHub_BringToFront = nil
		end
		if _G and _G.MinhDucHub_RunId == Runtime.token then
			_G.MinhDucHub_RunId = nil
			_G.MinhDucHub_Cleanup = nil
			_G.MinhDucHub_BringToFront = nil
		end
	end

	local function bringExistingToFront()
		if not Runtime.isCurrent() then return end
		if ScreenGui and ScreenGui.Parent and ScreenGui.Enabled then
			if MainFrame and MainFrame.Parent then
				MainFrame.Visible = true
				popInFrame(MainFrame, 0.96)
			end
		elseif PassGui and PassGui.Parent and PassGui.Enabled then
			if PassFrame and PassFrame.Parent then
				popInFrame(PassFrame, 0.95)
			end
		end
		createNotification("Đã hủy bản chạy lặp • Chỉ giữ lại 1 GUI đang mở!", "info")
	end

	if Runtime.isCurrent() then
		if Runtime.env then
			Runtime.env.MinhDucHub_Cleanup = shutdownHub
			Runtime.env.MinhDucHub_BringToFront = bringExistingToFront
		end
		if _G then
			_G.MinhDucHub_Cleanup = shutdownHub
			_G.MinhDucHub_BringToFront = bringExistingToFront
		end
	end

	DestroyBtn.Activated:Connect(shutdownHub)

	-- Xuất hàm dọn ESP cho vòng lặp phía dưới
	FileIO.clearEsp = clearAllEsp
	FileIO.espMap = EspHighlights
end

-- ==========================================
-- HÀM KHÔI PHỤC TÍNH NĂNG ĐÃ LƯU
-- ==========================================
local function syncSwitchesFromState()
	for key, sw in pairs(SwitchRegistry) do
		if sw and sw.SetState then
			sw.SetState(State[key] == true, false)
		end
	end
end

local function applyRestoredFeatures()
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")

	-- An toàn: không tự kích hoạt Freecam khi mới vào lại vì sẽ neo cứng nhân vật (tránh hiểu nhầm bị đơ)
	local skippedFreecam = false
	if State.isFreecam then
		State.isFreecam = false
		skippedFreecam = true
	end

	-- Đồng bộ trực tiếp trạng thái hiển thị của toàn bộ công tắc với State
	syncSwitchesFromState()

	if State.speedActive and hum then
		hum.WalkSpeed = State.SpeedVal
	end
	if State.jumpActive and hum then
		hum.UseJumpPower = true
		hum.JumpPower = State.JumpVal
	end
	if State.fovActive and Workspace.CurrentCamera then
		Workspace.CurrentCamera.FieldOfView = State.FovVal
	end
	if State.fullbrightEnabled then
		pcall(applyFullbright, true)
	end
	if State.floatEnabled then
		if hrp then State.currentFloatHeight = hrp.Position.Y - 3.4 end
		FloatExternalGui.Enabled = true
	end
	updateActiveCountUI()
	updateSaveUI()
	if skippedFreecam then
		createNotification("Freecam tạm tắt khi vào lại để tránh khóa nhân vật.", "info")
	end
end

-- ==========================================
-- LOGIN & MỞ DASHBOARD
-- ==========================================
do
	local function tryLogin()
		local attrPass = PassFrame:GetAttribute("RealPass")
		local boxPass = PassInput.Text
		if isPasswordValid(attrPass) or isPasswordValid(boxPass) then
			playSound("Success", 0.35, 1.1)
			PassFrame.Visible = false
			DeviceFrame.Visible = true
			popInFrame(DeviceFrame, 0.92)
		else
			playSound("Error", 0.35, 0.9)
			PassInput.Text = ""
			PassFrame:SetAttribute("RealPass", "")
			PassInput.PlaceholderText = "Cần chứa từ MINHDUCHUB!"
			PassStroke.Color = Theme.Danger
			task.delay(0.8, function()
				if PassStroke and PassStroke.Parent then PassStroke.Color = Theme.Accent end
			end)
		end
	end

	SubmitBtn.Activated:Connect(tryLogin)
	PassInput.FocusLost:Connect(function(enterPressed) if enterPressed then tryLogin() end end)

	local function initDashboard(defaultW, defaultH)
		if not Runtime.isCurrent() then return end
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
		popInFrame(MainFrame, 0.93)
		applyRestoredFeatures()

		if Runtime.cleanedCount > 0 or Runtime.hadPrevCleanup then
			createNotification("Đã xóa bản cũ • Chỉ giữ lại 1 bản duy nhất!", "info")
		end
		if LoadedFromSave then
			local n = countActiveFeatures()
			createNotification("Đã khôi phục " .. n .. " công tắc & cài đặt đã lưu!")
		else
			createNotification("MINHDUC HUB V3.7 sẵn sàng! (RightShift ẩn/hiện)")
		end
	end

	PcBtn.Activated:Connect(function() initDashboard(520, 344) end)
	MobileBtn.Activated:Connect(function() initDashboard(360, 256) end)
end

-- ==========================================
-- PHÍM TẮT ẨN / HIỆN HUB (RIGHT SHIFT)
-- ==========================================
Runtime.trackConn(UserInputService.InputBegan:Connect(function(input, gp)
	if gp or not Runtime.isCurrent() or not ScreenGui.Enabled then return end
	if input.KeyCode == Enum.KeyCode.RightShift then
		playSound("Click", 0.25, MainFrame.Visible and 0.9 or 1.15)
		MainFrame.Visible = not MainFrame.Visible
		if MainFrame.Visible then popInFrame(MainFrame, 0.95) end
	end
end))

-- ==========================================
-- VÒNG LẶP CORE & TỐI ƯU HIỆU NĂNG
-- ==========================================
do
	local freecamStepName = "MinhDucFreecam"
	local fcPos = Vector3.zero
	local fcYaw, fcPitch = 0, 0
	local prevCamType, prevCamSubject = nil, nil
	local fcAnchoredHrp = nil
	local lookTouch = nil
	local lastTouchPos = nil
	local rmbDragging = false
	local lastMousePos = nil
	local fcConns = {}

	local function disconnectFreecamInput()
		for i = #fcConns, 1, -1 do
			local c = fcConns[i]
			if c then pcall(function() c:Disconnect() end) end
			fcConns[i] = nil
		end
		lookTouch = nil
		lastTouchPos = nil
		rmbDragging = false
		lastMousePos = nil
	end

	triggerOldFreecam = function(state)
		local cam = Workspace.CurrentCamera
		local _, hum, hrp = Runtime.refreshChar()
		if state then
			pcall(function() RunService:UnbindFromRenderStep(freecamStepName) end)
			disconnectFreecamInput()
			if cam then
				prevCamType = cam.CameraType
				prevCamSubject = cam.CameraSubject
				fcPos = cam.CFrame.Position
				local rx, ry = cam.CFrame:ToEulerAnglesYXZ()
				fcPitch = math.clamp(rx, -1.48, 1.48)
				fcYaw = ry
				cam.CameraType = Enum.CameraType.Scriptable
			elseif hrp then
				fcPos = hrp.Position + Vector3.new(0, 3, 0)
				fcYaw, fcPitch = 0, 0
			end
			if hrp and hrp.Parent then
				fcAnchoredHrp = hrp
				hrp.Anchored = true
			end

			-- Xoay góc nhìn mượt bằng cảm ứng (mobile Delta) hoặc chuột phải (PC) mà không bị tường chặn
			table.insert(fcConns, Runtime.trackConn(UserInputService.InputBegan:Connect(function(input, gp)
				if gp or not State.isFreecam or not Runtime.isCurrent() then return end
				if input.UserInputType == Enum.UserInputType.Touch and not lookTouch then
					lookTouch = input
					lastTouchPos = input.Position
				elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
					rmbDragging = true
					lastMousePos = input.Position
				end
			end)))
			table.insert(fcConns, Runtime.trackConn(UserInputService.InputChanged:Connect(function(input)
				if not State.isFreecam or not Runtime.isCurrent() then return end
				if input.UserInputType == Enum.UserInputType.Touch and input == lookTouch then
					local d = lastTouchPos and (input.Position - lastTouchPos) or Vector3.zero
					lastTouchPos = input.Position
					fcYaw -= d.X * 0.0052
					fcPitch = math.clamp(fcPitch - d.Y * 0.0052, -1.48, 1.48)
				elseif input.UserInputType == Enum.UserInputType.MouseMovement then
					if rmbDragging then
						local d = lastMousePos and (input.Position - lastMousePos) or Vector3.zero
						lastMousePos = input.Position
						fcYaw -= d.X * 0.0045
						fcPitch = math.clamp(fcPitch - d.Y * 0.0045, -1.48, 1.48)
					elseif UserInputService.MouseBehavior == Enum.MouseBehavior.LockCurrentPosition or UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
						fcYaw -= input.Delta.X * 0.0038
						fcPitch = math.clamp(fcPitch - input.Delta.Y * 0.0038, -1.48, 1.48)
					end
				end
			end)))
			table.insert(fcConns, Runtime.trackConn(UserInputService.InputEnded:Connect(function(input)
				if input == lookTouch then
					lookTouch = nil
					lastTouchPos = nil
				elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
					rmbDragging = false
					lastMousePos = nil
				end
			end)))

			-- Chạy SAU camera mặc định của Roblox (Camera + 1) để Poppercam KHÔNG thể kéo giật khi bay xuyên tường
			RunService:BindToRenderStep(freecamStepName, Enum.RenderPriority.Camera.Value + 1, function(dt)
				if not Runtime.isCurrent() or not State.isFreecam then
					pcall(function() RunService:UnbindFromRenderStep(freecamStepName) end)
					return
				end
				local activeCam = Workspace.CurrentCamera
				if not activeCam then return end
				if activeCam.CameraType ~= Enum.CameraType.Scriptable then
					activeCam.CameraType = Enum.CameraType.Scriptable
				end
				local rotCF = CFrame.Angles(0, fcYaw, 0) * CFrame.Angles(fcPitch, 0, 0)
				local move = Vector3.zero
				if UserInputService:IsKeyDown(Enum.KeyCode.W) then move += rotCF.LookVector end
				if UserInputService:IsKeyDown(Enum.KeyCode.S) then move -= rotCF.LookVector end
				if UserInputService:IsKeyDown(Enum.KeyCode.D) then move += rotCF.RightVector end
				if UserInputService:IsKeyDown(Enum.KeyCode.A) then move -= rotCF.RightVector end
				if UserInputService:IsKeyDown(Enum.KeyCode.E) then move += Vector3.new(0, 1, 0) end
				if UserInputService:IsKeyDown(Enum.KeyCode.Q) then move -= Vector3.new(0, 1, 0) end
				local curHum = Runtime.hum
				if curHum and curHum.Parent and curHum.MoveDirection.Magnitude > 0.05 and move.Magnitude == 0 then
					local flatLook = Vector3.new(rotCF.LookVector.X, 0, rotCF.LookVector.Z)
					local flatRight = Vector3.new(rotCF.RightVector.X, 0, rotCF.RightVector.Z)
					if flatLook.Magnitude > 0.001 and flatRight.Magnitude > 0.001 then
						local md = curHum.MoveDirection
						local fAmt = md:Dot(flatLook.Unit)
						local rAmt = md:Dot(flatRight.Unit)
						move = (rotCF.LookVector * fAmt) + (rotCF.RightVector * rAmt)
					end
				end
				if move.Magnitude > 0.001 then
					local stepDt = math.min(dt or 0.016, 0.05)
					fcPos += move.Unit * (State.FreecamSpeedVal * stepDt)
				end
				activeCam.CFrame = CFrame.new(fcPos) * rotCF
			end)
		else
			pcall(function() RunService:UnbindFromRenderStep(freecamStepName) end)
			disconnectFreecamInput()
			if fcAnchoredHrp and fcAnchoredHrp.Parent then
				pcall(function() fcAnchoredHrp.Anchored = false end)
			end
			fcAnchoredHrp = nil
			if hrp and hrp.Parent then
				pcall(function() hrp.Anchored = false end)
			end
			if cam then
				cam.CameraType = (prevCamType == Enum.CameraType.Scriptable or not prevCamType) and Enum.CameraType.Custom or prevCamType
				local targetSubj = hum or prevCamSubject
				if targetSubj and targetSubj.Parent then
					cam.CameraSubject = targetSubj
				end
			end
			prevCamType = nil
			prevCamSubject = nil
		end
	end

	local lastUpdate = tick()
	local frameCount = 0
	Runtime.trackConn(RunService.RenderStepped:Connect(function()
		if not Runtime.isCurrent() then return end

		-- Chỉ đo & vẽ FPS/Online/Ping khi HUB đang mở (giảm tải Delta)
		if MainFrame.Visible then
			frameCount += 1
			local now = tick()
			if now - lastUpdate >= 1 then
				FpsLabel.Text = "FPS: " .. math.floor(frameCount / math.max(now - lastUpdate, 0.001))
				PlayersLabel.Text = "Online: " .. #Players:GetPlayers() .. "/" .. Players.MaxPlayers
				local okPing, pingStr = pcall(function()
					return math.floor(StatsService.Network.ServerStatsItem["Data Ping"]:GetValue())
				end)
				PingLabel.Text = "Ping: " .. (okPing and (pingStr .. " ms") or "-- ms")
				frameCount = 0
				lastUpdate = now
			end
		else
			frameCount = 0
			lastUpdate = tick()
		end

		-- Dirty-check trên đúng Humanoid đang điều khiển (hỗ trợ cả đổi nhân vật / morph)
		if not State.isFreecam and (State.speedActive or State.jumpActive) then
			local hum = Runtime.getControlledHumanoid()
			if hum then
				if State.speedActive and hum.WalkSpeed ~= State.SpeedVal then
					hum.WalkSpeed = State.SpeedVal
				end
				if State.jumpActive then
					if not hum.UseJumpPower then hum.UseJumpPower = true end
					if hum.JumpPower ~= State.JumpVal then hum.JumpPower = State.JumpVal end
				end
			end
		end
		local cam = Workspace.CurrentCamera
		if State.fovActive and cam and cam.FieldOfView ~= State.FovVal then
			cam.FieldOfView = State.FovVal
		end
	end))
end

-- Float Up/Down với nhịp ngủ thích ứng (nhẹ CPU khi rảnh)
task.spawn(function()
	while Runtime.isCurrent() do
		if State.floatEnabled then
			if State.isHoldingUp then
				State.currentFloatHeight += State.floatMoveSpeed
				local hrp = Runtime.hrp
				if (not hrp or not hrp.Parent) then _, _, hrp = Runtime.refreshChar() end
				if hrp then hrp.CFrame += Vector3.new(0, State.floatMoveSpeed, 0) end
				task.wait(0.03)
			elseif State.isHoldingDown then
				State.currentFloatHeight -= State.floatMoveSpeed
				task.wait(0.03)
			else
				task.wait(0.1)
			end
		else
			task.wait(0.25)
		end
	end
end)

Runtime.trackConn(UserInputService.JumpRequest:Connect(function()
	if not Runtime.isCurrent() or not State.infJumpEnabled or State.isFreecam then return end
	local hum, hrp, model = Runtime.getControlledHumanoid()
	if not hum then return end
	pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true) end)
	hum:ChangeState(Enum.HumanoidStateType.Jumping)
	hum.Jump = true
	-- Hỗ trợ bổ sung khi đổi nhân vật / morph / điều khiển rig khác khiến ChangeState bị chặn nhẹ trên không
	if model ~= LocalPlayer.Character and hrp and hrp.Parent then
		pcall(function()
			local v = hrp.AssemblyLinearVelocity
			local jp = hum.UseJumpPower and hum.JumpPower or 50
			if v.Y < jp * 0.72 then
				hrp.AssemblyLinearVelocity = Vector3.new(v.X, math.max(jp, 45), v.Z)
			end
		end)
	end
end))

Runtime.trackConn(LocalPlayer.Idled:Connect(function()
	if Runtime.isCurrent() and State.antiAfkEnabled then
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end
end))

task.spawn(function()
	while Runtime.isCurrent() do
		task.wait(0.9)
		if State.autoStandEnabled and not State.isFreecam then
			local hum = Runtime.getControlledHumanoid()
			if hum and (hum.PlatformStand or hum.Sit or hum:GetState() == Enum.HumanoidStateType.Ragdoll) then
				hum:ChangeState(Enum.HumanoidStateType.GettingUp)
				hum.PlatformStand = false
				hum.Sit = false
			end
		end
	end
end)

-- Cache BasePart của nhân vật + dirty-check CanCollide để Noclip cực nhẹ trên Delta
do
	local cachedParts = {}
	local descConn = nil
	local function cacheChar(char)
		if descConn then descConn:Disconnect() descConn = nil end
		table.clear(cachedParts)
		Runtime.refreshChar(char)
		if not char then return end
		for _, obj in ipairs(char:GetDescendants()) do
			if obj:IsA("BasePart") then table.insert(cachedParts, obj) end
		end
		descConn = Runtime.trackConn(char.DescendantAdded:Connect(function(obj)
			if Runtime.isCurrent() and obj:IsA("BasePart") then
				table.insert(cachedParts, obj)
			end
		end))
	end
	if LocalPlayer.Character then cacheChar(LocalPlayer.Character) end
	Runtime.trackConn(LocalPlayer.CharacterAdded:Connect(cacheChar))

	Runtime.trackConn(RunService.Stepped:Connect(function()
		if Runtime.isCurrent() and State.noclipEnabled and not State.isFreecam and #cachedParts > 0 then
			for i = #cachedParts, 1, -1 do
				local part = cachedParts[i]
				if part and part.Parent then
					if part.CanCollide then part.CanCollide = false end
				else
					table.remove(cachedParts, i)
				end
			end
		end
	end))
end

-- Float Heartbeat có dirty-check CFrame (không ghi lại khi đứng yên)
do
	local lastFX, lastFY, lastFZ = math.huge, math.huge, math.huge
	Runtime.trackConn(RunService.Heartbeat:Connect(function()
		if not Runtime.isCurrent() then return end
		local char = LocalPlayer.Character
		if char ~= Runtime.char or not Runtime.hrp or not Runtime.hrp.Parent then
			Runtime.refreshChar(char)
		end
		local hrp, hum = Runtime.hrp, Runtime.hum
		if not hrp or (hum and hum.Health <= 0) then
			if floatPart then
				Runtime.tempParts[floatPart] = nil
				pcall(function() floatPart:Destroy() end)
				floatPart = nil
				lastFX = math.huge
			end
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
				Runtime.trackPart(floatPart)
				State.currentFloatHeight = hrp.Position.Y - 3.4
				lastFX = math.huge
			end
			local px, py, pz = hrp.Position.X, State.currentFloatHeight, hrp.Position.Z
			local dx, dz = px - lastFX, pz - lastFZ
			if (dx * dx + dz * dz > 0.0004) or math.abs(py - lastFY) > 0.02 then
				lastFX, lastFY, lastFZ = px, py, pz
				floatPart.CFrame = CFrame.new(px, py, pz)
			end
		elseif floatPart then
			Runtime.tempParts[floatPart] = nil
			pcall(function() floatPart:Destroy() end)
			floatPart = nil
			lastFX = math.huge
		end
	end))
end

do
	local lastDeathPos = nil
	local diedConn = nil
	local function listenDeath(char)
		if diedConn then diedConn:Disconnect() diedConn = nil end
		local hum = char:WaitForChild("Humanoid", 5)
		if hum and Runtime.isCurrent() then
			diedConn = Runtime.trackConn(hum.Died:Connect(function()
				if Runtime.isCurrent() and State.respawnEnabled then
					local hrp = char:FindFirstChild("HumanoidRootPart")
					if hrp then lastDeathPos = hrp.CFrame end
				end
			end))
		end
	end
	if LocalPlayer.Character then task.spawn(listenDeath, LocalPlayer.Character) end
	Runtime.trackConn(LocalPlayer.CharacterAdded:Connect(function(char)
		if not Runtime.isCurrent() then return end
		Runtime.refreshChar(char)
		task.spawn(listenDeath, char)
		local hum = char:WaitForChild("Humanoid", 5)
		if not Runtime.isCurrent() then return end
		if hum then
			Runtime.hum = hum
			if State.speedActive then hum.WalkSpeed = State.SpeedVal end
			if State.jumpActive then hum.UseJumpPower = true; hum.JumpPower = State.JumpVal end
		end
		if State.respawnEnabled and lastDeathPos then
			task.wait(0.45)
			if not Runtime.isCurrent() then return end
			local hrp = char:WaitForChild("HumanoidRootPart", 5)
			if hrp then
				Runtime.hrp = hrp
				hrp.CFrame = lastDeathPos
				createNotification("Đã hồi sinh tại điểm chết!")
			end
		end
	end))
end

-- ESP tối ưu O(1): KHÔNG gọi Workspace:GetDescendants() khi tắt ESP
task.spawn(function()
	local espMap = FileIO.espMap or Runtime.activeEsp
	local clearEsp = FileIO.clearEsp or function() end
	local lastNpcScan = 0
	local function setHighlight(model, isPlayer)
		if espMap[model] and espMap[model].Parent then return end
		local hl = model:FindFirstChild("EspHl")
		if not hl then
			hl = Instance.new("Highlight", model)
			hl.Name = "EspHl"
			hl.FillTransparency = 0.62
			hl.OutlineTransparency = 0
			hl.FillColor = isPlayer and Color3.fromRGB(0, 165, 255) or Color3.fromRGB(255, 160, 0)
			hl.OutlineColor = hl.FillColor
		end
		espMap[model] = hl
	end
	while Runtime.isCurrent() do
		if State.playerEspEnabled or State.espEnabled then
			-- 1. Player ESP (rất nhẹ, chỉ lặp qua danh sách người chơi)
			if State.playerEspEnabled then
				for _, p in ipairs(Players:GetPlayers()) do
					if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
						setHighlight(p.Character, true)
					end
				end
			end
			-- 2. NPC ESP (giãn nhịp mỗi 2s, quét Workspace & thư mục quái phổ biến)
			if State.espEnabled and (tick() - lastNpcScan >= 2.0) then
				lastNpcScan = tick()
				local containers = {Workspace}
				local folderNames = {"Enemies", "NPCs", "Mobs", "Bots", "Entities", "Characters", "Monsters"}
				for _, fn in ipairs(folderNames) do
					local f = Workspace:FindFirstChild(fn)
					if f then table.insert(containers, f) end
				end
				local scanned = 0
				for _, container in ipairs(containers) do
					for _, obj in ipairs(container:GetChildren()) do
						if not Runtime.isCurrent() then return end
						scanned += 1
						if obj:IsA("Model") and obj ~= LocalPlayer.Character and obj:FindFirstChildOfClass("Humanoid") and obj:FindFirstChild("HumanoidRootPart") then
							if not Players:GetPlayerFromCharacter(obj) then
								setHighlight(obj, false)
							end
						end
						if scanned % 40 == 0 then task.wait() end
					end
				end
			end
			-- Dọn những model đã biến mất hoặc vừa bị tắt loại ESP tương ứng
			for model, hl in pairs(espMap) do
				local isPlr = (Players:GetPlayerFromCharacter(model) ~= nil)
				local keep = model and model.Parent and ((isPlr and State.playerEspEnabled) or (not isPlr and State.espEnabled))
				if not keep then
					if hl and hl.Parent then pcall(function() hl:Destroy() end) end
					espMap[model] = nil
				end
			end
			task.wait(0.9)
		else
			clearEsp()
			task.wait(1.2)
		end
	end
end)

-- ==========================================
-- DRAG (KHÓA KHI ĐANG RESIZE) & RESIZE ĐỨNG IM
-- ==========================================
do
	local function makeDraggable(dragHandle, targetFrame, onClickOnly, isMainDrag)
		local dragging, moved, dragStart, startPos = false, false, nil, nil
		Runtime.trackConn(dragHandle.InputBegan:Connect(function(input)
			if not Runtime.isCurrent() then return end
			if isMainDrag and isResizingGlobal then return end
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true; moved = false
				dragStart = input.Position
				startPos = targetFrame.Position
			end
		end))
		Runtime.trackConn(UserInputService.InputChanged:Connect(function(input)
			if not Runtime.isCurrent() then return end
			if isMainDrag and isResizingGlobal then
				dragging = false
				return
			end
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				local delta = input.Position - dragStart
				if not moved and delta.Magnitude <= 5 then return end
				moved = true
				targetFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
			end
		end))
		Runtime.trackConn(UserInputService.InputEnded:Connect(function(input)
			if not Runtime.isCurrent() then return end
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
		end))
		Runtime.trackConn(UserInputService.WindowFocusReleased:Connect(function()
			dragging = false
			isResizingGlobal = false
			State.isHoldingUp = false
			State.isHoldingDown = false
		end))
	end

	makeDraggable(SideBar, MainFrame, nil, true)
	makeDraggable(TopHeader, MainFrame, nil, true)
	makeDraggable(ExtFrame, ExtFrame, nil, false)
	makeDraggable(ToggleButton, ToggleButton, function()
		if ScreenGui.Enabled then
			playSound("Click", 0.3, MainFrame.Visible and 0.9 or 1.15)
			MainFrame.Visible = not MainFrame.Visible
			if MainFrame.Visible then popInFrame(MainFrame, 0.95) end
		end
	end, false)

	local activeResizeHandle = nil
	local startMousePos, startAbsPos, startAbsSize
	local lastRW, lastRH, lastRX = 0, 0, 0
	local resizeHandles = {
		BottomRight = {Pos = UDim2.new(1, -2, 1, -2), Anchor = Vector2.new(1, 1), FaceX = 1, FaceY = 1, Rot = -45},
		BottomLeft  = {Pos = UDim2.new(0, 2, 1, -2),  Anchor = Vector2.new(0, 1), FaceX = -1, FaceY = 1, Rot = 45},
	}
	for name, info in pairs(resizeHandles) do
		local handle = Instance.new("TextButton", MainFrame)
		handle.Name = name .. "_ResizeGrip"
		handle.Size = UDim2.new(0, 24, 0, 24)
		handle.Position = info.Pos
		handle.AnchorPoint = info.Anchor
		handle.BackgroundColor3 = Theme.Card
		handle.BackgroundTransparency = 0.22
		handle.Text = ""
		handle.AutoButtonColor = false
		handle.ZIndex = 60
		addCorner(handle, 10)
		addStroke(handle, 1.2, true, nil, 0.28)

		local gripScale = Instance.new("UIScale", handle)
		gripScale.Scale = 1

		-- 3 vạch kéo giãn bo tròn chéo kiểu Aurora Glass (sắc nét, đẹp hơn ký tự tam giác cũ)
		local barSpecs = {
			{Len = 11, Off = 0,  Trans = 0.02},
			{Len = 7,  Off = 4,  Trans = 0.16},
			{Len = 3,  Off = 8,  Trans = 0.30},
		}
		for _, spec in ipairs(barSpecs) do
			local bar = Instance.new("Frame", handle)
			bar.Size = UDim2.new(0, spec.Len, 0, 2)
			bar.AnchorPoint = Vector2.new(0.5, 0.5)
			bar.Position = UDim2.new(0.5, info.FaceX * (spec.Off - 2), 0.5, spec.Off - 2)
			bar.Rotation = info.Rot
			bar.BackgroundColor3 = Theme.Accent
			bar.BackgroundTransparency = spec.Trans
			bar.BorderSizePixel = 0
			bar.Active = false
			bar.ZIndex = 61
			addCorner(bar, 2)
			registerAccent(bar, "BackgroundColor3")
		end

		Runtime.trackConn(handle.MouseEnter:Connect(function()
			TweenService:Create(handle, TweenInfo.new(0.14, Enum.EasingStyle.Quad), {BackgroundTransparency = 0.04, BackgroundColor3 = Theme.CardHover}):Play()
			TweenService:Create(gripScale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1.08}):Play()
		end))
		Runtime.trackConn(handle.MouseLeave:Connect(function()
			if not isResizingGlobal then
				TweenService:Create(handle, TweenInfo.new(0.14, Enum.EasingStyle.Quad), {BackgroundTransparency = 0.22, BackgroundColor3 = Theme.Card}):Play()
				TweenService:Create(gripScale, TweenInfo.new(0.14, Enum.EasingStyle.Quad), {Scale = 1}):Play()
			end
		end))
		Runtime.trackConn(handle.InputBegan:Connect(function(input)
			if not Runtime.isCurrent() then return end
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				activeResizeHandle = info
				isResizingGlobal = true
				startMousePos = input.Position
				startAbsPos = MainFrame.AbsolutePosition
				startAbsSize = MainFrame.AbsoluteSize
				lastRW, lastRH, lastRX = startAbsSize.X, startAbsSize.Y, startAbsPos.X
				MainFrame.Position = UDim2.new(0, startAbsPos.X, 0, startAbsPos.Y)
				MainFrame.Size = UDim2.new(0, startAbsSize.X, 0, startAbsSize.Y)
				TweenService:Create(gripScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), {Scale = 1.12}):Play()
				playSound("Click", 0.2, 1.1)
			end
		end))
		Runtime.trackConn(UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				TweenService:Create(gripScale, TweenInfo.new(0.14, Enum.EasingStyle.Quad), {Scale = 1}):Play()
				TweenService:Create(handle, TweenInfo.new(0.14, Enum.EasingStyle.Quad), {BackgroundTransparency = 0.22, BackgroundColor3 = Theme.Card}):Play()
			end
		end))
	end

	Runtime.trackConn(UserInputService.InputChanged:Connect(function(input)
		if not Runtime.isCurrent() then return end
		if isResizingGlobal and activeResizeHandle and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - startMousePos
			local newW = math.clamp(math.floor(startAbsSize.X + delta.X * activeResizeHandle.FaceX), 300, 860)
			local newH = math.clamp(math.floor(startAbsSize.Y + delta.Y * activeResizeHandle.FaceY), 210, 640)
			local posX = startAbsPos.X
			if activeResizeHandle.FaceX == -1 then posX = startAbsPos.X + (startAbsSize.X - newW) end
			if newW ~= lastRW or newH ~= lastRH or posX ~= lastRX then
				lastRW, lastRH, lastRX = newW, newH, posX
				MainFrame.Position = UDim2.new(0, posX, 0, startAbsPos.Y)
				MainFrame.Size = UDim2.new(0, newW, 0, newH)
			end
		end
	end))

	Runtime.trackConn(UserInputService.InputEnded:Connect(function(input)
		if not Runtime.isCurrent() then return end
		if isResizingGlobal and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			isResizingGlobal = false
			activeResizeHandle = nil
			SaveData.WinW = math.floor(MainFrame.AbsoluteSize.X)
			SaveData.WinH = math.floor(MainFrame.AbsoluteSize.Y)
			SaveData.WinX = math.floor(MainFrame.AbsolutePosition.X)
			SaveData.WinY = math.floor(MainFrame.AbsolutePosition.Y)
			writeSaveFile()
		end
	end))
end
