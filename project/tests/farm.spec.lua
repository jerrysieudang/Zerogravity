-- Simulated quest server, tool damage and flight constraints. Not a target compatibility test.
return function(boot, mock, Farm)
    local checks = 0
    local function check(value, message) assert(value, message); checks = checks + 1 end
    local function ticks(count) for _ = 1, count do mock.advance(0.11) end end
    local function entry(x,z) return {position=Vector3.new(x,0,z)} end
    local a,b,c = entry(99,0),entry(101,0),entry(200,0)
    check(Farm.cluster({a,b,c},5,Vector3.new(0,0,0)) == a, "Grid must count neighbors across cell boundaries and break ties by distance")
    check(Farm.cluster({},100,Vector3.new(0,0,0)) == nil, "Empty target list must not fabricate a spawn")
    local gui, player = mock.gui, mock.player
    local main = mock.object("Frame","Main",gui)
    local quest = mock.object("Frame","Quest",main)
    local title = mock.object("TextLabel","Title",mock.object("Frame","QuestTitle",mock.object("Frame","Container",quest)))
    quest.Visible,title.Text = false,""
    local remotes=mock.object("Folder","Remotes",mock.services.ReplicatedStorage)
    local remote=mock.object("RemoteFunction","CommF_",remotes)
    local calls=0
    local function accept(action,id,index)
        assert(action=="StartQuest" and id=="BanditQuest1" and index==1,"Unexpected imported quest protocol")
        calls=calls+1;quest.Visible,title.Text=true,"Defeat 5 Bandits (0/5)";return 1
    end
    remote.OnInvoke=accept
    local npc=mock.object("Model","Bandit Quest Giver",mock.services.Workspace.NPCs)
    mock.object("Part","HumanoidRootPart",npc).Position=Vector3.new(0,0,0)
    local function enemy(x)
        local model=mock.object("Model","Bandit",mock.services.Workspace.Enemies)
        mock.object("Part","HumanoidRootPart",model).Position=Vector3.new(x,0,0)
        mock.object("Humanoid","Humanoid",model)
        return model
    end
    local first,second,far=enemy(10),enemy(12),enemy(300)
    local original=first.HumanoidRootPart.Size
    local tool=mock.object("Tool","Combat",player.Backpack);tool.ToolTip="Melee"
    player.Data.Level.Value=1;game.PlaceVersion=4633
    local http=mock.services.HttpService
    local files={["Zerogravity/config.json"]=http:JSONEncode({schemaVersion=1,values={autoFarm=true}})}
    readfile=function(path) return assert(files[path],"missing mock file") end
    writefile=function(path,raw) files[path]=raw end
    local session=boot();local runtime=session.runtime
    check(not runtime.core.config.autoFarm and not runtime.core.tasks.autoFarm,"Farm must be disarmed after every execution")
    remote.Parent=nil
    check(not runtime:autoFarm(true) and calls==0,"Missing remote must block without sending anything")
    remote.Parent=remotes
    quest.Parent=nil
    check(not runtime:autoFarm(true),"Missing quest GUI must block before motion")
    quest.Parent=main
    game.PlaceVersion=4634
    check(not runtime:autoFarm(true),"Unknown builds must not reuse the action configuration")
    game.PlaceVersion=4633
    runtime.core:set("weapon","Blox Fruit")
    check(not runtime:autoFarm(true),"Unsupported weapon kinds must fail clearly")
    runtime.core:set("weapon","Melee")
    local function find(parent,name)
        if parent.Name==name then return parent end
        for _,child in ipairs(parent:GetChildren()) do local result=find(child,name);if result then return result end end
    end
    mock.findButton(session.gui,"Farm").Activated:Fire()
    find(session.gui,"Toggle_autoFarm").Activated:Fire()
    ticks(8)
    check(calls==1 and quest.Visible,"The Farm UI control must request one quest and wait for its GUI")
    check(runtime.core.config.autoFarm and runtime.stats==nil,"Farm must run through its actual runtime adapter")
    check(runtime.farm.stats.groupedLocal==2,"Densest nearby cluster must be selected instead of the isolated target")
    check(first.HumanoidRootPart.Size.X==40 and not first.HumanoidRootPart.CanCollide,"Live targets must receive the requested local hitbox")
    check(far.HumanoidRootPart.Size.X==2,"Distant unselected targets must remain unchanged")
    check((first.HumanoidRootPart.Position-second.HumanoidRootPart.Position).Magnitude<2,"Cluster targets must be gathered near one center")
    check(player.Character.HumanoidRootPart.Position.Y==12,"Flight adapter must request the configured hover height")
    check(not player.Character.Humanoid.AutoRotate,"Flight must own character rotation while active")
    check(runtime.farm.stats.attacks>0 and tool.activations>0,"Hover combat must activate the equipped tool")
    check(tool.deactivations>0,"Attack pulses must release the tool")
    tool.OnActivate=function()
        first.Humanoid.Health=math.max(1,first.Humanoid.Health-1)
        second.Humanoid.Health=math.max(1,second.Humanoid.Health-1)
    end
    ticks(10)
    check(runtime.farm.stats.healthDrops>0,"Only observed health reductions may count as damage progress")
    runtime.core:set("hitboxSize",60);ticks(2)
    check(first.HumanoidRootPart.Size.X==60,"Live hitbox settings must affect the active group")
    second.Humanoid.Health=0;ticks(2)
    check(second.HumanoidRootPart.Size.X==2 and second.HumanoidRootPart.CanCollide,"Dead targets must have local edits restored")
    local oldRoot=first.HumanoidRootPart
    oldRoot.Parent=nil
    local replacement=mock.object("Part","HumanoidRootPart",first);replacement.Position=Vector3.new(10,0,0)
    ticks(2)
    check(oldRoot.Size.X==original.X and oldRoot.CanCollide,"Detached replaced roots must also be restored")
    check(replacement.Size.X==60,"A replacement root must be resolved before modification")
    mock.findButton(session.gui,"Stop All").Activated:Fire()
    check(runtime.core:count()==0 and not runtime.core.config.autoFarm,"Stop All must stop farm and preferences")
    check(replacement.Size.X==2 and replacement.CanCollide,"Stop All must restore surviving hitboxes")
    check(player.Character.Humanoid.AutoRotate and not player.Character.HumanoidRootPart:FindFirstChild("ZGFarmAlignPosition"),"Stop All must release all flight constraints and rotation ownership")
    local activations=tool.activations;ticks(10)
    check(tool.activations==activations,"Stopped farm must never continue attacking")
    title.Text="Defeat 8 Monkeys (0/8)"
    runtime:autoFarm(true);ticks(2)
    check(not runtime.core.tasks.autoFarm and runtime.farm.stats.state=="ERROR","Foreign quests must block combat")
    check(quest.Visible and title.Text:find("Monkeys",1,true),"Foreign quests must never be abandoned")
    title.Text="Defeat 5 Desert Bandits (0/5)"
    runtime:autoFarm(true);ticks(2)
    check(not runtime.core.tasks.autoFarm,"A different Bandit quest must not pass the strict title check")
    title.Text="Defeat 5 Bandits (0/5)";tool.OnActivate=nil
    runtime:autoFarm(true);ticks(160)
    check(runtime.farm.stats.state=="ERROR" and not runtime.core.tasks.autoFarm,"No observed damage must stop instead of claiming success")
    check(replacement.Size.X==2,"Damage timeout must restore hitboxes")
    quest.Visible=false;player.Character.HumanoidRootPart.CFrame=CFrame.new(0,0,0)
    remote.OnInvoke=function() calls=calls+1;return 0 end
    local before=calls
    runtime:autoFarm(true);ticks(130)
    check(calls==before+1 and runtime.farm.stats.state=="ERROR","A quest that never appears must time out without remote spam")
    remote.OnInvoke=function() error("QUEST_SERVER_FIXTURE") end
    runtime:autoFarm(true);ticks(3)
    check(runtime.farm.stats.detail:find("QUEST_SERVER_FIXTURE",1,true),"Remote errors must remain diagnosable")
    remote.OnInvoke=accept;mock.controls.queueDeferred=true
    before=calls;runtime:autoFarm(true);ticks(1)
    runtime:stopAll();ticks(2)
    check(calls==before,"A deferred quest request must be canceled before it executes after Stop All")
    mock.controls.queueDeferred=false
    quest.Visible,title.Text=true,"Defeat 5 Bandits (0/5)"
    player.Character.HumanoidRootPart.CFrame=CFrame.new(0,0,0)
    mock.controls.freezeFlight=true
    runtime:autoFarm(true);ticks(90)
    check(runtime.farm.stats.state=="ERROR" and runtime.farm.stats.detail:find("Bay",1,true),"Flight without progress must time out")
    check(replacement.Size.X==2 and player.Character.Humanoid.AutoRotate,"Flight timeout must restore target and character properties")
    mock.controls.freezeFlight=false
    tool.OnActivate=function() error("ATTACK_FIXTURE") end
    runtime:autoFarm(true);ticks(10)
    check(runtime.farm.stats.state=="ERROR" and not runtime.core.tasks.autoFarm,"An attack API error must stop the task")
    check(replacement.Size.X==2 and not player.Character.HumanoidRootPart:FindFirstChild("ZGFarmAlignPosition"),"Attack API errors must clean partial flight and hitboxes")
    tool.OnActivate=nil
    runtime:autoFarm(true);ticks(4)
    player.Character.Humanoid.Health=0;ticks(2)
    check(runtime.farm.stats.state=="WAIT_CHARACTER" and replacement.Size.X==2,"Death must release edits while waiting for respawn")
    local character=mock.object("Model","RespawnedCharacter")
    mock.object("Humanoid","Humanoid",character)
    mock.object("Part","HumanoidRootPart",character)
    tool.Parent=player.Backpack;player.Character=character;ticks(6)
    check(runtime.core.tasks.autoFarm and runtime.farm.stats.groupedLocal>0,"The same farm task must recover after character replacement")
    player.Data.Level.Value=10;ticks(1)
    check(runtime.farm.stats.state=="COMPLETE" and not runtime.core.tasks.autoFarm,"Reaching the next level stage must stop clearly")
    player.Data.Level.Value=1
    runtime:autoFarm(true);ticks(5)
    local previous=runtime
    session=boot();runtime=session.runtime
    check(previous.core.destroyed and replacement.Size.X==2,"Re-execution must restore old target edits")
    check(not runtime.core.config.autoFarm and not runtime.core.tasks.autoFarm,"Re-execution must require an explicit new start")
    runtime:autoFarm(true);ticks(4)
    session.gui:Destroy()
    check(mock.heartbeat:Count()==0 and replacement.Size.X==2,"Closing with farm enabled must release its task, flight and hitboxes")
    check(not http:JSONDecode(files["Zerogravity/config.json"]).values.autoFarm,"Closing must persist a disarmed farm configuration")
    print("Farm behavior checks passed: "..checks)
    return checks
end
