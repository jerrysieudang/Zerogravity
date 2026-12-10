-- Imported identifiers plus client observations from kindmops on 2026-12-09 UTC.
-- User confirmed SilverChest labels and removal after collection. Farm execution remains unverified.
-- Sources: Roblox game page, tlredz/Scripts/main.luau, and
-- https://gist.github.com/neonxhubofc-hash/9ab15bb224e69427a5749bb8411324f6
-- Keep all game-specific identifiers and candidate paths here.
return {
    universeId = 994732206,
    placeToSea = {
        [2753915549] = 1, [85211729168715] = 1,
        [4442272183] = 2, [79091703265657] = 2,
        [7449423635] = 3, [100117331123089] = 3,
    },
    observedEnvironment = {placeId = 2753915549, placeVersion = 4633, levelPath = "Data.Level"},
    world = {
        chestPath = {"ChestModels"}, chestNames = {SilverChest = true},
        objectBudget = 256, markerBudget = 80, anchorBudget = 64,
        updateInterval = 0.2, rescanInterval = 1,
        discoveryRoots = {
            {path = {"ChestModels"}, category = "chest"},
            {path = {"Enemies"}, category = "enemy"},
            {path = {"NPCs"}, category = "npc"},
            {path = {"_WorldOrigin", "FruitSpawns"}, category = "spawn"},
        },
    },
    farm = {
        -- User report: 2026-12-10T03:55:49Z, PlaceVersion 4633.
        placeId = 2753915549, placeVersion = 4633, minLevel = 1, maxLevel = 9,
        npcPath = {"NPCs"}, npcName = "Bandit Quest Giver", enemiesPath = {"Enemies"},
        enemyName = "Bandit", rootName = "HumanoidRootPart",
        spawnSamples = {{1150.17578125,13.185667991638184,1488.73046875},
            {1210.01953125,13.1875,1673.53125},{922.15625,13.1875,1528.03125}},
        -- Imported protocol; startup resolves class/GUI, action waits for visible confirmation.
        -- tlredz/Scripts 51253817bd8775d8082bd6fcd48c1be11f92b83c: Quests.lua / GuideModule.lua.
        -- alexis12219/V.G-Hub Blox-Fruit: Main.Quest and CommF_:InvokeServer("StartQuest", Quests, 1).
        remotePath = {"Remotes", "CommF_"}, questAction = "StartQuest", questId = "BanditQuest1", questIndex = 1,
        questFrame = {"Main", "Quest"}, questTitle = {"Main", "Quest", "Container", "QuestTitle", "Title"},
        questTitlePattern = "^%s*defeat%s+5%s+bandits?%f[%A]",
        interval = 0.1, attackInterval = 0.4, attackPulse = 0.1,
        damageTimeout = 15, questTimeout = 12, flightTimeout = 8, questRadius = 10,
        arrivalRadius = 4, zoneRadius = 450, maxForce = 100000,
        inventoryBudget = 64, enemyBudget = 128, groupBudget = 16,
    },
    levelPaths = {{"Data", "Level"}, {"leaderstats", "Level"}},
    sourceStatus = "Dữ liệu nhập từ nguồn công khai · chưa thử trên build đích",
}
