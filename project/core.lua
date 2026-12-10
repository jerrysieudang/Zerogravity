-- Pure Lua core. Roblox and executor services are supplied by the client adapter.
local Core = {}
Core.__index = Core
Core.VERSION = "0.4.0"
Core.SCHEMA = 1
Core.DEFAULTS = {
    monitor = true, chestESP = false, autoFarm = false, flyHeight = 12, flySpeed = 45, gatherRadius = 100, hitboxSize = 40, weapon = "Melee", radius = 30, distance = 500,
}
local preferences = {"monitor", "chestESP", "autoFarm", "flyHeight", "flySpeed", "gatherRadius", "hitboxSize", "weapon", "radius", "distance"}

local function copy(source)
    local result = {}
    for key, value in pairs(source) do result[key] = value end
    return result
end

local function normalize(key, value)
    if key == "monitor" or key == "chestESP" or key == "autoFarm" then
        if type(value) == "boolean" then return value end
    elseif key == "weapon" then
        if value == "Melee" or value == "Sword" or value == "Blox Fruit" then return value end
    elseif key == "flyHeight" or key == "flySpeed" or key == "gatherRadius" or key == "hitboxSize" then
        if type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge then
            local limits = {flyHeight = {6,25,1}, flySpeed = {10,80,5}, gatherRadius = {25,200,25}, hitboxSize = {12,60,2}}
            local range = limits[key]
            local value = range[1] + math.floor((value-range[1])/range[3]+0.5)*range[3]
            return math.max(range[1],math.min(range[2],value))
        end
    elseif key == "radius" or key == "distance" then
        if type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge then
            local minimum, maximum, step = 5, 100, 5
            if key == "distance" then minimum, maximum, step = 100, 2000, 100 end
            local snapped = minimum + math.floor((value - minimum) / step + 0.5) * step
            return math.max(minimum, math.min(maximum, snapped))
        end
    end
    return nil
end

function Core.cleanConfig(input)
    if type(input) ~= "table" then return nil, "Configuration must be an object" end
    if input.schemaVersion ~= nil and input.schemaVersion ~= Core.SCHEMA then
        return nil, "Unsupported configuration schema"
    end
    local values = input
    if input.values ~= nil then values = input.values end
    if type(values) ~= "table" then return nil, "Configuration values must be an object" end
    local result = copy(Core.DEFAULTS)
    for _, key in ipairs(preferences) do
        local value = normalize(key, values[key])
        if value ~= nil then result[key] = value end
    end
    return result
end

function Core.new(clock, config)
    local self = setmetatable({}, Core)
    self.clock = clock or os.clock
    self.config = Core.cleanConfig(config or {})
    assert(self.config, "Invalid configuration")
    self.tasks = {}
    self.logs = {}
    self.destroyed = false
    self.stopping = false
    self.dirty = false
    self.lastChanged = self.clock()
    return self
end

function Core:log(level, message)
    self.logs[#self.logs + 1] = {time = self.clock(), level = level, message = tostring(message)}
    if #self.logs > 60 then table.remove(self.logs, 1) end
end

function Core:set(key, value)
    if self.destroyed then return false, "Session is closed" end
    local valid = normalize(key, value)
    if valid == nil then return false, "Unknown preference or invalid value" end
    if self.config[key] ~= valid then
        self.config[key] = valid
        self.dirty = true
        self.lastChanged = self.clock()
    end
    return true
end

function Core:reset()
    if self.destroyed then return end
    self.config = copy(Core.DEFAULTS)
    self.dirty = true
    self.lastChanged = self.clock()
end

function Core:stop(name, reason)
    local job = self.tasks[name]
    if not job then return false end
    self.tasks[name] = nil
    job.status = "stopped"
    if job.cleanup then
        local ok, err = pcall(job.cleanup, reason or "stopped")
        if not ok then self:log("error", name .. " cleanup: " .. tostring(err)) end
    end
    return true
end

function Core:start(name, interval, step, cleanup)
    if self.destroyed or self.stopping then return false, "Session is stopping" end
    if type(name) ~= "string" or type(step) ~= "function" or (cleanup ~= nil and type(cleanup) ~= "function") or type(interval) ~= "number" or interval <= 0 or interval ~= interval or interval == math.huge then
        return false, "Invalid task definition"
    end
    if self.tasks[name] then return false, "Task already running" end
    self.tasks[name] = {
        interval = interval, step = step, cleanup = cleanup,
        nextAt = self.clock(), status = "waiting", ticks = 0,
    }
    return true
end

function Core:count()
    local count = 0
    for _ in pairs(self.tasks) do count = count + 1 end
    return count
end

function Core:step()
    if self.destroyed or self.stepping then return end
    self.stepping = true
    local now = self.clock()
    local snapshot = {}
    for name, job in pairs(self.tasks) do snapshot[#snapshot + 1] = {name = name, job = job} end
    table.sort(snapshot, function(a, b) return a.name < b.name end)
    for _, entry in ipairs(snapshot) do
        local name, job = entry.name, entry.job
        if self.tasks[name] == job and now >= job.nextAt then
            job.nextAt = now + job.interval
            job.status = "running"
            -- Steps must be short and non-yielding. Long operations use multiple steps.
            local ok, err = pcall(job.step, now)
            if self.tasks[name] == job then
                if ok then
                    job.status = "waiting"
                    job.ticks = job.ticks + 1
                else
                    self:log("error", name .. ": " .. tostring(err))
                    self:stop(name, "error")
                end
            end
        end
    end
    self.stepping = false
end

function Core:stopAll(reason)
    if self.stopping then return end
    self.stopping = true
    local names = {}
    for name in pairs(self.tasks) do names[#names + 1] = name end
    for _, name in ipairs(names) do self:stop(name, reason or "Stop All") end
    self.stopping = false
end

function Core:destroy()
    if self.destroyed then return end
    self.destroyed = true
    self:stopAll("destroy")
end

-- File adapter methods must report failure by throwing, like common executor APIs.
function Core.newStore(io, encode, decode)
    local store = {blocked = false, status = "Chỉ lưu trong phiên", path = "Zerogravity/config.json"}
    local function read(path)
        if type(io.read) ~= "function" then return nil end
        local ok, value = pcall(io.read, path)
        if ok and type(value) == "string" then return value end
        return nil
    end
    local function parse(raw)
        if not raw then return nil end
        local ok, data = pcall(decode, raw)
        if not ok then return nil end
        return Core.cleanConfig(data)
    end
    function store:load()
        local raw = read(self.path)
        if not raw then
            self.status = type(io.read) == "function" and "Chưa có cấu hình đã lưu" or "Chỉ lưu trong phiên"
            return copy(Core.DEFAULTS)
        end
        local ok, data = pcall(decode, raw)
        if ok and type(data) == "table" and data.schemaVersion ~= nil and data.schemaVersion ~= Core.SCHEMA then
            self.blocked = true
            self.status = "Schema khác phiên bản · cần đặt lại để ghi"
            return copy(Core.DEFAULTS)
        end
        local config = parse(raw)
        if config then self.status = "Đã tải cấu hình"; return config end
        local backup = parse(read(self.path .. ".bak"))
        if backup then self.status = "Đã khôi phục từ bản dự phòng"; return backup end
        self.blocked = true
        self.status = "Cấu hình lỗi · cần đặt lại để ghi"
        return copy(Core.DEFAULTS)
    end
    function store:save(config, force)
        if self.blocked and not force then return false, self.status end
        if type(io.write) ~= "function" or type(io.read) ~= "function" then
            self.status = "Chỉ lưu trong phiên · thiếu API đọc/ghi tệp"
            return false, self.status
        end
        local valid, validationError = Core.cleanConfig(config)
        if not valid then return false, validationError end
        local ok, err = pcall(function()
            if io.ensureFolder then io.ensureFolder("Zerogravity") end
            local raw = encode({schemaVersion = Core.SCHEMA, values = valid})
            local pending = self.path .. ".pending"
            io.write(pending, raw)
            assert(read(pending) == raw and parse(raw), "Pending configuration verification failed")
            local previous = read(self.path)
            if previous and parse(previous) then
                io.write(self.path .. ".bak", previous)
                assert(read(self.path .. ".bak") == previous, "Backup verification failed")
            end
            io.write(self.path, raw)
            assert(read(self.path) == raw, "Configuration verification failed")
        end)
        if not ok then
            self.status = "Lưu cấu hình thất bại"
            return false, tostring(err)
        end
        self.blocked = false
        self.status = "Đã lưu cấu hình"
        return true
    end
    return store
end

return Core
