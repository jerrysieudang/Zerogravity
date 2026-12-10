return function(Core)
    local count = 0
    local function check(condition, message)
        assert(condition, message)
        count = count + 1
    end
    local config = assert(Core.cleanConfig({weapon = "Invalid", radius = 999, distance = 151, monitor = false, token = "ignored"}))
    check(config.weapon == "Melee", "Invalid enum must use default")
    check(config.radius == 100 and config.distance == 200, "Numbers must be clamped and snapped")
    check(config.monitor == false and config.token == nil, "False must survive and unknown fields must be discarded")
    check(config.chestESP == false, "Legacy configuration must leave new features disabled")
    check(Core.cleanConfig({chestESP = true}).chestESP, "ESP preference must load true")
    check(not Core.cleanConfig({chestESP = "true"}).chestESP, "ESP preference must reject a string boolean")
    check(not Core.cleanConfig({autoFarm="true"}).autoFarm,"Farm state must reject string booleans")
    local flight=Core.cleanConfig({flyHeight=999,flySpeed=-1,gatherRadius=0,hitboxSize=math.huge})
    check(flight.flyHeight==25 and flight.flySpeed==10 and flight.gatherRadius==25,"Flight and gathering controls must remain bounded")
    check(flight.hitboxSize==40,"Non-finite hitbox size must not reach the physics adapter")
    check(Core.cleanConfig({schemaVersion = 99}) == nil, "Future schemas must be rejected")
    check(Core.cleanConfig({values = false}) == nil, "Malformed values must be rejected")
    check(Core.cleanConfig(false) == nil, "Non-object config must be rejected")
    check(Core.cleanConfig({radius = 0 / 0}).radius == 30, "NaN must use default")
    check(Core.cleanConfig({distance = math.huge}).distance == 500, "Infinity must use default")
    local now, runs, cleaned = 0, 0, 0
    local core = Core.new(function() return now end)
    check(core:set("weapon", "Sword") and core.config.weapon == "Sword", "Setter must update state")
    check(not core:set("weapon", "invalid") and core.config.weapon == "Sword", "Setter must reject invalid state")
    check(not core:set("newKey", true), "Setter must reject unknown preferences")
    check(core:start("worker", 1, function() runs = runs + 1 end, function() cleaned = cleaned + 1 end), "Worker must start")
    check(not core:start("worker", 1, function() end), "Duplicate worker must be rejected")
    check(not core:start("bad", 0, function() end), "Zero interval must be rejected")
    check(not core:start("bad", 0 / 0, function() end), "NaN interval must be rejected")
    core:step()
    check(runs == 1, "Worker must run at the next step")
    core:step()
    check(runs == 1, "Worker must respect interval")
    now = 50
    core:step()
    check(runs == 2, "Missed time must not cause catch-up bursts")
    check(core:stop("worker") and cleaned == 1, "Stop must clean once")
    check(not core:stop("worker") and cleaned == 1, "Repeated stop must be idempotent")
    core:step()
    check(runs == 2, "Stopped worker must never run again")
    core:start("failure", 1, function() error("expected failure") end, function() cleaned = cleaned + 1 end)
    core:step()
    check(core:count() == 0 and cleaned == 2, "Failure must stop and clean worker")
    check(core.logs[#core.logs].message:find("expected failure", 1, true), "Failure must be logged")
    local restarted = true
    core:start("resurrect", 1, function() end, function()
        restarted = core:start("resurrect", 1, function() end)
    end)
    core:stopAll()
    check(not restarted and core:count() == 0, "Cleanup must not restart during Stop All")
    core:start("selfstop", 1, function() core:stop("selfstop") end)
    core:step()
    check(core:count() == 0, "Worker may stop itself")
    core:start("reentrant", 1, function() core:step(); runs = runs + 1 end)
    core:step()
    check(runs == 3, "Reentrant scheduler calls must be ignored")
    for index = 1, 100 do core:log("info", index) end
    check(#core.logs == 60 and core.logs[1].message == "41", "Log buffer must be bounded")
    core:reset()
    check(core.config.weapon == "Melee" and core.dirty, "Reset must restore defaults")
    core:destroy()
    core:destroy()
    check(core:count() == 0 and core.destroyed, "Destroy must be idempotent")
    check(not core:start("late", 1, function() end), "Destroyed core must reject start")
    check(not core:set("monitor", true), "Destroyed core must reject state changes")

    local encoded, sequence = {}, 0
    local function clone(value)
        if type(value) ~= "table" then return value end
        local result = {}
        for key, item in pairs(value) do result[key] = clone(item) end
        return result
    end
    local function encode(value)
        sequence = sequence + 1
        local raw = "encoded-" .. sequence
        encoded[raw] = clone(value)
        return raw
    end
    local function decode(raw)
        assert(encoded[raw], "corrupt fixture")
        return clone(encoded[raw])
    end
    local files, fail = {}, nil
    local io = {
        read = function(path) assert(files[path], "missing"); return files[path] end,
        write = function(path, raw) assert(path ~= fail, "write failed"); files[path] = raw end,
    }
    local store = Core.newStore(io, encode, decode)
    local loaded = store:load()
    check(loaded.weapon == "Melee", "Missing config must use defaults")
    loaded.weapon = "Sword"
    check(store:save(loaded), "Config must save")
    check(Core.newStore(io, encode, decode):load().weapon == "Sword", "Saved config must load")
    loaded.weapon = "Blox Fruit"
    check(store:save(loaded), "Second save must succeed")
    check(files[store.path .. ".bak"] ~= nil, "Second save must preserve backup")
    files[store.path] = "corrupt"
    local recovered = Core.newStore(io, encode, decode)
    check(recovered:load().weapon == "Sword", "Corrupt config must recover from backup")
    check(recovered:save(loaded), "Recovered config must be repairable")
    files[store.path] = encode({schemaVersion = 99})
    local future = Core.newStore(io, encode, decode)
    future:load()
    check(future.blocked and not future:save(loaded), "Future schema must not be overwritten automatically")
    check(future:save(loaded, true), "Explicit reset may replace future schema")
    files[store.path], files[store.path .. ".bak"] = "broken", nil
    local broken = Core.newStore(io, encode, decode)
    broken:load()
    check(broken.blocked and not broken:save(loaded), "Unrecoverable corruption must block automatic overwrite")
    check(broken:save(loaded, true), "Explicit reset must repair corruption")
    fail = store.path .. ".pending"
    local previous = files[store.path]
    check(not store:save(Core.DEFAULTS) and files[store.path] == previous, "Pending failure must preserve canonical config")
    fail = store.path
    check(not store:save(Core.DEFAULTS), "Canonical write failure must be reported")
    check(files[store.path .. ".bak"] == previous, "Canonical failure must retain last good backup")
    local memoryOnly = Core.newStore({}, encode, decode)
    check(memoryOnly:load().monitor and not memoryOnly:save(loaded), "Absent file API must degrade to session-only preferences")
    print("Core regression checks passed: " .. count)
    return count
end
