print("ZG_DIAGNOSTIC_STARTED")
local player = assert(game:GetService("Players").LocalPlayer, "LocalPlayer unavailable")
local parent = assert(player:WaitForChild("PlayerGui", 10), "PlayerGui unavailable")
local old = parent:FindFirstChild("ZGDiagnostic")
if old then old:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "ZGDiagnostic", false, 100002
gui.Parent = parent
local panel = Instance.new("Frame")
panel.Position, panel.Size = UDim2.fromScale(0.08, 0.12), UDim2.fromScale(0.84, 0.76)
panel.BackgroundColor3, panel.BorderSizePixel = Color3.fromRGB(16, 23, 23), 0
panel.Parent = gui
local title = Instance.new("TextLabel")
title.Position, title.Size = UDim2.fromOffset(12, 8), UDim2.new(1, -70, 0, 30)
title.BackgroundTransparency, title.TextColor3, title.TextSize = 1, Color3.fromRGB(167, 239, 206), 18
title.Text = "Zerogravity · Diagnostic"
title.Parent = panel
local input = Instance.new("TextBox")
input.Position, input.Size = UDim2.fromOffset(12, 46), UDim2.new(1, -24, 0.5, -34)
input.BackgroundColor3, input.TextColor3 = Color3.fromRGB(25, 35, 35), Color3.fromRGB(238, 247, 244)
input.Text, input.PlaceholderText = "", "Dán toàn bộ mã zerogravity-ui.lua vào đây"
input.MultiLine, input.ClearTextOnFocus, input.TextWrapped, input.TextSize = true, false, true, 12
input.TextXAlignment, input.TextYAlignment = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
input.Parent = panel
local output = Instance.new("TextBox")
output.Position, output.Size = UDim2.new(0, 12, 0.5, 20), UDim2.new(1, -24, 0.5, -84)
output.BackgroundTransparency, output.TextColor3, output.TextSize = 1, Color3.fromRGB(167, 239, 206), 13
output.MultiLine, output.ClearTextOnFocus, output.TextEditable, output.TextWrapped = true, false, false, true
output.TextXAlignment, output.TextYAlignment = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
output.Parent = panel
local function button(text, position, size)
    local control = Instance.new("TextButton")
    control.Text, control.Position, control.Size = text, position, size
    control.BackgroundColor3, control.TextColor3 = Color3.fromRGB(35, 55, 47), Color3.fromRGB(167, 239, 206)
    control.TextSize, control.Parent = 14, panel
    return control
end
local run = button("Kiểm tra và chạy", UDim2.new(0.5, 6, 1, -52), UDim2.new(0.5, -18, 0, 44))
local import = button("Đọc clipboard", UDim2.new(0, 12, 1, -52), UDim2.new(0.5, -18, 0, 44))
local close = button("X", UDim2.new(1, -52, 0, 4), UDim2.fromOffset(44, 44))
local function report(message)
    output.Text = message
    print("[ZG Diagnostic] " .. message)
end
local function canonical(source)
    source = source:gsub("^\239\187\191", ""):gsub("\r\n", "\n"):gsub("\r", "\n")
    return (source:gsub("%s+$", "")) .. "\n"
end
local function checksum(source)
    local a, b = 1, 0
    for index = 1, #source do
        a = (a + source:byte(index)) % 65521
        b = (b + a) % 65521
    end
    return b * 65536 + a
end
local expectedBytes, expectedChecksum = __EXPECTED_BYTES__, __EXPECTED_CHECKSUM__
local running = false
import.Activated:Connect(function()
    local read = type(getclipboard) == "function" and getclipboard or nil
    if not read then report("Không có API đọc clipboard. Dán mã trực tiếp vào ô phía trên."); return end
    local ok, text = pcall(read)
    if not ok or type(text) ~= "string" then report("Không đọc được clipboard: " .. tostring(text)); return end
    input.Text = text
    report("Đã đọc clipboard. Bấm Kiểm tra và chạy.")
end)
run.Activated:Connect(function()
    if running then return end
    if input.Text == "" then report("Ô mã đang trống. Dán bản UI 0.3.2 trước."); return end
    local source = canonical(input.Text)
    if #source ~= expectedBytes or checksum(source) ~= expectedChecksum then
        report("Mã dán chưa khớp bản UI 0.3.2.\nNhận " .. #source .. " byte; cần " .. expectedBytes .. " byte.\nChép lại toàn bộ mã bằng nút Copy code của đúng tệp.")
        return
    end
    if type(loadstring) ~= "function" then report("Mã đã khớp nhưng loadstring không khả dụng."); return end
    local loaded, fn, err = pcall(loadstring, source, "Zerogravity-0.3.2")
    if not loaded then report("Lỗi gọi bộ biên dịch: " .. tostring(fn)); return end
    if type(fn) ~= "function" then report("COMPILE ERROR\n" .. tostring(err)); return end
    report("Mã dán đã khớp. Biên dịch OK. Đang chạy…")
    running = true
    local ok, session = pcall(fn)
    running = false
    if not ok then report("RUNTIME ERROR\n" .. tostring(session)); return end
    if type(session) == "table" and session.gui then
        report("RUN OK · Hub đã trả session.\nBấm X để đóng bảng này, rồi đóng menu Delta để xem UI.")
    else
        local boot = parent:FindFirstChild("ZerogravityBoot")
        local frame = boot and boot:GetChildren()[1]
        local text = frame and frame:FindFirstChildOfClass("TextLabel")
        report("Hub đã dừng trong khởi động.\n" .. (text and text.Text or "Không có thông báo Boot."))
    end
end)
close.Activated:Connect(function() gui:Destroy() end)
report("DIAGNOSTIC READY\nDán mã UI vào ô phía trên rồi bấm Kiểm tra và chạy.")
return {gui = gui, input = input, run = run, import = import, output = output, close = close}
