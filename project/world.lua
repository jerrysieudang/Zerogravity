-- Observed world objects only. No server calls or changes to game objects.
local World = {}

function World.resolve(root, path)
    for _, name in ipairs(path) do root = root and root:FindFirstChild(name) end
    return root
end

function World.anchor(model, limit)
    local primary = model.PrimaryPart
    if primary and primary:IsA("BasePart") and primary:IsDescendantOf(model) then return primary end
    local queue, head = {model}, 1
    while head <= #queue and head <= limit do
        local item = queue[head]
        head = head + 1
        if item:IsA("BasePart") then return item end
        for _, child in ipairs(item:GetChildren()) do
            if #queue < limit then queue[#queue + 1] = child end
        end
    end
end

function World.describe(object, category)
    local entry = {name = object.Name, class = object.ClassName, path = object:GetFullName(), category = category}
    if object:IsA("Model") then
        local anchor = World.anchor(object, Profile.world.anchorBudget)
        if anchor then
            local p = anchor.Position
            entry.position = {x = p.X, y = p.Y, z = p.Z}
            entry.anchor = anchor.Name
        end
        local humanoid = object:FindFirstChildOfClass("Humanoid")
        if humanoid then entry.health, entry.maxHealth = humanoid.Health, humanoid.MaxHealth end
    end
    return entry
end

function World.newESP(core, playerGui, workspace)
    local self = {items = {}, stats = {status = "Đã tắt", found = 0, shown = 0, missingAnchor = 0}}
    local folder, nextScan, candidates = nil, 0, {}
    local function drop(model)
        local item = self.items[model]
        if item then item.gui:Destroy(); self.items[model] = nil end
    end
    local function clear()
        self.items, candidates = {}, {}
        if folder then folder:Destroy(); folder = nil end
        self.stats = {status = "Đã tắt", found = 0, shown = 0, missingAnchor = 0}
    end
    function self:enable(enabled)
        if not enabled then core:stop("chestESP", "user"); clear(); core:set("chestESP", false); return true end
        if core.tasks.chestESP then return true end
        if core.destroyed then return false, "Phiên đã đóng" end
        folder = Instance.new("Folder")
        folder.Name, folder.Parent = "ZerogravityChestESP", playerGui
        nextScan = 0
        local ok, err = core:start("chestESP", Profile.world.updateInterval, function(now)
            local root = World.resolve(workspace, Profile.world.chestPath)
            if now >= nextScan then
                nextScan, candidates = now + Profile.world.rescanInterval, {}
                local children = root and root:GetChildren() or {}
                local limit = math.min(#children, Profile.world.objectBudget)
                for index = 1, limit do
                    local model = children[index]
                    if model:IsA("Model") and Profile.world.chestNames[model.Name] then candidates[#candidates + 1] = model end
                end
                self.stats.limited = #children > limit
            end
            local wanted, shown, missing = {}, 0, 0
            local camera = workspace.CurrentCamera
            for _, model in ipairs(candidates) do
                if root and model.Parent == root then
                    local anchor = World.anchor(model, Profile.world.anchorBudget)
                    if not anchor then missing = missing + 1 end
                    if anchor and camera and camera.CFrame then
                        local distance = (anchor.Position - camera.CFrame.Position).Magnitude
                        if distance == distance and distance <= core.config.distance and shown < Profile.world.markerBudget then
                            local item = self.items[model]
                            if not item then
                                local gui = Instance.new("BillboardGui")
                                gui.Name, gui.Size = "ZGChestMarker", UDim2.fromOffset(172, 30)
                                gui.AlwaysOnTop, gui.LightInfluence = true, 0
                                gui.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
                                gui.Parent = folder
                                local label = Instance.new("TextLabel")
                                label.Size, label.BackgroundTransparency = UDim2.fromScale(1, 1), 0.2
                                label.BackgroundColor3, label.TextColor3 = Color3.fromRGB(16, 23, 23), Color3.fromRGB(167, 239, 206)
                                label.Font, label.TextSize, label.TextStrokeTransparency = Enum.Font.GothamBold, 13, 0.6
                                label.Parent = gui
                                item = {gui = gui, label = label}
                                self.items[model] = item
                            end
                            item.gui.Adornee, item.gui.MaxDistance = anchor, core.config.distance
                            item.label.Text = model.Name .. " · " .. math.floor(distance + 0.5) .. " stud"
                            wanted[model], shown = true, shown + 1
                        end
                    end
                end
            end
            local stale = {}
            for model in pairs(self.items) do if not wanted[model] then stale[#stale + 1] = model end end
            for _, model in ipairs(stale) do drop(model) end
            self.stats.found, self.stats.shown, self.stats.missingAnchor = #candidates, shown, missing
            self.stats.status = root and (camera and "Đang chạy" or "Đang chờ camera") or "Đang chờ ChestModels"
        end, function(reason)
            clear()
            core:set("chestESP", false)
            if reason == "error" then self.stats.status = "Lỗi ESP · xem nhật ký" end
        end)
        if not ok then clear(); return false, err end
        core:set("chestESP", true)
        return true
    end
    return self
end

return World
