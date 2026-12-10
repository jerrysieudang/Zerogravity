-- Zerogravity client UI. Boot, Core, Profile and Runtime are injected by build.py.

local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local player = Players.LocalPlayer
assert(player, "Zerogravity requires a client session")
local playerGui = player:WaitForChild("PlayerGui", 15)
assert(playerGui, "PlayerGui was not available after 15 seconds")

for _, name in ipairs({"ZeroHubUIPreview", "ZerogravityUIPreview", "ZerogravityHub"}) do
    local old = playerGui:FindFirstChild(name)
    if old then old:Destroy() end
end

local colors = {
    background = Color3.fromRGB(16, 23, 23),
    sidebar = Color3.fromRGB(19, 28, 28),
    card = Color3.fromRGB(25, 35, 35),
    border = Color3.fromRGB(41, 55, 55),
    text = Color3.fromRGB(238, 247, 244),
    muted = Color3.fromRGB(160, 182, 176),
    accent = Color3.fromRGB(167, 239, 206),
    danger = Color3.fromRGB(243, 171, 178),
}
local runtime = Runtime.new(player)
Boot.onFailure = function()
    runtime:destroy()
    if Boot.mainGui and Boot.mainGui.Parent then Boot.mainGui:Destroy() end
end
local core = runtime.core
local state = core.config
local connections, pageConnections = {}, {}
local activeTab = "Diagnostics"
local tabButtons = {}
local tabMarkers = {}
local drag = nil
local sliderDrag = nil
local selectTab
local visualText
local farmText

local function connect(signal, callback, pageOnly)
    local connection = signal:Connect(function(...)
        local ok, err = pcall(callback, ...)
        if not ok then
            core:log("error", tostring(err))
            Boot.fail("UI_EVENT", err)
        end
    end)
    table.insert(pageOnly and pageConnections or connections, connection)
    return connection
end

local function create(class, parent, props)
    local object = Instance.new(class)
    for key, value in pairs(props or {}) do object[key] = value end
    object.Parent = parent
    return object
end

local function round(object, radius)
    create("UICorner", object, {CornerRadius = UDim.new(0, radius or 12)})
end

local function label(parent, text, position, size, fontSize, color, bold)
    return create("TextLabel", parent, {
        BackgroundTransparency = 1, Text = text, Position = position, Size = size,
        Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
        TextSize = fontSize or 14, TextColor3 = color or colors.text,
        TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
    })
end

local function button(parent, text, position, size, color)
    local object = create("TextButton", parent, {
        Text = text, Position = position, Size = size, BorderSizePixel = 0,
        BackgroundColor3 = color or colors.card, TextColor3 = colors.text,
        Font = Enum.Font.GothamBold, TextSize = 14, AutoButtonColor = true,
    })
    round(object, 10)
    return object
end

Boot.mark("UI_CREATE")
local screen = create("ScreenGui", playerGui, {
    Name = "ZerogravityHub", ResetOnSpawn = false, DisplayOrder = 30,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
})
Boot.mainGui = screen
runtime:attachVisuals(screen)
local safeArea = create("Frame", screen, {
    Name = "SafeArea", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
})
local window = create("Frame", safeArea, {
    Name = "Window", BackgroundColor3 = colors.background, BorderSizePixel = 0,
    ClipsDescendants = true,
})
round(window, 22)
create("UIStroke", window, {Color = colors.border, Thickness = 1})

local header = create("Frame", window, {
    Size = UDim2.new(1, -116, 0, 76), BackgroundTransparency = 1, Active = true,
})
local logo = label(header, "z", UDim2.fromOffset(20, 16), UDim2.fromOffset(42, 42), 25, colors.accent, true)
logo.TextXAlignment = Enum.TextXAlignment.Center
logo.BackgroundTransparency = 0
logo.BackgroundColor3 = colors.card
round(logo, 24)
create("UIStroke", logo, {Color = colors.accent, Transparency = 0.6})
local orbit = create("Frame", logo, {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(48, 18), Rotation = -28, BackgroundTransparency = 1,
})
round(orbit, 24)
create("UIStroke", orbit, {Color = colors.accent, Transparency = 0.35})
local brand = label(header, "Zerogravity", UDim2.fromOffset(76, 14), UDim2.new(1, -80, 0, 26), 20, nil, true)
label(header, "Blox Fruits", UDim2.fromOffset(76, 40), UDim2.new(1, -80, 0, 20), 12, colors.muted)
local minimize = button(window, "−", UDim2.new(1, -108, 0, 16), UDim2.fromOffset(44, 44))
local close = button(window, "×", UDim2.new(1, -56, 0, 16), UDim2.fromOffset(44, 44))
close.TextColor3 = colors.danger
minimize.BackgroundTransparency = 1
close.BackgroundTransparency = 1
create("Frame", window, {
    Position = UDim2.fromOffset(0, 75), Size = UDim2.new(1, 0, 0, 1),
    BackgroundColor3 = colors.border, BorderSizePixel = 0,
})

local sidebar = create("ScrollingFrame", window, {
    Position = UDim2.fromOffset(0, 76), BackgroundColor3 = colors.sidebar, BorderSizePixel = 0,
    CanvasSize = UDim2.fromOffset(0, 310), ScrollBarThickness = 0,
    ScrollingDirection = Enum.ScrollingDirection.Y,
})
local content = create("Frame", window, {BackgroundTransparency = 1})
local pageTitle = label(content, "Farm", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 34), 27, nil, true)
local pageDescription = label(content, "Thiết lập luyện cấp và nhận nhiệm vụ.", UDim2.fromOffset(0, 36), UDim2.new(1, 0, 0, 34), 12, colors.muted)
local list = create("ScrollingFrame", content, {
    Position = UDim2.fromOffset(0, 80), Size = UDim2.new(1, 0, 1, -80),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
    ScrollBarImageColor3 = colors.accent, CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
})
create("UIListLayout", list, {Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder})
create("UIPadding", list, {PaddingBottom = UDim.new(0, 8), PaddingRight = UDim.new(0, 6)})

local footer = create("Frame", window, {
    Position = UDim2.new(0, 0, 1, -62), Size = UDim2.new(1, 0, 0, 62),
    BackgroundTransparency = 1,
})
create("Frame", footer, {
    Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = colors.border, BorderSizePixel = 0,
})
local status = label(footer, "Đang khởi động", UDim2.fromOffset(22, 9), UDim2.new(1, -168, 0, 44), 11, colors.muted)
local stop = button(footer, "Stop All", UDim2.new(1, -134, 0, 9), UDim2.fromOffset(116, 44))
stop.TextColor3 = colors.danger
stop.BackgroundColor3 = Color3.fromRGB(53, 36, 40)
create("UIStroke", stop, {Color = Color3.fromRGB(96, 64, 71)})
local reopen = button(safeArea, "Mở Zerogravity", UDim2.fromOffset(12, 12), UDim2.fromOffset(150, 48))
reopen.Visible = false

local function updateStatus()
    status.Text = "v" .. Core.VERSION .. " · " .. tostring(core:count()) .. " tác vụ"
end
local function setPreference(key, value)
    local ok, err
    if key == "autoFarm" then ok, err = runtime:autoFarm(value)
    elseif key == "chestESP" then ok, err = runtime:chestESP(value)
    else ok, err = core:set(key, value) end
    if not ok then core:log("error", err) end
    if key == "monitor" and ok then runtime:monitor(value) end
    updateStatus()
end

local order = 0
local function card(title, description, height, reserved)
    order = order + 1
    local frame = create("Frame", list, {
        Size = UDim2.new(1, 0, 0, height or 92), BackgroundColor3 = colors.card,
        BorderSizePixel = 0, LayoutOrder = order,
    })
    round(frame, 14)
    create("UIStroke", frame, {Name = "Outline", Color = colors.border})
    local textWidth = UDim2.new(1, -(reserved or 108), 0, 30)
    label(frame, title, UDim2.fromOffset(14, 10), textWidth, 14, nil, true)
    label(frame, description, UDim2.fromOffset(14, 42), UDim2.new(1, -(reserved or 108), 0, 40), 12, colors.muted)
    return frame
end

local function toggle(key, title, description)
    local frame = card(title, description)
    local hit = button(frame, "", UDim2.new(1, -72, 0.5, -24), UDim2.fromOffset(60, 48))
    hit.Name = "Toggle_" .. key
    hit.BackgroundTransparency = 1
    local track = create("Frame", hit, {
        Position = UDim2.fromOffset(4, 10), Size = UDim2.fromOffset(52, 28), BorderSizePixel = 0,
    })
    round(track, 14)
    local knob = create("Frame", track, {
        Size = UDim2.fromOffset(20, 20), BackgroundColor3 = colors.text, BorderSizePixel = 0,
    })
    round(knob, 10)
    local function paint()
        track.BackgroundColor3 = state[key] and colors.accent or Color3.fromRGB(58, 73, 69)
        knob.BackgroundColor3 = state[key] and Color3.fromRGB(23, 61, 44) or colors.text
        frame.BackgroundColor3 = state[key] and Color3.fromRGB(27, 44, 37) or colors.card
        frame.Outline.Color = state[key] and Color3.fromRGB(78, 118, 99) or colors.border
        knob.Position = UDim2.fromOffset(state[key] and 28 or 4, 4)
    end
    connect(hit.Activated, function()
        setPreference(key, not state[key])
        paint()
        updateStatus()
    end, true)
    paint()
end

local function choice(key, title, options)
    local frame = card(title, "Chạm để đổi lựa chọn", 122, 28)
    local picker = button(frame, state[key] .. "  ›", UDim2.fromOffset(14, 70), UDim2.new(1, -28, 0, 44))
    picker.BackgroundColor3 = colors.background
    connect(picker.Activated, function()
        local current = table.find(options, state[key]) or 1
        setPreference(key, options[current % #options + 1])
        picker.Text = state[key] .. "  ›"
    end, true)
end

local function slider(key, title, minimum, maximum, step, suffix)
    local frame = card(title, "", 112, 28)
    local value = label(frame, "", UDim2.new(1, -98, 0, 12), UDim2.fromOffset(84, 26), 13, colors.accent, true)
    value.TextXAlignment = Enum.TextXAlignment.Right
    local hit = button(frame, "", UDim2.fromOffset(14, 52), UDim2.new(1, -28, 0, 48))
    hit.BackgroundTransparency = 1
    local track = create("Frame", hit, {
        Position = UDim2.new(0, 0, 0.5, -3), Size = UDim2.new(1, 0, 0, 6),
        BackgroundColor3 = colors.border, BorderSizePixel = 0,
    })
    round(track, 3)
    local fill = create("Frame", track, {BackgroundColor3 = colors.accent, BorderSizePixel = 0})
    round(fill, 3)
    local knob = create("Frame", track, {
        AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(22, 22),
        BackgroundColor3 = colors.text, BorderSizePixel = 0,
    })
    round(knob, 11)
    local function paint()
        local fraction = (state[key] - minimum) / (maximum - minimum)
        fill.Size = UDim2.new(fraction, 0, 1, 0)
        knob.Position = UDim2.fromScale(fraction, 0.5)
        value.Text = tostring(state[key]) .. suffix
    end
    local function move(x)
        local width = track.AbsoluteSize.X
        if width <= 0 then return end
        local fraction = math.clamp((x - track.AbsolutePosition.X) / width, 0, 1)
        local raw = minimum + fraction * (maximum - minimum)
        setPreference(key, math.clamp(minimum + math.floor((raw - minimum) / step + 0.5) * step, minimum, maximum))
        paint()
    end
    connect(hit.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            sliderDrag = {input = input, move = move}
            list.ScrollingEnabled = false
            move(input.Position.X)
        end
    end, true)
    paint()
end

local diagnosticText
local function diagnosticSummary()
    local data = runtime.snapshot
    local sea = data.seaCandidate and ("Sea " .. data.seaCandidate .. " · từ bảng nguồn") or "Chưa nhận diện"
    local level = data.levelCandidate and tostring(data.levelCandidate) or "Chưa có dữ liệu duy nhất"
    local viewport = data.viewport and (data.viewport.width .. " × " .. data.viewport.height) or "Chưa có camera"
    local scan = runtime.discovery and (runtime.discovery.status .. " · " .. runtime.discovery.visited .. " đối tượng") or "Chưa quét"
    return table.concat({
        "GameId  " .. tostring(data.GameId),
        "PlaceId  " .. tostring(data.PlaceId),
        "PlaceVersion  " .. tostring(data.PlaceVersion),
        "Sea  " .. sea,
        "Level ứng viên  " .. level,
        "Executor  " .. tostring(data.executor),
        "Viewport  " .. viewport,
        "FPS ước tính  " .. tostring(data.fpsEstimate or "Đang đo"),
        "Nhân vật  " .. (data.characterReady and "Sẵn sàng" or "Đang chờ"),
        "Cấu hình  " .. Runtime.store.status,
        "Khảo sát  " .. scan,
        data.targetGame and (data.environmentPreviouslyObserved and "Build 4633 đã đối chiếu · ESP đã xác nhận · farm đang thử nghiệm" or Profile.sourceStatus) or "Cần mở Blox Fruits để khảo sát dữ liệu",
    }, "\n")
end
local function action(title, description, caption, callback)
    local frame = card(title, description, 138, 28)
    local control = button(frame, caption, UDim2.fromOffset(14, 86), UDim2.new(1, -28, 0, 44))
    connect(control.Activated, callback, true)
    return control
end
local function unavailable(title)
    card(title, "Chờ kiểm chứng dữ liệu và hành vi trên build đích.", 108, 28)
end
local pages = {
    Diagnostics = function()
        local frame = card("Phiên hiện tại", "", 356, 28)
        diagnosticText = label(frame, diagnosticSummary(), UDim2.fromOffset(14, 44), UDim2.new(1, -28, 0, 298), 12, colors.muted)
        diagnosticText.TextYAlignment = Enum.TextYAlignment.Top
        action("Làm mới thông tin", "Đọc lại thông tin phiên game hiện tại.", "Làm mới", function()
            runtime:sample()
            diagnosticText.Text = diagnosticSummary()
        end)
        action("Khảo sát đối tượng", "Quét riêng ChestModels/Enemies/NPCs/FruitSpawns; bỏ mesh trang trí.", "Bắt đầu quét", function()
            local ok, err = runtime:scan()
            if not ok then core:log("info", err) end
            diagnosticText.Text = diagnosticSummary()
            updateStatus()
        end)
        action("Xuất báo cáo", "Chép JSON hoặc chọn nội dung trực tiếp trong hộp bên dưới.", "Tạo và chép báo cáo", function()
            local _, message = runtime:export()
            core:log("info", message)
            selectTab("Diagnostics")
        end)
        if runtime.lastExport ~= "" then
            local reportFrame = card("Báo cáo JSON", "Giữ/chọn văn bản để sao chép.", 250, 28)
            create("TextBox", reportFrame, {
                Position = UDim2.fromOffset(14, 82), Size = UDim2.new(1, -28, 0, 154),
                BackgroundColor3 = colors.background, BorderSizePixel = 0,
                Text = runtime.lastExport, TextColor3 = colors.text,
                TextSize = 12, Font = Enum.Font.Code, MultiLine = true,
                ClearTextOnFocus = false, TextEditable = false, TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
            })
        end
    end,
    Farm = function()
        toggle("autoFarm", "Farm Bandit · thử nghiệm", "Level 1–9: nhận quest, bay trên quái, gom và đổi hitbox. Chưa nghiệm thu trên Delta.")
        local frame = card("Trạng thái farm", "", 186, 28)
        farmText = label(frame, "Đã tắt", UDim2.fromOffset(14, 42), UDim2.new(1, -28, 0, 132), 12, colors.muted)
        farmText.TextYAlignment = Enum.TextYAlignment.Top
        choice("weapon", "Vũ khí ưu tiên", {"Melee", "Sword"})
        slider("flyHeight", "Độ cao trên quái", 6, 25, 1, " stud")
        slider("gatherRadius", "Bán kính gom Bandit", 25, 200, 25, " stud")
        slider("hitboxSize", "Kích thước hitbox cục bộ", 12, 60, 2, " stud")
        slider("flySpeed", "Tốc độ bay tối đa", 10, 80, 5, " stud/s")
    end,
    Combat = function()
        unavailable("Kill Aura")
        slider("radius", "Bán kính ưu tiên", 5, 100, 5, " stud")
    end,
    Visuals = function()
        toggle("chestESP", "Chest ESP", "Đánh dấu SilverChest trong ChestModels; không đánh dấu mesh hoặc điểm spawn.")
        local frame = card("Trạng thái rương", "", 112, 28)
        visualText = label(frame, "", UDim2.fromOffset(14, 42), UDim2.new(1, -28, 0, 60), 12, colors.muted)
        visualText.TextYAlignment = Enum.TextYAlignment.Top
        unavailable("Enemy ESP")
        slider("distance", "Khoảng cách ESP ưu tiên", 100, 2000, 100, "")
    end,
    Settings = function()
        toggle("monitor", "Theo dõi môi trường", "Cập nhật thông tin phiên mỗi 2 giây.")
        action("Lưu cấu hình", Runtime.store.status, "Lưu ngay", function()
            runtime:save(false)
            selectTab("Settings")
        end)
        action("Đặt lại tùy chọn", "Khôi phục mặc định và ghi lại cấu hình.", "Đặt lại", function()
            runtime:stopAll()
            core:reset()
            state = core.config
            runtime:monitor(state.monitor)
            runtime:save(true)
            updateStatus()
            selectTab("Settings")
        end)
        card("Zerogravity · " .. Core.VERSION, "Nền tảng, ESP rương và farm Bandit thử nghiệm", 98, 28)
        for index = math.max(1, #core.logs - 5), #core.logs do
            local entry = core.logs[index]
            card(entry.level, entry.message, 110, 28)
        end
    end,
}

selectTab = function(name)
    sliderDrag = nil
    list.ScrollingEnabled = true
    for _, connection in ipairs(pageConnections) do connection:Disconnect() end
    pageConnections = {}
    for _, child in ipairs(list:GetChildren()) do
        if child:IsA("GuiObject") then child:Destroy() end
    end
    diagnosticText = nil
    visualText = nil
    farmText = nil
    activeTab = name
    pageTitle.Text = name
    local descriptions = {
        Diagnostics = "Thông tin thật từ phiên game đang mở.",
        Farm = "Thiết lập luyện cấp và nhận nhiệm vụ.",
        Combat = "Chọn phạm vi và tùy chọn chiến đấu.",
        Visuals = "Tùy chỉnh những đối tượng được đánh dấu.",
        Settings = "Quản lý các tùy chọn giao diện.",
    }
    pageDescription.Text = descriptions[name]
    list.CanvasPosition = Vector2.zero
    order = 0
    for tab, entry in pairs(tabButtons) do
        entry.BackgroundColor3 = tab == name and Color3.fromRGB(35, 55, 47) or colors.sidebar
        tabMarkers[tab].Visible = tab == name
        entry.TextColor3 = tab == name and colors.accent or colors.muted
    end
    pages[name]()
end

local tabs = {"Diagnostics", "Farm", "Combat", "Visuals", "Settings"}
local shortNames = {Diagnostics = "INFO", Farm = "FRM", Combat = "CMB", Visuals = "ESP", Settings = "SET"}
for index, name in ipairs(tabs) do
    local tab = button(sidebar, name, UDim2.fromOffset(10, 12 + (index - 1) * 58), UDim2.new(1, -20, 0, 48), colors.sidebar)
    tabButtons[name] = tab
    local marker = create("Frame", tab, {
        Position = UDim2.fromOffset(0, 14), Size = UDim2.fromOffset(3, 20),
        BackgroundColor3 = colors.accent, BorderSizePixel = 0,
    })
    round(marker, 3)
    tabMarkers[name] = marker
    connect(tab.Activated, function() selectTab(name) end)
end

local function fit(center)
    drag, sliderDrag = nil, nil
    list.ScrollingEnabled = true
    local available = safeArea.AbsoluteSize
    if available.X <= 0 or available.Y <= 0 then return end
    local width = math.min(820, available.X - 20)
    local height = math.min(550, available.Y - 20)
    window.Size = UDim2.fromOffset(width, height)
    local narrow = width < 580
    local navWidth = narrow and 66 or 170
    sidebar.Size = UDim2.new(0, navWidth, 1, -138)
    brand.TextSize = narrow and 16 or 20
    content.Position = UDim2.fromOffset(navWidth + 16, 94)
    content.Size = UDim2.new(1, -(navWidth + 32), 1, -170)
    for name, tab in pairs(tabButtons) do
        tab.Text = narrow and shortNames[name] or name
        tab.TextSize = narrow and 11 or 14
    end
    local x = center and (available.X - width) / 2 or window.Position.X.Offset
    local y = center and (available.Y - height) / 2 or window.Position.Y.Offset
    window.Position = UDim2.fromOffset(math.clamp(x, 0, available.X - width), math.clamp(y, 0, available.Y - height))
end

connect(header.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        drag = {input = input, origin = input.Position, position = window.Position}
    end
end)
connect(Input.InputChanged, function(input)
    local movingTouch = input.UserInputType == Enum.UserInputType.Touch
    local movingMouse = input.UserInputType == Enum.UserInputType.MouseMovement
    if drag and ((movingTouch and input == drag.input) or (movingMouse and drag.input.UserInputType == Enum.UserInputType.MouseButton1)) then
        local delta = input.Position - drag.origin
        local limit = safeArea.AbsoluteSize - window.AbsoluteSize
        window.Position = UDim2.fromOffset(
            math.clamp(drag.position.X.Offset + delta.X, 0, math.max(0, limit.X)),
            math.clamp(drag.position.Y.Offset + delta.Y, 0, math.max(0, limit.Y))
        )
    end
    if sliderDrag and ((movingTouch and input == sliderDrag.input) or (movingMouse and sliderDrag.input.UserInputType == Enum.UserInputType.MouseButton1)) then
        sliderDrag.move(input.Position.X)
    end
end)
connect(Input.InputEnded, function(input)
    if drag and input == drag.input then drag = nil end
    if sliderDrag and input == sliderDrag.input then
        sliderDrag = nil
        list.ScrollingEnabled = true
    end
end)
connect(minimize.Activated, function()
    drag, sliderDrag = nil, nil
    list.ScrollingEnabled = true
    window.Visible, reopen.Visible = false, true
end)
connect(reopen.Activated, function()
    window.Visible, reopen.Visible = true, false
    fit(false)
end)
connect(stop.Activated, function()
    runtime:stopAll()
    updateStatus()
    selectTab(activeTab)
end)
connect(close.Activated, function() screen:Destroy() end)
connect(safeArea:GetPropertyChangedSignal("AbsoluteSize"), function() fit(false) end)
screen.Destroying:Connect(function()
    drag, sliderDrag = nil, nil
    runtime:destroy()
    Boot.destroy()
    for _, connection in ipairs(pageConnections) do connection:Disconnect() end
    for _, connection in ipairs(connections) do connection:Disconnect() end
end)
local lastRefresh = 0
connect(Run.Heartbeat, function(delta)
    runtime:tick(delta)
    if os.clock() - lastRefresh >= 0.5 then
        lastRefresh = os.clock()
        updateStatus()
        if farmText then
            local data = runtime.farm.stats
            farmText.Text = data.state .. " · " .. data.detail .. "\nGom cục bộ: " .. data.groupedLocal
                .. " · lần kích hoạt: " .. data.attacks .. " · lần thấy máu giảm: " .. data.healthDrops
                .. "\nYêu cầu quest: " .. data.questRequests
        end
        if visualText and runtime.esp then
            local data = runtime.esp.stats
            visualText.Text = data.status .. " · tìm thấy " .. data.found .. " · hiện " .. data.shown
                .. " · thiếu điểm neo " .. data.missingAnchor .. (data.limited and " · đã chạm giới hạn" or "")
        end
        if diagnosticText then diagnosticText.Text = diagnosticSummary() end
    end
end)
connect(player.CharacterAdded, function() runtime:sample() end)
connect(player.CharacterRemoving, function()
    core:stop("discovery", "character changed")
    runtime.farm:releaseCharacter()
    runtime:sample()
end)
Boot.mark("UI_LAYOUT")
selectTab("Diagnostics")
updateStatus()
task.defer(function() fit(true) end)

return {gui = screen, runtime = runtime}
