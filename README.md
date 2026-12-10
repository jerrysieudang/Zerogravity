# Zerogravity 0.3.2

Hub Blox Fruits cho Delta trên Android/LDPlayer. UI graphite/mint, chẩn đoán phiên game và ESP rương.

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

## Trạng thái kiểm chứng

- Người dùng đã xác nhận loader, UI và diagnostics của **0.3.1** trên Delta `1.1.748.1527`, Roblox `2.748.1527`, First Sea `2753915549`, PlaceVersion `4633`.
- **0.3.2** đã qua 190 kiểm tra cục bộ với Lua 5.1 và Roblox services mô phỏng. ESP trên Delta thực tế cần nghiệm thu; không suy ra tương thích toàn bộ game từ lần chạy UI trước.
- Auto Farm, Auto Quest, Kill Aura và Enemy ESP vẫn chưa triển khai. Dữ liệu cho các Sea khác chưa được thử trên target.

## Build và kiểm thử

Python 3.10 trở lên; chỉ dùng thư viện chuẩn. Không cần thư viện UI ngoài.

```powershell
python .\project\build.py
python .\project\tests\run.py --lua-dll "C:\Program Files\obs-studio\bin\64bit\lua51.dll"
```

Lệnh kiểm thử dùng Lua 5.1 DLL có sẵn từ OBS trên máy phát triển; DLL không được đóng gói. Thay đường dẫn nếu cài ở nơi khác.

Build xuất bundle, diagnostic và manifest SHA-256 dùng UTF-8/LF. Mã nguồn nằm trong `project/`; thông tin nghiệm thu trong [docs/VALIDATION.md](docs/VALIDATION.md).
