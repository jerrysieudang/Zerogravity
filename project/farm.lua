-- First Sea Bandit prototype. Protocol imports and observed paths live in Profile.
local Farm = {}

-- Densest radius cluster, accelerated by an X/Z spatial grid. Ties prefer proximity.
function Farm.cluster(entries, radius, origin)
    local grid, best, bestCount, bestDistance = {}, nil, 0, math.huge
    local function key(x, z) return x .. ":" .. z end
    for _, entry in ipairs(entries) do
        local p = entry.position
        local cell = key(math.floor(p.X / radius), math.floor(p.Z / radius))
        grid[cell] = grid[cell] or {}
        grid[cell][#grid[cell] + 1] = entry
    end
    for _, seed in ipairs(entries) do
        local p, count = seed.position, 0
        local x, z = math.floor(p.X / radius), math.floor(p.Z / radius)
        for dx = -1, 1 do
            for dz = -1, 1 do
                for _, entry in ipairs(grid[key(x + dx, z + dz)] or {}) do
                    if (entry.position - p).Magnitude <= radius then count = count + 1 end
                end
            end
        end
        local distance = (p - origin).Magnitude
        if count > bestCount or (count == bestCount and distance < bestDistance) then
            best, bestCount, bestDistance = seed, count, distance
        end
    end
    return best
end

function Farm.new(core, player, workspace, replicated)
    local spec = Profile.farm
    local self = {edits = {}, flightParts = {}, generation = 0,
        stats = {state = "OFF", detail = "Đã tắt", groupedLocal = 0, attacks = 0, healthDrops = 0, questRequests = 0}}
    local pending, activeTool, releaseAt, flightRoot, flightHumanoid, oldRotate, positionAlign, orientationAlign
    local seed, center, previousCharacter, nextAttack, lastDamage, lastProgress, lastPosition, patrol = nil, nil, nil, 0, 0, 0, nil, 1
    local attackStarted

    local function quest()
        local gui = player:FindFirstChildOfClass("PlayerGui")
        local frame = gui and World.resolve(gui, spec.questFrame)
        local title = gui and World.resolve(gui, spec.questTitle)
        if not frame or not frame:IsA("GuiObject") or not title or not title:IsA("TextLabel") then return nil end
        local text = tostring(title.Text):gsub("<[^>]->", ""):lower()
        return {visible = frame.Visible, text = title.Text,
            matching = text:match(spec.questTitlePattern) ~= nil}
    end
    local function toolFor(character)
        for _, parent in ipairs({character, player:FindFirstChildOfClass("Backpack") or false}) do
            if parent then
                local children = parent:GetChildren()
                for i = 1, math.min(#children, spec.inventoryBudget) do
                    local item = children[i]
                    if item:IsA("Tool") and item.ToolTip == core.config.weapon then return item end
                end
            end
        end
    end
    local function deactivate()
        if activeTool then pcall(function() activeTool:Deactivate() end); activeTool = nil end
    end
    local function releaseFlight()
        for _, item in ipairs(self.flightParts) do pcall(function() item:Destroy() end) end
        self.flightParts = {}
        if flightHumanoid and flightHumanoid.Parent then pcall(function() flightHumanoid.AutoRotate = oldRotate end) end
        flightRoot, flightHumanoid, positionAlign, orientationAlign = nil, nil, nil, nil
        lastPosition = nil
    end
    local function restore(model)
        local edit = self.edits[model]
        if not edit then return end
        self.edits[model] = nil
        local ok, err = pcall(function()
            edit.root.Size, edit.root.CanCollide = edit.size, edit.collide
        end)
        if not ok then core:log("error", "Hitbox restore: " .. tostring(err)) end
    end
    local function releaseMobs()
        local models = {}
        for model in pairs(self.edits) do models[#models + 1] = model end
        for _, model in ipairs(models) do restore(model) end
        self.stats.groupedLocal = 0
        seed, center = nil, nil
        attackStarted = nil
    end
    local function cancelRequest()
        self.generation = self.generation + 1
        if pending and pending.thread and type(task.cancel) == "function" then pcall(task.cancel, pending.thread) end
        pending = nil
    end
    local function cleanup()
        cancelRequest(); deactivate(); releaseFlight(); releaseMobs()
        core:set("autoFarm", false)
    end
    local function stop(detail, state)
        self.stats.state, self.stats.detail = state or "ERROR", detail
        core:log(state == "COMPLETE" and "info" or "error", "Farm: " .. detail)
        core:stop("autoFarm", "stopped")
    end
    local function guard()
        if game.GameId ~= Profile.universeId or game.PlaceId ~= spec.placeId or game.PlaceVersion ~= spec.placeVersion then
            return false, "Chỉ cấu hình cho First Sea/build 4633"
        end
        local level = World.resolve(player, Profile.levelPaths[1])
        if not level or not level:IsA("IntValue") or level.Value ~= level.Value or level.Value < spec.minLevel or level.Value > spec.maxLevel then
            return false, "Phạm vi bản này: level 1–9; dừng trước mốc nhiệm vụ tiếp theo",
                level and type(level.Value) == "number" and level.Value > spec.maxLevel and "COMPLETE" or "ERROR"
        end
        if core.config.weapon ~= "Melee" and core.config.weapon ~= "Sword" then return false, "Farm hiện hỗ trợ Melee hoặc Sword" end
        return true
    end
    local function rootOf(model)
        local root = model and model:FindFirstChild(spec.rootName)
        return root and root:IsA("BasePart") and root or nil
    end
    local function fly(root, humanoid, goal, look, now)
        if flightRoot ~= root then
            releaseFlight()
            flightRoot, flightHumanoid, oldRotate = root, humanoid, humanoid.AutoRotate
            local function make(class)
                local item = Instance.new(class)
                self.flightParts[#self.flightParts + 1] = item
                item.Name, item.Parent = "ZGFarm" .. class, root
                return item
            end
            local attachment = make("Attachment")
            positionAlign = make("AlignPosition")
            positionAlign.Mode, positionAlign.Attachment0 = Enum.PositionAlignmentMode.OneAttachment, attachment
            positionAlign.MaxForce, positionAlign.MaxVelocity = spec.maxForce, core.config.flySpeed
            positionAlign.Responsiveness, positionAlign.ApplyAtCenterOfMass = 25, true
            orientationAlign = make("AlignOrientation")
            orientationAlign.Mode, orientationAlign.Attachment0 = Enum.OrientationAlignmentMode.OneAttachment, attachment
            orientationAlign.MaxTorque, orientationAlign.Responsiveness = spec.maxForce, 25
            humanoid.AutoRotate = false
            lastProgress, lastPosition = now, root.Position
        end
        positionAlign.Position, positionAlign.MaxVelocity = goal, core.config.flySpeed
        local flatLook = Vector3.new(look.X, root.Position.Y, look.Z)
        if (flatLook - root.Position).Magnitude > 0.1 then orientationAlign.CFrame = CFrame.lookAt(root.Position, flatLook) end
        local distance = (root.Position - goal).Magnitude
        if distance <= spec.arrivalRadius or not lastPosition or (root.Position - lastPosition).Magnitude >= 1 then
            lastProgress, lastPosition = now, root.Position
        elseif now - lastProgress > spec.flightTimeout then
            stop("Bay không tiến triển; kiểm tra vật cản/quyền điều khiển vật lý")
            return false
        end
        return true, distance
    end

    function self:inspect()
        local remote = World.resolve(replicated, spec.remotePath)
        local result = {quest = quest(), remoteClass = remote and remote.ClassName or "missing", tools = {}, protocolTargetVerified = false}
        local gui = player:FindFirstChildOfClass("PlayerGui")
        local frame = gui and World.resolve(gui, spec.questFrame)
        local title = gui and World.resolve(gui, spec.questTitle)
        result.questFrameClass = frame and frame.ClassName or "missing"
        result.questTitleClass = title and title.ClassName or "missing"
        if title and (title:IsA("TextLabel") or title:IsA("TextButton")) then result.rawQuestTitle = title.Text end
        for _, parent in ipairs({player.Character or false, player:FindFirstChildOfClass("Backpack") or false}) do
            if parent then
                local items = parent:GetChildren()
                for i = 1, math.min(#items, spec.inventoryBudget) do
                    local item = items[i]
                    if item:IsA("Tool") then result.tools[#result.tools + 1] = {name = item.Name, kind = item.ToolTip, enabled = item.Enabled} end
                end
            end
        end
        return result
    end

    function self:enable(enabled)
        if not enabled then
            core:stop("autoFarm", "user"); cleanup()
            self.stats.state, self.stats.detail = "OFF", "Đã tắt"
            return true
        end
        if core.tasks.autoFarm then return true end
        local valid, reason = guard()
        if not valid then return false, reason end
        if not quest() then return false, "Chưa tìm được GUI quest theo cấu hình; gửi báo cáo Farm" end
        local remote = World.resolve(replicated, spec.remotePath)
        if not remote or not remote:IsA("RemoteFunction") then return false, "Thiếu RemoteFunction nhận quest đã cấu hình" end
        self.stats = {state = "STARTING", detail = "Kiểm tra phiên", groupedLocal = 0, attacks = 0, healthDrops = 0, questRequests = 0}
        previousCharacter, seed, center = nil, nil, nil
        nextAttack, lastDamage = 0, core.clock()
        local ok, err = core:start("autoFarm", spec.interval, function(now)
            if activeTool and now >= releaseAt then deactivate() end
            local allowed, errorText, state = guard()
            if not allowed then stop(errorText, state); return end
            local character = player.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            local root = rootOf(character)
            if character ~= previousCharacter then
                cleanup()
                -- Cleanup disarms a stopped session, but this running job resumes after respawn.
                core:set("autoFarm", true)
                previousCharacter = character
                lastDamage = now
            end
            if not root or not humanoid or humanoid.Health <= 0 then
                cancelRequest(); deactivate(); releaseFlight(); releaseMobs()
                self.stats.state, self.stats.detail = "WAIT_CHARACTER", "Chờ nhân vật hồi sinh"
                return
            end
            local q = quest()
            if not q then stop("GUI quest đã thay đổi; gửi báo cáo Farm"); return end
            self.stats.questTitle = q.text
            if q.visible and not q.matching then stop("Đang có quest khác hoặc tiêu đề không khớp; không tự hủy quest"); return end
            local npcs = World.resolve(workspace, spec.npcPath)
            local npc = npcs and npcs:FindFirstChild(spec.npcName)
            local npcRoot = rootOf(npc)
            if not npcRoot then
                releaseMobs(); releaseFlight(); deactivate()
                self.stats.state, self.stats.detail = "WAIT_NPC", "Chờ Bandit Quest Giver tải vào"
                return
            end
            if not q.visible then
                releaseMobs(); deactivate()
                self.stats.state, self.stats.detail = "QUEST", "Đến NPC và chờ xác nhận quest"
                if pending then
                    if pending.done and not pending.ok then stop("Nhận quest lỗi: " .. tostring(pending.result)); return end
                    if now - pending.at > spec.questTimeout then stop("Chưa thấy quest Bandit sau yêu cầu; kiểm tra protocol/GUI"); return end
                    return
                end
                local goal = npcRoot.Position + Vector3.new(0, 2, 5)
                if not fly(root, humanoid, goal, npcRoot.Position, now) then return end
                if (root.Position - npcRoot.Position).Magnitude <= spec.questRadius then
                    self.stats.questRequests = self.stats.questRequests + 1
                    local request, token = {at = now}, self.generation
                    pending = request
                    request.thread = task.defer(function()
                        if pending ~= request or self.generation ~= token then return end
                        local current = World.resolve(replicated, spec.remotePath)
                        local success, value = pcall(function()
                            assert(current and current:IsA("RemoteFunction"), "Quest remote disappeared")
                            return current:InvokeServer(spec.questAction, spec.questId, spec.questIndex)
                        end)
                        if pending == request and self.generation == token then request.done, request.ok, request.result = true, success, value end
                    end)
                end
                return
            end
            if pending then
                self.stats.questConfirmedAfterRequest = true
                cancelRequest(); lastDamage = now
            end
            local tool = toolFor(character)
            if not tool then stop("Không tìm thấy Tool thuộc loại " .. core.config.weapon .. "; xem inventory trong báo cáo Farm"); return end
            if tool.Parent ~= character then humanoid:EquipTool(tool); return end
            local enemies, entries = World.resolve(workspace, spec.enemiesPath), {}
            local children = enemies and enemies:GetChildren() or {}
            self.stats.limited = #children > spec.enemyBudget
            for i = 1, math.min(#children, spec.enemyBudget) do
                local model = children[i]
                local enemyRoot = model:IsA("Model") and rootOf(model)
                local health = model:FindFirstChildOfClass("Humanoid")
                if enemyRoot and health and health.Health > 0 and model.Name == spec.enemyName
                    and (enemyRoot.Position - npcRoot.Position).Magnitude <= spec.zoneRadius then
                    entries[#entries + 1] = {model = model, root = enemyRoot, health = health, position = enemyRoot.Position}
                end
            end
            local current
            for _, entry in ipairs(entries) do if entry.model == seed then current = entry end end
            if not current then
                releaseMobs()
                current = Farm.cluster(entries, core.config.gatherRadius, root.Position)
                if current then seed, center = current.model, current.position; lastDamage = now end
            end
            if not current then
                self.stats.state, self.stats.detail = "PATROL", "Bay qua các vị trí Bandit đã quan sát; chờ quái"
                local point = spec.spawnSamples[patrol]
                local destination = Vector3.new(point[1], point[2] + core.config.flyHeight, point[3])
                local moved, distance = fly(root, humanoid, destination, npcRoot.Position, now)
                if moved and distance <= spec.arrivalRadius then patrol = patrol % #spec.spawnSamples + 1 end
                return
            end
            local wanted, grouped = {}, 0
            for _, entry in ipairs(entries) do
                if (entry.position - center).Magnitude <= core.config.gatherRadius and grouped < spec.groupBudget and not entry.root.Anchored then
                    local edit = self.edits[entry.model]
                    if not edit or edit.root ~= entry.root then
                        restore(entry.model)
                        edit = {root = entry.root, size = entry.root.Size, collide = entry.root.CanCollide, health = entry.health.Health}
                        self.edits[entry.model] = edit
                    end
                    if entry.health.Health < edit.health then
                        self.stats.healthDrops = self.stats.healthDrops + 1; lastDamage = now
                    end
                    edit.health = entry.health.Health
                    local size = core.config.hitboxSize
                    entry.root.Size, entry.root.CanCollide = Vector3.new(size, size, size), false
                    local offset = Vector3.new((grouped % 3 - 1) * 0.6, 0, (math.floor(grouped / 3) % 3 - 1) * 0.6)
                    entry.root.CFrame = CFrame.new(center + offset)
                    entry.root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    wanted[entry.model], grouped = true, grouped + 1
                end
            end
            local stale = {}
            for model in pairs(self.edits) do if not wanted[model] then stale[#stale + 1] = model end end
            for _, model in ipairs(stale) do restore(model) end
            self.stats.groupedLocal, self.stats.target = grouped, spec.enemyName
            self.stats.state, self.stats.detail = "GATHER", "Gom/đổi hitbox cục bộ; chờ quan sát máu giảm"
            if self.stats.healthDrops > 0 then self.stats.detail = "Đã quan sát máu giảm; tiếp tục theo dõi quest" end
            local goal = center + Vector3.new(0, core.config.flyHeight, 0)
            local moved, distance = fly(root, humanoid, goal, center, now)
            if not moved then return end
            if grouped > 0 and distance <= spec.arrivalRadius and now >= nextAttack then
                if tool.Enabled == false then self.stats.detail = "Tool đang bị vô hiệu hóa"; return end
                if not attackStarted then attackStarted, lastDamage = now, now end
                tool:Activate()
                activeTool, releaseAt, nextAttack = tool, now + spec.attackPulse, now + spec.attackInterval
                self.stats.attacks = self.stats.attacks + 1
                self.stats.state = "ATTACK"
            end
            if attackStarted and now - lastDamage > spec.damageTimeout then
                stop("Không quan sát thấy máu quái giảm; cần đối chiếu cơ chế đánh/gom trên build này")
            end
        end, function(reason)
            cleanup()
            if reason == "error" then self.stats.state, self.stats.detail = "ERROR", "Lỗi runtime farm; xem nhật ký"
            elseif self.stats.state ~= "ERROR" and self.stats.state ~= "COMPLETE" then self.stats.state, self.stats.detail = "OFF", "Đã tắt" end
        end)
        if ok then core:set("autoFarm", true) end
        return ok, err
    end
    function self:releaseCharacter()
        cancelRequest(); deactivate(); releaseFlight(); releaseMobs()
        previousCharacter = nil
    end
    return self
end

return Farm
