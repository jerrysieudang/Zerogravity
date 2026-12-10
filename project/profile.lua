-- Imported identifiers plus client observations from kindmops on 2026-12-09 UTC.
-- Evidence confirms environment/discovery only; new ESP rendering is unverified.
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
    levelPaths = {{"Data", "Level"}, {"leaderstats", "Level"}},
    sourceStatus = "Dữ liệu nhập từ nguồn công khai · chưa thử trên build đích",
}
