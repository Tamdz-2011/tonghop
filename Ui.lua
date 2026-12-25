local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")

local SECRET_KEY = "TAMDZ_12H_SECRET_2026"
local PREMIUM_KEY = "TamdzHub-Key-Premium"
local TEST_2P_KEY = "TamdzHub-Test-2P" -- Key test có giá trị 2 phút
local TEST_2P_SECONDS = 2 * 60 -- 120 giây

local TWO_DAY_SECONDS = 2 * 24 * 3600 -- 2 ngày
local ONE_MONTH_SECONDS = 30 * 24 * 3600 -- 1 tháng (30 ngày)

local TWO_DAY_KEYS = {
	["Tamdz-Key-2d-1"] = true,
	["Tamdz-Key-2d-20"] = true,
	["Tamdz-Key-2d-38"] = true,
	["Tamdz-Key-2d-99"] = true,
}

local ONE_MONTH_KEY = "Tamdz-Key-OneMonth"

local GET_KEY_URL = "https://vuotlinkkey.netlify.app"
local VALID_SECONDS = 12 * 3600
local MAX_WRONG_TRIES = 3
local SCRIPT_URL = "https://raw.githubusercontent.com/Tamdz-2011/tonghop/refs/heads/main/Tamdztonghop.lua"
local SAVE_FILE = "TamdzHub-TongHop_Key.json"

local function signString(str)
	local h1, h2 = 0x811c9dc5, 0x01000193
	local combined = str .. "|" .. SECRET_KEY
	for i = 1, #combined do
		local c = string.byte(combined, i)
		h1 = bit32.band(bit32.bxor(h1, c) * 0x01000193, 0xFFFFFFFF)
		h2 = bit32.band(h2 * 31 + c + (i - 1), 0xFFFFFFFF)
	end
	return string.upper(string.format("%08x%08x", h1, h2))
end

local function canFile()
	return typeof(writefile) == "function" and typeof(readfile) == "function" and typeof(isfile) == "function"
end

local function escapeJson(str)
	str = string.gsub(str, "\\", "\\\\")
	str = string.gsub(str, '"', '\\"')
	return str
end

local function loadSavedData()
	if not canFile() then return nil, nil end
	local ok, exists = pcall(isfile, SAVE_FILE)
	if not ok or not exists then return nil, nil end
	local okRead, content = pcall(readfile, SAVE_FILE)
	if not okRead or type(content) ~= "string" then return nil, nil end

	local savedKey = string.match(content, '"key"%s*:%s*"([^"]+)"') or string.match(content, "^%s*(.-)%s*$")
	local savedExp = tonumber(string.match(content, '"exp"%s*:%s*(%d+)'))
	if savedExp == 0 then savedExp = nil end

	local expByKey = {}
	local mapBlock = string.match(content, '"expByKey"%s*:%s*{(.-)}')
	if mapBlock then
		for k, v in string.gmatch(mapBlock, '"([^"]+)"%s*:%s*(%d+)') do
			expByKey[k] = tonumber(v)
		end
	end

	return savedKey, savedExp, expByKey
end

local function saveKeyData(keyStr, expSec, existingMap)
	if not canFile() then return end
	local map = existingMap or {}
	if expSec and expSec > 0 then
		map[keyStr] = math.floor(expSec)
	end

	local parts = {}
	for k, v in pairs(map) do
		table.insert(parts, '"' .. escapeJson(k) .. '":' .. tostring(math.floor(v)))
	end

	local safeKey = escapeJson(keyStr)
	local expVal = expSec and tostring(math.floor(expSec)) or "0"
	local jsonStr = '{"key":"' .. safeKey .. '","exp":' .. expVal .. ',"expByKey":{' .. table.concat(parts, ",") .. '}}'
	pcall(writefile, SAVE_FILE, jsonStr)
end

local function deleteKey(keyStr, existingMap)
	if not canFile() then return end
	local map = existingMap or {}
	if keyStr then
		map[keyStr] = nil
	end

	local hasAny = false
	for _ in pairs(map) do
		hasAny = true
		break
	end

	if not hasAny and typeof(delfile) == "function" then
		local ok, exists = pcall(isfile, SAVE_FILE)
		if ok and exists then pcall(delfile, SAVE_FILE) end
		return
	end

	local parts = {}
	for k, v in pairs(map) do
		table.insert(parts, '"' .. escapeJson(k) .. '":' .. tostring(math.floor(v)))
	end
	pcall(writefile, SAVE_FILE, '{"key":"","exp":0,"expByKey":{' .. table.concat(parts, ",") .. '}}')
end

local function resolveDurationKey(key, durationSec, savedExp, nowSec)
	local trackedExp = savedExp
	if trackedExp and trackedExp > 0 then
		if nowSec >= trackedExp then
			return false, "Key đã hết hạn!", nil
		end
		return true, "Xác thực Key thành công!", trackedExp
	end
	return true, "Xác thực Key thành công!", nowSec + durationSec
end

-- Trả về: isValid, message, expTimestamp (nil nếu vĩnh viễn)
local function validateKey(rawInput, savedExp)
	local key = type(rawInput) == "string" and string.match(rawInput, "^%s*(.-)%s*$") or ""
	if key == "" then
		return false, "Vui lòng nhập Key!", nil
	end

	local nowSec = os.time()

	-- 1. Key VIP Vĩnh viễn
	if key == PREMIUM_KEY then
		return true, "Xác thực Key VIP thành công!", nil
	end

	-- 2. Key 1 Tháng (30 ngày)
	if key == ONE_MONTH_KEY then
		return resolveDurationKey(key, ONE_MONTH_SECONDS, savedExp, nowSec)
	end

	-- 3. Key 2 Ngày
	if TWO_DAY_KEYS[key] then
		return resolveDurationKey(key, TWO_DAY_SECONDS, savedExp, nowSec)
	end

	-- 4. Key Test 2 Phút
	if key == TEST_2P_KEY then
		return resolveDurationKey(key, TEST_2P_SECONDS, savedExp, nowSec)
	end

	-- 5. Key 12H
	local expHex, randPart, sigPart = string.match(key, "^Tamdz%-([0-9A-Fa-f]+)%-([0-9A-Fa-f]+)%-([0-9A-Fa-f]{8})$")
	if not expHex or not randPart or not sigPart then
		return false, "Key không hợp lệ!", nil
	end

	local expSec = tonumber(expHex, 16)
	if not expSec or nowSec >= expSec or (expSec - nowSec) > (VALID_SECONDS + 300) then
		return false, "Key 12H đã hết hạn hoặc không hợp lệ!", nil
	end

	local payload = string.upper(expHex) .. "-" .. string.upper(randPart)
	if string.upper(sigPart) ~= string.sub(signString(payload), 1, 8) then
		return false, "Key sai!", nil
	end

	return true, "Xác thực Key 12H thành công!", expSec
end

local function getGuiParent()
	local ok, res = pcall(function()
		return gethui and gethui() or CoreGui
	end)
	return (ok and res) or PlayerGui or CoreGui
end

-- Đồng hồ đếm ngược thời gian thực & tự kick khi về 00:00:00
local function startExpiryTimer(expSec, activeKey, expMap)
	local parent = getGuiParent()
	local oldTimer = parent:FindFirstChild("TamdzHub_Timer_UI")
	if oldTimer then oldTimer:Destroy() end

	local timerGui = Instance.new("ScreenGui")
	timerGui.Name = "TamdzHub_Timer_UI"
	timerGui.ResetOnSpawn = false
	timerGui.DisplayOrder = 999998
	timerGui.IgnoreGuiInset = true
	timerGui.Parent = parent

	local badge = Instance.new("Frame")
	badge.AnchorPoint = Vector2.new(0.5, 0)
	badge.Position = UDim2.new(0.5, 0, 0, 10)
	badge.Size = UDim2.new(0, 210, 0, 28)
	badge.BackgroundColor3 = Color3.fromRGB(12, 12, 14)
	badge.BackgroundTransparency = 0.15
	badge.BorderSizePixel = 0
	badge.Parent = timerGui

	Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 8)
	local stroke = Instance.new("UIStroke", badge)
	stroke.Color = Color3.fromRGB(255, 255, 255)
	stroke.Thickness = 1

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Code
	label.TextSize = 12
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.Parent = badge

	if not expSec then
		label.Text = "KEY VIP: VĨNH VIỄN"
		label.TextColor3 = Color3.fromRGB(110, 255, 160)
		return
	end

	task.spawn(function()
		while timerGui and timerGui.Parent do
			local remain = expSec - os.time()
			if remain <= 0 then
				label.Text = "TIME: 00:00:00"
				label.TextColor3 = Color3.fromRGB(255, 80, 80)
				stroke.Color = Color3.fromRGB(255, 80, 80)
				deleteKey(activeKey, expMap)
				task.wait(0.2)
				if LocalPlayer then
					LocalPlayer:Kick("\n[TamdzHub-TongHop]\nKey của bạn đã hết hạn (00:00:00)!\nVui lòng lấy Key mới để tiếp tục sử dụng.")
				end
				break
			end

			local d = math.floor(remain / 86400)
			local h = math.floor((remain % 86400) / 3600)
			local m = math.floor((remain % 3600) / 60)
			local s = remain % 60
			if d > 0 then
				label.Text = string.format("TIME: %dd %02d:%02d:%02d", d, h, m, s)
			else
				label.Text = string.format("TIME: %02d:%02d:%02d", h, m, s)
			end

			if remain <= 30 then
				label.TextColor3 = Color3.fromRGB(255, 95, 95)
				stroke.Color = Color3.fromRGB(255, 95, 95)
			else
				label.TextColor3 = Color3.fromRGB(255, 255, 255)
				stroke.Color = Color3.fromRGB(255, 255, 255)
			end

			task.wait(1)
		end
	end)
end

local function runMainScript(expSec, activeKey, expMap)
	startExpiryTimer(expSec, activeKey, expMap)
	local ok, err = pcall(function()
		loadstring(game:HttpGet(SCRIPT_URL))()
	end)
	if not ok then
		warn("[TamdzHub] Lỗi load Tamdztonghop.lua:", err)
	end
end

local function buildKeyUi(expMap)
	expMap = expMap or {}
	local parent = getGuiParent()
	local old = parent:FindFirstChild("TamdzHub_KeySystem_UI")
	if old then old:Destroy() end

	local wrongCount = 0

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "TamdzHub_KeySystem_UI"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 999999
	screenGui.IgnoreGuiInset = true
	screenGui.Parent = parent

	local overlay = Instance.new("Frame")
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	overlay.BackgroundTransparency = 0.45
	overlay.BorderSizePixel = 0
	overlay.Parent = screenGui

	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.new(0, 326, 0, 214)
	card.BackgroundColor3 = Color3.fromRGB(12, 12, 14)
	card.BorderSizePixel = 0
	card.Parent = screenGui

	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 12)
	local cardStroke = Instance.new("UIStroke", card)
	cardStroke.Color = Color3.fromRGB(255, 255, 255)
	cardStroke.Thickness = 1.2

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.new(1, -28, 0, 22)
	titleLabel.Position = UDim2.new(0, 14, 0, 14)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Text = "TamdzHub-TongHop • KEY SYSTEM"
	titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextSize = 15
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.Parent = card

	local subLabel = Instance.new("TextLabel")
	subLabel.Size = UDim2.new(1, -28, 0, 16)
	subLabel.Position = UDim2.new(0, 14, 0, 36)
	subLabel.BackgroundTransparency = 1
	subLabel.Text = "Key 12H / 2D / 1M / VIP • Sai 3 lần kick"
	subLabel.TextColor3 = Color3.fromRGB(165, 165, 175)
	subLabel.Font = Enum.Font.Gotham
	subLabel.TextSize = 11
	subLabel.TextXAlignment = Enum.TextXAlignment.Left
	subLabel.Parent = card

	local inputBox = Instance.new("TextBox")
	inputBox.Size = UDim2.new(1, -28, 0, 40)
	inputBox.Position = UDim2.new(0, 14, 0, 62)
	inputBox.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
	inputBox.Text = ""
	inputBox.PlaceholderText = "Nhập Key..."
	inputBox.PlaceholderColor3 = Color3.fromRGB(120, 120, 130)
	inputBox.TextColor3 = Color3.fromRGB(255, 255, 255)
	inputBox.Font = Enum.Font.Code
	inputBox.TextSize = 13
	inputBox.ClearTextOnFocus = false
	inputBox.TextXAlignment = Enum.TextXAlignment.Center
	inputBox.Parent = card

	Instance.new("UICorner", inputBox).CornerRadius = UDim.new(0, 8)
	local inputStroke = Instance.new("UIStroke", inputBox)
	inputStroke.Color = Color3.fromRGB(90, 90, 102)
	inputStroke.Thickness = 1

	local statusLabel = Instance.new("TextLabel")
	statusLabel.Size = UDim2.new(1, -28, 0, 18)
	statusLabel.Position = UDim2.new(0, 14, 0, 108)
	statusLabel.BackgroundTransparency = 1
	statusLabel.Text = "Sẵn sàng xác thực"
	statusLabel.TextColor3 = Color3.fromRGB(185, 185, 195)
	statusLabel.Font = Enum.Font.GothamMedium
	statusLabel.TextSize = 11
	statusLabel.TextXAlignment = Enum.TextXAlignment.Center
	statusLabel.Parent = card

	local confirmBtn = Instance.new("TextButton")
	confirmBtn.Size = UDim2.new(0.55, -18, 0, 38)
	confirmBtn.Position = UDim2.new(0, 14, 0, 136)
	confirmBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	confirmBtn.Text = "XÁC NHẬN KEY"
	confirmBtn.TextColor3 = Color3.fromRGB(10, 10, 12)
	confirmBtn.Font = Enum.Font.GothamBold
	confirmBtn.TextSize = 12
	confirmBtn.AutoButtonColor = false
	confirmBtn.Parent = card
	Instance.new("UICorner", confirmBtn).CornerRadius = UDim.new(0, 8)

	local getKeyBtn = Instance.new("TextButton")
	getKeyBtn.Size = UDim2.new(0.45, -14, 0, 38)
	getKeyBtn.Position = UDim2.new(0.55, 4, 0, 136)
	getKeyBtn.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	getKeyBtn.Text = "GET KEY"
	getKeyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	getKeyBtn.Font = Enum.Font.GothamBold
	getKeyBtn.TextSize = 12
	getKeyBtn.AutoButtonColor = false
	getKeyBtn.Parent = card
	Instance.new("UICorner", getKeyBtn).CornerRadius = UDim.new(0, 8)
	local getKeyStroke = Instance.new("UIStroke", getKeyBtn)
	getKeyStroke.Color = Color3.fromRGB(255, 255, 255)
	getKeyStroke.Thickness = 1

	local hintLabel = Instance.new("TextLabel")
	hintLabel.Size = UDim2.new(1, -28, 0, 16)
	hintLabel.Position = UDim2.new(0, 14, 0, 184)
	hintLabel.BackgroundTransparency = 1
	hintLabel.Text = "Về 00:00:00 sẽ tự động Kick • Key VIP vĩnh viễn"
	hintLabel.TextColor3 = Color3.fromRGB(125, 125, 136)
	hintLabel.Font = Enum.Font.Gotham
	hintLabel.TextSize = 10.5
	hintLabel.TextXAlignment = Enum.TextXAlignment.Center
	hintLabel.Parent = card

	getKeyBtn.MouseButton1Click:Connect(function()
		if typeof(setclipboard) == "function" then
			pcall(setclipboard, GET_KEY_URL)
			statusLabel.Text = "Đã copy link TamdzHub! Mở trình duyệt lấy Key."
		else
			statusLabel.Text = GET_KEY_URL
		end
		statusLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	end)

	confirmBtn.MouseButton1Click:Connect(function()
		local cleanKey = string.match(inputBox.Text, "^%s*(.-)%s*$") or ""
		local trackedExp = expMap[cleanKey]
		local ok, msg, expSec = validateKey(cleanKey, trackedExp)
		if ok then
			saveKeyData(cleanKey, expSec, expMap)
			confirmBtn.Active = false
			getKeyBtn.Active = false
			statusLabel.Text = msg .. " Đang chạy script..."
			statusLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
			task.delay(0.3, function()
				if screenGui then screenGui:Destroy() end
				runMainScript(expSec, cleanKey, expMap)
			end)
		else
			wrongCount += 1
			if wrongCount >= MAX_WRONG_TRIES then
				statusLabel.Text = "Sai key 3 lần! Đang kick..."
				statusLabel.TextColor3 = Color3.fromRGB(255, 95, 95)
				task.delay(0.4, function()
					if LocalPlayer then
						LocalPlayer:Kick("\n[TamdzHub-TongHop]\nBạn đã nhập sai Key quá 3 lần.")
					end
				end)
			else
				statusLabel.Text = msg .. " (Còn " .. tostring(MAX_WRONG_TRIES - wrongCount) .. " lần)"
				statusLabel.TextColor3 = Color3.fromRGB(255, 120, 120)
				inputStroke.Color = Color3.fromRGB(255, 110, 110)
				task.delay(0.7, function()
					if inputStroke then inputStroke.Color = Color3.fromRGB(90, 90, 102) end
				end)
			end
		end
	end)
end

local savedKey, savedExp, expMap = loadSavedData()
expMap = expMap or {}
if savedKey and savedKey ~= "" then
	local trackedExp = expMap[savedKey] or savedExp
	local ok, _, expSec = validateKey(savedKey, trackedExp)
	if ok then
		saveKeyData(savedKey, expSec, expMap)
		runMainScript(expSec, savedKey, expMap)
	else
		deleteKey(savedKey, expMap)
		buildKeyUi(expMap)
	end
else
	buildKeyUi(expMap)
end
