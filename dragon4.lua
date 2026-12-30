---------------------------------------------------------------
-- โลกของเป๊ปซี่ UI (เวอร์ชันเปลือก)
-- PC: กด RShift เพื่อเปิด/ปิด UI
-- มือถือ: แตะ 3 นิ้วพร้อมกัน 2 ครั้ง เพื่อเปิด/ปิด UI
---------------------------------------------------------------
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

local isMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled
local FONT = Enum.Font.Code
local TITLE = "โลกของเป๊ปซี่"
local LIB_VERSION = "0.36"
local TAP_MAX_TIME = 0.35
local TAP_MAX_MOVE = 20
local DOUBLE_TAP_GAP = 0.5

local C = {
	Main = Color3.fromRGB(215, 30, 30),
	Background = Color3.fromRGB(20, 20, 20),
	Border = Color3.fromRGB(58, 58, 58),
	Box = Color3.fromRGB(30, 30, 30),
	Text = Color3.fromRGB(175, 175, 175),
	White = Color3.fromRGB(225, 225, 225),
}

local coreConns = {}    -- connection ของ input ระดับสคริปต์
local uiConns = {}      -- connection ของ UI ตัดตอนทุกครั้งที่สร้าง UI ใหม่
local gui = nil
local buildUI
local shutdown
local lastPage = "home"

---------------------------------------------------------------
-- helper
---------------------------------------------------------------
local function new(className, props, parent)
	local obj = Instance.new(className)
	for k, v in pairs(props or {}) do
		obj[k] = v
	end
	if parent then
		obj.Parent = parent
	end
	return obj
end

local function stroke(parent, color, thick)
	return new("UIStroke", {
		Color = color,
		Thickness = thick or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

local function getParent()
	if typeof(gethui) == "function" then
		local ok, result = pcall(gethui)
		if ok and result then
			return result
		end
	end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local function label(parent, text, color, size)
	return new("TextLabel", {
		Size = size or UDim2.new(1, 0, 0, 18),
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = color or C.Text,
		Font = FONT,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, parent)
end

local function nxt(sec)
	sec.n = sec.n + 1
	return sec.n
end

local function count(t)
	local n = 0
	for _ in pairs(t) do
		n = n + 1
	end
	return n
end

-- ไอคอนฟันเฟือง: วงกลมตรงกลาง + ฟัน 8 อัน หมุนรอบจุดกึ่งกลาง
local function gearIcon(parent)
	local holder = new("Frame", {
		Size = UDim2.fromOffset(18, 18),
		Position = UDim2.new(0.5, -9, 0.5, -9),
		BackgroundTransparency = 1,
	}, parent)
	for i = 0, 7 do
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			Size = UDim2.fromOffset(4, 18),
			Rotation = i * 45,
			BackgroundColor3 = C.Text,
			BorderSizePixel = 0,
		}, holder)
	end
	local body = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = C.Text,
		BorderSizePixel = 0,
	}, holder)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, body)
	local hole = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.fromOffset(5, 5),
		BackgroundColor3 = C.Background,
		BorderSizePixel = 0,
	}, holder)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, hole)
	return holder
end

---------------------------------------------------------------
-- กรอบหัวข้อ: ชื่อหมวดคร่อมอยู่บนเส้นขอบ
---------------------------------------------------------------
local function newSection(parent, title)
	local outer = new("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, parent)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, outer)

	local legendRow = new("Frame", {
		Size = UDim2.new(1, 0, 0, 8),
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		ZIndex = 2,
	}, outer)
	new("TextLabel", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 1, 0),
		Size = UDim2.new(0, 0, 0, 16),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.Background,
		BorderSizePixel = 0,
		Text = " " .. title .. " ",
		TextColor3 = C.White,
		Font = FONT,
		TextSize = 14,
		ZIndex = 2,
	}, legendRow)

	local box = new("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		LayoutOrder = 2,
	}, outer)
	stroke(box, C.Border)
	new("UIPadding", {
		PaddingTop = UDim.new(0, 12),
		PaddingBottom = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10),
	}, box)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, box)

	return { frame = box, n = 0 }
end

local function newColumn(parent, xScale)
	local s = new("ScrollingFrame", {
		Position = UDim2.new(xScale, 0, 0, 0),
		Size = UDim2.new(0.5, 0, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, parent)
	new("UIPadding", {
		PaddingTop = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 8),
	}, s)
	new("UIListLayout", { Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	return s
end

---------------------------------------------------------------
-- องค์ประกอบ
---------------------------------------------------------------
local function buttonRow(sec, specs)
	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundTransparency = 1,
		LayoutOrder = nxt(sec),
	}, sec.frame)
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, row)
	local n = #specs
	for i, s in ipairs(specs) do
		local b = new("TextButton", {
			Size = UDim2.new(1 / n, -4, 1, 0),
			BackgroundColor3 = C.Box,
			BorderSizePixel = 0,
			Text = s[1],
			TextColor3 = C.Text,
			Font = FONT,
			TextSize = 13,
			LayoutOrder = i,
			AutoButtonColor = true,
		}, row)
		stroke(b, C.Border)
		if s[2] then
			b.Activated:Connect(s[2])
		end
	end
end

---------------------------------------------------------------
-- สร้าง UI (เรียกซ้ำได้: Reset GUI)
---------------------------------------------------------------
buildUI = function()
	for _, c in ipairs(uiConns) do
		c:Disconnect()
	end
	table.clear(uiConns)
	if gui then
		gui:Destroy()
	end

	gui = new("ScreenGui", {
		Name = "PepsiWorldUI",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 999,
	}, getParent())

	local main = new("Frame", {
		Name = "Main",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = isMobile and UDim2.new(0.5, 0, 0.94, 0) or UDim2.fromOffset(640, 500),
		BackgroundColor3 = C.Background,
		BorderSizePixel = 0,
		Active = true,
	}, gui)
	new("UISizeConstraint", { MinSize = Vector2.new(320, 240), MaxSize = Vector2.new(680, 900) }, main)
	stroke(main, C.Main, 2)

	---------------------------------------------------------------
	-- แถบหัวข้อ: ชื่อ | หน้าหลัก | ฟังชั่น | เฟือง
	---------------------------------------------------------------
	local header = new("Frame", {
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundTransparency = 1,
	}, main)
	local tabRow = new("Frame", {
		Size = UDim2.new(1, -16, 1, 0),
		Position = UDim2.fromOffset(8, 0),
		BackgroundTransparency = 1,
	}, header)
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 10),
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, tabRow)

	local function tabText(text, color, order, size)
		return new("TextButton", {
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Text = text,
			TextColor3 = color,
			Font = FONT,
			TextSize = size or 15,
			LayoutOrder = order,
			AutoButtonColor = false,
		}, tabRow)
	end

	local function underline(tab)
		return new("Frame", {
			Size = UDim2.new(1, 0, 0, 2),
			Position = UDim2.new(0, 0, 1, -2),
			BackgroundColor3 = C.Main,
			BorderSizePixel = 0,
			Visible = false,
		}, tab)
	end

	tabText(TITLE, C.Main, 1, 16)
	tabText("|", C.Text, 2, 16)
	local homeTab = tabText("หน้าหลัก", C.White, 3)
	local homeLine = underline(homeTab)
	local funcTab = tabText("ฟังชั่น", C.White, 4)
	local funcLine = underline(funcTab)

	local gearTab = new("TextButton", {
		Size = UDim2.fromOffset(26, 26),
		BackgroundTransparency = 1,
		Text = "",
		LayoutOrder = 5,
		AutoButtonColor = false,
	}, tabRow)
	gearIcon(gearTab)
	local gearLine = underline(gearTab)

	---------------------------------------------------------------
	-- หน้า
	---------------------------------------------------------------
	local pageArea = new("Frame", {
		Position = UDim2.fromOffset(0, 38),
		Size = UDim2.new(1, 0, 1, -38),
		BackgroundTransparency = 1,
	}, main)

	-- หน้าหลัก: ว่างเปล่า
	local pageHome = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, pageArea)

	-- หน้าฟังชั่น: ว่างเปล่า
	local pageFunc = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
	}, pageArea)

	-- หน้าตั้งค่า (เฟือง): เหลือเฉพาะ Settings
	local pageGear = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
	}, pageArea)
	local gearLeft = newColumn(pageGear, 0)

	local setSec = newSection(gearLeft, "Settings")
	buttonRow(setSec, {
		{ "Terminate GUI", function() shutdown() end },
		{ "Reset GUI", function() buildUI() end },
	})
	local keyRow = new("Frame", {
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundTransparency = 1,
		LayoutOrder = nxt(setSec),
	}, setSec.frame)
	label(keyRow, "Show/Hide Key", nil, UDim2.new(0.6, 0, 1, 0))
	label(keyRow, "[RShift]", nil, UDim2.new(0.4, 0, 1, 0)).TextXAlignment = Enum.TextXAlignment.Right
	label(setSec.frame, "Library Version: " .. LIB_VERSION, nil).LayoutOrder = nxt(setSec)

	---------------------------------------------------------------
	-- สลับหน้า
	---------------------------------------------------------------
	local pages = {
		home = { page = pageHome, tab = homeLine },
		func = { page = pageFunc, tab = funcLine },
		gear = { page = pageGear, tab = gearLine },
	}

	local function showPage(name)
		lastPage = name
		for key, p in pairs(pages) do
			local on = key == name
			p.page.Visible = on
			p.tab.Visible = on
		end
	end
	homeTab.Activated:Connect(function() showPage("home") end)
	funcTab.Activated:Connect(function() showPage("func") end)
	gearTab.Activated:Connect(function() showPage("gear") end)
	showPage(lastPage)
end

---------------------------------------------------------------
-- ปิดสคริปต์
---------------------------------------------------------------
shutdown = function()
	for _, c in ipairs(uiConns) do
		c:Disconnect()
	end
	for _, c in ipairs(coreConns) do
		c:Disconnect()
	end
	table.clear(uiConns)
	table.clear(coreConns)
	if gui then
		gui:Destroy()
		gui = nil
	end
end

---------------------------------------------------------------
-- เปิด/ปิด UI
---------------------------------------------------------------
table.insert(coreConns, UIS.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.RightShift and gui then
		gui.Enabled = not gui.Enabled
	end
end))

-- มือถือ: แตะ 3 นิ้วพร้อมกัน 2 ครั้ง
local active = {}
local peak = 0
local groupStart = 0
local groupMoved = false
local lastTriple = -math.huge

table.insert(coreConns, UIS.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	if next(active) == nil then
		peak = 0
		groupStart = os.clock()
		groupMoved = false
	end
	active[input] = { pos = input.Position }
	peak = math.max(peak, count(active))
end))

table.insert(coreConns, UIS.InputChanged:Connect(function(input)
	local rec = active[input]
	if rec and (input.Position - rec.pos).Magnitude > TAP_MAX_MOVE then
		groupMoved = true
	end
end))

table.insert(coreConns, UIS.InputEnded:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.Touch or not active[input] then
		return
	end
	active[input] = nil
	if next(active) ~= nil then
		return
	end
	local now = os.clock()
	if peak == 3 and not groupMoved and (now - groupStart) <= TAP_MAX_TIME then
		if now - lastTriple <= DOUBLE_TAP_GAP then
			lastTriple = -math.huge
			if gui then
				gui.Enabled = not gui.Enabled
			end
		else
			lastTriple = now
		end
	end
end))

buildUI()
