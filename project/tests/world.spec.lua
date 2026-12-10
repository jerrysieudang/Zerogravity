-- Behavioral checks with simulated objects; actual rendering requires Delta.
return function(session, mock)
    local checks = 0
    local function check(value, message) assert(value, message); checks = checks + 1 end
    local runtime, workspace = session.runtime, mock.services.Workspace
    local root, chest = workspace:FindFirstChild("ChestModels"), mock.chest
    local function marker()
        local item = runtime.esp.items[chest]
        return item and item.gui
    end
    local function move(x) chest.PrimaryPart.Position = Vector3.new(x, 0, 0) end
    check(not runtime.core.config.chestESP and not runtime.core.tasks.chestESP, "ESP must default off with old configuration")
    mock.findButton(session.gui, "Visuals").Activated:Fire()
    local function named(parent, name)
        if parent.Name == name then return parent end
        for _, child in ipairs(parent:GetChildren()) do
            local result = named(child, name)
            if result then return result end
        end
    end
    local toggle = assert(named(session.gui, "Toggle_chestESP"), "Chest ESP control must exist")
    toggle.Activated:Fire()
    mock.advance(0.2)
    check(runtime.core.config.chestESP and marker(), "Visuals toggle must start the real renderer")
    toggle.Activated:Fire()
    check(not runtime.core.config.chestESP and not marker(), "Visuals toggle must clean the real renderer")
    check(runtime:chestESP(true), "ESP must enable in the target game")
    mock.advance(0.2)
    check(marker() and marker().Adornee == chest.PrimaryPart, "ESP must anchor to the observed model part")
    check(runtime.esp.stats.shown == 1, "Only the observed SilverChest must be marked")
    check(runtime.esp.items[chest].label.Text:find("10 stud", 1, true), "Label must show distance from camera")
    check(marker().MaxDistance == runtime.core.config.distance, "Renderer and distance filter must agree")
    runtime.core:set("distance", 100)
    move(101); mock.advance(0.2)
    check(not marker(), "Out-of-range objects must release their markers")
    move(100); mock.advance(0.2)
    check(marker() ~= nil, "Distance boundary must be inclusive")
    local camera = workspace.CurrentCamera
    workspace.CurrentCamera = nil; mock.advance(0.2)
    check(not marker() and runtime.esp.stats.shown == 0, "Missing camera must hide all markers")
    workspace.CurrentCamera = camera; mock.advance(0.2)
    check(marker() ~= nil, "Camera replacement must recover")
    local originalPart = chest.PrimaryPart
    originalPart.Parent = nil; mock.advance(0.2)
    check(not marker() and runtime.esp.stats.missingAnchor == 1, "Stale PrimaryPart must not be used")
    originalPart.Parent = chest; mock.advance(0.2)
    check(marker() ~= nil, "A streamed-in anchor must recover")
    chest.Parent = workspace; mock.advance(0.2)
    check(not marker(), "Models moved out of ChestModels must be removed immediately")
    chest.Parent = root; mock.advance(1)
    check(marker() ~= nil, "Models streamed back into ChestModels must be rediscovered")
    local duplicate = mock.object("Model", "SilverChest", root)
    mock.object("Part", "Body", duplicate).Position = Vector3.new(20, 0, 0)
    mock.advance(1)
    check(runtime.esp.stats.shown == 2, "Same-name objects must keep separate markers")
    duplicate:Destroy(); mock.advance(0.2)
    check(runtime.esp.stats.shown == 1, "Destroyed objects must release their markers")
    root.Parent = nil; mock.advance(1)
    check(runtime.esp.stats.shown == 0 and runtime.esp.stats.status:find("ChestModels", 1, true), "Missing container must be diagnosed without stopping the task")
    root.Parent = workspace; mock.advance(1)
    check(marker() ~= nil, "Container streaming must recover")
    runtime:stopAll()
    check(not runtime.core.config.chestESP and not marker(), "Stop All must disable ESP and release every marker")
    check(not session.gui:FindFirstChild("ZerogravityChestESP"), "Stop All must release the marker folder")
    mock.advance(2)
    check(runtime.core:count() == 0, "ESP must remain stopped")
    runtime:chestESP(true)
    local creator = Instance.new
    Instance.new = function(class)
        if class == "BillboardGui" then error("ESP_CREATE_FIXTURE") end
        return creator(class)
    end
    mock.advance(0.2)
    Instance.new = creator
    check(not runtime.core.tasks.chestESP and not runtime.core.config.chestESP, "Renderer failure must stop and clear the preference")
    check(not session.gui:FindFirstChild("ZerogravityChestESP"), "Renderer failure must clean partial objects")
    check(runtime.core.logs[#runtime.core.logs].message:find("ESP_CREATE_FIXTURE", 1, true), "Renderer failure must be logged")
    runtime:chestESP(true); mock.advance(1)
    check(marker() ~= nil, "ESP must be restartable after a renderer failure")
    local unrelated = mock.object("Model", "SilverChest", workspace)
    mock.object("Part", "Body", unrelated).Position = Vector3.new(1, 0, 0)
    mock.advance(1)
    check(not runtime.esp.items[unrelated], "Identical names outside the observed container must not be marked")
    check(runtime:scan(), "Targeted discovery must start")
    for _ = 1, 10 do mock.advance(0.1) end
    local seen = {}
    for _, item in ipairs(runtime.candidates) do
        seen[item.path] = item
        check(item.class ~= "Animation" and not item.name:find("Meshes/", 1, true), "Discovery must ignore animation and decorative mesh noise")
    end
    check(seen["Workspace.ChestModels.SilverChest"].position.x == 100, "Discovery must include anchor position")
    check(seen["Workspace.NPCs.Blox Fruit Dealer"] ~= nil, "Targeted discovery must include NPC models")
    check(runtime.discovery.scope == "targeted" and not runtime.discovery.truncated, "A completed targeted scan must be explicit about its scope")
    local additions = {}
    for index = 1, 260 do
        local item = mock.object("Model", "SilverChest", root)
        mock.object("Part", "Body", item).Position = Vector3.new(1, 0, 0)
        additions[#additions + 1] = item
    end
    mock.advance(1)
    check(runtime.esp.stats.limited and runtime.esp.stats.shown == 80, "Container and marker budgets must be enforced")
    runtime:scan()
    for _ = 1, 20 do mock.advance(0.1) end
    check(runtime.discovery.truncated, "Truncated targeted scans must be reported honestly")
    for _, item in ipairs(additions) do item:Destroy() end
    game.GameId = 1
    runtime:chestESP(false)
    check(not runtime:chestESP(true), "ESP must refuse to enable in another game")
    game.GameId, game.PlaceVersion = 994732206, 4633
    check(runtime:sample().environmentPreviouslyObserved, "Recorded build evidence must match only its exact build")
    game.PlaceVersion = 4634
    check(not runtime:sample().environmentPreviouslyObserved, "A new build must not inherit evidence")
    runtime:chestESP(true); mock.advance(1)
    session.gui:Destroy()
    check(runtime.core.destroyed and mock.heartbeat:Count() == 0, "Closing with ESP enabled must stop the runtime")
    check(not marker(), "Closing must release every marker reference")
    print("World/ESP behavior checks passed: " .. checks)
    return checks
end
