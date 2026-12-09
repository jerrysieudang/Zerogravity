-- Visible progress precedes configuration reads and the main UI.
local Boot = {stage = "ENTER", finished = false, failed = false}
local function output(message)
    pcall(function() warn("[Zerogravity] " .. message) end)
end
function Boot.attach()
    local players = game:GetService("Players")
    local deadline = os.clock() + 15
    while not players.LocalPlayer and os.clock() < deadline do task.wait(0.1) end
    assert(players.LocalPlayer, "LocalPlayer unavailable after 15 seconds")
    local parent = players.LocalPlayer:WaitForChild("PlayerGui", 15)
    assert(parent, "PlayerGui unavailable after 15 seconds")
    local previous = parent:FindFirstChild("ZerogravityBoot")
    if previous then previous:Destroy() end
    local gui = Instance.new("ScreenGui")
    gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "ZerogravityBoot", false, 100000
    gui.Parent = parent
    local panel = Instance.new("Frame")
    panel.Position, panel.Size = UDim2.fromOffset(12, 72), UDim2.new(1, -24, 0, 140)
    panel.BackgroundColor3, panel.BorderSizePixel = Color3.fromRGB(16, 23, 23), 0
    panel.Parent = gui
    local text = Instance.new("TextLabel")
    text.Position, text.Size = UDim2.fromOffset(12, 10), UDim2.new(1, -68, 1, -20)
    text.BackgroundTransparency, text.TextSize, text.TextWrapped = 1, 14, true
    text.TextColor3, text.TextXAlignment = Color3.fromRGB(167, 239, 206), Enum.TextXAlignment.Left
    text.Parent = panel
    local close = Instance.new("TextButton")
    close.Text, close.Size = "X", UDim2.fromOffset(44, 44)
    close.Position, close.Parent = UDim2.new(1, -48, 0, 4), panel
    close.Activated:Connect(function() panel.Visible = false end)
    Boot.gui, Boot.panel, Boot.text = gui, panel, text
    Boot.mark(Boot.stage)
end
function Boot.mark(stage, detail)
    Boot.stage = stage
    output(stage .. (detail and (" | " .. tostring(detail)) or ""))
    if Boot.text and Boot.text.Parent then
        Boot.text.Text = "Zerogravity 0.3.1 · " .. stage .. "\n" .. (detail or "Đang khởi động…")
    end
end
function Boot.fail(stage, message)
    Boot.finished, Boot.failed = true, true
    if not Boot.gui or not Boot.gui.Parent then pcall(Boot.attach) end
    if Boot.panel then Boot.panel.Visible = true end
    if Boot.text then Boot.text.TextColor3 = Color3.fromRGB(255, 160, 170) end
    Boot.mark("ERROR @ " .. stage, tostring(message))
end
function Boot.ready()
    Boot.finished = true
    Boot.mark("READY", "UI đã dựng xong. Đóng menu Delta để xem Zerogravity.")
    task.delay(4, function()
        if not Boot.failed and Boot.panel and Boot.panel.Parent then Boot.panel.Visible = false end
    end)
end
function Boot.destroy()
    Boot.finished = true
    if Boot.gui and Boot.gui.Parent then Boot.gui:Destroy() end
end
output("BOOT_ENTER 0.3.1")
local attached, attachError = pcall(Boot.attach)
if not attached then output("BOOT_UI_ERROR | " .. tostring(attachError)) end
task.delay(10, function()
    if not Boot.finished and Boot.panel and Boot.panel.Parent then
        Boot.panel.Visible = true
        Boot.mark(Boot.stage, "Đang chờ ở bước này. Chụp lại trạng thái để xác định lỗi.")
    end
end)
return Boot
