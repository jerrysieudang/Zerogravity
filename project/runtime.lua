-- Client adapter. All game-specific candidates live in Profile.
local Runtime = {}
local Http = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")
local Replicated = game:GetService("ReplicatedStorage")
local clipboard = type(setclipboard) == "function" and setclipboard or nil
local fileRead = type(readfile) == "function" and readfile or nil
local fileWrite = type(writefile) == "function" and writefile or nil
local fileMkdir = type(makefolder) == "function" and makefolder or nil
local fileIsFolder = type(isfolder) == "function" and isfolder or nil
Runtime.capabilities = {
    readfile = fileRead ~= nil, writefile = fileWrite ~= nil,
    makefolder = fileMkdir ~= nil, clipboard = clipboard ~= nil,
    loadstring = type(loadstring) == "function",
}
Runtime.store = Core.newStore({
    read = fileRead, write = fileWrite,
    ensureFolder = function(path)
        if fileIsFolder and fileIsFolder(path) then return end
        if fileMkdir then
            local ok, err = pcall(fileMkdir, path)
            if not ok and not (fileIsFolder and fileIsFolder(path)) then error(err) end
        end
    end,
}, function(value) return Http:JSONEncode(value) end, function(raw) return Http:JSONDecode(raw) end)

function Runtime.new(player)
    local self = {player = player, snapshot = {}, candidates = {}, lastExport = "", samples = {}}
    Boot.mark("CONFIG_LOAD")
    self.core = Core.new(os.clock, Runtime.store:load())
    Boot.mark("CONFIG_READY")
    self.core:log("info", "Zerogravity " .. Core.VERSION .. " started")
    self.core:log("info", Runtime.store.status)
    self.core:set("autoFarm", false)
    self.farm = Farm.new(self.core, player, Workspace, Replicated)

    function self:sample()
        local snapshot = {
            hubVersion = Core.VERSION, sourceStatus = Profile.sourceStatus,
            targetVerified = false, timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
            capabilities = Runtime.capabilities, gameLoaded = game:IsLoaded(),
        }
        for _, property in ipairs({"GameId", "PlaceId", "PlaceVersion"}) do
            local ok, value = pcall(function() return game[property] end)
            snapshot[property] = ok and value or "unavailable"
        end
        snapshot.environmentPreviouslyObserved = snapshot.PlaceId == Profile.observedEnvironment.placeId
            and snapshot.PlaceVersion == Profile.observedEnvironment.placeVersion
        snapshot.targetGame = snapshot.GameId == Profile.universeId
        snapshot.seaCandidate = snapshot.targetGame and Profile.placeToSea[snapshot.PlaceId] or nil
        snapshot.executor = "Không có API nhận diện"
        if type(identifyexecutor) == "function" then
            local ok, name, revision = pcall(identifyexecutor)
            if ok then snapshot.executor = tostring(name) .. (revision and (" " .. tostring(revision)) or "") end
        end
        if type(version) == "function" then
            local ok, value = pcall(version)
            if ok then snapshot.robloxVersion = tostring(value) end
        end
        local levelCandidates = {}
        if snapshot.targetGame then
            for _, path in ipairs(Profile.levelPaths) do
                local object = player
                for _, name in ipairs(path) do object = object and object:FindFirstChild(name) end
                if object and (object:IsA("IntValue") or object:IsA("NumberValue")) then
                    local value = object.Value
                    if type(value) == "number" and value == value and value >= 1 and value < math.huge then
                        levelCandidates[#levelCandidates + 1] = {path = table.concat(path, "."), value = value}
                    end
                end
            end
        end
        snapshot.levelCandidates = levelCandidates
        if #levelCandidates == 1 then snapshot.levelCandidate = levelCandidates[1].value end
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        snapshot.characterReady = humanoid ~= nil and humanoid.Health > 0
        if Workspace.CurrentCamera then
            local size = Workspace.CurrentCamera.ViewportSize
            snapshot.viewport = {width = size.X, height = size.Y}
        end
        local total = 0
        for _, delta in ipairs(self.samples) do total = total + delta end
        snapshot.fpsEstimate = total > 0 and math.floor(#self.samples / total + 0.5) or nil
        self.snapshot = snapshot
        return snapshot
    end

    function self:monitor(enabled)
        self.core:set("monitor", enabled)
        if not enabled then self.core:stop("environment", "user"); return end
        if not self.core.tasks.environment then
            self.core:start("environment", 2, function() self:sample() end)
        end
    end

    function self:save(force)
        local ok, err = Runtime.store:save(self.core.config, force)
        self.core.dirty = false
        self.core:log(ok and "info" or "error", ok and Runtime.store.status or err)
        return ok, err
    end

    function self:attachVisuals(parent)
        self.esp = World.newESP(self.core, parent, Workspace)
        if self.core.config.chestESP then self:chestESP(true) end
    end

    function self:chestESP(enabled)
        if enabled and not self:sample().targetGame then return false, "Cần mở Blox Fruits" end
        if not self.esp then return false, "Giao diện chưa sẵn sàng" end
        local ok, err = self.esp:enable(enabled)
        if not ok then self.core:log("error", tostring(err)) end
        return ok, err
    end

    function self:autoFarm(enabled)
        local ok, err = self.farm:enable(enabled)
        if not ok then
            self.farm.stats.state, self.farm.stats.detail = "ERROR", tostring(err)
            self.core:log("error", tostring(err))
        end
        return ok, err
    end

    function self:scan()
        if self.core.tasks.discovery then return false, "Đang quét dữ liệu" end
        if not self:sample().targetGame then return false, "Cần mở Blox Fruits để quét dữ liệu" end
        local queue, head = {}, 1
        self.candidates = {}
        self.discovery = {status = "Đang quét", visited = 0, scope = "targeted", missingRoots = {}, truncated = false}
        for _, spec in ipairs(Profile.world.discoveryRoots) do
            local root = World.resolve(Workspace, spec.path)
            if root then
                queue[#queue + 1] = {object = root, category = "container"}
                local children = root:GetChildren()
                local limit = math.min(#children, Profile.world.objectBudget)
                if #children > limit then self.discovery.truncated = true end
                for index = 1, limit do
                    local object = children[index]
                    if object:IsA("Model") or (spec.category == "spawn" and (object:IsA("BasePart") or object:IsA("Attachment"))) then
                        queue[#queue + 1] = {object = object, category = spec.category}
                    end
                end
            else
                self.discovery.missingRoots[#self.discovery.missingRoots + 1] = table.concat(spec.path, ".")
            end
        end
        return self.core:start("discovery", 0.05, function()
            local processed = 0
            while head <= #queue and processed < 20 do
                local entry = queue[head]
                head, processed = head + 1, processed + 1
                if entry.object.Parent then
                    self.candidates[#self.candidates + 1] = World.describe(entry.object, entry.category)
                end
            end
            self.discovery.visited = head - 1
            if head > #queue then
                self.discovery.status = self.discovery.truncated and "Đã đạt giới hạn phạm vi mục tiêu" or "Hoàn tất phạm vi mục tiêu"
                self.core:log("info", "Targeted discovery visited " .. self.discovery.visited .. ", candidates " .. #self.candidates)
                self.core:stop("discovery", "complete")
            end
        end, function(reason)
            if reason ~= "complete" then self.discovery.status = "Đã dừng" end
        end)
    end

    function self:report()
        local snapshot = self:sample()
        local taskStates = {}
        for name, job in pairs(self.core.tasks) do
            taskStates[name] = {status = job.status, ticks = job.ticks}
        end
        local ok, raw = pcall(function()
            return Http:JSONEncode({
                environment = snapshot, storage = Runtime.store.status,
                tasks = taskStates, logs = self.core.logs,
                discovery = self.discovery or {status = "Chưa quét"},
                candidates = self.candidates,
                visuals = self.esp and self.esp.stats or {status = "Chưa sẵn sàng"},
                farm = {status = self.farm.stats, inputs = self.farm:inspect()},
            })
        end)
        self.lastExport = ok and raw or ("Không tạo được JSON: " .. tostring(raw))
        return self.lastExport
    end

    function self:export()
        local raw = self:report()
        if clipboard then
            local ok, err = pcall(clipboard, raw)
            if ok then return true, "Đã chép báo cáo" end
            self.core:log("error", "Clipboard: " .. tostring(err))
        end
        return false, "Có thể chọn và chép nội dung bên dưới"
    end

    function self:stopAll()
        self.core:stopAll("Stop All")
        self.core:set("monitor", false)
        self.core:set("chestESP", false)
        self.core:set("autoFarm", false)
        self.core:log("info", "Stop All completed")
    end

    function self:tick(delta)
        if self.core.destroyed then return end
        if type(delta) == "number" and delta > 0 and delta < 10 then
            self.samples[#self.samples + 1] = delta
            if #self.samples > 120 then table.remove(self.samples, 1) end
        end
        self.core:step()
        if self.core.dirty and os.clock() - self.core.lastChanged >= 1 then self:save(false) end
    end

    function self:destroy()
        if self.core.destroyed then return end
        self.farm:enable(false)
        self.core:destroy()
        if self.core.dirty then self:save(false) end
    end

    Boot.mark("ENVIRONMENT_READ")
    self:sample()
    self:monitor(self.core.config.monitor)
    return self
end

return Runtime
