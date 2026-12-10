# Starter Farm 0.4.0 — phạm vi và bằng chứng

## Dữ liệu target do kindmops cung cấp

Báo cáo 0.3.2, `2026-12-10T03:55:49Z`, Blox Fruits GameId 994732206 / PlaceId 2753915549 / PlaceVersion 4633, Delta 1.1.748.1527, Roblox 2.748.1527:

- Data.Level = 1.
- Workspace.Enemies có 10 Model Bandit, Humanoid.Health/MaxHealth = 100/100, điểm neo HumanoidRootPart.
- Workspace.NPCs.Bandit Quest Giver có HumanoidRootPart tại (1051.7978515625, 14.511933326721192, 1557.7425537109376).
- Ba vị trí Bandit được dùng làm vòng patrol là các mẫu quan sát trong báo cáo, được giữ trong Profile.farm.spawnSamples. Logic nhận quest dùng NPC live, không dùng tọa độ NPC cố định.
- Người dùng đã xác nhận ESP SilverChest hiển thị trên đảo tân thủ và tự xóa nhãn sau khi nhặt. Đây là nghiệm thu ESP; không phải bằng chứng farm.

## Protocol và API được nhập

- [tlredz/Scripts, commit 51253817](https://github.com/tlredz/Scripts/tree/51253817bd8775d8082bd6fcd48c1be11f92b83c/Utils/BloxFruits): GameModules/Quests.lua ghi BanditQuest1 index 1, nhiệm vụ 5 Bandit; GuideModule.lua ánh xạ tới Bandit Quest Giver. Module.luau tham chiếu ReplicatedStorage.Remotes.CommF_.
- [alexis12219/V.G-Hub, commit 4dd36e16](https://github.com/alexis12219/V.G-Hub/blob/4dd36e16eda96a834ba086abdd9c6697d2c864ae/Blox-Fruit): Main.Quest ở dòng 17, Quest.Container.QuestTitle.Title ở phần chọn mục tiêu, lời gọi CommF_:InvokeServer("StartQuest", Quests, 1) ở dòng 502. Đây là protocol nhập từ bản nguồn khác, chưa phải đo hành vi server build 4633.
- API chuẩn Roblox: [AlignPosition](https://create.roblox.com/docs/reference/engine/classes/AlignPosition), [AlignOrientation](https://create.roblox.com/docs/reference/engine/classes/AlignOrientation), [Tool](https://create.roblox.com/docs/reference/engine/classes/Tool), [Humanoid.EquipTool](https://create.roblox.com/docs/reference/engine/classes/Humanoid#EquipTool).

Farm dùng AlignPosition/AlignOrientation cho nhân vật, cập nhật CFrame của nhóm Bandit đã chọn và kích hoạt Tool. Không sao chép thư viện hub ngoài, không tải module ngoài lúc chạy. Không có payload RegisterAttack/RegisterHit được đoán.

GUI quest được nhận diện bằng Frame và TextLabel tại đường dẫn cấu hình, tiêu đề tiếng Anh dạng Defeat 5 Bandits. Title khác, GUI khác hoặc remote khác kiểu sẽ dừng và cung cấp metadata trong JSON thay vì tiếp tục đoán.

## Kiểm thử cục bộ

238 kiểm tra: core 52, mocked entry 79, world/ESP 44, farm 45, smoke 3, diagnostic 15.

Farm fixture mô phỏng phản hồi quest, thay đổi máu sau Tool activation và hiệu ứng AlignPosition. Nó kiểm tra cluster qua biên ô lưới, bật/tắt từ UI, quest một lần, giới hạn stage/build/vũ khí, quest lạ, gom/hitbox, pulse attack, HP progress, root bị thay hoặc tách, restore khi quái chết, no-damage timeout, flight timeout, remote/API lỗi, callback cũ bị hủy, respawn, dừng ở level 10 và execute lại. Mô phỏng không chứng minh quyền điều khiển NPC, physics replication hoặc hit registration trong game thật.

## Nghiệm thu do người dùng execute

1. Footer v0.4.0. Chọn Melee, để thông số mặc định, bật Farm Bandit ở khu tân thủ.
2. Đối chiếu quest xuất hiện, nhân vật bay trên nhóm Bandit, nhóm quái gom lại và HP thực tế giảm.
3. Kiểm tra hạ quái có tăng tiến độ nhiệm vụ, hoàn thành 5 Bandit rồi tự nhận lại nhiệm vụ; kiểm tra level được game cập nhật.
4. Thử Stop All/tắt farm/đóng; bay phải dừng, Size/CanCollide phải được hoàn nguyên. Thử hồi sinh và execute lại; execute lại luôn tắt farm.
5. Nếu dừng, gửi báo cáo Diagnostics. Trường farm.status chứa giai đoạn, detail, groupedLocal, attacks, healthDrops, questRequests; farm.inputs chứa kiểu remote, lớp GUI, tiêu đề quest và danh sách Tool.

Mốc nghiệm thu còn mở: nhận quest / bay / gom quái có hiệu lực / hitbox và đòn đánh có sát thương / hoàn thành và nhận lại quest. Chưa đánh dấu runtimeVerified=true.
