# Zerogravity 0.4.0

Hub Blox Fruits cho Delta trên Android/LDPlayer. UI graphite/mint, chẩn đoán phiên game, ESP rương và farm Bandit thử nghiệm.

## Khởi chạy

Vào Blox Fruits rồi dán một dòng này vào Delta và Execute. Đóng menu Delta để xem hub.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/jerrysieudang/Zerogravity/main/zerogravity-ui.lua"))()
```

Loader tải đầy đủ script từ GitHub Raw, phù hợp với giới hạn dán 2.100 byte.

## ESP rương

Mở **Visuals → Chest ESP**. Thanh khoảng cách áp dụng ngay, từ 100 đến 2.000 stud, đo từ camera.

- Chỉ đánh dấu model `SilverChest` nằm trực tiếp trong `Workspace.ChestModels`, theo dữ liệu người dùng đã cung cấp.
- Nhãn hiển thị tên và khoảng cách, xuyên vật cản. Không thu thập hay mở rương.
- Quét lại danh sách mỗi giây; cập nhật nhãn mỗi 0,2 giây. Tối đa 256 đối tượng trong container và 80 nhãn.
- Tự dọn khi rương biến mất hoặc ra khỏi phạm vi. Tắt công tắc, **Stop All**, đóng UI hoặc execute lại sẽ dọn nhãn.
- Phần Trạng thái rương ghi số tìm thấy, số đang hiện và số thiếu điểm neo. Rương chưa được client tải vào sẽ không xuất hiện.
- Model rương khác tên và các Part `Chest1` trong Map chưa được xác minh nên chưa đánh dấu.

## Diagnostics

**Bắt đầu quét** chỉ khảo sát ChestModels, Enemies, NPCs và FruitSpawns. Kết quả bỏ tên mesh trang trí và animation; ghi vị trí nếu tìm được BasePart trong model. Báo cáo nêu rõ phạm vi, nhóm chưa tải được và giới hạn cắt ngắn.

**Tạo và chép báo cáo** xuất JSON qua clipboard hoặc hộp văn bản. Thiết lập được lưu khi executor có API đọc/ghi tệp, kèm schema và bản dự phòng.

## Farm Bandit · thử nghiệm

**Phạm vi hiện tại: First Sea, PlaceVersion 4633, level 1–9.** Mở tab Farm, chọn Melee/Sword rồi bật Farm Bandit. Farm luôn tắt sau mỗi lần execute; người dùng tự bật sau khi xem trạng thái.

- Đến NPC bằng điều khiển bay AlignPosition/AlignOrientation và gửi một yêu cầu nhận quest. Chỉ đánh khi GUI đã hiện đúng nhiệm vụ 5 Bandit; quest khác giữ nguyên và farm dừng.
- Dùng lưới không gian để tìm cụm Bandit đông nhất trong bán kính gom. Khi bằng số lượng, ưu tiên cụm gần nhân vật.
- Gom tối đa 16 Bandit về một tâm, thay đổi Size/CanCollide của HumanoidRootPart phía client và giữ nhân vật ở độ cao đã chọn.
- Kích hoạt Tool đang trang bị bằng Activate/Deactivate theo nhịp 0,4 giây. Đây là adapter đánh thử nghiệm; chưa chứng minh server build này nhận đòn khi bay trên cao.
- Theo dõi máu quái đọc được; không thấy máu giảm sau 15 giây thử đánh thì dừng và báo lỗi. Quest không hiện sau 12 giây hoặc bay không tiến triển sau 8 giây cũng dừng.
- Nhận lại quest khi GUI quest kết thúc; dừng rõ ràng ở level 10. Chưa bao phủ các đảo tiếp theo.
- Tắt/Stop All/đóng/execute lại sẽ dọn constraint bay và hoàn nguyên Size/CanCollide. Khi chết sẽ dọn và chờ nhân vật mới. Vị trí quái và tiến trình quest vẫn thuộc phiên game.

Các thanh điều chỉnh: độ cao 6–25 stud; bán kính gom 25–200; hitbox 12–60; tốc độ bay 10–80 stud/s. Phần Trạng thái farm phân biệt **gom cục bộ**, số lần kích hoạt Tool và số lần quan sát máu giảm. Gom/đổi hitbox phía client chưa chứng minh server chấp nhận sát thương.

## Trạng thái kiểm chứng

- Người dùng đã xác nhận UI, loader, đọc dữ liệu và ESP SilverChest tự dọn nhãn sau khi nhặt trên Delta `1.1.748.1527`, Roblox `2.748.1527`, PlaceId `2753915549`, PlaceVersion `4633`.
- Báo cáo `2026-12-10T03:55:49Z` đã quan sát Bandit còn sống, Bandit Quest Giver, HumanoidRootPart và vị trí của chúng. Cấu hình vị trí patrol lấy từ báo cáo này.
- **0.4.0** qua 238 kiểm tra cục bộ với Lua 5.1 và Roblox services mô phỏng. Nhận quest, bay, gom, đổi hitbox và sát thương trên Delta thực tế cần người dùng tự execute để nghiệm thu.
- Protocol nhận quest/GUI được nhập từ mã nguồn công khai, kiểm tra kiểu đối tượng lúc bật và chờ phản hồi GUI; chưa được xác nhận hành vi trên target. Xem [phạm vi và nguồn](docs/STARTER_FARM.md).
- Kill Aura riêng, Enemy ESP, farm các mốc sau level 9 và các Sea khác chưa triển khai.

## Build và kiểm thử

Python 3.10 trở lên; chỉ dùng thư viện chuẩn. Không cần thư viện UI ngoài.

```powershell
python .\project\build.py
python .\project\tests\run.py --lua-dll "C:\Program Files\obs-studio\bin\64bit\lua51.dll"
```

Lệnh kiểm thử dùng Lua 5.1 DLL có sẵn từ OBS trên máy phát triển; DLL không được đóng gói. Thay đường dẫn nếu cài ở nơi khác.

Build xuất bundle, diagnostic và manifest SHA-256 dùng UTF-8/LF. Mã nguồn nằm trong `project/`; thông tin nghiệm thu trong [docs/VALIDATION.md](docs/VALIDATION.md).
