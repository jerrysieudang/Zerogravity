print("ZG_EXECUTE_REACHED")
local ok, err = pcall(function()
    local player = game:GetService("Players").LocalPlayer
    assert(player, "LocalPlayer missing")
    local parent = player:WaitForChild("PlayerGui", 10)
    assert(parent, "PlayerGui missing")
    local old = parent:FindFirstChild("ZGSmoke")
    if old then old:Destroy() end
    local gui = Instance.new("ScreenGui")
    gui.Name = "ZGSmoke"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 100001
    gui.Parent = parent
    local message = Instance.new("TextButton")
    message.Position = UDim2.fromOffset(12, 72)
    message.Size = UDim2.new(1, -24, 0, 110)
    message.BackgroundColor3 = Color3.fromRGB(16, 60, 45)
    message.TextColor3 = Color3.fromRGB(220, 255, 235)
    message.TextSize = 18
    message.TextWrapped = true
    message.Text = "ZEROGRAVITY: EXECUTE OK\nClose Delta menu to see this panel. Tap to close."
    message.Parent = gui
    message.Activated:Connect(function() gui:Destroy() end)
end)
if not ok then warn("ZG_SMOKE_ERROR: " .. tostring(err)) end
