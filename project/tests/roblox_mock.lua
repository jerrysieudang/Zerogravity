-- Test fixture only. It does not simulate Roblox rendering, replication or Delta.
local signalList = {}
local function signal()
    local result = {connections = {}}
    function result:Connect(callback)
        local connection = {Connected = true, callback = callback}
        function connection:Disconnect() self.Connected = false end
        self.connections[#self.connections + 1] = connection
        return connection
    end
    function result:Fire(...)
        local snapshot = {}
        for _, connection in ipairs(self.connections) do snapshot[#snapshot + 1] = connection end
        for _, connection in ipairs(snapshot) do
            if connection.Connected then connection.callback(...) end
        end
    end
    function result:Count()
        local result = 0
        for _, connection in ipairs(self.connections) do if connection.Connected then result = result + 1 end end
        return result
    end
    signalList[#signalList + 1] = result
    return result
end
local vectorMeta = {__sub = function(a, b) return setmetatable({X = a.X - b.X, Y = a.Y - b.Y}, getmetatable(a)) end}
Vector2 = {new = function(x, y) return setmetatable({X = x, Y = y}, vectorMeta) end}
Vector2.zero = Vector2.new(0, 0)
local vector3Meta = {}
vector3Meta.__add = function(a,b) return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
vector3Meta.__mul = function(a,b) return Vector3.new(a.X*b,a.Y*b,a.Z*b) end
vector3Meta.__sub = function(a, b) return Vector3.new(a.X-b.X, a.Y-b.Y, a.Z-b.Z) end
vector3Meta.__index = function(a, key) if key == "Magnitude" then return math.sqrt(a.X*a.X+a.Y*a.Y+a.Z*a.Z) end end
Vector3 = {new = function(x, y, z) return setmetatable({X=x, Y=y, Z=z}, vector3Meta) end}
CFrame = {new = function(x,y,z)
    local p = type(x)=="table" and x or Vector3.new(x or 0,y or 0,z or 0)
    return {Position=p}
end, lookAt = function(position, target) return {Position=position, Target=target} end}
UDim = {new = function(scale, offset) return {Scale = scale, Offset = offset} end}
UDim2 = {new = function(x, xo, y, yo) return {X = UDim.new(x or 0, xo or 0), Y = UDim.new(y or 0, yo or 0)} end}
UDim2.fromOffset = function(x, y) return UDim2.new(0, x, 0, y) end
UDim2.fromScale = function(x, y) return UDim2.new(x, 0, y, 0) end
Color3 = {fromRGB = function(r, g, b) return {R = r, G = g, B = b} end}
Enum = setmetatable({}, {__index = function(t, name)
    local group = setmetatable({}, {__index = function(items, value) rawset(items, value, name .. "." .. value); return items[value] end})
    rawset(t, name, group)
    return group
end})
math.clamp = function(value, low, high) return math.max(low, math.min(high, value)) end
table.find = function(items, value) for index, item in ipairs(items) do if item == value then return index end end end
local methods = {}
local guiClasses = {Frame = true, ScrollingFrame = true, TextLabel = true, TextButton = true, TextBox = true}
local events = {Activated = true, InputBegan = true, InputChanged = true, InputEnded = true, Destroying = true, CharacterAdded = true, CharacterRemoving = true}
local meta = {}
function meta.__index(self, key)
    if methods[key] then return methods[key] end
    if events[key] then
        local event = self._events[key]
        if not event then event = signal(); self._events[key] = event end
        return event
    end
    if key == "AbsoluteSize" then
        if self.Name == "SafeArea" then return Vector2.new(1280, 720) end
        local size = self.Size or UDim2.fromOffset(100, 100)
        return Vector2.new(size.X.Offset > 0 and size.X.Offset or 400, size.Y.Offset > 0 and size.Y.Offset or 200)
    end
    if key == "AbsolutePosition" then return Vector2.zero end
    for _, child in ipairs(self._children) do if child.Name == key then return child end end
end
function meta.__newindex(self, key, value)
    if key == "Parent" then
        local previous = rawget(self, "_parent")
        if previous then
            for index, child in ipairs(previous._children) do if child == self then table.remove(previous._children, index); break end end
        end
        rawset(self, "_parent", value)
        if value then value._children[#value._children + 1] = self end
        return
    end
    rawset(self, key, value)
end
local innerIndex = meta.__index
meta.__index = function(self,key)
    if key=="CFrame" then return rawget(self,"_cframe") or CFrame.new(rawget(self,"Position") or Vector3.new(0,0,0)) end
    return innerIndex(self,key)
end
local oldNewIndex=meta.__newindex
meta.__newindex=function(self,key,value)
    if key=="CFrame" then rawset(self,"_cframe",value);rawset(self,"Position",value.Position);return end
    return oldNewIndex(self,key,value)
end
local oldIndex = meta.__index
meta.__index = function(self, key) if key == "Parent" then return rawget(self, "_parent") end; return oldIndex(self, key) end
Instance = {new = function(class)
    local item=setmetatable({ClassName = class, Name = class, _children = {}, _events = {}, _properties = {}}, meta)
    if class=="Part" or class=="MeshPart" then
        item.Position,item.Size,item.CanCollide,item.Anchored=Vector3.new(0,0,0),Vector3.new(2,2,1),true,false
        item.AssemblyLinearVelocity=Vector3.new(0,0,0)
    elseif class=="Humanoid" then item.AutoRotate,item.Health,item.MaxHealth=true,100,100
    elseif class=="Tool" then item.Enabled=true end
    return item
end}
function methods:GetChildren()
    local copy = {}
    for _, child in ipairs(self._children) do copy[#copy + 1] = child end
    return copy
end
function methods:FindFirstChild(name) for _, child in ipairs(self._children) do if child.Name == name then return child end end end
function methods:WaitForChild(name) return self:FindFirstChild(name) end
function methods:FindFirstChildOfClass(class) for _, child in ipairs(self._children) do if child.ClassName == class then return child end end end
function methods:IsA(class) return self.ClassName == class or (class == "BasePart" and (self.ClassName == "Part" or self.ClassName == "MeshPart")) or (class == "GuiObject" and guiClasses[self.ClassName]) or false end
function methods:GetPropertyChangedSignal(name)
    if not self._properties[name] then self._properties[name] = signal() end
    return self._properties[name]
end
function methods:IsDescendantOf(parent)
    local item = self.Parent
    while item do if item == parent then return true end; item = item.Parent end
    return false
end
function methods:GetFullName() return self.Parent and (self.Parent:GetFullName() .. "." .. self.Name) or self.Name end
function methods:Destroy()
    if self._destroyed then return end
    self._destroyed = true
    self.Destroying:Fire()
    for _, child in ipairs(self:GetChildren()) do child:Destroy() end
    for _, event in pairs(self._events) do for _, connection in ipairs(event.connections) do connection:Disconnect() end end
    for _, event in pairs(self._properties) do for _, connection in ipairs(event.connections) do connection:Disconnect() end end
    self.Parent = nil
end
local function object(class, name, parent)
    local item = Instance.new(class)
    item.Name, item.Parent = name, parent
    return item
end
function methods:EquipTool(tool) tool.Parent=self.Parent end
function methods:Activate() self.activations=(self.activations or 0)+1; if self.OnActivate then self.OnActivate() end end
function methods:Deactivate() self.deactivations=(self.deactivations or 0)+1 end
function methods:InvokeServer(...) assert(self.OnInvoke,"No mock server callback"); return self.OnInvoke(...) end
local player = object("Player", "TestPlayer")
local gui = object("PlayerGui", "PlayerGui", player)
local data = object("Folder", "Data", player)
object("IntValue", "Level", data).Value = 35
player.Character = object("Model", "Character")
object("Humanoid", "Humanoid", player.Character).Health = 100
object("Part", "HumanoidRootPart", player.Character)
object("Backpack", "Backpack", player)
local workspace = object("Workspace", "Workspace")
workspace.CurrentCamera = {ViewportSize = Vector2.new(1280, 720), CFrame = {Position = Vector3.new(0,0,0)}}
local chests = object("Folder", "ChestModels", workspace)
local chest = object("Model", "SilverChest", chests)
chest.PrimaryPart = object("Part", "Body", chest)
chest.PrimaryPart.Position = Vector3.new(10,0,0)
object("Animation", "ChestIdle", chest)
local map = object("Folder", "Map", workspace)
object("MeshPart", "Meshes/Bloxfruits_Pirate7", map).Position = Vector3.new(0,0,0)
local npcs = object("Folder", "NPCs", workspace)
object("Model", "Blox Fruit Dealer", npcs)
object("Folder", "Enemies", workspace)
local heartbeat = signal()
local serialized, serial = {}, 0
local http = {}
function http:JSONEncode(value)
    serial = serial + 1
    local raw = '{"mock":true,"id":' .. serial .. '}'
    serialized[raw] = value
    return raw
end
function http:JSONDecode(raw) assert(serialized[raw], "unknown mock JSON"); return serialized[raw] end
local services = {
    Players = {LocalPlayer = player}, UserInputService = {InputChanged = signal(), InputEnded = signal()},
    HttpService = http, RunService = {Heartbeat = heartbeat}, Workspace = workspace, ReplicatedStorage = object("ReplicatedStorage", "ReplicatedStorage"),
}
game = {GameId = 994732206, PlaceId = 2753915549, PlaceVersion = 999}
function game:GetService(name) return assert(services[name], "Unknown mock service " .. name) end
function game:IsLoaded() return true end
local clock = 0
local delayed = {}
local controls = {queueDeferred=false, deferred={}}
task = {
    defer = function(callback)
        local token={callback=callback}
        if controls.queueDeferred then controls.deferred[#controls.deferred+1]=token else callback() end
        return token
    end,
    cancel = function(token) token.cancelled=true end,
    delay = function(duration, callback) delayed[#delayed + 1] = {at = clock + duration, callback = callback} end,
}
os.clock = function() return clock end
warn = function() end
local function findButton(parent, text)
    if parent.ClassName == "TextButton" and parent.Text == text then return parent end
    for _, child in ipairs(parent:GetChildren()) do
        local found = findButton(child, text)
        if found then return found end
    end
end
return {
    controls = controls, object = object, chest = chest, player = player, gui = gui, heartbeat = heartbeat, services = services,
    findButton = findButton,
    advance = function(delta)
        clock = clock + delta
        local deferred=controls.deferred;controls.deferred={}
        for _,token in ipairs(deferred) do if not token.cancelled then token.callback() end end
        local character=player.Character
        local root=character and character:FindFirstChild("HumanoidRootPart")
        if root and not controls.freezeFlight then
            for _,item in ipairs(root:GetChildren()) do
                if item:IsA("AlignPosition") and item.Position then root.CFrame=CFrame.new(item.Position) end
            end
        end
        heartbeat:Fire(delta)
        local pending = delayed
        delayed = {}
        for _, job in ipairs(pending) do
            if clock >= job.at then job.callback() else delayed[#delayed + 1] = job end
        end
    end,
}
